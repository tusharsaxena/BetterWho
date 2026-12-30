local _, NS = ...
-- modules/CardView.lua — NS.CardView, the pieces the window card (modules/Card.lua) and the full card
-- (modules/Popup.lua) are both drawn from, through modules/CardSections.lua: the header (the class-colored
-- band and mark, the name, the identity line, the guild, the stars), the tag chips, the four figures, the gear grid,
-- the talents, the whereabouts lines and the note. They draw modules/CardData.lua's model. The windows
-- behind the cards (modules/StatsWindow.lua, TalentWindow.lua, GearWindow.lua, ModalList.lua) use the small ones: Text,
-- BuildSection, PaintPairs, ItemTip, Scroller, the gear cell; modules/SavedDetail.lua uses FigureBox.
--
-- THE SHAPE of every piece: `BuildX(parent)` makes its frame once, hidden, and `PaintX(part, data,
-- width)` fills it for a body `width` wide and answers the height it used, 0 when there is nothing to
-- show. `CV.Place(part, y, h)` then hangs it `y` under its parent's top (hidden for 0) and answers the
-- next piece's `y`, so a card is a run of Place calls and its height is the last answer. A line is LINE
-- high and never wraps; one too long for its row shows whole in the row's tooltip.
--
-- THE CLASS MARK hangs from MARK_TOP, and the name's glyphs start level with its top edge: a font string's
-- own top is above its capitals by about CAP_INSET of the font's size, measured on the skins' faces.
--
-- A ROW WITH A BAR (a talent tree, a profession) stands beside its icon: the capitals level with the icon's top, the
-- bar close under the words and level with the icon's foot, a whole number of screen pixels high.
--
-- THE HEADER'S NAME wears its title while the title, and the realm after it, fit; else it is the plain name, cut
-- when even that is too long. The header's tooltip has all of it, the guild's rank and the faction with it.
--
-- THE STARS (NS.Stars) stand under the guild's line, or in its place for someone with none, and the header is
-- as high as they need. A click hands the new rating to the card (`onRate`); the paint shows the stored one.
--
-- THE LOCK beside the stars says that the clean-up never deletes this player; its tooltip has every reason
-- (NS.StoreKeep.Reasons). Someone nothing keeps has none.
--
-- THE GEAR GRID has two rows, every slot of the model drawn: a worn item (its icon under an edge in its
-- quality's color, the item's own tooltip), an empty slot (dim), one not loaded yet (dim, with dots) and
-- one the last inspect did not read (dim, with a question mark: an inspect stored before the slot states). The model's
-- gaps are marked on them (THE GAPS, below) and counted in the heading.
--
-- THE NOTE is a save box (NS.MakeSaveBox): Enter or its Save button stores it through NS.Store.SetNote, Escape puts
-- the stored note back, and nothing else stores it. Text not saved stays with the person it was typed for
-- (modules/Drafts.lua), in every place that shows them: a paint never overwrites it, and a box painted for
-- another person shows theirs. DropDrafts(key) forgets it, for Forget player. SetNote writes to the history in
-- view, so a box painted over another one refuses, and LeaveWorld lets go of the keys before a swap.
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
local HEADER_H, MARK, NAME_H = 66, 46, 20   -- HEADER_H: the least
local STAR, STAR_GAP, LOCK = 16, 4, 12
local MARK_TOP, CAP_INSET, POP_W = 10, 0.2, 18
local CHIP_H, CHIP_GAP, CHIP_MIN = 18, 5, 24
local MORE_W = CHIP_MIN + 2 * CHIP_GAP   -- kept free for the chip that counts the tags left out
local STAT_H, STAT_GAP, STAT_INSET, NOTE_H = 40, 1, 6, 12   -- NOTE_H: more for the words under a figure
local HEAD_H, BAR_ROW, BAR_ICON, BAR_H = 20, 22, 15, 2
local ICON_TOP = 3   -- a bar row's icon under the row's top
local CELL_GAP, CELL_EDGE, CELL_MAX = 4, 2, 44
local DOT, DOT_RIM = 7, 1   -- the mark of an item without an enchant
local COPY_W, POINTS_W, SKILL_W = 50, 28, 62
local KEY_W = 72   -- the key column of the whereabouts
local SCROLL_STEP, SCROLL_BAR, THUMB_MIN = LINE * 3, 3, 16
local WHITE = "Interface\\Buttons\\WHITE8X8"
local ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask"   -- a white disc, the client's own on both

CV.STATS = { "seen", "last", "known", "ilvl" }
local STAT_LABEL = { seen = L["seen"], last = L["last seen"], known = L["known for"], ilvl = L["item level"] }
CV.TONE_TOKEN = { good = "sem.good", caution = "sem.warn", bad = "sem.bad", info = "sem.info" }

-- The gear slots' names, by slot number.
local SLOT_NAME = {
    L["Head"], L["Neck"], L["Shoulders"], nil, L["Chest"], L["Waist"], L["Legs"], L["Feet"], L["Wrists"],
    L["Hands"], L["Ring"], L["Ring"], L["Trinket"], L["Trinket"], L["Back"], L["Main hand"], L["Off hand"],
    L["Ranged"],
}
-- What a slot with no item says of itself, and a sentence under it.
local SLOT_TIP = {
    empty   = { L["empty"] },
    pending = { L["not loaded yet"], L["Inspect again in a moment to read it."] },
    unknown = { L["not read by the last inspect"] },
}
local SLOT_MARK = { pending = "...", unknown = "?" }

local Drafts = NS.Drafts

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

--- Keep the text boxes `parts` (their keys, each with `box`, `slot` and `Rebind()`) that are for the same person
--- alike: what is typed in one's box shows in the others at once.
--- @param parts table
--- @param part table
function CV.Mirror(parts, part)
    local busy
    part.box:HookScript("OnTextChanged", function()
        if busy or not part.slot then return end
        busy = true
        for other in pairs(parts) do
            if other ~= part and other.slot == part.slot then other:Rebind() end
        end
        busy = false
    end)
    parts[part] = true
end

-- How wide `fs`'s words are, uncut (0 for a width that cannot be read).
local function textWidth(fs)
    local w = fs:GetUnboundedStringWidth()
    return not NS.Compat.IsSecret(w) and type(w) == "number" and w or 0
end

-- How far the capitals of `fs` stand under its own top (THE CLASS MARK), at `size` where its font tells none.
local function capInset(fs, size)
    local _, own = fs:GetFont()
    return math.floor((tonumber(own) or size) * CAP_INSET + 0.5)
end

-- Fill `tex` with the skin's color `token`; hidden when the skin has none.
local function fill(tex, token)
    local r, g, b, a = NS.SkinColor(token)
    tex:SetShown(r ~= nil)
    if r then tex:SetColorTexture(r, g, b, a) end
end

--- `words` in the skin's color `token`, for a part of a line.
--- @param token string
--- @param words string
--- @return string
function CV.Tinted(token, words)
    local r, g, b = NS.SkinColor(token)
    if not r then return words end
    return ("|cff%02x%02x%02x%s|r"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5, words)
end

local function newPart(parent)
    local part = CreateFrame("Frame", nil, parent)
    part.host = parent
    part:Hide()
    return part
end

