local _, NS = ...
-- modules/CardView.lua — NS.CardView, the pieces the full card (modules/Card.lua) and the popup card
-- (modules/Popup.lua) are both drawn from, so the two read alike and are fixed in one place: the header
-- (the class-colored band and mark, the name, the identity line, the guild), the tag chips, the four
-- figures, the gear grid, the whereabouts lines and the note. They draw modules/CardData.lua's model.
--
-- THE SHAPE of every piece: `BuildX(parent)` makes its frame once, hidden, and `PaintX(part, data,
-- width)` fills it for a body `width` wide and answers the height it used, 0 when there is nothing to
-- show. `CV.Place(part, y, h)` then hangs it `y` under its parent's top (hidden for 0) and answers the
-- next piece's `y`, so a card is a run of Place calls and its height is the last answer. A line is LINE
-- high and never wraps; one too long for its row shows whole in the row's tooltip.
--
-- THE GEAR GRID has two rows, every slot of the model drawn: a worn item (its icon under an edge in its
-- quality's color, the item's own tooltip), an empty slot (dim), one not loaded yet (dim, with dots) and
-- one the last inspect did not read (dim, with a question mark: an inspect stored before the slot states).
--
-- THE NOTE is one line, edited in place: Enter or leaving the box saves it through NS.Store.SetNote,
-- Escape puts the stored note back. A paint never overwrites a box that has the keys. The box belongs to
-- the person it was painted for: painting another, or LeaveNote (the card or the popup going), saves a
-- draft to its own person first. DropDrafts(key) forgets a draft unsaved, for Forget player: a draft
-- saved after it would bring the person back. A box knows its person by key alone and SetNote writes to
-- the history in view, so SettleDrafts saves every draft before test mode or a simulation swaps that
-- history for another.
--
-- COLORS. The class's and the item quality's are the client's (NS.Compat); everything else a skin token,
-- read at each paint, so the repaint after a skin switch follows it.
--
-- LOAD ORDER. Conventional: modules/Card.lua and modules/Popup.lua call it at CALL time.

NS.CardView = NS.CardView or {}
local CV = NS.CardView
local L = NS.L
-- LibKa0s-Item-1.0: an item link's quality. LibKa0s-Tooltip-1.0: where an item's tooltip opens.
local ItemLib = LibStub and LibStub("LibKa0s-Item-1.0", true)
local TipLib = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)
if TipLib and type(TipLib.PlaceOr) ~= "function" then TipLib = nil end   -- a copy before Tooltip minor 2

CV.PAD, CV.LINE, CV.TITLE, CV.BOX_H = 8, 15, 22, 20
local PAD, LINE, TITLE, BOX_H = CV.PAD, CV.LINE, CV.TITLE, CV.BOX_H
local HEADER_H, MARK, NAME_H = 66, 46, 20
local CHIP_H, CHIP_GAP, CHIP_MIN = 18, 5, 24
local STAT_H, STAT_GAP = 40, 1
local CELL_GAP, CELL_EDGE, CELL_MAX = 4, 2, 44
local WHITE = "Interface\\Buttons\\WHITE8X8"

CV.STATS = { "seen", "last", "known", "ilvl" }
local STAT_LABEL = { seen = L["seen"], last = L["last seen"], known = L["known for"], ilvl = L["item level"] }
CV.TONE_TOKEN = { good = "sem.good", caution = "sem.warn", bad = "sem.bad", info = "sem.info" }

-- The gear slots' names, by slot number.
local SLOT_NAME = {
    L["Head"], L["Neck"], L["Shoulders"], nil, L["Chest"], L["Waist"], L["Legs"], L["Feet"], L["Wrists"],
    L["Hands"], L["Ring"], L["Ring"], L["Trinket"], L["Trinket"], L["Back"], L["Main hand"], L["Off hand"],
    L["Ranged"],
}
local SLOT_TIP = {
    empty   = L["%s: empty"],
    pending = L["%s: not loaded yet. Inspect again in a moment to read it."],
    unknown = L["%s: not read by the last inspect"],
}
local SLOT_MARK = { pending = "...", unknown = "?" }

local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

-- ── small builders ──────────────────────────────────────────────────────────────────────────

