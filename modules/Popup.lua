local addonName, NS = ...
-- modules/Popup.lua — NS.Popup, the popup card (BW-POPUP, spec §5; the look:
-- docs/superpowers/specs/2026-12-26-ux-redesign-mockups.html): a small standalone window for a quick
-- look, opened by the hooks (modules/Hooks.lua: a shift-clicked name in chat, the Better Who entry on
-- the player menus, Retail's applicant look-up button). It is drawn from the full card's own pieces
-- (modules/CardView.lua over modules/CardData.lua's model, Card.BuildActions): the header, the tags, the
-- four figures, the gear, the talents on one line, the whereabouts, the note, edited in place, and Open
-- full card (which shows the full card in the main window and closes the popup), Whisper, Invite and More.
-- What is not known is left out, and the height follows what is there.
--
-- A STRANGER (RF1). A key the store has never seen still opens the popup: the name from the key and
-- the line "No /who result; never seen", the note, and the buttons but Invite. When the shift-click's
-- /who reply lands, the store's PERSON_UPDATED repaints the popup with what it recorded.
--
-- ONE popup, reused: a second Show paints the next person into the same frame where it stands.
--
-- ITS PLACE. A closed popup opens at the screen's center until it is dragged by its title bar, then
-- where it was last dropped, across sessions: `profile.popup.point` = { "TOPLEFT", "BOTTOMLEFT", x, y },
-- in the popup's own scale. This file is its named owner and only writer (architecture-§5), as
-- modules/Window.lua is of the window's; it has no default, and Master controls' Reset position clears
-- it with the window's (Popup.ResetPosition). It hangs from its top, so a taller person
-- grows it downward. A place off a now smaller screen is moved onto the screen as it opens, never in
-- storage.
--
-- THE INSPECT. Each opening (a closed popup shown, or another person in an open one) asks once for a
-- manual inspect when the person is a unit the client can inspect now (Card.UnitFor), so the gear is
-- fresh by the time it is read.
--
-- THE MARKS (standalone-windows, *Title-bar controls*). The popup opens on its own from Blizzard's
-- chat and unit menus, not from a control on a Better Who window, so it is not a companion window:
-- it carries settings and close, no lock and no minimize (the popup carve-out). The title reads the bare
-- name (BRAND_SHORT); the person's name heads the card. It fades (NS.FadeShow / NS.FadeHide), Escape
-- closes it (UISpecialFrames), and the stand-down closes it with the addon.
--
-- REPAINTS. NS.MSG.PERSON_UPDATED for the shown person, or for everyone (a nil key: prune, purge),
-- repaints an open popup; a closed one is not painted. A skin switch repaints it too.
--
-- LOAD ORDER. After modules/Card.lua, modules/CardView.lua and modules/CardData.lua, read at CALL time
-- but for the file-scope upvalues, and core/Bus.lua (NS.MSG, NS.NewBusTarget), which it makes its bus
-- target from at FILE SCOPE.

NS.Popup = NS.Popup or {}
local Popup = NS.Popup
local L, C = NS.L, NS.Constants
local CD, CV = NS.CardData, NS.CardView
local P = C.POPUP
local BODY_W = P.WIDTH - 2      -- inside the window's edge
local SHORT_FORM = { invite = true }   -- the actions a stranger's popup leaves out

local frame, shownKey   -- built on the first Show; the person it shows
local shownHeight = 0   -- the last paint's height
Popup.__paints = 0      -- how many paints ran (the suites read it)

--- The popup's model for `key`: CardData's, a stranger's line saying there is no /who result.
--- @param key string
--- @return table
function Popup.Model(key)
    local m = CD.Build(key)
    if m.stranger then m.verdict.line = L["No /who result; never seen"] end
    return m
end

-- ── its place (see the header) ──────────────────────────────────────────────────────────────

-- `v` as a coordinate: a finite number that is not a secret, else nil.
local function coord(v)
    if NS.Compat.IsSecret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then
        return nil
    end
    return v
end

local function savedPlace()
    local p = NS.db and NS.db.profile.popup
    local pt = type(p) == "table" and p.point
    if type(pt) ~= "table" then return nil end
    local x, y = coord(pt[3]), coord(pt[4])
    if x and y then return x, y end
    return nil
end

-- The drop: kept from the popup's top left, and the popup hung from there.
local function savePlace()
    local x, y = coord(frame:GetLeft()), coord(frame:GetTop())
    if not (x and y and NS.db) then return end
    NS.db.profile.popup = { point = { "TOPLEFT", "BOTTOMLEFT", x, y } }
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
end

-- UIParent's size in the popup's own units (a SetPoint offset counts in those), or nil when unreadable.
local function screen()
    local w, h, s = coord(UIParent:GetWidth()), coord(UIParent:GetHeight()), coord(frame:GetScale())
    if not (w and h and s) or w <= 0 or h <= 0 or s <= 0 then return nil end
    return w / s, h / s
end

-- Place a closed popup, `height` tall.
local function place(height)
    frame:ClearAllPoints()
    local x, y = savedPlace()
    if not x then
        frame:SetPoint("TOP", UIParent, "CENTER", 0, height / 2)
        return
    end
    local w, h = screen()
    if w then
        x = math.max(0, math.min(x, w - P.WIDTH))
        y = math.min(h, math.max(y, height))   -- one taller than the screen keeps its title bar on it
    end
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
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
    bar:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        savePlace()
    end)
    f.titleBar = bar
    f.title = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("CENTER", bar, "CENTER", 0, 0)
    f.title:SetText(C.BRAND_SHORT)
    NS.Skin.TitleBar(bar, { text = f.title })
    buildMarks(f, bar)
end

local function openInMain(key)
    Popup.Hide()
    NS.MainWindow.ShowCard(key)
end

local function buildBody(f)
    local body = CreateFrame("Frame", nil, f)
    body:SetPoint("TOPLEFT", f.titleBar, "BOTTOMLEFT", 0, 0)
    body:SetPoint("TOPRIGHT", f.titleBar, "BOTTOMRIGHT", 0, 0)
    body:SetHeight(1)
    f.body = body
    f.header, f.tags, f.stats = CV.BuildHeader(body), CV.BuildTags(body), CV.BuildStats(body)
    f.gear, f.talents = CV.BuildGear(body), CV.BuildTalentLine(body)
    f.whereabouts, f.note = CV.BuildWhereabouts(body), CV.BuildNote(body)
    f.actions = NS.Card.BuildActions(body, { "open", "whisper", "invite", "more" },
        function() return shownKey end, openInMain)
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
    f:SetScript("OnHide", function()
        CV.LeaveNote(f.note)
        NS.CloseMenu()
    end)
    f.fader = NS.Fader(f, function() return NS.GetSetting("alpha") or 1 end)
    return f
end

-- Paint the shown person and size the popup to it.
local function paint()
    Popup.__paints = Popup.__paints + 1
    local f, key, m = frame, shownKey, Popup.Model(shownKey)
    local y = CV.Place(f.header, 0, CV.PaintHeader(f.header, m.verdict, BODY_W))
    y = CV.Place(f.tags, y, CV.PaintTags(f.tags, key, m.verdict.tags, BODY_W))
    y = CV.Place(f.stats, y, CV.PaintStats(f.stats, m.stats, BODY_W))
    y = CV.Place(f.gear, y, CV.PaintGear(f.gear, CD.Section(m, "gear"), BODY_W))
    y = CV.Place(f.talents, y, CV.PaintTalentLine(f.talents, CD.Section(m, "talents")))
    y = CV.Place(f.whereabouts, y, CV.PaintWhereabouts(f.whereabouts, CD.Section(m, "whereabouts"), BODY_W))
    y = CV.Place(f.note, y, CV.PaintNote(f.note, key, CD.Section(m, "note").text))
    y = CV.Place(f.actions, y, NS.Card.PaintActions(f.actions, m.stranger and SHORT_FORM or nil))
    f.body:SetHeight(y)
    shownHeight = titleHeight() + 2 + y
    f:SetHeight(shownHeight)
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
    local open, another = Popup.IsShown(), key ~= shownKey
    shownKey = key
    f:SetScale(NS.GetSetting("scale") or 1)
    paint()
    if not open then
        place(shownHeight)
        NS.FadeShow(f)
    end
    if another or not open then NS.Card.Run("inspect", key) end
    return true
end

--- Close the popup, saving a note being typed.
function Popup.Hide()
    if not frame then return end
    CV.LeaveNote(frame.note)
    NS.FadeHide(frame)
end

--- Master controls' Reset position: the saved place forgotten, an open popup back at the center.
function Popup.ResetPosition()
    if not NS.db then return end
    NS.db.profile.popup = nil
    if Popup.IsShown() then place(shownHeight) end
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