--- Hang `part` `y` under its parent's top, `h` high, across its width; hidden for a height of 0.
--- Answers the `y` under it. With `w`, it is a column's: `w` wide and `x` in.
--- @param part table
--- @param y number
--- @param h number
--- @param x number|nil
--- @param w number|nil
--- @return number
function CV.Place(part, y, h, x, w)
    part:SetShown(h > 0)
    if h <= 0 then return y end
    if part.rule then NS.UI.FitRule(part.rule) end
    part:ClearAllPoints()
    part:SetPoint("TOPLEFT", part.host, "TOPLEFT", x or 0, -y)
    if w then part:SetWidth(w) else part:SetPoint("TOPRIGHT", part.host, "TOPRIGHT", 0, -y) end
    part:SetHeight(h)
    return y + h
end

--- The height of a section of `n` lines.
--- @param n number
--- @return number
function CV.LinesHeight(n) return TITLE + n * LINE + 6 end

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
    sec.rule = NS.UI.Rule(sec)
    sec.rule:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, -TITLE + 3)
    sec.rule:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -PAD, -TITLE + 3)
    return sec
end

-- `s` in words alone: the colors of a part of it are the row's, not the tooltip's.
local function bare(s) return ((s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

--- A name and its value as a tooltip's lines, the value alone for a line with no name.
--- @param name string|nil
--- @param value string|nil
--- @return table
function CV.FactTip(name, value)
    name, value = bare(name), bare(value)
    if name == "" then return { value } end
    return { NS.Tip.Fact(name, value) or name }
end

--- Give the font string `fs` of `parent` a tooltip, `fs.over`'s `tip`, which shows while there is one. Answers `fs.over`.
--- @param parent table
--- @param fs table
--- @return table
function CV.Hover(parent, fs)
    local over = CreateFrame("Frame", nil, parent)
    over:SetAllPoints(fs)
    NS.Tip.Attach(over, function(self) return self.tip end)
    fs.over = over
    return over
end

--- The words on the right of `sec`'s heading and what they say on hover.
--- @param sec table
--- @param words string|nil
--- @param tip string|table|nil
function CV.PaintAside(sec, words, tip)
    sec.aside:SetText(words or "")
    if tip and not sec.asideTip then sec.asideTip = CV.Hover(sec, sec.aside) end
    if not sec.asideTip then return end
    sec.asideTip.tip = tip
    sec.asideTip:SetShown(tip ~= nil and (words or "") ~= "")
end

--- `words` as a line over the content of `sec`, which starts under it, and its tooltip; nil takes the line and its room away.
--- @param sec table
--- @param words string|nil
--- @param tip string|table|nil
function CV.PaintLead(sec, words, tip)
    if words and not sec.lead then
        sec.lead = CV.Text(sec)
        sec.lead:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, -TITLE)
        sec.lead:SetPoint("RIGHT", sec, "RIGHT", -PAD, 0)
        sec.leadTip = CV.Hover(sec, sec.lead)
    end
    sec.leadH = words and LINE or 0
    if sec.lead then
        sec.lead:SetShown(words ~= nil)
        sec.lead:SetText(words or "")
        sec.leadTip.tip = tip
        sec.leadTip:SetShown(words ~= nil)
    end
end

-- Where the lines of `sec` start under its top: under its title, and its lead when it has one.
local function linesTop(sec) return TITLE + (sec.leadH or 0) end

--- One line in `sec` in place of its content, `words`, muted or in the skin's color `token`; taken away by nil. `tip` is
--- its tooltip. Answers the section's height with it.
--- @param sec table
--- @param words string|nil
--- @param token string|nil
--- @param tip string|table|nil
--- @return number
function CV.ShowNone(sec, words, token, tip)
    if words and not sec.none then
        sec.none = CV.Text(sec, nil, "text.muted")
        sec.none:SetPoint("RIGHT", sec, "RIGHT", -PAD, 0)
    end
    if words then sec.none:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, -linesTop(sec)) end
    if sec.none then
        sec.none:SetShown(words ~= nil)
        sec.none:SetText(words or "")
        token = token or "text.muted"
        if words and sec.noneToken ~= token then
            NS.Skin.Text(sec.none, token)
            sec.noneToken = token
        end
        if tip and not sec.none.over then CV.Hover(sec, sec.none) end
        if sec.none.over then
            sec.none.over.tip = tip
            sec.none.over:SetShown(words ~= nil and tip ~= nil)
        end
    end
    return CV.LinesHeight(1) + (sec.leadH or 0)
end

--- Empty `sec`, whatever it showed, but for `words` (CV.ShowNone). Answers its height.
--- @param sec table
--- @param words string
--- @param token string|nil
--- @param tip string|table|nil
--- @return number
function CV.PaintNone(sec, words, token, tip)
    for _, kind in ipairs({ "kv", "pairs", "rows", "cells" }) do
        for _, r in ipairs(sec[kind] or {}) do r:Hide() end
    end
    for _, control in ipairs({ "link", "head", "copy", "gapTip" }) do
        if sec[control] then sec[control]:Hide() end
    end
    NS.TalentLink.Paint(sec, false)
    CV.PaintAside(sec)
    return CV.ShowNone(sec, words, token, tip)
end

-- ── a section's link, and a scrolling region ────────────────────────────────────────────────

--- Give `sec` a link on its heading line's right (`sec.link`), shown by CV.ShowLink.
--- @param sec table
--- @param words string
--- @param tip string
--- @param onClick function
function CV.AddLink(sec, words, tip, onClick)
    local b = CreateFrame("Button", nil, sec)
    b:SetHeight(LINE)
    b:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -PAD, -4)
    b.text = CV.Text(b, nil, "sem.info")
    b.text:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
    b.text:SetText(words)
    b:SetScript("OnClick", onClick)
    b:SetScript("OnEnter", function() NS.Skin.Text(b.text, "text.accent") end)
    b:SetScript("OnLeave", function() NS.Skin.Text(b.text, "sem.info") end)
    NS.Tip.Attach(b, tip)
    sec.link = b
end

--- Show or hide `sec`'s link; its `aside` stands left of it.
--- @param sec table
--- @param on boolean
function CV.ShowLink(sec, on)
    sec.link:SetShown(on)
    sec.link:SetWidth(math.max(24, math.ceil(textWidth(sec.link.text))))
    sec.aside:ClearAllPoints()
    if on then
        sec.aside:SetPoint("TOPRIGHT", sec.link, "TOPLEFT", -8, 0)
    else
        sec.aside:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -PAD, -4)
    end
end

local function height(frame)
    local h = frame:GetHeight()
    return type(h) == "number" and h or 0
end

-- The thumb at the offset's place, hidden with nothing to scroll.
local function paintThumb(s)
    local view, offset = s.view or height(s.scroll), s.scroll:GetVerticalScroll()
    local max = s.contentH - view
    local on = view > 0 and max > 0
    s.thumb:SetShown(on)
    if not on then return end
    local h = math.max(THUMB_MIN, view * view / s.contentH)
    s.thumb:SetHeight(h)
    s.thumb:ClearAllPoints()
    s.thumb:SetPoint("TOPRIGHT", s.over, "TOPRIGHT", -1, -(type(offset) == "number" and offset or 0) / max * (view - h))
end

