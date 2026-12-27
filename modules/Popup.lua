local _, NS = ...
-- modules/Popup.lua — NS.Popup, the full card (BW-POPUP, spec §5; the look:
-- docs/superpowers/specs/2026-12-26-ux-redesign-mockups.html): a small standalone window for a quick
-- look, opened by the hooks (modules/Hooks.lua: a shift-clicked name in chat, the Better Who entry on
-- the player menus, Retail's applicant look-up button) and by the window card's Pop out. It shows the window
-- card's own sections (modules/CardSections.lua over modules/CardData.lua's model); its
-- buttons are Open in History (which shows the player on the main window's History tab and closes the popup), Whisper,
-- Invite, Rescan and More. The height follows what is there, up to the
-- screen's: a taller card scrolls under its header with the mouse wheel.
--
-- TWO COLUMNS. The card is P.WIDE wide, the gear on one line across it and the other sections two abreast under it,
-- each in a place of its own once the player is inspected (modules/CardSections.lua, THE ROWS); a stranger's is
-- P.WIDTH, one column (CS.IsWide). One that grows while it is open, wide as the first sighting lands or tall as the
-- inspect opens the places, is placed again so that it stays on the screen (NS.Place); one that shrinks stays where
-- it stands.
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
-- it with the window's (Popup.ResetPosition). NS.Place (core/Place.lua) reads and applies it.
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
-- repaints an open popup, and so does NS.MSG.FACTS_READY (the counts over everyone are there, or you are in another
-- place, modules/PersonFacts.lua); a closed one is not painted. A skin switch repaints it too.
--
-- TEST MODE AND A SIMULATION. The same strips the Better Who window has stand under the title bar
-- (NS.Window.AddStrips): the people shown then are made up, and a real one reads as never seen.
--
-- LOAD ORDER. After core/UI.lua, modules/CardSections.lua, modules/CardView.lua and modules/CardData.lua, its file-scope
-- upvalues, and core/Bus.lua (NS.MSG, NS.NewBusTarget), which it makes its bus
-- target from at FILE SCOPE.

NS.Popup = NS.Popup or {}
local Popup = NS.Popup
local L, C = NS.L, NS.Constants
local CD, CV, CS = NS.CardData, NS.CardView, NS.CardSections
local P = C.POPUP
local MARGIN, BODY_MIN = 20, 160   -- kept free above and under a scrolling popup; the least the part that scrolls is cut to
local SHORT_FORM = { invite = true }   -- the actions a stranger's popup leaves out

local frame, shownKey   -- built on the first Show; the person it shows
local shownHeight, shownWidth = 0, P.WIDTH   -- the last paint's
local shownShape = 0    -- the last paint's too: 0 a stranger's, 1 wide, 2 wide with every block's place open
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

local spot   -- NS.Place's, made with the frame

-- ── the frame ───────────────────────────────────────────────────────────────────────────────

local titleHeight = NS.UI.TitleHeight

local function buildTitle(f)
    spot = NS.Place.New(f, P.WIDTH, function()
        local p = NS.db and NS.db.profile.popup
        return type(p) == "table" and p.point or nil
    end, function(point) NS.db.profile.popup = { point = point } end)
    NS.UI.TitleBar(f, { close = function() Popup.Hide() end, repaint = function() paint() end, dropped = spot.Save })
    f.title:SetText(C.BRAND_SHORT)
end

local function openInHistory(key)
    Popup.Hide()
    NS.MainWindow.ShowCard(key, "history")
end

local function buildBody(f)
    local body = CreateFrame("Frame", nil, f)
    body:SetPoint("TOPLEFT", f.top, "TOPLEFT", 0, 0)
    body:SetPoint("TOPRIGHT", f.top, "TOPRIGHT", 0, 0)
    body:SetHeight(1)
    f.body, f.scroller = body, CV.Scroller(body)
    CS.Build(f, body, { owner = Popup,
        actions = { "open", "whisper", "invite", "rescan", "more" }, shortForm = SHORT_FORM,
        key = function() return shownKey end, onOpen = openInHistory })
    f.note, f.actions = f.sections.note, f.sections.actions
end

local function build()
    local f = CreateFrame("Frame", P.NAME, UIParent, "BackdropTemplate")
    f:SetFrameStrata(C.LAYERS.STRATA.WINDOW)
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
        f.dragging = false
        CV.LeaveNote(f.note)
        NS.CloseMenu()
        if not f:IsShown() then NS.Modal.OwnerGone(Popup) end   -- hidden with the whole interface it is still open
    end)
    f.fader = NS.Fader(f, function() return NS.GetSetting("alpha") or 1 end)
    return f
end

-- The tallest the part that scrolls may be on this screen, under `chrome` of title bar, strip, edges and header.
local function maxBody(chrome)
    local _, h = spot.Screen()
    return h and math.max(BODY_MIN, h - 2 * MARGIN - chrome) or math.huge
end

-- Paint the shown person and size the popup to it.
function paint()
    Popup.__paints = Popup.__paints + 1
    local f, s = frame, frame.scroller
    local model = Popup.Model(shownKey)
    local wide, was = CS.IsWide(model), shownShape
    shownShape = wide and (model.inspected and 2 or 1) or 0
    shownWidth = wide and P.WIDE or P.WIDTH
    f:SetWidth(shownWidth)
    s.content:SetWidth(shownWidth - 2)   -- inside the window's edge
    local chrome = titleHeight() + 2 + NS.Window.ShowStrips(f)
    if f.paintedKey ~= shownKey then
        f.paintedKey = shownKey
        s:ScrollTo(0)
    end
    local whole, top = CS.Paint(f, shownKey, model, shownWidth - 2, wide)
    local view = math.min(whole, maxBody(chrome + top))
    s:EnableWheel(whole > view)
    f.body:SetHeight(top + view)
    s:SetContentHeight(whole, view)
    shownHeight = chrome + top + view
    f:SetHeight(shownHeight)
    -- kept on the screen; one being dragged is saved where it is dropped
    if shownShape > was and not f.dragging and Popup.IsShown() then spot.Apply(shownHeight, shownWidth) end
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

--- Show `key`'s full card (see the header), seen or not. Refused for no key and while stood down,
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
        spot.Apply(shownHeight, shownWidth)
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
    if Popup.IsShown() then spot.Apply(shownHeight, shownWidth) end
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
    Popup.__ev:RegisterMessage(NS.MSG.FACTS_READY, function() if Popup.IsShown() then paint() end end)
end

-- The stand-down: the popup comes down with the addon (slash-commands-§7).
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() Popup.Hide() end