--- A line of text in the skin's font: left-justified, never wrapping.
--- @param parent table
--- @param template string|nil a font object (default GameFontHighlightSmall)
--- @param token string|nil its color (default text.body)
--- @return table
function CV.Text(parent, template, token)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    NS.Skin.Font(fs)
    NS.Skin.Text(fs, token or "text.body")
    return fs
end

--- A one-line text box.
--- @param parent table
--- @return table
function CV.EditBox(parent)
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    box:SetAutoFocus(false)
    box:SetHeight(BOX_H)
    box:SetFontObject("GameFontHighlightSmall")
    box:SetTextInsets(4, 4, 0, 0)
    NS.Skin.EditBox(box, { padInput = true })
    return box
end

-- Fill `tex` with the skin's color `token`; hidden when the skin has none.
local function fill(tex, token)
    local r, g, b, a = NS.SkinColor(token)
    tex:SetShown(r ~= nil)
    if r then tex:SetColorTexture(r, g, b, a) end
end

local function newPart(parent)
    local part = CreateFrame("Frame", nil, parent)
    part.host = parent
    part:Hide()
    return part
end

--- Hang `part` `y` under its parent's top, `h` high, across its width; hidden for a height of 0.
--- Answers the `y` under it.
--- @param part table
--- @param y number
--- @param h number
--- @return number
function CV.Place(part, y, h)
    part:SetShown(h > 0)
    if h <= 0 then return y end
    part:ClearAllPoints()
    part:SetPoint("TOPLEFT", part.host, "TOPLEFT", 0, -y)
    part:SetPoint("TOPRIGHT", part.host, "TOPRIGHT", 0, -y)
    part:SetHeight(h)
    return y + h
end

--- A titled part: `title` over a rule, and `aside` (muted, on the right). Its content starts CV.TITLE
--- under its top.
--- @param parent table
--- @param title string|nil
--- @return table
function CV.BuildSection(parent, title)
    local sec = newPart(parent)
    sec.title = CV.Text(sec, "GameFontNormalSmall", "text.heading")
    sec.title:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, -4)
    sec.title:SetText(title or "")
    sec.aside = CV.Text(sec, nil, "text.muted")
    sec.aside:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -PAD, -4)
    sec.aside:SetJustifyH("RIGHT")
    sec.rule = sec:CreateTexture(nil, "ARTWORK")
    sec.rule:SetHeight(1)
    sec.rule:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, -TITLE + 3)
    sec.rule:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -PAD, -TITLE + 3)
    NS.Skin.Divider(sec.rule, { token = "tab.rule" })
    return sec
end

-- ── an item's own tooltip (a gear cell, a loot line) ────────────────────────────────────────

-- `frame.link`'s tooltip, placed as every body element's is.
local function showItem(frame)
    local tip = GameTooltip
    if not (tip and frame.link) then return end
    tip:SetOwner(frame, TipLib and "ANCHOR_NONE" or "ANCHOR_RIGHT")
    tip:SetHyperlink(frame.link)
    tip:Show()
    if TipLib then
        TipLib.PlaceOr(tip, frame)
        TipLib.FollowGrowth(tip, frame)   -- the item's text can load after the tooltip opens
    end
end

-- Give `frame` its item's tooltip while it has a `link`, and `words(frame)` otherwise. NS.Tip's leave
-- hides either.
local function itemTip(frame, words)
    NS.Tip.Attach(frame, function(self) return not self.link and words(self) or nil end)
    frame:HookScript("OnEnter", showItem)
end

-- ── key and value lines ─────────────────────────────────────────────────────────────────────

-- A line's words on hover: its own `tip`, else its whole value when the row cuts it short.
local function lineTip(row)
    if row.tip then return row.tip end
    local whole = row.v:GetUnboundedStringWidth()
    if type(whole) == "number" and not NS.Compat.IsSecret(whole) and whole > row.v:GetWidth() then
        return row.v:GetText()
    end
    return nil
end

