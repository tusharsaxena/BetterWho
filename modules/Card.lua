local addonName, NS = ...
-- modules/Card.lua — NS.Card, the window card, in the main window's right pane (BW-CARD, spec
-- §5; the look: docs/superpowers/specs/2026-12-26-ux-redesign-mockups.html). It draws
-- modules/CardData.lua's model through modules/CardSections.lua, the full card's sections too; its own are
-- the line that adds a tag and the header's Pop out button, which opens the popup for the same person.
-- Registered into the card host at FILE SCOPE (NS.MainWindow.RegisterCard),
-- which builds it on the first ShowCard and repaints it on every paint while it shows,
-- NS.MSG.PERSON_UPDATED for its person included (modules/MainWindow.lua).
--
-- A card taller than the pane scrolls under its header with the mouse wheel (CardView.Scroller).
--
-- THE NOTE is modules/CardView.lua's save box. A click on one of the header's
-- stars rates the player at once (NS.Store.SetRating, through modules/CardSections.lua).
--
-- THE TAGS. "+ tag" behind the chips opens a line under them: a save box (NS.MakeSaveBox) with a tone button in it (a
-- click turns it Good, Caution, Bad). Enter or Save adds the tag, which is green for two seconds, and Escape closes
-- the line. Words not added yet stay with their person (modules/Drafts.lua) and the line with them. A click on one of the
-- player's own tags, or on a role's, removes it, as its tooltip says.
--
-- THE ACTIONS, built for both cards by Card.BuildActions. Whisper opens the chat box with the whisper
-- ready (never sends), Invite and Add friend act at once, Rescan inspects the person again (gear, talents,
-- PvP figures and statistics, however new the ones shown are) or says in chat why it cannot, and More opens Ignore, Inspect (only when the
-- person is a unit the client can inspect now: the target, focus, mouseover or a group member;
-- NS.Inspect.Request, manual), Copy name, Copy talent loadout (Retail, when the inspect cache holds one),
-- Always keep (ticked while the player marked them so, NS.Store.SetKept; the click turns it) and
-- Forget player, which asks first (BETTERWHO_FORGET); for someone the store has no record of, Ignore and
-- Copy name, with Inspect while they are such a unit. Every client call goes through NS.Compat.
--
-- LOAD ORDER. After modules/MainWindow.lua, which it registers the card into at FILE SCOPE, and
-- modules/CardSections.lua, modules/CardView.lua and modules/CardData.lua, file-scope upvalues, and core/Bus.lua (NS.MSG,
-- NS.NewBusTarget), its bus target's maker, and core/BetterWho.lua (NS.STAND_DOWN), which it appends a step to.

NS.Card = NS.Card or {}
local Card = NS.Card
local CD, CV, CS = NS.CardData, NS.CardView, NS.CardSections
local L, Drafts = NS.L, NS.Drafts

local PAD, GAP = CV.PAD, 6
local BTN_H, TONE_W = 22, 64

local TONE_TOKEN = CV.TONE_TOKEN
local TONE_LABEL = { good = L["Good"], caution = L["Caution"], bad = L["Bad"] }
local NEXT_TONE = { good = "caution", caution = "bad", bad = "good" }

local trim = NS.Shared.Trim

-- ── the actions (each from a click) ─────────────────────────────────────────────────────────

