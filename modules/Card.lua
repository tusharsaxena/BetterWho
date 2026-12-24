local addonName, NS = ...
-- modules/Card.lua — NS.Card, the full character card in the main window's right pane (BW-CARD, spec
-- §5; owner-approved inputs/mockups/card.html). It draws modules/CardData.lua's model: the verdict
-- strip, then Raider.IO, Gear, With you, Seen, Your note (with the tags) and the actions, each section
-- hidden when the model leaves it out. Registered into the card host at FILE SCOPE
-- (NS.MainWindow.RegisterCard), which builds it on the first ShowCard and repaints it on every paint
-- while it shows, NS.MSG.PERSON_UPDATED for its person included (modules/MainWindow.lua).
--
-- THE LAYOUT is fixed metrics, top to bottom inside a scroll frame (the mouse wheel scrolls a card
-- taller than the pane): a line is LINE high and never wraps, so a section's height is its line count
-- and nothing waits on a font string's measure.
--
-- THE NOTE is one line, edited in place (builder's call: the mockup's note is a one-liner, and a
-- single-line box keeps Enter as "save"): Enter or leaving the box saves it through NS.Store.SetNote,
-- Escape puts the stored note back. A paint never overwrites the box while it has the keys.
--
-- THE TAGS (builder's call): "+ tag" opens a line under the tags with a text box and a tone button
-- (a click turns it Good, Caution, Bad); Enter adds the tag, Escape closes the line. A click on a tag
-- opens a menu that removes it. The tones paint in the skin's meaning colors: good `sem.good`,
-- caution `sem.warn`, bad `sem.bad`, and the card's own tags (Grouped, M+, New to you) `sem.good` or
-- `sem.info`.
--
-- THE ACTIONS. Whisper opens the chat box with the whisper ready (never sends), Invite and Add friend
-- act at once, and … opens Ignore, Inspect (only when the person is a unit the client can inspect
-- now: the target, focus, mouseover or a group member; NS.Inspect.Request, manual), Copy name, Copy
-- talent loadout (when the inspect cache holds one) and Forget player, which asks first
-- (BETTERWHO_FORGET). Every client call goes through NS.Compat.
--
-- LOAD ORDER. After modules/MainWindow.lua, which it registers the card into at FILE SCOPE, and
-- modules/CardData.lua, which it draws.

NS.Card = NS.Card or {}
local Card = NS.Card
local CD = NS.CardData
local L = NS.L
-- LibKa0s-Item-1.0: an item link's quality (the gear icons' edge).
local ItemLib = LibStub and LibStub("LibKa0s-Item-1.0", true)

local PAD, LINE, TITLE, GAP = 8, 14, 20, 6
local ICON, ICON_GAP, CHIP_H, BOX_H, BTN_H = 20, 2, 16, 20, 20
local KEY_W, DAY_W = 70, 48

Card.SECTIONS = { "raiderio", "gear", "withYou", "seen", "note", "actions" }
local SECTION_TITLE = { raiderio = L["Raider.IO"], gear = L["Gear"], withYou = L["With you"], seen = L["Seen"],
    note = L["Your note"] }
local TONE_TOKEN = { good = "sem.good", caution = "sem.warn", bad = "sem.bad", info = "sem.info" }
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