local function kvLine(sec, i, keyW, width)
    sec.kv = sec.kv or {}
    local row = sec.kv[i]
    if not row then
        row = CreateFrame("Frame", nil, sec)
        row:SetHeight(LINE)
        row:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, -(TITLE + (i - 1) * LINE))
        row.k, row.v = CV.Text(row, nil, "text.muted"), CV.Text(row)
        row.k:SetPoint("LEFT", row, "LEFT", 0, 0)
        itemTip(row, lineTip)
        sec.kv[i] = row
    end
    row:SetWidth(width - 2 * PAD)
    row.k:SetWidth(keyW)
    row.v:ClearAllPoints()
    row.v:SetPoint("LEFT", row, "LEFT", keyW + 4, 0)
    row.v:SetWidth(math.max(1, width - 2 * PAD - keyW - 4))
    return row
end

--- Fill a section's lines from `list` ({ key, value, tip = string|nil, link = itemLink|nil }, a line with
--- no value skipped). Answers the section's height.
--- @param sec table
--- @param list table[]
--- @param keyW number the key column's width
--- @param width number
--- @return number
function CV.PaintLines(sec, list, keyW, width)
    local n = 0
    for _, kv in ipairs(list) do
        if kv[2] then
            n = n + 1
            local row = kvLine(sec, n, keyW, width)
            row.k:SetText(kv[1])
            row.v:SetText(kv[2])
            row.tip, row.link = kv.tip, kv.link
            row:Show()
        end
    end
    for i = n + 1, #(sec.kv or {}) do sec.kv[i]:Hide() end
    return TITLE + n * LINE + 6
end

-- ── the header ──────────────────────────────────────────────────────────────────────────────

--- The header: `name`, `realm`, `line`, `guild`, the `band` behind them and the class mark (`icon`, or
--- the class's `initial`).
--- @param parent table
--- @return table
function CV.BuildHeader(parent)
    local h = newPart(parent)
    h.band = h:CreateTexture(nil, "BACKGROUND")
    h.band:SetAllPoints(h)
    h.mark = CreateFrame("Frame", nil, h)
    h.mark:SetSize(MARK, MARK)
    h.mark:SetPoint("LEFT", h, "LEFT", PAD + 2, 0)
    h.edge = h.mark:CreateTexture(nil, "BACKGROUND")
    h.edge:SetAllPoints(h.mark)
    h.back, h.icon = h.mark:CreateTexture(nil, "BORDER"), h.mark:CreateTexture(nil, "ARTWORK")
    for _, tex in ipairs({ h.back, h.icon }) do
        tex:SetPoint("TOPLEFT", h.mark, "TOPLEFT", 2, -2)
        tex:SetPoint("BOTTOMRIGHT", h.mark, "BOTTOMRIGHT", -2, 2)
    end
    h.initial = CV.Text(h.mark, "GameFontNormalLarge", "text.muted")
    h.initial:SetPoint("CENTER", h.mark, "CENTER", 0, 0)
    h.name = CV.Text(h, "GameFontNormalLarge", "text.heading")
    h.realm = CV.Text(h, nil, "text.muted")
    h.realm:SetPoint("LEFT", h.name, "RIGHT", 4, 0)
    h.realm:SetPoint("RIGHT", h, "RIGHT", -PAD, 0)
    h.line, h.guild = CV.Text(h), CV.Text(h, nil, "text.heading")
    return h
end

-- The band: the color `r, g, b` at `alpha`, fading out to the right when `fade`.
local function paintBand(tex, alpha, fade, r, g, b)
    tex:SetShown(r ~= nil)
    if not r then return end
    if not CreateColor then
        tex:SetColorTexture(r, g, b, alpha)
        return
    end
    tex:SetTexture(WHITE)
    tex:SetGradient("HORIZONTAL", CreateColor(r, g, b, alpha), CreateColor(r, g, b, fade and 0 or alpha))
end

local function paintMark(h, token, r, g, b)
    if r then
        h.edge:Show()
        h.edge:SetColorTexture(r, g, b)
    else
        fill(h.edge, "text.muted")
    end
    fill(h.back, "win.bg")
    local art = NS.Compat.ClassIcon(token)
    h.icon:SetShown(art ~= nil)
    h.initial:SetShown(art == nil)
    if art then h.icon:SetAtlas(art) end
    local name = NS.Compat.ClassName(token)
    h.initial:SetText(name and name:match("^[%z\1-\127\194-\244][\128-\191]*") or "?")
    if r then h.initial:SetTextColor(r, g, b) else NS.Skin.Text(h.initial, "text.muted") end
end

--- Paint the header from the model's `verdict`.
--- @param h table
--- @param vm table
--- @return number
function CV.PaintHeader(h, vm)
    local r, g, b = NS.Compat.ClassColor(vm.classToken)
    if r then
        paintBand(h.band, 0.22, true, r, g, b)
        h.name:SetTextColor(r, g, b)
    else
        paintBand(h.band, 0.12, false, NS.SkinColor("text.muted"))
        NS.Skin.Text(h.name, "text.heading")
    end
    paintMark(h, vm.classToken, r, g, b)
    h.name:SetText(vm.name or "")
    h.realm:SetText(vm.realm and ("- " .. vm.realm) or "")
    h.line:SetText(vm.line or "")
    NS.Skin.Text(h.line, vm.classToken and "text.body" or "text.muted")
    h.guild:SetText(vm.guild and ("<" .. vm.guild .. ">") or "")
    -- the lines there are, centered on the mark
    local x = PAD + 2 + MARK + 12
    local y = -(HEADER_H - NAME_H - LINE - (vm.guild and LINE or 0)) / 2
    h.name:ClearAllPoints()
    h.name:SetPoint("TOPLEFT", h, "TOPLEFT", x, y)
    for i, fs in ipairs({ h.line, h.guild }) do
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", h, "TOPLEFT", x, y - NAME_H - (i - 1) * LINE)
        fs:SetPoint("RIGHT", h, "RIGHT", -PAD, 0)
    end
    return HEADER_H
end

-- ── the tag chips ───────────────────────────────────────────────────────────────────────────

--- The chips' row; `tail`, a control kept behind the last chip (the full card's "+ tag"), or nil.
--- @param parent table
--- @return table
function CV.BuildTags(parent)
    local part = newPart(parent)
    part.chips = {}
    return part
