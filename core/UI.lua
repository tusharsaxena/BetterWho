local addonName, NS = ...
-- core/UI.lua — NS.UI, the small controls every tab, the card and the popup build: a push button, a
-- checkbox row and the empty right pane's line. One builder each, so a control looks and answers a
-- hover the same wherever it is drawn. Each takes its tooltip where it is made (NS.Tip).
--
-- THE BUTTON'S LOOK. Plain is the skin's Button. `primary` is the skin's own primary button, the next
-- step on its surface. `tone` "good" or "bad" (Continue, Stop) is a see-through one WHILE IT CAN BE
-- PRESSED: a thin wash of the skin's sem.good or sem.bad over the window's own ground (never the plain
-- button's fill, which is red on one skin), an edge in that color, and a label halfway between it and the
-- body text, which reads on the wash in every skin. A hover thickens the wash. Disabled, it is a plain
-- disabled button, so the tone is laid and taken off on OnEnable and OnDisable. The wash and the label are
-- painted here, over the skin's own button, and again after a skin switch (NS.SkinPaint).
--
-- AN ICON BUTTON (`icon`, a name of NS.Icon's) shows that icon in place of words, in the skin's btn.icon.
--
-- A MARK (`mark`, a name of NS.Icon's) stands beside the words, at the button's `markSide` edge, in the label's own
-- color: an arrow is a catalog icon and never typed (library-stack-§8). Without the library the words stand alone.
--
-- THE CHECKBOX is a row: a box and its label, no backdrop and no edge round them, the whole row
-- taking the click. It paints the state it is handed (`:SetChecked(on)`); the click does not turn it.
--
-- A SECTION'S LINE (UI.Rule) is one screen pixel high at any scale and wherever it stands: it is sized in pixels,
-- as it is made, shown and fitted (UI.FitRule), and drawn on the pixel grid, so it is never cut over two rows of them.
-- A talent's or a profession's bar is held to whole pixels the same way (UI.KeepPixels).
--
-- THE TITLE BAR of a small window (the full card, the windows over the cards, the party summary) is made here
-- too: the bar it is dragged by, its title, its marks and the mode strips under it.
--
-- Without the skin library the builders make the same controls unpainted (core/SkinSetup.lua's inert
-- facade).
--
-- LOAD ORDER. Conventional: every window file calls it at CALL time.

NS.UI = NS.UI or {}
local UI = NS.UI

UI.BUTTON_H = 22
UI.CHECK_H = 20
UI.CHECK_BOX = 14

local TONES = {
    good = { color = "sem.good", look = { tokens = { bg = "win.bg", border = "sem.good", text = "sem.good" } } },
    bad  = { color = "sem.bad", look = { tokens = { bg = "win.bg", border = "sem.bad", text = "sem.bad" } } },
}
UI.TONE_REST, UI.TONE_HOVER = 0.16, 0.3   -- the wash's opacity

local function label(parent, words)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetWordWrap(false)
    fs:SetText(words)
    NS.Skin.Font(fs)
    return fs
end

local function attachTip(frame, opts)
    if opts.tip then NS.Tip.Attach(frame, opts.tip, opts.tipTitle, opts.tipPlace) end
end

-- A tone's wash and label over the button the skin has just painted.
local function paintWash(b)
    local on = b:IsEnabled()
    b.wash:SetShown(on)
    local r, g, bl = NS.SkinColor(TONES[b.tone].color)
    if not (on and r) then return end
    b.wash:SetColorTexture(r, g, bl, b.hot and UI.TONE_HOVER or UI.TONE_REST)
    local tr, tg, tb = NS.SkinColor("text.body")
    if tr then b.text:SetTextColor((r + tr) / 2, (g + tg) / 2, (bl + tb) / 2) end
end

local function paintTone(b)
    NS.Skin.Button(b, b:IsEnabled() and TONES[b.tone].look or nil)
    paintWash(b)
end

local function buildTone(b, tone)
    b.tone = tone
    b.wash = b:CreateTexture(nil, "ARTWORK")
    b.wash:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    b.wash:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    NS.SkinPaint(b, paintTone)
    -- after the skin's own hooks, which color the label
    b:HookScript("OnEnter", function(self) self.hot = true paintWash(self) end)
    b:HookScript("OnLeave", function(self) self.hot = false paintWash(self) end)
    b:HookScript("OnHide", function(self) self.hot = false paintWash(self) end)
    b:HookScript("OnEnable", paintTone)
    b:HookScript("OnDisable", paintTone)
end

local ICON_PAD = 8   -- an icon button's height less its icon
local MARK_SIZE, MARK_PAD, MARK_GAP = 12, 5, 2   -- a mark, its distance from the button's edge and from the words

local function paintMark(b) b.mark:SetVertexColor(b.text:GetTextColor()) end

-- `name`'s icon at the button's `side` edge, the words in the room it leaves.
local function buildMarkBeside(b, name, side)
    local art, right = NS.Icon(name), side == "RIGHT"
    if not art then return end
    b.mark = b:CreateTexture(nil, "ARTWORK")
    b.mark:SetSize(MARK_SIZE, MARK_SIZE)
    b.mark:SetPoint(right and "RIGHT" or "LEFT", b, right and "RIGHT" or "LEFT", right and -MARK_PAD or MARK_PAD, 0)
    b.mark:SetTexture(art)
    b.text:SetPoint(right and "RIGHT" or "LEFT", b.mark, right and "LEFT" or "RIGHT", right and -MARK_GAP or MARK_GAP, 0)
    -- after the skin's own hooks, which color the label
    NS.SkinPaint(b, paintMark)
    for _, script in ipairs({ "OnEnter", "OnLeave", "OnEnable", "OnDisable" }) do b:HookScript(script, paintMark) end
end

--- A skinned push button `width` wide, its label in `b.text`.
--- @param parent table
--- @param width number
--- @param words string
--- @param onClick function onClick(b, mouseButton)
--- @param opts table|nil { height, primary, tone = "good"|"bad", icon, mark, markSide = "LEFT"|"RIGHT", tip, tipTitle, tipPlace (NS.Tip.Attach's place) }
--- @return table
function UI.Button(parent, width, words, onClick, opts)
    opts = opts or {}
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, opts.height or UI.BUTTON_H)
    b.text = label(b, words)
    b.text:SetPoint("LEFT", b, "LEFT", 4, 0)
    b.text:SetPoint("RIGHT", b, "RIGHT", -4, 0)
    b.text:SetJustifyH("CENTER")
    if opts.icon then
        local size = (opts.height or UI.BUTTON_H) - ICON_PAD
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
        b.icon:SetSize(size, size)
        b.icon:SetTexture(NS.Icon(opts.icon))
    end
    b:SetScript("OnClick", onClick)
    if TONES[opts.tone] then
        buildTone(b, opts.tone)
    else
        b.primary = opts.primary == true
        NS.Skin.Button(b, b.primary and { primary = true } or nil)
        if opts.mark then buildMarkBeside(b, opts.mark, opts.markSide) end
    end
    attachTip(b, opts)
    return b
end

--- Make a plain UI.Button the primary one of its surface, or a plain one again: for a button that is
--- the next step only some of the time (the Search tab's Search).
--- @param b table
--- @param on boolean
function UI.SetPrimary(b, on)
    on = on == true
    if b.primary == on then return end
    b.primary = on
    NS.Skin.Button(b, on and { primary = true } or nil)
    if b.mark then paintMark(b) end
end

--- A checkbox row: the box in `b.box`, its label in `b.text`, painted by `b:SetChecked(on)`.
--- @param parent table
--- @param words string
--- @param onClick function onClick(b, mouseButton)
--- @param opts table|nil { width (else the label's), height, tip, tipTitle, tipPlace }
--- @return table
function UI.Checkbox(parent, words, onClick, opts)
    opts = opts or {}
    local b = CreateFrame("Button", nil, parent)
    b.box = CreateFrame("CheckButton", nil, b)
    b.box:SetSize(UI.CHECK_BOX, UI.CHECK_BOX)
    b.box:SetPoint("LEFT", b, "LEFT", 0, 0)
    b.box:EnableMouse(false)
    NS.Skin.Checkbox(b.box)
    b.text = label(b, words)
    b.text:SetPoint("LEFT", b.box, "RIGHT", 6, 0)
    NS.Skin.Text(b.text, "text.body")
    b:SetSize(opts.width or UI.CHECK_BOX + 8 + math.ceil(b.text:GetStringWidth() or 0), opts.height or UI.CHECK_H)
    function b:SetChecked(on) self.box:SetChecked(on == true) end
    b:SetScript("OnClick", onClick)
    attachTip(b, opts)
    return b
end

local function buildMark(row)
    local m = CreateFrame("Frame", nil, row)
    m:SetAllPoints(row)
    m:EnableMouse(false)
    m:SetFrameLevel(math.max(0, row:GetFrameLevel()))
    row.pickGround = row:CreateTexture(nil, "BACKGROUND", nil, 7)
    row.pickGround:SetAllPoints(row)
    local function edge(a, b)
        local t = m:CreateTexture(nil, "OVERLAY")
        t:SetPoint(a, row, a, 0, 0)
        t:SetPoint(b, row, b, 0, 0)
        t:SetSnapToPixelGrid(true)
        return t
    end
    m.edges = { edge("TOPLEFT", "BOTTOMLEFT"), edge("TOPRIGHT", "BOTTOMRIGHT"),
        edge("TOPLEFT", "TOPRIGHT"), edge("BOTTOMLEFT", "BOTTOMRIGHT") }
    row.pickMark = m
    NS.SkinPaint(row, function()
        local r, g, b, a = NS.SkinColor("bw.rowSel")
        if r then row.pickGround:SetColorTexture(r, g, b, a or 1) end
        r, g, b = NS.SkinColor("text.accent")
        for _, t in ipairs(m.edges) do if r then t:SetColorTexture(r, g, b, 1) end end
    end)
end

-- The outline is one SCREEN pixel on every side: one UI unit draws as one or two, by the scale and by where
-- the row stands. Sized at every paint, so it follows a new scale.
local function sizeMark(row)
    local px, e = NS.PixelSize(row, 1), row.pickMark.edges
    e[1]:SetWidth(px)
    e[2]:SetWidth(px)
    e[3]:SetHeight(px)
    e[4]:SetHeight(px)
end

--- Paint a list row (NS.Skin.ListRow's stripe and hover), and the picked one apart from every other: a black
--- ground with a one-pixel accent outline, on which every class color still reads. Every list of
--- the addon paints its rows here.
--- @param row table
--- @param state table { stripe, hover, selected }
function UI.ListRow(row, state)
    local on = state.selected == true
    NS.Skin.ListRow(row, { stripe = state.stripe == true and not on, hover = state.hover == true and not on })
    if on and not row.pickMark then buildMark(row) end
    if on then sizeMark(row) end
    if row.pickMark then
        row.pickMark:SetShown(on)
        row.pickGround:SetShown(on)
    end
end

--- `units` as the nearest whole number of screen pixels on `frame`, one at least, in its units.
--- @param frame table
--- @param units number
--- @return number
function UI.WholePixels(frame, units)
    local px = NS.PixelSize(frame, 1)
    return math.max(1, math.floor(units / px + 0.5)) * px
end

local rules = setmetatable({}, { __mode = "k" })   -- each texture of UI.KeepPixels -> its height in units

--- Size a texture of UI.KeepPixels' (a UI.Rule line, a bar) for the scale its frame has now.
--- @param rule table
function UI.FitRule(rule) rule:SetHeight(UI.WholePixels(rule:GetParent(), rules[rule])) end

--- Every line and bar for a scale that was just changed under them.
function UI.FitRules() for rule in pairs(rules) do UI.FitRule(rule) end end

--- Keep `tex`, on `host`, `units` high in whole screen pixels (one for 0), now, at each show and at UI.FitRules: a
--- window over the cards is painted before it takes its scale.
--- @param host table
--- @param tex table
--- @param units number
function UI.KeepPixels(host, tex, units)
    tex:SetSnapToPixelGrid(true)
    rules[tex] = units
    UI.FitRule(tex)
    host:HookScript("OnShow", function() UI.FitRule(tex) end)
end

--- The line under a section's title on `host`, for the caller to anchor by its top.
--- @param host table
--- @return table
function UI.Rule(host)
    local rule = host:CreateTexture(nil, "ARTWORK")
    NS.Skin.Divider(rule, { token = "tab.rule" })
    UI.KeepPixels(host, rule, 0)
    return rule
end

local function titleMarks(f, bar, opts)
    local hb = NS.Widgets.HeaderButtons(bar, {
        owner = addonName, frame = f, point = "RIGHT", y = 0, companion = opts.companion,
        makeClose = NS.MakeCloseButton, close = opts.close,
        settingsTip = not opts.companion and NS.L["Open the settings panel"] or nil,
    })
    if not hb then
        local close = NS.MakeCloseButton(bar, opts.close)
        if close then close:SetPoint("RIGHT", bar, "RIGHT", -6, 0) end
        hb = { close = close, right = {} }
    end
    f.headerButtons, f.closeButton, f.settingsButton = hb, hb.close, hb.settings
    local level = f:GetFrameLevel() + NS.Constants.LAYERS.LEVEL.CHROME
    for _, e in ipairs(hb.right or {}) do e.frame:SetFrameLevel(level) end
end

--- The height of a title bar: the skin's, else the published 30.
--- @return number
function UI.TitleHeight() return tonumber(NS.Skin.Token("title.height")) or 30 end

--- Give the window `f` its title bar: `f.titleBar`, `f.title`, the marks (settings and close, the close alone
--- for a `companion`) and the mode strips with `f.top`, where its body starts (NS.Window.AddStrips).
--- @param f table
--- @param opts table { close = fn(), repaint = fn() (the mode changed), dropped = fn()|nil (after a drag),
---   companion = boolean|nil }
function UI.TitleBar(f, opts)
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    bar:SetHeight(UI.TitleHeight())
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function()
        f.dragging = true   -- a repaint leaves it under the cursor (modules/Popup.lua)
        f:StartMoving()
    end)
    bar:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        f.dragging = false
        if opts.dropped then opts.dropped() end
    end)
    f.titleBar = bar
    f.title = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("CENTER", bar, "CENTER", 0, 0)
    f.title:SetWordWrap(false)
    NS.Skin.TitleBar(bar, { text = f.title })
    titleMarks(f, bar, opts)
    NS.Window.AddStrips(f, bar, opts.repaint)
end

--- A hover over the words `fs` on `host`, for what is shown and is no control: a click goes through it, and it says nothing
--- while `fs` is empty. `fs.hover` is the frame. `text`, `title` and `place` are NS.Tip.Attach's.
--- @param host table
--- @param fs table a font string of `host`'s
--- @param text string|table|function
--- @param title string|function|nil
--- @param place string|nil
--- @return table
function UI.HoverText(host, fs, text, title, place)
    local f = CreateFrame("Frame", nil, host)
    f:SetAllPoints(fs)
    NS.Tip.Attach(f, function(self)
        local words = fs:GetText()
        if not words or words == "" then return nil end
        if type(text) == "function" then return text(self) end
        return text
    end, title, place)
    if f.SetMouseClickEnabled then f:SetMouseClickEnabled(false) end   -- after Attach, which gives it the whole mouse
    fs.hover = f
    return f
end

--- The one centered, muted line of an empty pane ("Pick a player to see their card.").
--- @param host table
--- @param words string
--- @return table the font string
function UI.PickText(host, words)
    local fs = host:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetPoint("LEFT", host, "LEFT", 24, 0)
    fs:SetPoint("RIGHT", host, "RIGHT", -24, 0)
    fs:SetJustifyH("CENTER")
    fs:SetWordWrap(true)
    fs:SetText(words)
    NS.Skin.Font(fs)
    NS.Skin.Text(fs, "text.muted")
    return fs
end