--- Forget `key` (the confirm's accept): everything Better Who holds on them goes, and the card
--- closes when it was theirs.
--- @param key string
--- @return boolean
function Card.ConfirmForget(key)
    local gone = NS.Store.Forget(key)
    if NS.MainWindow.CardKey() == key then NS.MainWindow.ClearCard() end
    return gone
end

StaticPopupDialogs.BETTERWHO_FORGET = {
    text         = L["Forget %s? Their sightings, groups, note and tags are deleted."],
    button1      = YES,
    button2      = NO,
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept     = function(_, key) Card.ConfirmForget(key) end,
}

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

--- Remove `key`'s tag number `i`.
--- @param key string
--- @param i number
function Card.RemoveTag(key, i) NS.Store.RemoveTag(key, i) end

-- ── small builders ──────────────────────────────────────────────────────────────────────────

local function text(parent, template, token)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    NS.Skin.Font(fs)
    NS.Skin.Text(fs, token or "text.body")
    return fs
end

local function button(parent, width, label, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, BTN_H)
    b.text = text(b, "GameFontHighlightSmall")
    b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.text:SetJustifyH("CENTER")
    b.text:SetText(label)
    b:SetScript("OnClick", onClick)
    NS.Skin.Button(b)
    return b
end

local function editBox(parent)
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    box:SetAutoFocus(false)
    box:SetHeight(BOX_H)
    box:SetFontObject("GameFontHighlightSmall")
    box:SetTextInsets(4, 4, 0, 0)
    NS.Skin.EditBox(box, { padInput = true })
    return box
end

-- A tag chip: a small button in its tone's color.
local function chip(parent)
    local c = CreateFrame("Button", nil, parent, "BackdropTemplate")
    c:SetHeight(CHIP_H)
    c.text = text(c, "GameFontHighlightSmall")
    c.text:SetPoint("CENTER", c, "CENTER", 0, 0)
    NS.Skin.Panel(c, { inset = true })
    return c
end

local function paintChip(c, tag)
    c.text:SetText(tag.text)
    NS.Skin.Text(c.text, TONE_TOKEN[tag.tone] or "text.body")
    c:SetWidth(math.max(24, math.floor((c.text:GetStringWidth() or 0) + 10)))
    c.tag = tag
    c:Show()
end

-- Lay `chips[1..n]` left to right from `x` along `anchor`'s TOPLEFT at `y`; answers the x after them.
local function layChips(chips, n, anchor, x, y)
    for i = 1, n do
        local c = chips[i]
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", anchor, "TOPLEFT", x, y)
        x = x + c:GetWidth() + 4
    end
    for i = n + 1, #chips do chips[i]:Hide() end
    return x
end

-- ── the sections' frames ────────────────────────────────────────────────────────────────────

local function newSection(card, id)
    local sec = CreateFrame("Frame", nil, card.content)
    sec.title = text(sec, "GameFontNormalSmall", "text.heading")
    sec.title:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, -4)
    sec.title:SetText(SECTION_TITLE[id] or "")
    sec.aside = text(sec, "GameFontHighlightSmall", "text.muted")
    sec.aside:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -PAD, -4)
    sec.aside:SetJustifyH("RIGHT")
    local rule = sec:CreateTexture(nil, "ARTWORK")
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, -TITLE + 2)
    rule:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -PAD, -TITLE + 2)
    NS.Skin.Divider(rule, { token = "tab.rule" })
    sec.rule, sec.kv, sec.id = rule, {}, id
    sec:Hide()
    return sec
end

-- Line `i` of a section: a muted key column and the value beside it (no key: the value fills it).
local function kvLine(sec, i, y0, keyW)
    local row = sec.kv[i]
    if not row then
        row = { k = text(sec, "GameFontHighlightSmall", "text.muted"), v = text(sec, "GameFontHighlightSmall") }
        sec.kv[i] = row
    end
    local y = -(y0 + (i - 1) * LINE)
    row.k:ClearAllPoints()
    row.k:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, y)
    row.k:SetWidth(keyW)
    row.v:ClearAllPoints()
    row.v:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD + keyW + 4, y)
    row.v:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -PAD, y)
    return row
end

-- Fill a section's key/value lines from `pairs` ({ key label, value }, a nil value skipped) under
-- `y0`; answers the lines used.
local function fillKV(sec, list, y0, keyW)
    local n = 0
    for _, kv in ipairs(list) do
        if kv[2] then
            n = n + 1
            local row = kvLine(sec, n, y0, keyW)
            row.k:SetText(kv[1])
            row.v:SetText(kv[2])
            row.k:Show()
            row.v:Show()
        end
    end
    for i = n + 1, #sec.kv do
        sec.kv[i].k:Hide()
        sec.kv[i].v:Hide()
    end
    return n
end

-- ── the section painters: each fills its frame from the model's section and answers its height ──

local PAINT = {}

function PAINT.raiderio(sec, s)
    sec.aside:SetText(L["from Raider.IO"])
    local score = s.score and (s.role and ("%d · %s"):format(s.score, s.role) or tostring(s.score))
    local n = fillKV(sec, {
        { L["M+ score"], score }, { L["Best run"], s.best }, { L["Raid"], s.raid },
        { L["Main"], s.main and L["M+ %d"]:format(s.main) },
    }, TITLE, KEY_W)
    return TITLE + n * LINE + 4
end