end

local function newChip(part)
    local c = CreateFrame("Button", nil, part, "BackdropTemplate")
    c:SetHeight(CHIP_H)
    c.text = CV.Text(c)
    c.text:SetPoint("CENTER", c, "CENTER", 0, 0)
    NS.Skin.Panel(c, { inset = true })
    c:SetScript("OnClick", function(self)
        if self.tag and self.tag.index then NS.Store.RemoveTag(part.key, self.tag.index) end
    end)
    NS.Tip.Attach(c, function(self) return self.tag and self.tag.tip end)
    return c
end

--- Paint `key`'s tags (the model's `verdict.tags`), wrapped at the width. A click on one of the player's
--- own removes it.
--- @param part table
--- @param key string
--- @param tags table[]
--- @param width number
--- @return number
function CV.PaintTags(part, key, tags, width)
    part.key = key
    local x, y = PAD, 0
    local function lay(b)
        local w = b:GetWidth()
        if x > PAD and x + w > width - PAD then x, y = PAD, y + CHIP_H + CHIP_GAP end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", part, "TOPLEFT", x, -(y + 6))
        x = x + w + CHIP_GAP
    end
    for i, t in ipairs(tags) do
        local c = part.chips[i] or newChip(part)
        part.chips[i], c.tag = c, t
        c.text:SetText(t.text)
        NS.Skin.Text(c.text, CV.TONE_TOKEN[t.tone] or "text.body")
        c:SetWidth(math.max(CHIP_MIN, math.floor(c.text:GetStringWidth() + 14)))
        lay(c)
        c:Show()
    end
    for i = #tags + 1, #part.chips do part.chips[i]:Hide() end
    if part.tail then lay(part.tail) end
    if #tags == 0 and not part.tail then return 0 end
    return y + CHIP_H + 6
end

-- ── the four figures ────────────────────────────────────────────────────────────────────────

--- The figures' row, `cells` by CV.STATS' keys, each a `value` over its label.
--- @param parent table
--- @return table
function CV.BuildStats(parent)
    local part = newPart(parent)
    part.cells = {}
    for _, id in ipairs(CV.STATS) do
        local c = CreateFrame("Frame", nil, part, "BackdropTemplate")
        c:SetHeight(STAT_H)
        NS.Skin.Panel(c, { inset = true })
        c.value = CV.Text(c, "GameFontNormal", "text.heading")
        c.value:SetPoint("TOP", c, "TOP", 0, -6)
        c.label = CV.Text(c, nil, "text.muted")
        c.label:SetPoint("BOTTOM", c, "BOTTOM", 0, 6)
        c.label:SetText(STAT_LABEL[id])
        NS.Tip.Attach(c, function(self) return self.tip end)
        part.cells[id] = c
    end
    return part
