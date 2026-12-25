local addonName, NS = ...
-- modules/Popup.lua — NS.Popup, the popup card (BW-POPUP, spec §5; owner-approved
-- inputs/mockups/card.html): a small standalone window for a quick look, opened by the hooks
-- (modules/Hooks.lua: a shift-clicked name in chat, the Better Who entry on the player menus, Retail's
-- applicant look-up button). It shows the verdict strip (modules/CardData.lua's, drawn by
-- modules/Card.lua's own builder), the item level with its age, first seen, the note, and
-- **Open in Better Who ▸**, which shows the full card in the main window and closes the popup.
--
-- A STRANGER (RF1). A key the store has never seen still opens the popup: the name from the key and
-- the line "No /who result; never seen", the item level, first seen and the note left out, and Open in
-- Better Who offered anyway. When the shift-click's /who reply lands, the store's PERSON_UPDATED
-- repaints the popup with what it recorded.
--
-- BUILDER'S CALLS (spec §5): ONE popup, reused: a second Show paints the next person into the same
-- frame where it stands. A closed popup opens BESIDE THE CURSOR (NS.Compat.CursorPosition; the screen
-- clamp keeps it on screen), else at the screen's center; nothing about its place is saved. A drag on
-- the title bar moves it for as long as it stays open. The note is one line, read-only (the full card
-- edits it).
--
-- THE MARKS (standalone-windows, *Title-bar controls*). The popup opens on its own from Blizzard's
-- chat and unit menus, not from a control on a Better Who window, so it is not a companion window:
-- it carries settings and close. No lock (it keeps no place to lock) and no minimize (the popup
-- carve-out). The title reads the bare name (BRAND_SHORT); the person's name heads the verdict strip.
-- It fades (NS.FadeShow / NS.FadeHide), Escape closes it (UISpecialFrames), and the stand-down closes
-- it with the addon.
--
-- REPAINTS. NS.MSG.PERSON_UPDATED for the shown person, or for everyone (a nil key: prune, purge),
-- repaints an open popup; a closed one is not painted. A skin switch repaints it too.
--
-- LOAD ORDER. After modules/Card.lua (NS.Card's verdict strip builders, read at CALL time) and
-- core/Bus.lua (NS.MSG, NS.NewBusTarget), which it makes its bus target from at FILE SCOPE.

NS.Popup = NS.Popup or {}
local Popup = NS.Popup
local L, C = NS.L, NS.Constants
local CD = NS.CardData
local P = C.POPUP

local PAD, LINE, BTN_H, KEY_W = 8, 14, 20, 70

local frame, shownKey   -- built on the first Show; the person it shows
Popup.__paints = 0      -- how many paints ran (the suites read it)

local function blank(v) return v == nil or v == "" end

--- The popup's model for `key`: { key, known, verdict (CardData's strip; a stranger's line says
--- there is no /who result), ilvl ("61 · 2 d ago"), first ("4 months ago"), note }; a missing part is
--- nil.
--- @param key string
--- @return table
function Popup.Model(key)
    local card = CD.Build(key)
    local m = { key = key, known = card.known, verdict = card.verdict }
    if not card.known then
        m.verdict.line = L["No /who result; never seen"]
        return m
    end
    local p = NS.Store.Person(key) or {}
    local now = CD.now()
    local ins = p.inspect
    if ins and type(ins.ilvl) == "number" then
        local ilvl, age = tostring(math.floor(ins.ilvl + 0.5)), CD.Age(ins.t, now)
        m.ilvl = age and (ilvl .. " · " .. age) or ilvl
    end
    m.first = CD.Age(p.firstSeen, now)
    if not blank(p.note) then m.note = p.note end
    return m
end

-- ── the frame ───────────────────────────────────────────────────────────────────────────────

local function titleHeight() return tonumber(NS.Skin.Token("title.height")) or 30 end

local function buildMarks(f, bar)
    local hb = NS.Widgets.HeaderButtons(bar, {
        owner = addonName, frame = f, point = "RIGHT", y = 0,
        makeClose = NS.MakeCloseButton, close = function() Popup.Hide() end,
        settingsTip = L["Open the settings panel"],
    })
    if not hb then
        local close = NS.MakeCloseButton(bar, function() Popup.Hide() end)
        if close then close:SetPoint("RIGHT", bar, "RIGHT", -6, 0) end
        hb = { close = close, right = {} }
    end
    f.headerButtons, f.closeButton, f.settingsButton = hb, hb.close, hb.settings
    local level = f:GetFrameLevel() + C.LAYERS.LEVEL.CHROME
    for _, e in ipairs(hb.right or {}) do e.frame:SetFrameLevel(level) end
end

local function buildTitle(f)
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    bar:SetHeight(titleHeight())
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() f:StartMoving() end)
    bar:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
    f.titleBar = bar
    f.title = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("CENTER", bar, "CENTER", 0, 0)
    f.title:SetText(C.BRAND_SHORT)
    NS.Skin.TitleBar(bar, { text = f.title })
    buildMarks(f, bar)
end

local function openInMain()
    local key = shownKey
    Popup.Hide()
    if key then NS.MainWindow.ShowCard(key) end
end