--- The unit token the person `key` is right now (the target, focus, mouseover or a group member),
--- or nil. With `lasting`, never the mouseover, which is another's the moment the mouse moves.
--- @param key string
--- @param lasting boolean|nil
--- @return string|nil
function Card.UnitFor(key, lasting)
    local units = { "target", "focus" }
    if not lasting then units[3] = "mouseover" end
    for _, u in ipairs(NS.Compat.GroupUnits()) do units[#units + 1] = u end
    for _, unit in ipairs(units) do
        local who = NS.Compat.UnitPlayer(unit)
        if who and NS.Store.Key(who.name, who.realm) == key then return unit end
    end
    return nil
end

local function canInspect(key)
    local unit = Card.UnitFor(key)
    return unit ~= nil and NS.Compat.CanInspect(unit), unit
end

local copyWindow
local function copy(text)
    if not text then return false end
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return false end
    if not copyWindow and type(NS.Widgets.CopyWindow) == "function" then
        copyWindow = NS.Widgets.CopyWindow({ addonName = addonName, name = "BetterWhoCopyWindow", title = L["Copy"] })
    end
    if not copyWindow then return false end
    copyWindow:Show(text)
    return true
end

--- Forget `key` (the confirm's accept): everything Better Who holds on them goes, a note not saved yet
--- too, and the card closes when it was theirs.
--- @param key string
--- @return boolean
function Card.ConfirmForget(key)
    CV.DropDrafts(key)
    local gone = NS.Store.Forget(key)
    if NS.MainWindow.CardKey() == key then NS.MainWindow.ClearCard() end
    return gone
end

--- A pretend history (test mode's, a simulation's) was taken away: the popup and the window card close
--- when they show one of its people, so no note typed there makes them a real person.
--- @param isSample function(key) -> boolean
function Card.CloseSamples(isSample)
    local inPopup, inCard = NS.Popup.Key(), NS.MainWindow.CardKey()
    if inPopup and isSample(inPopup) then NS.Popup.Hide() end
    if inCard and isSample(inCard) then NS.MainWindow.ClearCard() end
end

-- The Forget question belongs to the history it was asked over: test mode and a simulation bring another,
-- where the same key names another person, so it is taken down as either comes or goes, and a Yes that still
-- arrives forgets no one. The saved searches' table stands for the history: each root has its own.
local askedRoot   -- that table, nil once the question is answered

StaticPopupDialogs.BETTERWHO_FORGET = {
    text         = L["Forget %s? Their sightings, groups, contacts, rating, note and tags are deleted."],
    button1      = YES,
    button2      = NO,
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept     = function(_, key)
        local root = askedRoot
        askedRoot = nil
        if root == NS.Store.SavedSearches() then Card.ConfirmForget(key) end
    end,
}

-- On this file's own bus target (architecture-§4; core/Bus.lua): a nil key says everyone changed.
Card.__ev = NS.NewBusTarget()
if Card.__ev then
    Card.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, function(_, key)
        if key ~= nil or not askedRoot or askedRoot == NS.Store.SavedSearches() then return end
        askedRoot = nil
        StaticPopup_Hide("BETTERWHO_FORGET")
    end)
end

local RUN = {
    whisper = function(key) return NS.Compat.SendTell(CD.ChatName(key)) end,
    invite  = function(key) return NS.Compat.InviteByName(CD.ChatName(key)) end,
    friend  = function(key) return NS.Compat.AddFriend(CD.ChatName(key)) end,
    ignore  = function(key) return NS.Compat.AddIgnore(CD.ChatName(key)) end,
    copy    = function(key) return copy(CD.ChatName(key)) end,
    talents = function(key) return copy(CD.Loadout(NS.Store.Person(key))) end,
    inspect = function(key)
        if NS.Self.Is(key) then return NS.Self.Rescan() end
        local ok, unit = canInspect(key)
        return ok and NS.Inspect.Request(unit, true) ~= nil
    end,
    rescan  = function(key)
        local ok, unit = canInspect(key)
        local p = NS.Store.Person(key)
        local name = p and p.name or CD.ChatName(key) or key
        if NS.Self.Is(key) then
            NS.Print((NS.Compat.InCombatLockdown() and L["%s is rescanned when the fight ends."] or L["Rescanning %s."]):format(name))
            return NS.Self.Rescan()
        end
        if not (ok and NS.Compat.InInspectRange(unit)) then
            NS.Print(L["Target %s up close to rescan them."]:format(name))
            return false
        end
        if NS.Inspect.Request(unit, true) ~= "queued" then
            NS.Print(L["%s cannot be rescanned."]:format(name))
            return false
        end
        NS.Print((NS.Compat.InCombatLockdown() and L["%s is rescanned when the fight ends, if still close by."]
            or L["Rescanning %s."]):format(name))
        return true
    end,
    keep    = function(key) return NS.Store.SetKept(key, not NS.Store.IsKept(key)) end,
    forget  = function(key)
        askedRoot = NS.Store.SavedSearches()
        StaticPopup_Show("BETTERWHO_FORGET", CD.ChatName(key) or key, nil, key)
        return true
    end,
}

-- The actions that reach another player, and Rescan, which asks the game about them: refused on a sample person in test
-- mode (NS.TestData.Refused).
local OUTWARD = { whisper = true, invite = true, friend = true, ignore = true }
local ASKING = { inspect = true, rescan = true }

--- Run one of the card's actions on `key`: whisper, invite, friend, ignore, copy, talents, inspect, rescan, keep or
--- forget. Answers whether it acted (forget: whether it asked).
--- @param action string
--- @param key string
--- @return boolean
function Card.Run(action, key)
    local fn = RUN[action]
    if not (fn and type(key) == "string") then return false end
    if (OUTWARD[action] or action == "rescan") and NS.TestData and NS.TestData.Refused(key) then
        NS.Debug("UI", "card button %s refused: a sample player", action)
        return false
    end
    local done = fn(key) == true
    if ASKING[action] then NS.ScanBar.Look() end   -- the bar says at once that they are being read
    -- whom a player whispers, invites, befriends or ignores is their own (modules/Contacts.lua)
    if OUTWARD[action] then
        NS.Debug("UI", "card button %s: done=%s", action, done)
    else
        NS.Debug("UI", "card button %s for %s: done=%s", action, key, done)
    end
    return done
end

--- Add the tag `text` with `tone` (CardData.TONES) to `key`. Refuses a blank text or an unknown tone.
--- @param key string
--- @param text string
--- @param tone string
--- @return boolean
function Card.AddTag(key, text, tone)
    text = trim(text)
    if text == "" or not CD.IsTone(tone) then return false end
    return NS.Store.AddTag(key, text, tone)
end

-- ── the actions row, both cards' ─────────────────────────────────────────────────────────────

-- Why Copy talent loadout is off: only Retail can import one.
local function noLoadout()
    if not NS.Compat.ForClient({ "retail" }) then return L["WoW Forever has no place to import a talent loadout."] end
    return L["No talent loadout known. Inspecting them may read it."]
end

-- The tick after a row's words. The menu's own (`selected`) moves the words of that row alone to the right.
local function ticked(words, on)
    local art = on and NS.Icon("confirm")
    return art and words .. " " .. NS.Skin.MarkText(art, 12) or words
end

--- The Always keep row of a menu about `key`, ticked while they are marked.
--- @param key string
--- @return table a W.ContextMenu row
function Card.KeepRow(key)
    return { label = ticked(L["Always keep"], NS.Store.IsKept(key)),
        tooltip = L["Never delete this player, however long you have not seen them. Pick it again to take it off."],
        onClick = function() Card.Run("keep", key) end }
end

local function moreRows(key)
    local p = NS.Store.Person(key)
    local inspectable = NS.Self.Is(key) or canInspect(key)
    -- `tip`: what it does; `off`: why the row is grayed out, nil for one that acts
    local function row(label, action, tip, off)
        return { label = label, disabled = off ~= nil, tooltip = off or tip, onClick = function() Card.Run(action, key) end }
    end
    local rows = { row(L["Ignore"], "ignore", L["Put them on your ignore list: you see no messages from them."]) }
    if p or inspectable then rows[#rows + 1] = row(L["Inspect"], "inspect",
        L["Read their gear, talents and statistics now."], not inspectable and L["Target them up close to inspect them."] or nil) end
    rows[#rows + 1] = row(L["Copy name"], "copy", L["Show their full name, ready to copy."])
    if p then
        rows[#rows + 1] = row(L["Copy talent loadout"], "talents",
            L["Show their talent loadout, ready to copy."], not CD.Loadout(p) and noLoadout() or nil)
        rows[#rows + 1] = { divider = true }
        rows[#rows + 1] = Card.KeepRow(key)
        rows[#rows + 1] = row(L["Forget player"], "forget",
            L["Delete everything Better Who has about them. It asks first."])
    end
    return rows
end

-- Each button: its width, its label and its tooltip for the person `key`.
local ACTION = {
    open    = { 104, L["Open in History"], function() return L["Open this player on the History tab of the Better Who window"] end },
    whisper = { 62, L["Whisper"], function(key)
        local p = NS.Store.Person(key)
        return L["Open the chat box with a whisper to %s"]:format(p and p.name or CD.ChatName(key) or "?")
    end },
    invite  = { 52, L["Invite"], function() return L["Invite to your group"] end },
    friend  = { 74, L["Add friend"], function() return L["Add to your friends list"] end },
    rescan  = { 58, L["Rescan"], function()
        return L["Inspect them again: gear, talents, PvP and statistics. They have to be your target or in your group, and close by."]
    end },
    more    = { 44, L["More"], function(key)
        return NS.Store.Person(key) and L["Ignore, inspect, copy name, always keep, forget"] or L["Ignore, copy name"]
    end },
}

--- The row of actions `ids` (of open, whisper, invite, friend, rescan and more, the first the primary button) on
--- the person `keyOf()` answers at the click. `onOpen(key)` is Open in History's.
--- @param parent table
--- @param ids string[]
--- @param keyOf function
--- @param onOpen function|nil
--- @return table the part, its `buttons` by id
function Card.BuildActions(parent, ids, keyOf, onOpen)
    local part = CreateFrame("Frame", nil, parent)
    part.host, part.ids, part.buttons = parent, ids, {}
    for i, id in ipairs(ids) do
        local def = ACTION[id]
        part.buttons[id] = NS.UI.Button(part, def[1], def[2], function(b)
            local key = keyOf()
            if not key then return end
            if id == "more" then
                NS.ContextMenu(b, moreRows(key))
            elseif id == "open" then
                onOpen(key)
            else
                Card.Run(id, key)
            end
        end, { height = BTN_H, primary = i == 1, tip = function()
            local key = keyOf()
            return key and def[3](key) or nil
        end })
    end
    return part
end

--- Lay the row out without the ids in `skip`, on as many lines as `width` asks for. Answers its height.
--- @param part table
--- @param skip table|nil { [id] = true }
--- @param width number
--- @return number
function Card.PaintActions(part, skip, width)
    local x, y = PAD, GAP
    for _, id in ipairs(part.ids) do
        local b, on = part.buttons[id], not (skip and skip[id])
        b:SetShown(on)
        if on then
            if x > PAD and x + ACTION[id][1] > width then x, y = PAD, y + BTN_H + 4 end
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", part, "TOPLEFT", x, -y)
            x = x + ACTION[id][1] + 4
        end
    end
    return y + BTN_H + PAD
end

-- ── the line that adds a tag ────────────────────────────────────────────────────────────────

local tagLines = setmetatable({}, { __mode = "k" })   -- every line built

-- A PLACE has tag lines: { paint = fn, shown = fn }, the window card's and the party summary's. The other one than
-- `place` that shows the person of `slot`, or nil; one fading out is on screen but no longer shown.
local function elsewhere(slot, place)
    for line in pairs(tagLines) do
        if slot and line.slot == slot and line.place ~= place and line.place.shown() and line.host:IsVisible() then
            return line.place
        end
    end
end

-- The line opened, was shut or took another tone: paint each place that shows its person.
local function paintAll(line)
    line.place.paint()
    local other = elsewhere(line.slot, line.place)
    if other then other.paint() end
end

--- Open `line` for the person it was painted for, with the keys in it.
--- @param line table
function Card.OpenTagLine(line)
    Drafts.OpenTag(line.key)
    paintAll(line)
    line.box:SetFocus()   -- after the paint has bound it: another person's box lets go of the keys
end

--- `key` goes from `place`: a line with no words in it is shut, unless the other place shows them too.
--- @param key string
--- @param place table
function Card.LeaveTag(key, place)
    if not elsewhere(Drafts.Slot(key), place) then Drafts.LeaveTag(key) end
end

-- Add `text` as a tag, unless another history came under the line since it was painted. The line is shut and the
-- tag marked new before the store says that the person changed, so that one repaint shows both.
local function addTag(line, text)
    local key, tone = line.key, line.tone
    if not line.slot or line.slot ~= Drafts.Slot(key) then return false end
    local p = NS.Store.Person(key)
    Drafts.CloseTag(key)
    Drafts.MarkNew(key, text, #(p and p.tags or {}) + 1)
    if Card.AddTag(key, text, tone) then return true end
    Drafts.MarkNew(key)
    Drafts.OpenTag(key)
    Drafts.SetTone(key, tone)
    return false
end

local function setTone(line, tone)
    line.tone = tone
    line.toneButton.text:SetText(TONE_LABEL[tone])
    NS.Skin.Text(line.toneButton.text, TONE_TOKEN[tone])
end

local function rebindLine(line) NS.BindSaveBox(line.box, line.slot) end

--- The line that adds a tag to the person PaintTagLine gives it: its words in `line.box`, its tone in `line.tone`,
--- which `line.toneButton` turns. `place` is where it stands (A PLACE).
--- @param parent table
--- @param place table
--- @return table
function Card.BuildTagLine(parent, place)
    local line = CreateFrame("Frame", nil, parent)
    line.host, line.place = parent, place
    line:Hide()
    line.toneButton = NS.UI.Button(line, TONE_W, TONE_LABEL.good, function()
        Drafts.SetTone(line.key, NEXT_TONE[line.tone])
        paintAll(line)
    end, { height = CV.BOX_H - 2, tip = { L["What the tag means: good, caution or bad."],
        NS.Tip.Hint(L["Click to change it."]) } })
    local box = NS.MakeSaveBox(line, { add = true, hint = L["New tag"], maxLetters = 32, tail = line.toneButton,
        drafts = Drafts.tags, onSave = function(text) return addTag(line, text) end,
        onState = function() NS.PartySummary.DraftsChanged() end,
        onEscape = function()
            Drafts.CloseTag(line.key)
            paintAll(line)
        end })
    box:SetPoint("TOPLEFT", line, "TOPLEFT", PAD, -4)
    box:SetPoint("TOPRIGHT", line, "TOPRIGHT", -PAD, -4)
    NS.Tip.Attach(box, L["The tag's words. Enter or Save adds it, Escape closes this line."])
    line.box, line.Rebind = box, rebindLine
    CV.Mirror(tagLines, line)
    return line
end

--- Say whom `line` is for: the words being typed for `key` and their tone. Answers its height, 0 while it is shut.
--- @param line table
--- @param key string
--- @return number
function Card.PaintTagLine(line, key)
    line.key, line.slot = key, Drafts.Slot(key)
    line:Rebind()
    setTone(line, Drafts.Tone(key))
    return Drafts.TagOpen(key) and CV.BOX_H + 6 or 0
end

--- The "+ tag" button behind the chips of `tags` (CardView.BuildTags).
--- @param tags table
--- @param onClick function
--- @return table
function Card.AddTagButton(tags, onClick)
    tags.tail = NS.UI.Button(tags, 46, L["+ tag"], onClick,
        { height = 18, tip = L["Add a tag of your own: good, caution or bad"] })
    return tags.tail
end

local function buildAddTag(card)
    card.addTag = Card.AddTagButton(card.tags, function() Card.OpenTagLine(card.tagLine) end)
    local line = Card.BuildTagLine(card.content, { paint = NS.Window.Render, shown = NS.Window.IsShown })
    card.tagLine, card.tagBox, card.toneButton = line, line.box, line.toneButton
end

-- ── build and show ──────────────────────────────────────────────────────────────────────────

--- Build the card into the right pane's card host (MainWindow's card build, on the first ShowCard).
--- @param host table
function Card.Build(host)
    if host.card then return end
    local card = {}
    card.scroller = CV.Scroller(host)
    card.scroll, card.content = card.scroller.scroll, card.scroller.content
    card.content:SetWidth(NS.Constants.WINDOW.CARD_W)
    CS.Build(card, host, { owner = NS.Window, actions = { "whisper", "invite", "friend", "rescan", "more" },
        key = function() return card.key end, onPopOut = function(key) NS.Popup.Show(key) end,
        repaint = function() if card.key then Card.Show(host, card.key) end end })
    buildAddTag(card)
    host.card = card
    host:HookScript("OnHide", function() card.readFor = nil end)   -- the window closed: the next show is an opening
end

-- The width the pieces are laid in: the pane's, else the card's own before it is measured.
local function bodyWidth(card)
    local w = card.scroll:GetWidth()
    return type(w) == "number" and w > 0 and w or NS.Constants.WINDOW.CARD_W
end

--- Paint `key`'s card into the host (MainWindow's paint while the card shows).
--- @param host table
--- @param key string
function Card.Show(host, key)
    local card = host.card
    if not card then return end
    if card.key ~= key then
        if card.key then Card.LeaveTag(card.key, card.tagLine.place) end
        card.scroll:SetVerticalScroll(0)
    end
    card.key = key
    -- your own card: read you as it opens. The read paints it again, which is no opening.
    if card.readFor ~= key then
        card.readFor = key
        if NS.Self.Is(key) then NS.Self.Rescan() end
    end
    card.scroll:Show()
    card.scroller:SetContentHeight((CS.Paint(card, key, CD.Build(key), bodyWidth(card))))
end

--- Take the built card down (no person picked: something else has its place). Nothing when it is down.
--- @param host table
function Card.Hide(host)
    local card = host.card
    if not (card and card.key) then return end
    CV.LeaveNote(card.sections.note)
    card.tagBox:ClearFocus()
    Card.LeaveTag(card.key, card.tagLine.place)
    card.key, card.readFor = nil, nil
    card.header:Hide()
    card.scroll:Hide()
end

NS.MainWindow.RegisterCard({ build = Card.Build, show = Card.Show, hide = Card.Hide })

-- The stand-down: the copy window comes down with the addon (slash-commands-§7).
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() if copyWindow then copyWindow:Hide() end end