end

--- Paint the model's `stats` ({ [id] = { text, tip } }): an absent figure is left out and the rest share
--- the width.
--- @param part table
--- @param stats table
--- @param width number
--- @return number
function CV.PaintStats(part, stats, width)
    local shown = {}
    for _, id in ipairs(CV.STATS) do
        local c, s = part.cells[id], stats[id]
        c:SetShown(s ~= nil)
        if s then
            c.value:SetText(s.text)
            c.tip = s.tip
            shown[#shown + 1] = c
        end
    end
    if #shown == 0 then return 0 end
    local w = (width - 2 * PAD - (#shown - 1) * STAT_GAP) / #shown
    for i, c in ipairs(shown) do
        c:SetWidth(w)
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", part, "TOPLEFT", PAD + (i - 1) * (w + STAT_GAP), -8)
    end
    return STAT_H + 14
end

-- ── the gear ────────────────────────────────────────────────────────────────────────────────

--- The gear section, its `cells` in the card's slot order.
--- @param parent table
--- @return table
function CV.BuildGear(parent)
    local sec = CV.BuildSection(parent, L["Gear"])
    sec.cells = {}
    return sec
end

local function cellTip(b)
    local words = SLOT_TIP[b.state]
    return words and words:format(SLOT_NAME[b.slot] or "?") or nil
end

local function newCell(sec)
    local b = CreateFrame("Button", nil, sec)
    b.edge = b:CreateTexture(nil, "BACKGROUND")
    b.edge:SetAllPoints(b)
    b.back, b.icon = b:CreateTexture(nil, "BORDER"), b:CreateTexture(nil, "ARTWORK")
    for _, tex in ipairs({ b.back, b.icon }) do
        tex:SetPoint("TOPLEFT", b, "TOPLEFT", CELL_EDGE, -CELL_EDGE)
        tex:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -CELL_EDGE, CELL_EDGE)
    end
    b.mark = CV.Text(b, nil, "text.muted")
    b.mark:SetPoint("CENTER", b, "CENTER", 0, 0)
    itemTip(b, cellTip)
    return b
end

local function paintCell(b, cell)
    b.slot, b.state, b.link = cell.slot, cell.state, cell.link
    local r, g, bl
    if cell.link then
        NS.SetIcon(b.icon, NS.Compat.ItemIcon(cell.link) or NS.Icon("info"))
        r, g, bl = NS.Compat.QualityColor(ItemLib and ItemLib.QualityFromLink(cell.link))
    end
    b.icon:SetShown(cell.link ~= nil)
    fill(b.back, "win.bg")
    if r then
        b.edge:Show()
        b.edge:SetColorTexture(r, g, bl)
    else
        fill(b.edge, cell.link and "text.muted" or "panel.border")
    end
    b.mark:SetShown(SLOT_MARK[cell.state] ~= nil)
    b.mark:SetText(SLOT_MARK[cell.state] or "")
    b:Show()
end

--- Paint the model's gear section `s` in two rows as wide as the body lets them be.
--- @param sec table
--- @param s table|nil nil: no gear known, nothing drawn
--- @param width number
--- @return number
function CV.PaintGear(sec, s, width)
    if not s then return 0 end
    local age = s.age or ""
    if s.pending > 0 then
        sec.aside:SetText(L["%d of %d slots · inspected %s"]:format(s.loaded, #s.slots, age))
    else
        sec.aside:SetText(L["inspected %s"]:format(age))
    end
    local perRow = math.ceil(#s.slots / 2)
    local size = math.floor((width - 2 * PAD - (perRow - 1) * CELL_GAP) / perRow)
    size = math.max(8, math.min(CELL_MAX, size))
    for i, cell in ipairs(s.slots) do
        local b = sec.cells[i] or newCell(sec)
        sec.cells[i] = b
        local col, row = (i - 1) % perRow, math.floor((i - 1) / perRow)
        b:SetSize(size, size)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD + col * (size + CELL_GAP), -(TITLE + 2 + row * (size + CELL_GAP)))
        paintCell(b, cell)
    end
    return TITLE + 2 + 2 * (size + CELL_GAP) + 4
end

-- ── the whereabouts ─────────────────────────────────────────────────────────────────────────

--- @param parent table
--- @return table
function CV.BuildWhereabouts(parent) return CV.BuildSection(parent, L["Whereabouts"]) end

--- Paint the model's whereabouts section `s`.
--- @param sec table
--- @param s table|nil
--- @param width number
--- @return number
function CV.PaintWhereabouts(sec, s, width)
    if not s then return 0 end
    return CV.PaintLines(sec, {
        { L["Last in"], s.last }, { L["Often in"], s.zones }, { L["Leveling"], s.pace },
        { L["Guilds"], s.guilds, tip = s.guildsTip },
    }, 72, width)
end

-- ── the note ────────────────────────────────────────────────────────────────────────────────

local notes = setmetatable({}, { __mode = "k" })   -- every note part built (the full card's, the popup's)

-- The hint shows while the box is empty and has no keys.
local function syncHint(part)
    part.hint:SetShown(part.box:GetText() == "" and not part.box:HasFocus())
end

local function storedNote(key)
    local p = key and NS.Store.Person(key)
    return p and p.note or ""
end

local function saveNote(part)
    local t = trim(part.box:GetText())
    if part.key and t ~= storedNote(part.key) then NS.Store.SetNote(part.key, t) end
end

--- The note's section, its text box in `box`.
--- @param parent table
--- @return table
function CV.BuildNote(parent)
    local sec = CV.BuildSection(parent, L["Your note"])
    local box = CV.EditBox(sec)
    box:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, -TITLE - 2)
    box:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -PAD, -TITLE - 2)
    box:SetMaxLetters(200)
    sec.box = box
    sec.hint = CV.Text(box, nil, "text.muted")
    sec.hint:SetPoint("LEFT", box, "LEFT", 6, 0)
    sec.hint:SetText(L["Add a note"])
    box:SetScript("OnEnterPressed", function(self) saveNote(sec) self:ClearFocus() end)
    box:SetScript("OnEditFocusLost", function() saveNote(sec) syncHint(sec) end)
    box:SetScript("OnEscapePressed", function(self)
        self:SetText(storedNote(sec.key))
        self:ClearFocus()
    end)
    box:HookScript("OnEditFocusGained", function() syncHint(sec) end)
    box:HookScript("OnTextChanged", function() syncHint(sec) end)
    NS.Tip.Attach(box, L["Your own note on this player. Enter or leaving the box saves it, Escape puts the last one back."])
    notes[sec] = true
    return sec
end

--- The note is being left (another person is painted, the card or the popup closes): a draft is saved
--- to the person it was typed for, and the box lets go of the keys. It stays that person's until another
--- is painted: a popup hidden with the whole interface comes back with no paint.
--- @param sec table
function CV.LeaveNote(sec)
    if sec.box:HasFocus() then saveNote(sec) end
    sec.box:ClearFocus()
end

--- Save every draft now and let go of the keys: the store is about to read another history (test mode
--- and the simulator, starting and ending).
function CV.SettleDrafts()
    for sec in pairs(notes) do CV.LeaveNote(sec) end
end

--- Forget the drafts typed for `key`, unsaved (Forget player).
--- @param key string
function CV.DropDrafts(key)
    for sec in pairs(notes) do
        if sec.key == key then
            sec.key = nil   -- before the focus goes: its loss saves for a key
            sec.box:ClearFocus()
            sec.box:SetText(storedNote(key))
            sec.key = key
        end
    end
end

--- Paint `key`'s stored note `text`, unless it is being typed.
--- @param sec table
--- @param key string
--- @param text string
--- @return number
function CV.PaintNote(sec, key, text)
    if sec.key ~= key then
        CV.LeaveNote(sec)
        sec.key = key
    end
    if not sec.box:HasFocus() then sec.box:SetText(text or "") end
    syncHint(sec)
    return TITLE + 2 + BOX_H + 6
end