local function buildBody(f)
    local body = CreateFrame("Frame", nil, f)
    body:SetPoint("TOPLEFT", f.titleBar, "BOTTOMLEFT", 0, 0)
    body:SetPoint("TOPRIGHT", f.titleBar, "BOTTOMRIGHT", 0, 0)
    body:SetHeight(1)
    f.body = body
    NS.Card.BuildVerdict(f, body)
    f.rows = {}
    for i = 1, 2 do
        local k, v = NS.Card.Text(body, nil, "text.muted"), NS.Card.Text(body)
        k:SetWidth(KEY_W)
        f.rows[i] = { k = k, v = v }
    end
    f.noteText = NS.Card.Text(body)
    f.open = NS.Card.Button(body, 132, L["Open in Better Who ▸"], openInMain)
end

local function build()
    local f = CreateFrame("Frame", P.NAME, UIParent, "BackdropTemplate")
    f:SetFrameStrata(C.LAYERS.STRATA.POPUP)
    f:SetToplevel(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetWidth(P.WIDTH)
    f:Hide()
    frame = f
    buildTitle(f)
    buildBody(f)
    NS.ApplySkin(f)
    NS.Skin.Shell(f, { noTopBar = true })
    NS.Skin.Header(f, { bars = { f.titleBar } })
    if type(UISpecialFrames) == "table" then tinsert(UISpecialFrames, P.NAME) end
    f.fader = NS.Fader(f, function() return NS.GetSetting("alpha") or 1 end)
    return f
end

-- Lay line `row` at `y` under the strip with `label` and `value`; a nil value hides it. Answers the y after.
local function layRow(row, y, label, value)
    row.k:SetShown(value ~= nil)
    row.v:SetShown(value ~= nil)
    if value == nil then return y end
    row.k:ClearAllPoints()
    row.k:SetPoint("TOPLEFT", frame.body, "TOPLEFT", PAD, -y)
    row.v:ClearAllPoints()
    row.v:SetPoint("TOPLEFT", frame.body, "TOPLEFT", PAD + KEY_W + 4, -y)
    row.v:SetPoint("TOPRIGHT", frame.body, "TOPRIGHT", -PAD, -y)
    row.k:SetText(label)
    row.v:SetText(value)
    return y + LINE
end

local function paint()
    if not (frame and shownKey) then return end
    Popup.__paints = Popup.__paints + 1
    local m = Popup.Model(shownKey)
    local y = NS.Card.PaintVerdict(frame, m.verdict)
    y = layRow(frame.rows[1], y, L["Item level"], m.ilvl)
    y = layRow(frame.rows[2], y, L["First seen"], m.first)
    local note = frame.noteText
    note:SetShown(m.note ~= nil)
    if m.note then
        note:ClearAllPoints()
        note:SetPoint("TOPLEFT", frame.body, "TOPLEFT", PAD, -(y + 4))
        note:SetPoint("TOPRIGHT", frame.body, "TOPRIGHT", -PAD, -(y + 4))
        note:SetText(m.note)
        y = y + 4 + LINE
    end
    frame.open:ClearAllPoints()
    frame.open:SetPoint("TOPLEFT", frame.body, "TOPLEFT", PAD, -(y + 6))
    frame.open:Show()
    y = y + 6 + BTN_H + PAD
    frame.body:SetHeight(y)
    frame:SetHeight(titleHeight() + 2 + y)
end

-- Place a closed popup beside the cursor, else at the screen's center (see the header).
local function place()
    frame:ClearAllPoints()
    local x, y = NS.Compat.CursorPosition()
    if x and y then
        -- the cursor is in UIParent's units; a SetPoint offset counts in the frame's own (Scale)
        local s = frame:GetScale()
        if type(s) ~= "number" or s <= 0 then s = 1 end
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (x + P.CURSOR_X) / s, (y + P.CURSOR_Y) / s)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

-- ── opening and closing ─────────────────────────────────────────────────────────────────────

--- The popup frame, or nil before the first Show (the suites read it).
function Popup.Frame() return frame end

--- The person the popup shows (or last showed), or nil.
--- @return string|nil
function Popup.Key() return shownKey end

--- Whether the popup is on screen: the LOGICAL state, false from the start of a fade-out.
--- @return boolean
function Popup.IsShown() return frame ~= nil and NS.FadeShown(frame) end

--- Show `key`'s popup card (see the header), seen or not. Refused for no key and while stood down,
--- through the one refusal helper.
--- @param key string
--- @return boolean
function Popup.Show(key)
    if type(key) ~= "string" or key == "" then return false end
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return false end
    local f = frame or build()
    shownKey = key
    f:SetScale(NS.GetSetting("scale") or 1)
    if not Popup.IsShown() then
        place()
        NS.FadeShow(f)
    end
    paint()
    return true
end

function Popup.Hide()
    if frame then NS.FadeHide(frame) end
end

-- A skin switch repaints an open popup.
if NS.Skin and NS.Skin.OnLooksChanged then
    NS.Skin.OnLooksChanged(function() if Popup.IsShown() then paint() end end)
end

-- The shown person changed (or many people did): repaint (see the header). On the popup's own bus
-- target, which the bus record takes down with the addon and replays on the stand-up (core/Bus.lua).
Popup.__ev = NS.NewBusTarget()
if Popup.__ev then
    Popup.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, function(_, key)
        if Popup.IsShown() and (key == nil or key == shownKey) then paint() end
    end)
end

-- The stand-down: the popup comes down with the addon (slash-commands-§7).
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() Popup.Hide() end