--- A region over all of `host` that the wheel scrolls, a thin thumb on its right edge saying where: its
--- `scroll` frame, its `content`, `:SetContentHeight(h, view)` (`view` the host's height when it is only now
--- being set) and `:ScrollTo(offset)`, both held inside the content. `:SetHead(part, h)` starts it `h` under the
--- host's top, under a `part` of the host's that stands still, over which the wheel scrolls it too;
--- `:EnableWheel(on)` is for both.
--- @param host table
--- @return table
function CV.Scroller(host)
    local s = { contentH = 1 }
    s.scroll = CreateFrame("ScrollFrame", nil, host)
    s.scroll:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
    s.scroll:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
    s.content = CreateFrame("Frame", nil, s.scroll)
    s.content:SetSize(1, 1)
    s.scroll:SetScrollChild(s.content)
    s.over = CreateFrame("Frame", nil, s.scroll)   -- over the content, so the thumb is
    s.over:SetAllPoints(s.scroll)
    s.over:EnableMouse(false)
    s.over:SetFrameLevel(s.scroll:GetFrameLevel() + NS.Constants.LAYERS.LEVEL.CHROME)
    s.thumb = s.over:CreateTexture(nil, "OVERLAY")
    s.thumb:SetWidth(SCROLL_BAR)
    NS.SkinPaint(s.thumb, function(tex)
        local r, g, b = NS.SkinColor("text.muted")
        if r then tex:SetColorTexture(r, g, b, 0.7) end
    end)
    function s.ScrollTo(self, offset)
        local max = math.max(0, self.contentH - (self.view or height(self.scroll)))
        self.scroll:SetVerticalScroll(math.max(0, math.min(max, offset)))
        paintThumb(self)
    end
    function s.SetContentHeight(self, h, view)
        self.contentH, self.view = math.max(1, h), view
        self.content:SetHeight(self.contentH)
        local at = self.scroll:GetVerticalScroll()
        self:ScrollTo(type(at) == "number" and at or 0)
    end
    s.scroll:SetScript("OnSizeChanged", function(self, w)
        if type(w) == "number" and w > 0 then s.content:SetWidth(w) end
        local at = self:GetVerticalScroll()
        s:ScrollTo(type(at) == "number" and at or 0)
    end)
    local function wheel(_, delta)
        local at = s.scroll:GetVerticalScroll()
        s:ScrollTo((type(at) == "number" and at or 0) - delta * SCROLL_STEP)
    end
    function s.EnableWheel(self, on)
        self.scroll:EnableMouseWheel(on)
        if self.head then self.head:EnableMouseWheel(on) end
    end
    function s.SetHead(self, part, h)
        if self.head ~= part then
            self.head = part
            part:SetScript("OnMouseWheel", wheel)
            part:EnableMouseWheel(true)
        end
        self.scroll:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -h)
    end
    s.scroll:EnableMouseWheel(true)
    s.scroll:SetScript("OnMouseWheel", wheel)
    return s
end

-- ── an item's or a talent's own tooltip (a gear cell, a talent) ─────────────────────────────

-- `frame.link`'s tooltip, or `frame.spell`'s with its `rankLine`, placed as every body
-- element's is.
local function showItem(frame)
    local tip = GameTooltip
    if not (tip and (frame.link or frame.spell)) then return end
    tip:SetOwner(frame, TipLib and "ANCHOR_NONE" or "ANCHOR_RIGHT")
    if frame.link then
        tip:SetHyperlink(frame.link)
    else
        tip:SetSpellByID(frame.spell)
        if frame.rankLine then tip:AddLine(frame.rankLine, NS.SkinColor("text.accent")) end
    end
    if frame.link and frame.linkLine then tip:AddLine(frame.linkLine, NS.SkinColor("text.body")) end
    if frame.link and frame.gap == "bare" then tip:AddLine(L["Not enchanted"], NS.SkinColor("sem.warn")) end
    tip:Show()
    if TipLib then
        TipLib.PlaceOr(tip, frame)
        TipLib.FollowGrowth(tip, frame)   -- the item's text can load after the tooltip opens
    end
end

--- Give `frame` its item's tooltip while it has a `link` (`linkLine` under it), its spell's while it has a `spell`, and
--- `words(frame)` otherwise. NS.Tip's leave hides each.
--- @param frame table
--- @param words function
function CV.ItemTip(frame, words)
    NS.Tip.Attach(frame, function(self) return not (self.link or self.spell) and words(self) or nil end)
    frame:HookScript("OnEnter", showItem)
end
local itemTip = CV.ItemTip

-- ── key and value lines ─────────────────────────────────────────────────────────────────────

-- A line's words on hover, a pair's too: its own `tip`, else its name and its whole value.
local function lineTip(row) return row.tip or CV.FactTip(row.k:GetText(), row.v:GetText()) end

local function kvLine(sec, i, keyW, width)
    sec.kv = sec.kv or {}
    local row = sec.kv[i]
    if not row then
        row = CreateFrame("Frame", nil, sec)
        row:SetHeight(LINE)
        row.k, row.v = CV.Text(row, nil, "text.muted"), CV.Text(row)
        row.token = "text.body"
        row.k:SetPoint("LEFT", row, "LEFT", 0, 0)
        NS.Tip.Attach(row, lineTip)
        sec.kv[i] = row
    end
    local y = linesTop(sec) + (i - 1) * LINE
    if row.y ~= y then
        row.y = y
        row:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, -y)
    end
    row:SetWidth(width - 2 * PAD)
    row.k:SetWidth(keyW)
    row.v:ClearAllPoints()
    row.v:SetPoint("LEFT", row, "LEFT", keyW + 4, 0)
    row.v:SetWidth(math.max(1, width - 2 * PAD - keyW - 4))
    return row
end

-- The words `fs` of the row `row` in the skin's color `token`, set only where the row's last one was another.
local function tone(row, fs, token)
    if row.token == token then return end
    row.token = token
    NS.Skin.Text(fs, token)
end

--- Fill a section's lines from `list` ({ key, value, tip = string|table|nil, token = the value's color }, a line with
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
            tone(row, row.v, kv.token or "text.body")
            row.tip = kv.tip
            row:Show()
        end
    end
    for i = n + 1, #(sec.kv or {}) do sec.kv[i]:Hide() end
    return CV.LinesHeight(n) + (sec.leadH or 0)
end

local function newPair(sec, i)
    local row = CreateFrame("Frame", nil, sec)
    row:SetHeight(LINE)
    row:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, -(TITLE + (i - 1) * LINE))
    row.k, row.v = CV.Text(row, nil, "text.muted"), CV.Text(row)
    row.token = "text.muted"
    row.v:SetJustifyH("RIGHT")
    row.v:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    row.k:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.k:SetPoint("RIGHT", row.v, "LEFT", -8, 0)
    itemTip(row, lineTip)
    return row
end

