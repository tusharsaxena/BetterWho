local addonName, NS = ...
-- modules/Card.lua — NS.Card, the full character card in the main window's right pane (BW-CARD, spec
-- §5; the look: docs/superpowers/specs/2026-12-26-ux-redesign-mockups.html). It draws
-- modules/CardData.lua's model with modules/CardView.lua's pieces, the popup card's own: the header, the
-- tags, the four figures, Gear, Talents (with the loadout string's Copy), PvP, Whereabouts, Raider.IO and
-- With you (PvP, Raider.IO and With you are this card's alone), then the note and the actions. A section
-- the model leaves out is hidden. Registered into the card host at FILE SCOPE (NS.MainWindow.RegisterCard),
-- which builds it on the first ShowCard and repaints it on every paint while it shows,
-- NS.MSG.PERSON_UPDATED for its person included (modules/MainWindow.lua).
--
-- THE LAYOUT is a run of CardView.Place calls inside a scroll frame (the mouse wheel scrolls a card
-- taller than the pane): every height is counted, none waits on a font string's measure.
--
-- THE NOTE is modules/CardView.lua's (its header says when a draft is saved).
--
-- THE TAGS. "+ tag" behind the chips opens a line under them with a text box and a tone button (a click
-- turns it Good, Caution, Bad); Enter adds the tag, Escape closes the line. A click on one of the
-- player's own tags removes it, as its tooltip says.
--
-- THE ACTIONS, built for both cards by Card.BuildActions. Whisper opens the chat box with the whisper
-- ready (never sends), Invite and Add friend act at once, and More opens Ignore, Inspect (only when the
-- person is a unit the client can inspect now: the target, focus, mouseover or a group member;
-- NS.Inspect.Request, manual), Copy name, Copy talent loadout (when the inspect cache holds one) and
-- Forget player, which asks first (BETTERWHO_FORGET); for someone the store has no record of, Ignore and
-- Copy name, with Inspect while they are such a unit. Every client call goes through NS.Compat.
--
-- LOAD ORDER. After modules/MainWindow.lua, which it registers the card into at FILE SCOPE, and
-- modules/CardView.lua and modules/CardData.lua, file-scope upvalues, and core/Bus.lua (NS.MSG,
-- NS.NewBusTarget), its bus target's maker.

NS.Card = NS.Card or {}
local Card = NS.Card
local CD, CV = NS.CardData, NS.CardView
local L = NS.L

local PAD, GAP = CV.PAD, 6
local BTN_H, TONE_W = 22, 64
local KEY_W, PVP_W, DAY_W = 72, 112, 48

Card.SECTIONS = { "gear", "talents", "pvp", "whereabouts", "raiderio", "withYou", "note", "actions" }
local TONE_TOKEN = CV.TONE_TOKEN
local TONE_LABEL = { good = L["Good"], caution = L["Caution"], bad = L["Bad"] }
local NEXT_TONE = { good = "caution", caution = "bad", bad = "good" }

local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

-- ── the actions (each from a click) ─────────────────────────────────────────────────────────

--- The unit token the person `key` is right now (the target, focus, mouseover or a group member),
--- or nil.
--- @param key string
--- @return string|nil
function Card.UnitFor(key)
    local units = { "target", "focus", "mouseover" }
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
    if not copyWindow and type(NS.Widgets.CopyWindow) == "function" then
        copyWindow = NS.Widgets.CopyWindow({ addonName = addonName, name = "BetterWhoCopyWindow", title = L["Copy"] })
    end
    if not copyWindow then return false end
    copyWindow:Show(text)
    return true
end

--- Forget `key` (the confirm's accept): everything Better Who holds on them goes, a note being typed
--- too, and the card closes when it was theirs.
--- @param key string
--- @return boolean
function Card.ConfirmForget(key)
    CV.DropDrafts(key)
    local gone = NS.Store.Forget(key)
    if NS.MainWindow.CardKey() == key then NS.MainWindow.ClearCard() end
    return gone
end

--- A pretend history (test mode's, a simulation's) was taken away: the popup and the full card close
--- when they show one of its people, so no note typed there makes them a real person.
--- @param isSample function(key) -> boolean
function Card.CloseSamples(isSample)
    local inPopup, inCard = NS.Popup.Key(), NS.MainWindow.CardKey()
    if inPopup and isSample(inPopup) then
        NS.Popup.Hide()
        CV.DropDrafts(inPopup)
    end
    if inCard and isSample(inCard) then
        NS.MainWindow.ClearCard()
        CV.DropDrafts(inCard)
    end
end

-- The Forget question belongs to the history it was asked over: test mode and a simulation bring another,
-- where the same key names another person, so it is taken down as either comes or goes, and a Yes that still
-- arrives forgets no one. The saved searches' table stands for the history: each root has its own.
local askedRoot   -- that table, nil once the question is answered

StaticPopupDialogs.BETTERWHO_FORGET = {
    text         = L["Forget %s? Their sightings, groups, note and tags are deleted."],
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
    talents = function(key)
        local p = NS.Store.Person(key)
        return copy(p and p.inspect and p.inspect.talents)
    end,
    inspect = function(key)
        local ok, unit = canInspect(key)
        return ok and NS.Inspect.Request(unit, true) ~= nil
    end,
    forget  = function(key)
        askedRoot = NS.Store.SavedSearches()
        StaticPopup_Show("BETTERWHO_FORGET", CD.ChatName(key) or key, nil, key)
        return true
    end,
}

-- The actions that reach another player: refused on a sample person in test mode (NS.TestData.Refused).
local OUTWARD = { whisper = true, invite = true, friend = true, ignore = true }

--- Run one of the card's actions on `key`: whisper, invite, friend, ignore, copy, talents, inspect or
--- forget. Answers whether it acted (forget: whether it asked).
--- @param action string
--- @param key string
--- @return boolean
function Card.Run(action, key)
    local fn = RUN[action]
    if not (fn and type(key) == "string") then return false end
    if OUTWARD[action] and NS.TestData and NS.TestData.Refused(key) then return false end
    return fn(key) == true
end

--- Add the tag `text` with `tone` (CardData.TONES) to `key`. Refuses a blank text or an unknown tone.
--- @param key string
--- @param text string
--- @param tone string
--- @return boolean
function Card.AddTag(key, text, tone)
    text = trim(text)
    if text == "" or not CD.IsTone(tone) then return false end
    NS.Store.AddTag(key, text, tone)
    return true
end

-- ── the actions row, both cards' ─────────────────────────────────────────────────────────────

-- Why Copy talent loadout is off for someone with none stored: only Retail's inspect reads one.
local function noLoadout()
    if not NS.Compat.ForClient({ "retail" }) then return L["WoW Forever has no talent loadout to copy."] end
    return L["No talent loadout known. Inspecting them may read it."]
end

local function moreRows(key)
    local p = NS.Store.Person(key)
    local inspectable = canInspect(key)
    -- `off`: why the row is grayed out, nil for one that acts
    local function row(label, action, off)
        return { label = label, disabled = off ~= nil, tooltip = off, onClick = function() Card.Run(action, key) end }
    end
    local rows = { row(L["Ignore"], "ignore") }
    if p or inspectable then rows[#rows + 1] = row(L["Inspect"], "inspect",
        not inspectable and L["Target them up close to inspect them."] or nil) end
    rows[#rows + 1] = row(L["Copy name"], "copy")
    if p then
        rows[#rows + 1] = row(L["Copy talent loadout"], "talents",
            not (p.inspect and p.inspect.talents) and noLoadout() or nil)
        rows[#rows + 1] = { divider = true }
        rows[#rows + 1] = row(L["Forget player"], "forget")
    end
    return rows
end

-- Each button: its width, its label and its tooltip for the person `key`.
local ACTION = {
    open    = { 104, L["Open full card"], function() return L["Open this player in the Better Who window"] end },
    whisper = { 62, L["Whisper"], function(key)
        local p = NS.Store.Person(key)
        return L["Open the chat box with a whisper to %s"]:format(p and p.name or CD.ChatName(key) or "?")
    end },
    invite  = { 52, L["Invite"], function() return L["Invite to your group"] end },
    friend  = { 74, L["Add friend"], function() return L["Add to your friends list"] end },
    more    = { 44, L["More"], function(key)
        return NS.Store.Person(key) and L["Ignore, inspect, copy name, forget"] or L["Ignore, copy name"]
    end },
}

--- The row of actions `ids` (of open, whisper, invite, friend and more, the first the primary button) on
--- the person `keyOf()` answers at the click. `onOpen(key)` is Open full card's.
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

--- Lay the row out without the ids in `skip`. Answers its height.
--- @param part table
--- @param skip table|nil { [id] = true }
--- @return number
function Card.PaintActions(part, skip)
    local x = PAD
    for _, id in ipairs(part.ids) do
        local b, on = part.buttons[id], not (skip and skip[id])
        b:SetShown(on)
        if on then
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", part, "TOPLEFT", x, -GAP)
            x = x + ACTION[id][1] + 4
        end
    end
    return GAP + BTN_H + PAD
end

-- ── the section painters: each fills its part from the model's section and answers its height ──

local PAINT = { gear = CV.PaintGear, talents = CV.PaintTalents, whereabouts = CV.PaintWhereabouts }

function PAINT.pvp(sec, s, width)
    CV.PaintAge(sec, s)
    return CV.PaintLines(sec, s.rows, PVP_W, width)
end

function PAINT.raiderio(sec, s, width)
    sec.aside:SetText(L["from Raider.IO"])
    local score = s.score and (s.role and ("%d · %s"):format(s.score, s.role) or tostring(s.score))
    return CV.PaintLines(sec, {
        { L["M+ score"], score }, { L["Best run"], s.best }, { L["Raid"], s.raid },
        { L["Main"], s.main and L["M+ %d"]:format(s.main) },
    }, KEY_W, width)
end

function PAINT.withYou(sec, s, width)
    sec.aside:SetText(s.groups == 1 and L["1 group"] or L["%d groups"]:format(s.groups))
    local list = {}
    for _, r in ipairs(s.rows) do list[#list + 1] = { r.day, r.text, link = r.link } end
    if s.more > 0 then list[#list + 1] = { "", L["and %d more"]:format(s.more) } end
    return CV.PaintLines(sec, list, DAY_W, width)
end

function PAINT.note(sec, s, _, key) return CV.PaintNote(sec, key, s.text) end

function PAINT.actions(sec) return Card.PaintActions(sec) end

-- ── the line that adds a tag ────────────────────────────────────────────────────────────────

local function resetTagLine(card)
    card.tagLineOpen = false
    card.tagBox:SetText("")
    card.tagBox:ClearFocus()
end

local function closeTagLine(card)
    resetTagLine(card)
    NS.Window.Render()
end

local function buildAddTag(card)
    local add = NS.UI.Button(card.tags, 46, L["+ tag"], function()
        card.tagLineOpen = true
        NS.Window.Render()
        card.tagBox:SetFocus()
    end, { height = 18, tip = L["Add a tag of your own: good, caution or bad"] })
    card.addTag, card.tags.tail = add, add

    local line = CreateFrame("Frame", nil, card.content)
    line.host = card.content
    line:Hide()
    card.tone = "good"
    card.toneButton = NS.UI.Button(line, TONE_W, TONE_LABEL.good, function(b)
        card.tone = NEXT_TONE[card.tone]
        b.text:SetText(TONE_LABEL[card.tone])
        NS.Skin.Text(b.text, TONE_TOKEN[card.tone])
    end, { height = CV.BOX_H, tip = L["What the tag means: good, caution or bad. Click to change it."] })
    NS.Skin.Text(card.toneButton.text, TONE_TOKEN.good)
    card.toneButton:SetPoint("TOPRIGHT", line, "TOPRIGHT", -PAD, -4)
    local box = CV.EditBox(line)
    box:SetPoint("TOPLEFT", line, "TOPLEFT", PAD, -4)
    box:SetPoint("RIGHT", card.toneButton, "LEFT", -4, 0)
    box:SetMaxLetters(32)
    box:SetScript("OnEnterPressed", function(self)
        if Card.AddTag(card.key, self:GetText(), card.tone) then closeTagLine(card) end
    end)
    box:SetScript("OnEscapePressed", function() closeTagLine(card) end)
    NS.Tip.Attach(box, L["The tag's words. Enter adds it, Escape closes this line."])
    card.tagLine, card.tagBox = line, box
end

-- ── build and show ──────────────────────────────────────────────────────────────────────────

local function scrollBy(card, delta)
    local max = math.max(0, (card.contentH or 0) - card.scroll:GetHeight())
    local cur = card.scroll:GetVerticalScroll() or 0
    if type(cur) ~= "number" then cur = 0 end
    card.scroll:SetVerticalScroll(math.max(0, math.min(max, cur - delta * CV.LINE * 3)))
end

--- Build the card into the right pane's card host (MainWindow's card build, on the first ShowCard).
--- @param host table
function Card.Build(host)
    if host.card then return end
    local card = {}
    local scroll = CreateFrame("ScrollFrame", nil, host)
    scroll:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta) scrollBy(card, delta) end)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(NS.Constants.WINDOW.CARD_W, 1)
    scroll:SetScrollChild(content)
    scroll:SetScript("OnSizeChanged", function(_, w) if type(w) == "number" and w > 0 then content:SetWidth(w) end end)
    card.scroll, card.content = scroll, content
    card.header, card.tags = CV.BuildHeader(content), CV.BuildTags(content)
    buildAddTag(card)
    card.stats = CV.BuildStats(content)
    card.sections = {
        gear        = CV.BuildGear(content),
        talents     = CV.BuildTalents(content, function() if card.key then Card.Run("talents", card.key) end end),
        pvp         = CV.BuildSection(content, L["PvP"]),
        whereabouts = CV.BuildWhereabouts(content),
        raiderio    = CV.BuildSection(content, L["Raider.IO"]),
        withYou     = CV.BuildSection(content, L["With you"]),
        note        = CV.BuildNote(content),
        actions     = Card.BuildActions(content, { "whisper", "invite", "friend", "more" }, function() return card.key end),
    }
    host.card = card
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
        resetTagLine(card)
        card.scroll:SetVerticalScroll(0)
    end
    card.key = key
    card.scroll:Show()
    local width, model = bodyWidth(card), CD.Build(key)
    card.model = model
    local y = CV.Place(card.header, 0, CV.PaintHeader(card.header, model.verdict, width))
    y = CV.Place(card.tags, y, CV.PaintTags(card.tags, key, model.verdict.tags, width))
    y = CV.Place(card.tagLine, y, card.tagLineOpen and CV.BOX_H + 6 or 0)
    y = CV.Place(card.stats, y, CV.PaintStats(card.stats, model.stats, width))
    for _, id in ipairs(Card.SECTIONS) do
        local sec, s = card.sections[id], CD.Section(model, id)
        y = CV.Place(sec, y, s and PAINT[id](sec, s, width, key) or 0)
    end
    card.contentH = y
    card.content:SetHeight(math.max(1, y))
end

--- Take the built card down (no person picked: something else has its place). Nothing when it is down.
--- @param host table
function Card.Hide(host)
    local card = host.card
    if not (card and card.key) then return end
    CV.LeaveNote(card.sections.note)
    resetTagLine(card)
    card.key = nil
    card.scroll:Hide()
end

NS.MainWindow.RegisterCard({ build = Card.Build, show = Card.Show, hide = Card.Hide })