local function iconButton(sec)
    local b = CreateFrame("Button", nil, sec)
    b:SetSize(ICON, ICON)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    b.icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    b.edge = b:CreateTexture(nil, "BACKGROUND")
    b.edge:SetAllPoints(b)
    b:SetScript("OnEnter", function(self)
        if not (GameTooltip and self.link) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(self.link)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return b
end

local function paintIcon(b, link)
    b.link = link
    b.icon:SetTexture(NS.Compat.ItemIcon(link) or NS.Icon("info"))
    local q = ItemLib and ItemLib.QualityFromLink(link)
    local r, g, bl = NS.Compat.QualityColor(q)
    if r then b.edge:SetColorTexture(r, g, bl) else b.edge:SetColorTexture(NS.SkinColor("text.muted")) end
    b:Show()
end

function PAINT.gear(sec, s)
    sec.aside:SetText(s.age and L["inspected %s"]:format(s.age) or "")
    local n = fillKV(sec, { { L["Item level"], s.ilvl and tostring(math.floor(s.ilvl + 0.5)) }, { L["Spec"], s.spec } },
        TITLE, KEY_W)
    local y = TITLE + n * LINE + 2
    sec.icons = sec.icons or {}
    local width = sec:GetWidth()
    if width <= 0 then width = NS.Constants.WINDOW.CARD_W end
    local perRow = math.max(1, math.floor((width - 2 * PAD + ICON_GAP) / (ICON + ICON_GAP)))
    for i, it in ipairs(s.items) do
        local b = sec.icons[i] or iconButton(sec)
        sec.icons[i] = b
        local col, row = (i - 1) % perRow, math.floor((i - 1) / perRow)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD + col * (ICON + ICON_GAP), -(y + row * (ICON + ICON_GAP)))
        paintIcon(b, it.link)
    end
    for i = #s.items + 1, #sec.icons do sec.icons[i]:Hide() end
    local rows = math.ceil(#s.items / perRow)
    return y + rows * (ICON + ICON_GAP) + 4
end

function PAINT.withYou(sec, s)
    sec.aside:SetText("")
    local list = {}
    for _, r in ipairs(s.rows) do list[#list + 1] = { r.day, r.text } end
    if s.more > 0 then list[#list + 1] = { "", L["and %d more"]:format(s.more) } end
    local n = fillKV(sec, list, TITLE, DAY_W)
    return TITLE + n * LINE + 4
end

function PAINT.seen(sec, s)
    sec.aside:SetText(L["your sightings"])
    local n = fillKV(sec, {
        { L["First"], s.first }, { L["Last"], s.last }, { L["Leveling"], s.pace }, { L["Zones"], s.zones },
        { L["Guilds"], s.guilds },
    }, TITLE, KEY_W)
    return TITLE + n * LINE + 4
end

-- ── the note and the tags ───────────────────────────────────────────────────────────────────

local function saveNote(card)
    local key = card.key
    if not key then return end
    local t = trim(card.note:GetText())
    local p = NS.Store.Person(key)
    if t == ((p and p.note) or "") then return end
    NS.Store.SetNote(key, t)
end

local function tagMenu(card, c)
    local tag = c.tag
    if not (tag and tag.index) then return end
    NS.ContextMenu(c, { { label = L["Remove tag"], onClick = function() Card.RemoveTag(card.key, tag.index) end } })
end

local function closeTagLine(card)
    card.tagLine:Hide()
    card.tagBox:SetText("")
    card.tagBox:ClearFocus()
    NS.Window.Render()
end

local function buildTagLine(card, sec)
    local line = CreateFrame("Frame", nil, sec)
    line:SetHeight(BOX_H)
    card.tone = "good"
    card.toneButton = button(line, 64, TONE_LABEL.good, function(b)
        card.tone = NEXT_TONE[card.tone]
        b.text:SetText(TONE_LABEL[card.tone])
        NS.Skin.Text(b.text, TONE_TOKEN[card.tone])
    end)
    NS.Skin.Text(card.toneButton.text, TONE_TOKEN.good)
    card.toneButton:SetPoint("RIGHT", line, "RIGHT", 0, 0)
    local box = editBox(line)
    box:SetPoint("LEFT", line, "LEFT", 0, 0)
    box:SetPoint("RIGHT", card.toneButton, "LEFT", -4, 0)
    box:SetMaxLetters(32)
    box:SetScript("OnEnterPressed", function(self)
        if Card.AddTag(card.key, self:GetText(), card.tone) then closeTagLine(card) end
    end)
    box:SetScript("OnEscapePressed", function() closeTagLine(card) end)
    card.tagLine, card.tagBox = line, box
    line:Hide()
end

local function buildNote(card)
    local sec = newSection(card, "note")
    local box = editBox(sec)
    box:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, -TITLE - 2)
    box:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -PAD, -TITLE - 2)
    box:SetMaxLetters(200)
    box.hint = L["Add a note"]
    box:SetScript("OnEnterPressed", function(self) saveNote(card) self:ClearFocus() end)
    box:SetScript("OnEditFocusLost", function() saveNote(card) end)
    box:SetScript("OnEscapePressed", function(self)
        local p = card.key and NS.Store.Person(card.key)
        self:SetText((p and p.note) or "")
        self:ClearFocus()
    end)
    card.note, card.chips = box, {}
    card.addTag = button(sec, 52, L["+ tag"], function()
        card.tagLine:Show()
        card.tagBox:SetFocus()
        NS.Window.Render()
    end)
    buildTagLine(card, sec)
    return sec
end

function PAINT.note(sec, s, card, model)
    sec.aside:SetText("")
    if not (card.note.HasFocus and card.note:HasFocus()) then card.note:SetText(s.text or "") end
    local own = {}
    for _, t in ipairs(model.verdict.tags) do
        if t.kind == "own" then own[#own + 1] = t end
    end
    for i, t in ipairs(own) do
        local c = card.chips[i] or chip(sec)
        card.chips[i] = c
        c:SetScript("OnClick", function(self) tagMenu(card, self) end)
        paintChip(c, t)
    end
    local y = TITLE + 2 + BOX_H + 4
    local x = layChips(card.chips, #own, sec, PAD, -y)
    card.addTag:ClearAllPoints()
    card.addTag:SetPoint("TOPLEFT", sec, "TOPLEFT", x, -y + 2)
    y = y + BTN_H
    if card.tagLine:IsShown() then
        card.tagLine:ClearAllPoints()
        card.tagLine:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, -(y + 2))
        card.tagLine:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -PAD, -(y + 2))
        y = y + BOX_H + 4
    end
    return y + 4
end

-- ── the actions row ─────────────────────────────────────────────────────────────────────────

local function moreRows(card)
    local key = card.key
    local p = NS.Store.Person(key)
    return {
        { label = L["Ignore"], onClick = function() Card.Run("ignore", key) end },
        { label = L["Inspect"], disabled = not canInspect(key), onClick = function() Card.Run("inspect", key) end },
        { label = L["Copy name"], onClick = function() Card.Run("copy", key) end },
        { label = L["Copy talent loadout"], disabled = not (p and p.inspect and p.inspect.talents),
            onClick = function() Card.Run("talents", key) end },
        { divider = true },
        { label = L["Forget player"], onClick = function() Card.Run("forget", key) end },
    }
end

local function buildActions(card)
    local sec = newSection(card, "actions")
    sec.rule:Hide()
    local x = PAD
    local function add(width, label, action, onClick)
        local b = button(sec, width, label, onClick or function() Card.Run(action, card.key) end)
        b:SetPoint("TOPLEFT", sec, "TOPLEFT", x, -GAP)
        x = x + width + 4
        return b
    end
    card.whisper = add(64, L["Whisper"], "whisper")
    card.invite = add(56, L["Invite"], "invite")
    card.friend = add(76, L["Add friend"], "friend")
    card.more = add(28, L["…"], nil, function(b) NS.ContextMenu(b, moreRows(card)) end)
    return sec
end

function PAINT.actions() return GAP + BTN_H + PAD end

-- ── the verdict strip ───────────────────────────────────────────────────────────────────────

-- Build the verdict strip into `parent` (the card's scroll content; the popup card's body) and hang
-- its parts on `card` (name, realm, line, guild, verdict).
local function buildVerdict(card, parent)
    parent = parent or card.content
    local v = CreateFrame("Frame", nil, parent)
    v:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    v:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
    card.name = text(v, "GameFontNormalLarge", "text.heading")
    card.name:SetPoint("TOPLEFT", v, "TOPLEFT", PAD, -PAD)
    card.realm = text(v, "GameFontHighlightSmall", "text.muted")
    card.realm:SetPoint("LEFT", card.name, "RIGHT", 4, 0)
    card.line = text(v)
    card.line:SetPoint("TOPLEFT", v, "TOPLEFT", PAD, -PAD - 20)
    card.line:SetPoint("TOPRIGHT", v, "TOPRIGHT", -PAD, -PAD - 20)
    card.guild = text(v, "GameFontHighlightSmall", "text.muted")
    card.guild:SetPoint("TOPLEFT", card.line, "BOTTOMLEFT", 0, -2)
    v.chips = {}
    card.verdict = v
end

local function paintVerdict(card, vm)
    card.name:SetText(vm.name or "")
    local r, g, b = NS.Compat.ClassColor(vm.classToken)
    if r then card.name:SetTextColor(r, g, b) else NS.Skin.Text(card.name, "text.heading") end
    card.realm:SetText(vm.realm and ("- " .. vm.realm) or "")
    card.line:SetText(vm.line or "")
    card.guild:SetText(vm.guild and ("<" .. vm.guild .. ">") or "")
    local sys, v = vm.tags, card.verdict   -- the card's own tags first, then the player's (CardData)
    for i, t in ipairs(sys) do
        local c = v.chips[i] or chip(v)
        v.chips[i] = c
        paintChip(c, t)
    end
    local y = PAD + 20 + LINE + (vm.guild and LINE + 2 or 0) + 4
    layChips(v.chips, #sys, v, PAD, -y)
    if #sys > 0 then y = y + CHIP_H + 4 end
    v:SetHeight(y + 4)
    return y + 4
end

-- ── build and show ──────────────────────────────────────────────────────────────────────────

local function scrollBy(card, delta)
    local max = math.max(0, (card.contentH or 0) - card.scroll:GetHeight())
    local cur = card.scroll:GetVerticalScroll() or 0
    if type(cur) ~= "number" then cur = 0 end
    card.scroll:SetVerticalScroll(math.max(0, math.min(max, cur - delta * LINE * 3)))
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
    buildVerdict(card)
    card.sections = {}
    for _, id in ipairs(Card.SECTIONS) do
        if id == "note" then
            card.sections[id] = buildNote(card)
        elseif id == "actions" then
            card.sections[id] = buildActions(card)
        else
            card.sections[id] = newSection(card, id)
        end
    end
    host.card = card
end

--- Paint `key`'s card into the host (MainWindow's paint while the card shows).
--- @param host table
--- @param key string
function Card.Show(host, key)
    local card = host.card
    if not card then return end
    if card.key ~= key then
        -- A draft in the note belongs to the person it was typed for: save it there before the key
        -- moves, and drop the focus so the next person's note paints (PAINT.note skips a focused box).
        if card.note:HasFocus() then
            saveNote(card)
            card.note:ClearFocus()
        end
        card.tagLine:Hide()
        card.scroll:SetVerticalScroll(0)
    end
    card.key = key
    card.scroll:Show()
    local model = CD.Build(key)
    card.model = model
    local y = paintVerdict(card, model.verdict)
    local present = {}
    for _, s in ipairs(model.sections) do present[s.id] = s end
    for _, id in ipairs(Card.SECTIONS) do
        local sec, s = card.sections[id], present[id]
        sec:SetShown(s ~= nil)
        if s then
            sec:ClearAllPoints()
            sec:SetPoint("TOPLEFT", card.content, "TOPLEFT", 0, -y)
            sec:SetPoint("TOPRIGHT", card.content, "TOPRIGHT", 0, -y)
            local h = PAINT[id](sec, s, card, model)
            sec:SetHeight(h)
            y = y + h
        end
    end
    card.contentH = y
    card.content:SetHeight(math.max(1, y))
end

--- Take the built card down (no person picked: the right pane's empty line shows instead).
--- @param host table
function Card.Hide(host)
    local card = host.card
    if not card then return end
    -- A focused draft is saved while its person is still stored, then the key goes before the hide:
    -- the hide takes the focus, and a focus loss with a key would write the note back (after Forget
    -- that would bring the forgotten person back).
    if card.note:HasFocus() and card.key and NS.Store.Person(card.key) then saveNote(card) end
    card.key = nil
    card.note:ClearFocus()
    card.scroll:Hide()
end

-- The pieces modules/Popup.lua builds the popup card from, so both cards draw the strip one way: the
-- verdict strip's build and paint (the paint answers the strip's height), a text line and a button.
Card.BuildVerdict, Card.PaintVerdict, Card.Text, Card.Button = buildVerdict, paintVerdict, text, button

NS.MainWindow.RegisterCard({ build = Card.Build, show = Card.Show, hide = Card.Hide })