--- Fill a section with a label on the left and its figure on the right from `list` ({ label, text, tip?,
--- labelToken? }).
--- Answers the section's height.
--- @param sec table
--- @param list table[]
--- @param width number
--- @return number
function CV.PaintPairs(sec, list, width)
    sec.pairs = sec.pairs or {}
    for i, p in ipairs(list) do
        local row = sec.pairs[i] or newPair(sec, i)
        sec.pairs[i], row.tip = row, p.tip or p[3]
        row:SetWidth(width - 2 * PAD)
        row.k:SetText(p.label or p[1])
        tone(row, row.k, p.labelToken or "text.muted")
        row.v:SetText(tostring(p.text or p[2] or "") .. (p.tail and CV.Tinted("text.muted", p.tail) or ""))
        row:Show()
    end
    for i = #list + 1, #sec.pairs do sec.pairs[i]:Hide() end
    return CV.LinesHeight(#list)
end

-- ── the header ──────────────────────────────────────────────────────────────────────────────

-- The header's tooltip: a fact for every part of it, uncut, and the faction when it is not the player's own.
local function headerTip(h)
    local vm, out = h.vm or {}, {}
    if vm.stranger and vm.line ~= "" then out[1] = vm.line end
    for _, fact in ipairs(vm.facts or {}) do out[#out + 1] = fact end
    out[#out + 1] = NS.Tip.Fact(L["Guild"], vm.guild)
    out[#out + 1] = NS.Tip.Fact(L["Rank"], vm.guildRank)
    out[#out + 1] = NS.Tip.Fact(L["Members met"], vm.guildMet and tostring(vm.guildMet))
    out[#out + 1] = NS.Tip.Fact(L["Faction"], vm.faction)
    return out
end

local function headerTipTitle(h)
    local vm = h.vm or {}
    local name = NS.Tip.Person(vm.titled or vm.name or "", vm.classToken)
    return vm.realm and name .. " - " .. vm.realm or name
end

-- The guild's name in the header, which opens it on the Guilds tab; its tooltip is the header's with that added.
local function buildGuildLink(h)
    local b = CreateFrame("Button", nil, h)
    b:SetHeight(LINE)
    b:SetPoint("LEFT", h.guild, "LEFT", 0, 0)
    b:SetScript("OnClick", function() if h.vm and h.vm.guild then NS.GuildsTab.Open(h.vm.guild) end end)
    b:HookScript("OnEnter", function() NS.Skin.Text(h.guild, "text.accent") end)
    b:HookScript("OnLeave", function() NS.Skin.Text(h.guild, "text.heading") end)
    NS.Tip.Attach(b, function()
        local out = headerTip(h)
        out[#out + 1] = NS.Tip.Hint(L["Click to open the guild on the Guilds tab"])
        return out
    end, function() return headerTipTitle(h) end)
    return b
end

-- The mark that opens the popup, on the header's right; words where the icon set is not there.
local function buildPopOut(h, onPopOut)
    local art, tip = NS.Icon("external-link"), L["Pop out: this card in a small window of its own"]
    if not art then return NS.UI.Button(h, 60, L["Pop out"], onPopOut, { height = POP_W, tip = tip }) end
    local b = CreateFrame("Button", nil, h)
    b:SetSize(POP_W, POP_W)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(POP_W - 4, POP_W - 4)
    b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
    NS.Skin.Mark(b.icon, { art = art })
    b:SetScript("OnClick", onPopOut)
    b:SetScript("OnEnter", function() NS.Skin.Mark(b.icon, { art = art, token = "text.accent" }) end)
    b:SetScript("OnLeave", function() NS.Skin.Mark(b.icon, { art = art }) end)
    NS.Tip.Attach(b, tip)
    return b
end

-- The lock's reasons, read at the hover (THE LOCK).
local function lockTip(lock)
    local why = NS.StoreKeep.Reasons(NS.Store.Person(lock.key))
    if #why < 2 then return NS.Tip.List(NS.Tip.Fact(L["Kept"], why[1])) end
    local out = { NS.Tip.Head(L["Kept"]) }
    for _, reason in ipairs(why) do out[#out + 1] = NS.Tip.Point(reason) end
    return out
end

local function buildLock(h)
    local lock = CreateFrame("Frame", nil, h)
    lock:SetSize(LOCK, LOCK)
    lock:SetPoint("LEFT", h.stars, "RIGHT", 8, 0)
    lock.icon = lock:CreateTexture(nil, "ARTWORK")
    lock.icon:SetAllPoints(lock)
    NS.Skin.Mark(lock.icon, { art = NS.Icon("lock") })
    NS.Tip.Attach(lock, lockTip)
    lock:Hide()
    return lock
end

--- The header: `name`, `realm`, `line`, `guild`, the `band` behind them, the class mark (`icon`, or
--- the class's `initial`), `side` (the room kept free on the right, for a host that puts something there), the row of `stars`, the `lock` and, with `onPopOut`, the Pop out button (`popOut`).
--- @param parent table
--- @param onPopOut function|nil
--- @param onRate function onRate(stars) at a click on a star, 0 to clear
--- @return table
function CV.BuildHeader(parent, onPopOut, onRate)
    local h = newPart(parent)
    h.band = h:CreateTexture(nil, "BACKGROUND")
    h.band:SetAllPoints(h)
    h.mark = CreateFrame("Frame", nil, h)
    h.mark:SetSize(MARK, MARK)
    h.mark:SetPoint("TOPLEFT", h, "TOPLEFT", PAD + 2, -MARK_TOP)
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
    h.inset = PAD
    if onPopOut then
        h.popOut = buildPopOut(h, onPopOut)
        h.popOut:SetPoint("TOPRIGHT", h, "TOPRIGHT", -PAD, -MARK_TOP + 2)
        h.inset = PAD + h.popOut:GetWidth() + 6
    end
    h.realm:SetPoint("RIGHT", h, "RIGHT", -h.inset, 0)
    h.line, h.guild = CV.Text(h), CV.Text(h, nil, "text.heading")
    h.guildLink = buildGuildLink(h)
    h.stars = NS.Stars.New(h, STAR, onRate)
    h.lock = buildLock(h)
    NS.Tip.Attach(h, headerTip, headerTipTitle)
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

-- The name and the realm in `room`: the titled name where it fits with the realm, else the plain one.
local function paintName(h, vm, room)
    h.realm:SetText(vm.realm and ("- " .. vm.realm) or "")
    h.name:SetText(vm.titled or vm.name or "")
    local realm = vm.realm and textWidth(h.realm) + 4 or 0
    if vm.titled and textWidth(h.name) + realm > room then h.name:SetText(vm.name or "") end
    local cut = textWidth(h.name) > room
    h.name:SetWidth(cut and room or 0)   -- 0: as wide as its words
    h.realm:SetShown(not cut)
end

-- Hang the name, the lines and the stars `x` in. Answers the header's height.
local function layHeader(h, guild, x)
    -- the capitals' top level with the mark's (THE CLASS MARK)
    local y = -MARK_TOP + capInset(h.name, 16)
    h.name:ClearAllPoints()
    h.name:SetPoint("TOPLEFT", h, "TOPLEFT", x, y)
    y = y - NAME_H
    for i, fs in ipairs({ h.line, h.guild }) do
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", h, "TOPLEFT", x, y - (i - 1) * LINE)
        fs:SetPoint("RIGHT", h, "RIGHT", -(h.side or PAD), 0)
    end
    y = y - (guild and 2 or 1) * LINE - STAR_GAP
    h.stars:ClearAllPoints()
    h.stars:SetPoint("TOPLEFT", h, "TOPLEFT", x, y)
    return math.max(HEADER_H, STAR + PAD - y)
end

-- Lay the guild's link over its name alone, in a line `room` wide.
local function layGuildLink(h, vm, room)
    h.guildLink:SetShown(vm.guild ~= nil)
    if not vm.guild then return end
    h.guild:SetText("<" .. vm.guild .. ">")
    h.guildLink:SetWidth(math.max(1, math.min(room, textWidth(h.guild))))
end

-- "<Guild> · Officer 12 members met", the last part muted; "" without a guild.
local function guildLine(vm)
    if not vm.guild then return "" end
    local line = "<" .. vm.guild .. ">" .. (vm.guildRank and " · " .. vm.guildRank or "")
    return vm.guildMet and line .. " " .. CV.Tinted("text.muted", L["%d members met"]:format(vm.guildMet)) or line
end

--- Paint the header from the model's `verdict`, for a body `width` wide. Answers its height.
--- @param h table
--- @param vm table
--- @param width number
--- @return number
function CV.PaintHeader(h, vm, width)
    h.vm = vm
    local r, g, b = NS.Compat.ClassColor(vm.classToken)
    if r then
        paintBand(h.band, 0.22, true, r, g, b)
        h.name:SetTextColor(r, g, b)
    else
        paintBand(h.band, 0.12, false, NS.SkinColor("text.muted"))
        NS.Skin.Text(h.name, "text.heading")
    end
    paintMark(h, vm.classToken, r, g, b)
    h.line:SetText(vm.line or "")
    NS.Skin.Text(h.line, vm.classToken and "text.body" or "text.muted")
    local x = PAD + 2 + MARK + 12
    layGuildLink(h, vm, width - x - (h.side or PAD))
    h.guild:SetText(guildLine(vm))
    paintName(h, vm, math.max(1, width - x - h.inset))
    h.stars:Set(vm.rating)
    h.lock.key = vm.kept
    h.lock:SetShown(vm.kept ~= nil)
    return layHeader(h, vm.guild, x)
end

-- ── the tag chips ───────────────────────────────────────────────────────────────────────────

-- A new tag's green: its four edges, top and bottom first, and how strong the tint is.
local FLASH_EDGE = { { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }
local FLASH_TINT = 0.25
local tagRows = setmetatable({}, { __mode = "k" })   -- every chips' row built

--- The chips' row; `tail`, a control kept behind the last chip (the window card's "+ tag"), or nil.
--- @param parent table
--- @return table
function CV.BuildTags(parent)
    local part = newPart(parent)
    part.chips = {}
    tagRows[part] = true
    return part
end

-- Turn the chip's green on or off: a tag just added (modules/Drafts.lua's IsNew), an edge and a tint under the words.
local function flash(c, on)
    if not on and not c.flash then return end
    if not c.flash then
        local f = CreateFrame("Frame", nil, c)
        f:SetAllPoints(c)
        f.tint = c:CreateTexture(nil, "ARTWORK")
        f.tint:SetAllPoints(c)
        f.lines = {}
        for i, e in ipairs(FLASH_EDGE) do
            local line = f:CreateTexture(nil, "OVERLAY")
            line:SetPoint(e[1], f, e[1], 0, 0)
            line:SetPoint(e[2], f, e[2], 0, 0)
            if i <= 2 then line:SetHeight(1) else line:SetWidth(1) end
            f.lines[i] = line
        end
        c.flash = f
    end
    c.flash:SetShown(on)
    c.flash.tint:SetShown(on)
    if not on then return end
    for _, line in ipairs(c.flash.lines) do fill(line, "sem.good") end
    fill(c.flash.tint, "sem.good")
    c.flash.tint:SetAlpha(FLASH_TINT)
end

--- Paint again which chips are new, on every row of tags (a new one's time is over).
function CV.FlashTags()
    for part in pairs(tagRows) do
        for _, c in ipairs(part.chips) do flash(c, c.tag ~= nil and c:IsShown() and Drafts.IsNew(part.key, c.tag)) end
    end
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

local function chipWidth(fs) return math.max(CHIP_MIN, math.floor(fs:GetStringWidth() + 14)) end

-- The first of `tags` that fit on one line `width` wide before the tail, and a chip for the rest that names
-- them. They are measured in the first chip's own text.
local function cutToLine(part, tags, width)
    part.chips[1] = part.chips[1] or newChip(part)
    local fs = part.chips[1].text
    local room = width - 2 * PAD - (part.tail and part.tail:GetWidth() + CHIP_GAP or 0)
    local all, n, used = 0, 0, MORE_W
    for _, t in ipairs(tags) do
        fs:SetText(t.text)
        local w = chipWidth(fs) + CHIP_GAP
        all, used = all + w, used + w
        if used <= room + CHIP_GAP then n = n + 1 end
    end
    if all <= room + CHIP_GAP then return tags end
    local out, rest = {}, {}
    for i, t in ipairs(tags) do
        if i <= n then out[i] = t else rest[#rest + 1] = t.text end
    end
    out[#out + 1] = { kind = "more", text = ("+%d"):format(#rest), tone = "info", all = tags, shown = n,
        tip = { NS.Tip.Fact(L["More tags"], table.concat(rest, ", ")), L["All of them are on their card."] } }
    return out
end

--- Paint `key`'s tags (the model's `verdict.tags`), wrapped at the width, or cut to one line. A click on one of
--- the player's own removes it.
--- @param part table
--- @param key string
--- @param tags table[]
--- @param width number
--- @param oneLine boolean|nil
--- @return number
function CV.PaintTags(part, key, tags, width, oneLine)
    part.key = key
    if oneLine and #tags > 0 then tags = cutToLine(part, tags, width) end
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
        c:SetWidth(chipWidth(c.text))
        lay(c)
        c:Show()
        flash(c, Drafts.IsNew(key, t))
    end
    for i = #tags + 1, #part.chips do part.chips[i]:Hide() end
    if part.tail then lay(part.tail) end
    if #tags == 0 and not part.tail then return 0 end
    return y + CHIP_H + 6
end

-- ── the four figures ────────────────────────────────────────────────────────────────────────

--- A box with one figure (skinning-§12): the skin's Card as it is, `label` first in muted letters, the figure
--- (`value`) under it in the highlight color, or in `token` for one whose color says something.
--- @param parent table
--- @param h number its height
--- @param inset number the label's gap to the top, and the figure's to the bottom
--- @param label string
--- @param template string the figure's font object
--- @param token string|nil
--- @return table
function CV.FigureBox(parent, h, inset, label, template, token)
    local c = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    c:SetHeight(h)
    NS.Skin.Card(c)
    c.label = CV.Text(c, nil, "text.muted")
    c.label:SetPoint("TOP", c, "TOP", 0, -inset)
    c.label:SetText(label)
    c.value = CV.Text(c, template, token or "text.highlight")
    c.value:SetPoint("BOTTOM", c, "BOTTOM", 0, inset)
    return c
end

--- The figures' row, `cells` by CV.STATS' keys, each a FigureBox.
--- @param parent table
--- @return table
function CV.BuildStats(parent)
    local part = newPart(parent)
    part.cells = {}
    for _, id in ipairs(CV.STATS) do
        local c = CV.FigureBox(part, STAT_H, STAT_INSET, STAT_LABEL[id], "GameFontNormal")
        c.token = "text.highlight"
        NS.Tip.Attach(c, function(self) return self.tip end)
        part.cells[id] = c
    end
    return part
end

-- The words under a figure, `note` = { text, token }, or none. Every box of the row has their room (`more`) when one has.
local function paintNote(c, note, more)
    if note and not c.note then
        c.note = CV.Text(c)
        c.note:SetPoint("BOTTOM", c, "BOTTOM", 0, STAT_INSET - 1)
    end
    if c.note then
        c.note:SetShown(note ~= nil)
        if note then
            c.note:SetText(note.text)
            NS.Skin.Text(c.note, note.token)
        end
    end
    if c.more == more then return end
    c.more = more
    c:SetHeight(STAT_H + more)
    c.value:ClearAllPoints()
    c.value:SetPoint("BOTTOM", c, "BOTTOM", 0, STAT_INSET + more)
end

--- Paint the model's `stats` ({ [id] = { text, tip, token?, note? } }): an absent figure is left out and the rest share
--- the width. `token` is a figure's own color, `note` the words under it.
--- @param part table
--- @param stats table
--- @param width number
--- @return number
function CV.PaintStats(part, stats, width)
    local shown, more = {}, 0
    for _, id in ipairs(CV.STATS) do if stats[id] and stats[id].note then more = NOTE_H end end
    for _, id in ipairs(CV.STATS) do
        local c, s = part.cells[id], stats[id]
        c:SetShown(s ~= nil)
        if s then
            c.value:SetText(s.text)
            tone(c, c.value, s.token or "text.highlight")
            paintNote(c, s.note, more)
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
    return STAT_H + more + 14
end

-- ── the gear ────────────────────────────────────────────────────────────────────────────────

--- The gear section, its `cells` in the card's slot order, and See gear.
--- @param parent table
--- @param onOpen function called at a click on See gear
--- @return table
function CV.BuildGear(parent, onOpen)
    local sec = CV.BuildSection(parent, L["Gear"])
    CV.AddLink(sec, L["See gear"], L["Every item they wore, with a picture, in a window of its own"], onOpen)
    sec.cells = {}
    sec.gapTip = CreateFrame("Frame", nil, sec)
    sec.gapTip:SetAllPoints(sec.aside)
    sec.gapTip:Hide()
    NS.Tip.Attach(sec.gapTip, function(self) return self.tip end)
    return sec
end

--- The name of the gear slot `slot`.
--- @param slot number
--- @return string
function CV.SlotName(slot) return SLOT_NAME[slot] or "?" end

--- What a frame with a gear cell's `slot` and `state` says on hover where the slot has no item.
--- @param b table
--- @return string|nil
function CV.GearTip(b)
    local words = SLOT_TIP[b.state]
    return words and { NS.Tip.Fact(CV.SlotName(b.slot), words[1]), words[2] } or nil
end

--- The color of the quality of the item `link` names, as r, g, b; nil when it cannot be told.
--- @param link string
--- @return number|nil, number|nil, number|nil
function CV.LinkColor(link) return NS.Compat.QualityColor(ItemLib and ItemLib.QualityFromLink(link)) end

--- A gear slot's icon in its edge, painted by CV.PaintGearCell.
--- @param parent table
--- @return table
function CV.NewGearCell(parent)
    local b = CreateFrame("Button", nil, parent)
    b.edge = b:CreateTexture(nil, "BACKGROUND")
    b.edge:SetAllPoints(b)
    b.back, b.icon = b:CreateTexture(nil, "BORDER"), b:CreateTexture(nil, "ARTWORK")
    for _, tex in ipairs({ b.back, b.icon }) do
        tex:SetPoint("TOPLEFT", b, "TOPLEFT", CELL_EDGE, -CELL_EDGE)
        tex:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -CELL_EDGE, CELL_EDGE)
    end
    b.mark = CV.Text(b, nil, "text.muted")
    b.mark:SetPoint("CENTER", b, "CENTER", 0, 0)
    itemTip(b, CV.GearTip)
    return b
end

-- THE GAPS on a gear slot. An empty slot's edge is red dashes, three a side, one at each corner, a fifth of the side long;
-- a dot in a dark rim at the bottom right is an item without an enchant. Both are made for the first gap a cell shows.

-- { corner, right, down, wide, high } in fifths of the cell's side; 0 is as thick as the edge.
local DASHES = {}
for _, corner in ipairs({ { "TOPLEFT", 1, -1 }, { "TOPRIGHT", -1, -1 }, { "BOTTOMLEFT", 1, 1 }, { "BOTTOMRIGHT", -1, 1 } }) do
    DASHES[#DASHES + 1] = { corner[1], 0, 0, 1, 0 }
    DASHES[#DASHES + 1] = { corner[1], 0, 0, 0, 1 }
end
DASHES[#DASHES + 1], DASHES[#DASHES + 2] = { "TOPLEFT", 2, 0, 1, 0 }, { "BOTTOMLEFT", 2, 0, 1, 0 }
DASHES[#DASHES + 1], DASHES[#DASHES + 2] = { "TOPLEFT", 0, -2, 0, 1 }, { "TOPRIGHT", 0, -2, 0, 1 }

local function paintDashes(b, on)
    if on and not b.dashes then
        b.dashes = {}
        for i in ipairs(DASHES) do b.dashes[i] = b:CreateTexture(nil, "ARTWORK") end
    end
    local fifth = on and b:GetWidth() / 5
    local moved = on and b.fifth ~= fifth
    if moved then b.fifth = fifth end
    for i, tex in ipairs(b.dashes or {}) do
        if moved then
            local d = DASHES[i]
            tex:ClearAllPoints()
            tex:SetPoint(d[1], b, d[1], d[2] * fifth, d[3] * fifth)
            tex:SetSize(d[4] == 0 and CELL_EDGE or fifth, d[5] == 0 and CELL_EDGE or fifth)
        end
        if on then fill(tex, "sem.bad") else tex:Hide() end
    end
end

local function newDisc(b, size, inset, layer)
    local tex = b:CreateTexture(nil, "OVERLAY", nil, layer)
    tex:SetTexture(ROUND)
    tex:SetSize(size, size)
    tex:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -inset, inset)
    return tex
end

local function paintDot(b, on)
    if on and not b.dot then
        b.rim = newDisc(b, DOT + 2 * DOT_RIM, 1, 1)
        b.dot = newDisc(b, DOT, 1 + DOT_RIM, 2)
    end
    if not b.dot then return end
    b.rim:SetShown(on)
    b.dot:SetShown(on)
    if on then
        b.rim:SetVertexColor(NS.SkinColor("win.bg"))
        b.dot:SetVertexColor(NS.SkinColor("sem.warn"))
    end
end

--- Paint one of the model's gear slots on `b`, which has its size.
--- @param b table
--- @param cell table { slot, state, link, gap }
function CV.PaintGearCell(b, cell)
    b.slot, b.state, b.link, b.gap = cell.slot, cell.state, cell.link, cell.gap
    local r, g, bl
    if cell.link then
        NS.SetIcon(b.icon, NS.Compat.ItemIcon(cell.link) or NS.Icon("info"))
        r, g, bl = CV.LinkColor(cell.link)
    end
    b.icon:SetShown(cell.link ~= nil)
    fill(b.back, "win.bg")
    paintDashes(b, cell.gap == "empty")
    paintDot(b, cell.gap == "bare")
    if cell.gap == "empty" then
        b.edge:Hide()
    elseif r then
        b.edge:Show()
        b.edge:SetColorTexture(r, g, bl)
    else
        fill(b.edge, cell.link and "text.muted" or "panel.border")
    end
    b.mark:SetShown(SLOT_MARK[cell.state] ~= nil)
    b.mark:SetText(SLOT_MARK[cell.state] or "")
    b:Show()
end

-- The grid of `n` slots in `lines` rows `width` wide: its height with the title, a cell's size, the slots in a row.
local function gearGrid(n, width, lines)
    local perRow = math.ceil(n / lines)
    local size = math.floor((width - 2 * PAD - (perRow - 1) * CELL_GAP) / perRow)
    size = math.max(8, math.min(CELL_MAX, size))
    return TITLE + 2 + lines * (size + CELL_GAP) + 4, size, perRow
end

--- The height of the gear section on one line, `width` wide.
--- @param width number
--- @return number
function CV.GearHeight(width) return (gearGrid(#NS.Inspect.GEAR_SLOTS, width, 1)) end

--- "1 empty · 3 not enchanted" for the model's `gaps`.
--- @param gaps table
--- @return string
function CV.GapWords(gaps)
    local words = {}
    if gaps.empty > 0 then words[1] = L["%d empty"]:format(gaps.empty) end
    if gaps.bare > 0 then words[#words + 1] = L["%d not enchanted"]:format(gaps.bare) end
    return table.concat(words, " · ")
end

-- The slots of `s` with the gap `kind`, by name.
local function gapSlots(s, kind)
    local names = {}
    for _, cell in ipairs(s.slots) do if cell.gap == kind then names[#names + 1] = CV.SlotName(cell.slot) end end
    return table.concat(names, ", ")
end

--- What is missing in the gear section `s`, by slot, and what else is known of the read: a tooltip's lines.
--- @param s table
--- @return table
function CV.GapTip(s)
    local Fact, some = NS.Tip.Fact, s.pending > 0
    return NS.Tip.List(Fact(L["Empty"], gapSlots(s, "empty")), Fact(L["Not enchanted"], gapSlots(s, "bare")),
        Fact(L["Slots read"], some and L["%d of %d"]:format(s.loaded, #s.slots) or nil), Fact(L["Inspected"], s.age))
end

-- The heading's words beside See gear: the age of the inspect, how many slots are read while some are not, and the gaps before
-- them. On the narrow card the gaps stand alone; their tooltip has the slots and the rest.
local function paintGearHeading(sec, s, narrow)
    local age, some = s.age or "", s.pending > 0
    local rest = some and L["%d of %d slots · inspected %s"]:format(s.loaded, #s.slots, age) or L["inspected %s"]:format(age)
    sec.gapTip:Show()
    sec.gapTip.tip = CV.GapTip(s)
    if not s.gaps then return sec.aside:SetText(rest) end
    local gaps = CV.Tinted("sem.warn", CV.GapWords(s.gaps))
    sec.aside:SetText(narrow and gaps or gaps .. " · " .. rest)
end

--- Paint the model's gear section `s` in `lines` rows (two without it) as wide as the body lets them be.
--- @param sec table
--- @param s table|nil nil: no gear known, nothing drawn
--- @param width number
--- @param lines number|nil
--- @return number
function CV.PaintGear(sec, s, width, lines)
    if not s then return 0 end
    CV.ShowLink(sec, true)
    paintGearHeading(sec, s, (lines or 2) > 1)
    local h, size, perRow = gearGrid(#s.slots, width, lines or 2)
    for i, cell in ipairs(s.slots) do
        local b = sec.cells[i] or CV.NewGearCell(sec)
        sec.cells[i] = b
        local col, row = (i - 1) % perRow, math.floor((i - 1) / perRow)
        b:SetSize(size, size)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD + col * (size + CELL_GAP), -(TITLE + 2 + row * (size + CELL_GAP)))
        CV.PaintGearCell(b, cell)
    end
    return h
end

--- Say on `sec`'s right how long ago its data was read, when it is older than the gear (the model's `age`).
--- @param sec table
--- @param s table
function CV.PaintAge(sec, s)
    CV.PaintAside(sec, s.age and L["inspected %s"]:format(s.age), s.age and { NS.Tip.Fact(L["Inspected"], s.age), L["Read by an earlier inspect than the gear."] })
end

--- How long ago something was read, on a window's foot, with its tooltip.
--- @param fs table a font string given CV.Hover
--- @param age string|nil
function CV.PaintFoot(fs, age)
    fs:SetText(age and L["inspected %s"]:format(age) or "")
    fs.over.tip = age and { NS.Tip.Fact(L["Inspected"], age), L["The figures are as they were then."] } or nil
end

-- ── the talents ─────────────────────────────────────────────────────────────────────────────

--- The talents section: a row a tree in `rows`, `head`, the line over them with `copy`, the loadout string's
--- button, only where there is one to copy, and See talents.
--- @param parent table
--- @param onCopy function called at a click on Copy
--- @param onOpen function called at a click on See talents, where the game does not open the build itself (modules/TalentLink.lua)
--- @return table
function CV.BuildTalents(parent, onCopy, onOpen)
    local sec = CV.BuildSection(parent, L["Talents"])
    CV.AddLink(sec, L["See talents"], L["Every talent they took, in a window of its own"], onOpen)
    sec.rows = {}
    sec.head = CreateFrame("Frame", nil, sec)
    sec.head:SetHeight(HEAD_H)
    sec.head:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, -TITLE)
    sec.head.text = CV.Text(sec.head, "GameFontNormal", "text.muted")
    sec.head.text:SetPoint("LEFT", sec.head, "LEFT", 0, 0)
    sec.head.text:SetPoint("RIGHT", sec.head, "RIGHT", 0, 0)
    sec.head.text:SetText(L["Talent loadout"])
    NS.Tip.Attach(sec.head, function(self) return self.tip end)
    sec.copy = NS.UI.Button(sec, COPY_W, L["Copy"], onCopy,
        { height = HEAD_H - 2, tip = L["Copy the talent loadout string, to import it in the talent window"] })
    sec.copy:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -PAD, -TITLE - 1)
    return sec
end

-- ── a row with a bar: a talent tree, a profession ───────────────────────────────────────────

local function newBar(sec)
    local r = CreateFrame("Frame", nil, sec)
    r:SetHeight(BAR_ROW)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(BAR_ICON, BAR_ICON)
    r.icon:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -ICON_TOP)
    r.name, r.points = CV.Text(r), CV.Text(r, nil, "text.heading")
    r.points:SetJustifyH("RIGHT")
    r.track, r.fill = r:CreateTexture(nil, "BACKGROUND"), r:CreateTexture(nil, "ARTWORK")
    r.fill:SetPoint("TOPLEFT", r.track, "TOPLEFT", 0, 0)
    NS.UI.KeepPixels(r, r.track, BAR_H)
    NS.UI.KeepPixels(r, r.fill, BAR_H)
    NS.Tip.Attach(r, function(self) return self.tip end)
    return r
end

-- The bar under the words, `x` in, `room` wide and `h` high: `e.share` of it full. None without a share.
local function paintShare(r, e, x, room, h)
    r.track:SetShown(e.share ~= nil)
    r.fill:SetShown(e.share ~= nil and e.share > 0)
    if not e.share then return end
    r.track:ClearAllPoints()
    r.track:SetPoint("BOTTOMLEFT", r, "TOPLEFT", x, -ICON_TOP - BAR_ICON)
    r.track:SetSize(room, h)
    r.fill:SetHeight(h)
    fill(r.track, "divider")
    if e.share > 0 then
        fill(r.fill, "text.accent")
        r.fill:SetWidth(math.max(1, room * e.share))
    end
end

-- One row, `y` down its section and `width` wide, its words `x` in (past the icons, when any row has one).
local function paintBar(r, e, x, y, width, valueW, barH)
    r.tip = e.tip
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", r:GetParent(), "TOPLEFT", PAD, -y)
    r:SetWidth(width)
    r.icon:SetShown(e.icon ~= nil)
    if e.icon then NS.SetIcon(r.icon, e.icon) end
    r.name:ClearAllPoints()
    r.name:SetPoint("TOPLEFT", r, "TOPLEFT", x, capInset(r.name, 10) - ICON_TOP)
    r.points:ClearAllPoints()
    r.points:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, capInset(r.points, 10) - ICON_TOP)
    r.name:SetWidth(math.max(1, width - x - valueW - 4))
    r.name:SetText(e.note and e.name .. " " .. CV.Tinted("text.muted", e.note) or e.name)
    r.points:SetWidth(valueW)
    r.points:SetText(e.value or tostring(e.points))
    paintShare(r, e, x, width - x, barH)
    r:Show()
end

--- The height of a section with `n` rows of bars from `top` down.
--- @param n number
--- @param top number
--- @return number
function CV.BarsHeight(n, top) return top + n * BAR_ROW + 6 end

--- Where the talents' rows start under their section's top: `loadout`, with the line that copies the string over them.
--- @param loadout boolean
--- @return number
function CV.TreesTop(loadout) return TITLE + (loadout and HEAD_H or 0) end

--- Fill `sec` from `top` down with a row for each of `list`: { name, note?, value or points, icon?, tip?, share?
--- (0 to 1, its bar) }. `valueW` is kept for the value. Answers the section's height.
--- @param sec table
--- @param list table[]
--- @param top number
--- @param width number
--- @param valueW number
--- @return number
function CV.PaintBars(sec, list, top, width, valueW)
    local x, barH = 0, NS.UI.WholePixels(sec, BAR_H)   -- read once: it asks the client
    sec.rows = sec.rows or {}
    for _, e in ipairs(list) do if e.icon then x = BAR_ICON + 6 end end
    for i, e in ipairs(list) do
        sec.rows[i] = sec.rows[i] or newBar(sec)
        paintBar(sec.rows[i], e, x, top + (i - 1) * BAR_ROW, width - 2 * PAD, valueW, barH)
    end
    for i = #list + 1, #sec.rows do sec.rows[i]:Hide() end
    return CV.BarsHeight(#list, top)
end

--- Paint the model's professions `s`: a row each (see CardData's skillRow).
--- @param sec table
--- @param s table
--- @param width number
--- @return number
function CV.PaintProfessions(sec, s, width)
    CV.PaintAge(sec, s)
    return CV.PaintBars(sec, s.rows, TITLE, width, SKILL_W)
end

--- Paint the model's talents section `s`: a row a tree, under the loadout string's Copy where there is one.
--- @param sec table
--- @param s table|nil
--- @param width number
--- @return number
function CV.PaintTalents(sec, s, width)
    if not s then return 0 end
    CV.PaintAge(sec, s)
    CV.ShowLink(sec, s.open == true)
    NS.TalentLink.Paint(sec, s.open == true, s.build)
    sec.copy:SetShown(s.loadout)
    sec.head:SetShown(s.loadout)
    sec.head:SetWidth(width - 2 * PAD - COPY_W - 4)
    sec.head.tip = s.tip
    return CV.PaintBars(sec, s.trees, CV.TreesTop(s.loadout), width, POINTS_W)
end

-- ── the whereabouts ─────────────────────────────────────────────────────────────────────────

--- @param parent table
--- @return table
function CV.BuildWhereabouts(parent, onClick)
    local sec = CV.BuildSection(parent, L["Whereabouts"])
    CV.AddLink(sec, L["See all"], L["Every sighting kept, with time and place"], onClick)
    return sec
end

--- Paint the model's whereabouts section `s`.
--- @param sec table
--- @param s table|nil
--- @param width number
--- @return number
function CV.PaintWhereabouts(sec, s, width)
    if not s then return 0 end
    CV.ShowLink(sec, s.seen)
    return CV.PaintLines(sec, {
        { L["Last in"], s.last }, { L["Often in"], s.zones }, { L["Leveling"], s.pace },
        { L["Guilds"], s.guilds, tip = s.guildsTip }, { "", s.left, tip = s.guildsTip, token = "text.muted" },
    }, KEY_W, width)
end

-- ── the note ────────────────────────────────────────────────────────────────────────────────

local notes = setmetatable({}, { __mode = "k" })   -- every note part built (the window card's, the popup's, the party summary's rows')

-- Store `text`, unless another history came under the box since it was painted.
local function saveNote(part, text)
    if not part.slot or part.slot ~= Drafts.Slot(part.key) then return false end
    return NS.Store.SetNote(part.key, text)
end

-- Bind the box to its person and the note stored for them.
local function rebind(part)
    local p = part.key and NS.Store.Person(part.key)
    NS.BindSaveBox(part.box, part.slot, p and p.note or "")
end

--- The note's section, its text box in `box`.
--- @param parent table
--- @return table
function CV.BuildNote(parent)
    local sec = CV.BuildSection(parent, L["Your note"])
    CV.AddNoteBox(sec, TITLE + 2)
    return sec
end

--- Give `sec` the note's save box (`sec.box`), `y` under its top, that PaintNote binds and LeaveNote leaves.
--- @param sec table
--- @param y number
function CV.AddNoteBox(sec, y)
    local box = NS.MakeSaveBox(sec, { hint = L["Add a note"], maxLetters = 200, drafts = Drafts.notes,
        onSave = function(text) return saveNote(sec, text) end,
        onState = function() NS.PartySummary.DraftsChanged() end })
    box:SetPoint("TOPLEFT", sec, "TOPLEFT", PAD, -y)
    box:SetPoint("TOPRIGHT", sec, "TOPRIGHT", -PAD, -y)
    NS.Tip.Attach(box, L["Your own note on this player. Enter or Save stores it, Escape puts the last one back."])
    sec.box, sec.Rebind = box, rebind
    CV.Mirror(notes, sec)
end

--- The note is being left (the card or the popup closes): its box lets go of the keys. What is typed stays, unsaved.
--- @param sec table
function CV.LeaveNote(sec) sec.box:ClearFocus() end

--- The store is about to read another history (test mode and the simulator, starting and ending): every box lets go of
--- the keys. With `forGood` the one in view never comes back, and what was typed over it goes too.
--- @param forGood boolean|nil
function CV.LeaveWorld(forGood)
    for sec in pairs(notes) do CV.LeaveNote(sec) end
    NS.PartySummary.LeaveWorld()
    if forGood then Drafts.DropWorld() end
end

--- Forget what was typed about `key` and not saved (Forget player).
--- @param key string
function CV.DropDrafts(key)
    Drafts.Drop(key)
    local slot = Drafts.Slot(key)
    for sec in pairs(notes) do
        if sec.slot == slot then sec:Rebind() end
    end
end

--- Paint `key`'s stored note `text`, or what is typed for them and not saved.
--- @param sec table
--- @param key string
--- @param text string
--- @return number
function CV.PaintNote(sec, key, text)
    sec.key, sec.slot = key, Drafts.Slot(key)
    NS.BindSaveBox(sec.box, sec.slot, text)
    return TITLE + 2 + BOX_H + 6
end
