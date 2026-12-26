local addonName, NS = ...
-- modules/Popup.lua — NS.Popup, the popup card (BW-POPUP, spec §5; the look:
-- docs/superpowers/specs/2026-12-26-ux-redesign-mockups.html): a small standalone window for a quick
-- look, opened by the hooks (modules/Hooks.lua: a shift-clicked name in chat, the Better Who entry on
-- the player menus, Retail's applicant look-up button) and by the full card's Pop out. It shows the full
-- card's own sections in the same order (modules/CardSections.lua over modules/CardData.lua's model); its
-- buttons are Open full card (which shows the full card in the main window and closes the popup), Whisper,
-- Invite and More. What is not known is left out, and the height follows what is there, up to the
-- screen's: a taller card scrolls with the mouse wheel.
--
-- A STRANGER (RF1). A key the store has never seen still opens the popup: the name from the key and
-- the line "No /who result; never seen", the stars, the note, and the buttons but Invite. When the shift-click's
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
-- TEST MODE AND A SIMULATION. The same strips the Better Who window has stand under the title bar
-- (NS.Window.AddStrips): the people shown then are made up, and a real one reads as never seen.
--
-- LOAD ORDER. After modules/CardSections.lua, modules/CardView.lua and modules/CardData.lua, its file-scope
-- upvalues, and core/Bus.lua (NS.MSG, NS.NewBusTarget), which it makes its bus
-- target from at FILE SCOPE.

NS.Popup = NS.Popup or {}
local Popup = NS.Popup
local L, C = NS.L, NS.Constants
local CD, CV, CS = NS.CardData, NS.CardView, NS.CardSections
local P = C.POPUP
local BODY_W = P.WIDTH - 2      -- inside the window's edge
local MARGIN, BODY_MIN = 20, 160   -- kept free above and under a scrolling popup; the least its body is cut to
local SHORT_FORM = { invite = true }   -- the actions a stranger's popup leaves out

local frame, shownKey   -- built on the first Show; the person it shows
local shownHeight = 0   -- the last paint's height
local paint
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
    NS.Window.AddStrips(f, bar, function() paint() end)
end

local function openInMain(key)
    Popup.Hide()
    NS.MainWindow.ShowCard(key)
end

local function buildBody(f)
    local body = CreateFrame("Frame", nil, f)
    body:SetPoint("TOPLEFT", f.top, "TOPLEFT", 0, 0)
    body:SetPoint("TOPRIGHT", f.top, "TOPRIGHT", 0, 0)
    body:SetHeight(1)
    f.body, f.scroller = body, CV.Scroller(body)
    f.scroller.content:SetWidth(BODY_W)
    CS.Build(f, f.scroller.content, { owner = Popup,
        actions = { "open", "whisper", "invite", "more" }, shortForm = SHORT_FORM,
        key = function() return shownKey end, onOpen = openInMain })
    f.note, f.actions = f.sections.note, f.sections.actions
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
    NS.Modal.Close()   -- its name holds the last place for Escape, which this one takes
    if type(UISpecialFrames) == "table" then tinsert(UISpecialFrames, P.NAME) end
    f:SetScript("OnHide", function()
        CV.LeaveNote(f.note)
        NS.CloseMenu()
        if not f:IsShown() then NS.Modal.OwnerGone(Popup) end   -- hidden with the whole interface it is still open
    end)
    f.fader = NS.Fader(f, function() return NS.GetSetting("alpha") or 1 end)
    return f
end

-- The tallest the body may be on this screen, under `chrome` of title bar, strip and edges.
local function maxBody(chrome)
    local _, h = screen()
    return h and math.max(BODY_MIN, h - 2 * MARGIN - chrome) or math.huge
end

-- Paint the shown person and size the popup to it.
function paint()
    Popup.__paints = Popup.__paints + 1
    local f, s = frame, frame.scroller
    local chrome = titleHeight() + 2 + NS.Window.ShowStrips(f)
    if f.paintedKey ~= shownKey then
        f.paintedKey = shownKey
        s:ScrollTo(0)
    end
    local whole = CS.Paint(f, shownKey, Popup.Model(shownKey), BODY_W)
    local view = math.min(whole, maxBody(chrome))
    s.scroll:EnableMouseWheel(whole > view)
    f.body:SetHeight(view)
    s:SetContentHeight(whole, view)
    shownHeight = chrome + view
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
    NS.Modal.OwnerGone(Popup)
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
