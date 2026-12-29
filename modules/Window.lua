local addonName, NS = ...
-- modules/Window.lua — NS.Window, the Better Who window's shell and the one surface every opener
-- calls (the `show` / `hide` / `toggle` verbs, the launcher's Show window entry, test mode, the key
-- binding, the Master controls), and both key bindings' buttons and labels (launcher-§6: one
-- module owns the binding globals).
--
-- THE SHELL (standalone-windows). Title bar with the bare name (BRAND_SHORT), the title-bar marks
-- lock · minimize · settings · close (W.HeaderButtons), the test strip and the sim strip docked
-- under the title bar (preview-mode), a footer (W.Footer) with the resize grip in its corner
-- (Core.MakeResizable, hidden while locked), the fold to the title bar (W.Fold, with the mode
-- marker), the fade (W.Fader) and Escape (UISpecialFrames). The body is modules/MainWindow.lua's: the
-- tabs (Search · Guilds · History · Insights) and the two panes, built into this frame by
-- NS.MainWindow.Build and painted by NS.MainWindow.Paint, hung from `f.top`, which follows the strips.
--
-- THE BINDINGS (Bindings.xml, in this addon's category): Show window,
-- `CLICK BetterWhoToggleWindow:LeftButton`, one toggle per press, W.Toggle, the handler the
-- `toggle` verb and the launcher's Show window run. No default key. The button is plain (no secure
-- template), hidden, and named for good: the client stores the player's key against the name, so a
-- rename unbinds every player's key. A press while stood down refuses on the one refusal line.
-- Look up your target, `CLICK BetterWhoLookUpTarget:LeftButton`, has the same kind of button and runs
-- NS.Hooks.LookUpTarget, which also refuses for itself.
--
-- GEOMETRY (architecture-§5's named owner): `window.point`, `window.size` and `window.minimized`
-- are written here alone, by a drag, a resize and the minimize mark; no control sets them. The size
-- the window opens at is the stored one (else the default), never under the least one
-- (C.WINDOW's MIN_W and MIN_H), cut to the screen at the window's scale; a screen too small for the least
-- size wins, and lowers the resize grip's bounds with it (fitBounds). The cut is never stored, so a
-- larger screen gets the player's size back: a resize stores the axis it moved, never under the least,
-- and leaves the other as it was. Docked beside Blizzard's Who list, an opening's width is also cut to
-- the room right of that list, for that opening alone; with less room there than the least width the
-- window opens at its own place instead.
--
-- LOAD-BEARING: creates the binding buttons and publishes NS.BINDINGS at FILE SCOPE, read by
-- settings/General.lua's Keybindings tab at FILE SCOPE (the # Modules -> # Settings order).

NS.Window = NS.Window or {}
local W = NS.Window
local L, C = NS.L, NS.Constants
local WIN = C.WINDOW
local Perf, PerfParent = NS.Perf, NS.PerfParent   -- load-time upvalues (performance-§2; core/PerfSetup.lua)

W.FRAME_NAME = WIN.NAME

local frame   -- built on the first show

-- The title bar's height: the skin's `title.height` (standalone-windows, *Window chrome geometry*),
-- else the published 30 with no skin library.
local function titleHeight()
    return tonumber(NS.Skin.Token("title.height")) or 30
end

-- The profile's window table (drag-, resize- and fold-only state).
local function geometry()
    local p = NS.db and NS.db.profile
    if not p then return {} end
    p.window = p.window or {}
    return p.window
end

local function isFolded() return geometry().minimized == true end

-- `v` as a screen coordinate: a finite number that is not a secret, else nil.
local function coord(v)
    if NS.Compat.IsSecret(v) then return nil end
    if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end

-- Pin the window by its top-left where it already is, so a fold or an expand changes the height under
-- the title bar and never moves it. Writes nothing to the profile.
local function pinTopLeft(f)
    local l, t = coord(f:GetLeft()), coord(f:GetTop())
    if not (l and t) then return end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
end

local function savePoint()
    -- A window docked beside Blizzard's Who list hangs from that frame: the drop is taken where it is
    -- on screen, and the player's place is saved from then on.
    if frame._docked then
        frame._docked = nil
        pinTopLeft(frame)
    end
    if frame._folded then
        local l, t = coord(frame:GetLeft()), coord(frame:GetTop())
        if l and t then
            geometry().point = { "TOPLEFT", "BOTTOMLEFT", l, t }
            return
        end
    end
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    if point then geometry().point = { point, relativePoint, x, y } end
end

local function applyPoint()
    frame._docked = nil
    local pt = geometry().point
    frame:ClearAllPoints()
    if type(pt) == "table" and type(pt[1]) == "string" then
        frame:SetPoint(pt[1], UIParent, pt[2] or pt[1], tonumber(pt[3]) or 0, tonumber(pt[4]) or 0)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

-- `size` cut to `screen` (UIParent's size, one axis) at the window's `scale`. A screen that cannot be
-- read cuts nothing.
local function fit(size, screen, scale)
    screen = coord(screen)
    if not screen or screen <= 0 then return size end
    return math.min(size, math.floor(screen / scale))
end

-- The window's scale, a number over zero.
local function windowScale()
    local scale = tonumber(NS.GetSetting("scale")) or 1
    return scale > 0 and scale or 1
end

-- `w` by `h` raised to the least size, then cut to the screen, which wins over it.
local function fitScreen(w, h)
    local scale = windowScale()
    return fit(math.max(WIN.MIN_W, w), UIParent:GetWidth(), scale),
        fit(math.max(WIN.MIN_H, h), UIParent:GetHeight(), scale)
end

-- The size to open at: the saved one (else the default), fitted.
local function openSize()
    local s = geometry().size
    return fitScreen(type(s) == "table" and tonumber(s[1]) or WIN.WIDTH,
        type(s) == "table" and tonumber(s[2]) or WIN.HEIGHT)
end

-- The least size the grip may drag to: the window's own, or the screen's where that is smaller, or the
-- first pull on the grip would push the window past the screen. The greatest stays the library's.
local function fitBounds()
    if not frame.resizeGrip or type(frame.GetResizeBounds) ~= "function" then return end
    local _, _, maxW, maxH = frame:GetResizeBounds()
    local w, h = fitScreen(0, 0)
    frame:SetResizeBounds(w, h, math.max(w, coord(maxW) or w), math.max(h, coord(maxH) or h))
end

local function applySize()
    local w, h = openSize()
    frame:SetSize(w, h)
    frame._opened = { w, h }
    fitBounds()
end

-- The size of a new opening: the last one may have been cut beside the Who list, and the screen may
-- have changed. A folded window takes the width alone, since its height is the fold's.
local function sizeOpening()
    if not frame._folded then return applySize() end
    local w = openSize()
    frame:SetWidth(w)
    frame._opened[1] = w
    fitBounds()
end

-- `f`'s effective scale: a plain number over zero, else nil.
local function effectiveScale(f)
    local s = coord(f:GetEffectiveScale())
    return s and s > 0 and s or nil
end

-- The room right of `anchor` in the window's own units, less the gap. Nil for an anchor not placed, or a
-- value that cannot be read.
local function roomBeside(anchor)
    local right, screen = coord(anchor:GetRight()), coord(UIParent:GetWidth())
    local from, to = effectiveScale(anchor), effectiveScale(UIParent)
    if not (right and screen and from and to) then return nil end
    return math.floor((screen - right * from / to) / windowScale()) - WIN.DOCK_GAP
end

-- Fit the window docked beside `anchor` to the room there (see GEOMETRY): cut to it, or put back at its
-- own place when the least width has no room. No room known fits as it is, and a folded window waits for
-- its expansion to be cut. Answers whether it cut.
local function fitDock(anchor)
    local room = roomBeside(anchor)
    if not room then return false end
    if room < WIN.MIN_W then
        applyPoint()
        return false
    end
    if frame._folded or room >= frame._opened[1] then return false end
    frame:SetWidth(room)
    frame._opened[1] = room
    return true
end

-- Store the size a resize ended at. An axis still at the size it opened at was not moved: its stored
-- value (else the default) stands, so a cut to the screen or beside the Who list is never kept. Neither
-- axis is stored under the least size, which a small screen can leave it at.
local function saveSize(w, h)
    local old, opened = geometry().size, frame._opened
    local stock, least, now, out = { WIN.WIDTH, WIN.HEIGHT }, { WIN.MIN_W, WIN.MIN_H }, { w, h }, {}
    for i = 1, 2 do
        if math.abs(now[i] - opened[i]) < 1 then
            out[i] = type(old) == "table" and tonumber(old[i]) or stock[i]
        else
            opened[i] = math.floor(now[i] + 0.5)
            out[i] = opened[i]
        end
        out[i] = math.max(least[i], out[i])
    end
    geometry().size = out
end

--- The header's lock mark: the same seam `lock`, `unlock` and the launcher's Locked write.
local function toggleLock()
    NS.SetByPath("locked", not NS.GetSetting("locked"))
end

-- The title-bar marks (standalone-windows, *Title-bar controls*): lock · minimize · settings · close.
-- With no library, a plain close through the one wrapper and no other mark.
local function buildMarks(f, bar)
    local hb = NS.Widgets.HeaderButtons(bar, {
        owner = addonName, frame = f, point = "RIGHT", y = 0,
        makeClose = NS.MakeCloseButton, close = function() W.Hide() end,
        settingsTip = L["Open the settings panel"],
        extras = {
            { key = "lock", icon = "lock", glyph = "L", onClick = toggleLock,
              tip = L["Lock or unlock the window"] },
        },
        minimize = { get = isFolded, onClick = function() W.ToggleFold() end },
    })
    if not hb then
        local close = NS.MakeCloseButton(bar, function() W.Hide() end)
        if close then close:SetPoint("RIGHT", bar, "RIGHT", -6, 0) end
        hb = { close = close, extras = {}, right = {}, order = { "close" } }
    end
    f.headerButtons, f.lockButton, f.closeButton, f.settingsButton = hb, hb.extras.lock, hb.close, hb.settings
    f.minimizeButton = hb.minimize
    local level = f:GetFrameLevel() + C.LAYERS.LEVEL.CHROME
    for _, e in ipairs(hb.right or {}) do e.frame:SetFrameLevel(level) end
end

-- ── the mode strips, this window's and the smaller ones' ────────────────────────────────────

local others = {}   -- { frame, repaint } of each window given strips by another file

-- The mode the addon is in: "sim" while a session runs, "test" in test mode, else nil.
local function mode()
    if NS.Sim and NS.Sim:IsActive() then return "sim" end
    if NS.IsTestMode() then return "test" end
    return nil
end
W.Mode = mode   -- the export dialog's strip asks it too (core/WidgetsSetup.lua)

-- One mode strip (preview-mode, *Where the strip sits*): docked by the library directly under the
-- title bar, full width, born hidden; ShowStrips shows the mode's one.
-- `tip` says what its right-click menu holds.
local function buildStrip(f, bar, kind, text, tip, placeTop)
    local strip = NS.Widgets.TestStrip(f, {
        kind = kind, text = text, owner = addonName, icon = NS.Icon("info"),
        onEnd = kind == "test" and function() NS.ToggleTestMode() end or nil,
        sim = kind == "sim" and NS.Sim or nil,
        dock = "title", titleBar = bar, window = f,
        onOffset = function(offset) placeTop(offset) end,
    })
    if strip then
        strip:SetFrameLevel(f:GetFrameLevel() + C.LAYERS.LEVEL.OVERLAY)
        NS.Tip.Attach(strip, tip, nil, "chrome")
        strip:Hide()
    end
    return strip
end

--- Give the window `f` its two mode strips under its title bar `bar` (`f.strip`, `f.simStrip`), and `f.top`,
--- where its body starts: directly under the title bar, or under a strip while one shows. Every body anchor
--- hangs from it. `repaint` is another file's window's: it runs when the mode changes while that window is
--- open, and calls ShowStrips.
--- @param f table
--- @param bar table
--- @param repaint function|nil
function W.AddStrips(f, bar, repaint)
    f.top = CreateFrame("Frame", nil, f)
    f.top:SetHeight(1)
    function f.placeTop(offset)
        offset = offset or 0
        if f.topOffset == offset then return end
        f.topOffset = offset
        f.top:ClearAllPoints()
        f.top:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -offset)
        f.top:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -offset)
    end
    f.placeTop(0)
    f.strip = buildStrip(f, bar, "test", L["Test mode: the window shows sample players. Nothing is saved."],
        L["Right-click to end test mode."], f.placeTop)
    f.simStrip = buildStrip(f, bar, "sim", L["Sim mode: the window shows a simulated session. Nothing is saved."],
        L["Right-click to end the simulation, play its next step or start it over."], f.placeTop)
    if repaint then others[#others + 1] = { frame = f, repaint = repaint } end
end

--- Show the strip of the mode the addon is in on `f` (one marker per mode on screen, preview-mode) and set
--- its body under it. Answers the height the strip takes, 0 with none.
--- @param f table a window AddStrips was called for
--- @return number
function W.ShowStrips(f)
    local m, offset = mode(), 0
    f.modeShown = m
    if f.strip then f.strip:SetShown(m == "test") end
    if f.simStrip then f.simStrip:SetShown(m == "sim") end
    local strip = m == "test" and f.strip or m == "sim" and f.simStrip
    if strip then offset = strip:BodyOffset() end
    f.placeTop(offset)   -- a strip hidden with its window tells no offset
    return offset
end

local function buildTitle(f)
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    bar:SetHeight(titleHeight())
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    -- A locked window does not move (the `locked` setting, the lock mark, the `lock` verb).
    bar:SetScript("OnDragStart", function()
        if NS.GetSetting("locked") == true then return end
        f:StartMoving()
    end)
    bar:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        savePoint()
    end)
    f.titleBar = bar
    f.title = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("CENTER", bar, "CENTER", 0, 0)
    f.title:SetText(C.BRAND_SHORT)
    NS.Skin.TitleBar(bar, { text = f.title })
    buildMarks(f, bar)
    W.AddStrips(f, bar)
end

local function buildFooter(f)
    f.foot = NS.MakeFooter(f, { grip = true }) or NS.BareFooter(f)
end

local function makeResizable(f)
    NS.MakeResizable(f, {
        minWidth = WIN.MIN_W, minHeight = WIN.MIN_H, owner = addonName,
        -- A locked window hides its grip and refuses a press (standalone-windows, *Locking*): the same
        -- `locked` setting the title-bar drag reads. applyLook syncs it on every lock route.
        isLocked = function() return NS.GetSetting("locked") == true end,
        gripParent = f.foot,
        -- The size and the anchor are saved once, on the grip's mouse-up (standalone-windows, *Resizing*).
        onResizeStop = function(w, h)
            if frame._folded then return end
            if type(w) == "number" and type(h) == "number" and w > 0 and h > 0 then
                saveSize(w, h)
            end
            savePoint()
            W.Render()
        end,
    })
    fitBounds()
    if f.resizeGrip then NS.Tip.Attach(f.resizeGrip, L["Drag to resize the window."], nil, "chrome") end
end

local function opacity() return NS.GetSetting("alpha") or 1 end

-- The Master controls' look: the stored scale, opacity and lock (the lock mark's art and the grip
-- follow it). The opacity is the fader's resting alpha.
local function applyLook()
    frame:SetScale(NS.GetSetting("scale") or 1)
    NS.UI.FitRules()
    if frame.fader then frame.fader:SetRestingAlpha(opacity()) else frame:SetAlpha(opacity()) end
    local locked = NS.GetSetting("locked") == true
    frame:SetMovable(not locked)
    local grip = frame.resizeGrip
    if grip and grip.Sync then grip:Sync() end
    local lock = frame.lockButton
    local face = locked and "lock" or "unlock"
    if lock and type(lock.SetArt) == "function" then
        lock:SetArt(face)
    elseif lock and lock.icon then
        lock.icon:SetTexture(NS.Icon(face))
    end
end

-- ── the fold (standalone-windows, *The minimize mark*) ──────────────────────────────────────

local FOLD_BODY = { "strip", "simStrip", "tabStrip", "split", "foot" }

-- The fold's `body`: one object whose SetShown hides the shown parts and shows them again.
local function foldBody(f)
    local hid
    return { SetShown = function(_, on)
        if on then
            for _, part in ipairs(hid or {}) do part:Show() end
            hid = nil
            return
        end
        hid = hid or {}
        for _, key in ipairs(FOLD_BODY) do
            local part = f[key]
            if type(part) == "table" and part:IsShown() then
                hid[#hid + 1] = part
                part:Hide()
            end
        end
    end }
end

local function onFold(f, down)
    local was = f._folded == true
    f._folded = down
    if down then NS.Modal.OwnerGone(W) end   -- the card it was opened from is out of sight
    local mark = f.minimizeButton
    if was ~= down and mark and type(mark.SetMinimized) == "function" then mark:SetMinimized(down) end
    if not down and was then
        if f._docked then fitDock(f._docked) end   -- docked while folded, so not cut yet
        W.Render()
    end
end

local function buildFold(f)
    local Wd = NS.Widgets
    if type(Wd.Fold) ~= "function" then return end
    f.fold = Wd.Fold(f, {
        host = f, header = titleHeight() + 2, body = foldBody(f), grip = f.resizeGrip,
        get = function() return isFolded() end,
        set = function(_, down) geometry().minimized = down end,
        onFold = onFold,
        -- The folded title bar keeps the mode's word (preview-mode, *A minimized window keeps a marker*).
        marker = {
            mode  = function() return mode() end,
            word  = function(m) return m == "sim" and L["Sim mode"] or L["Test mode"] end,
            strips = { f.strip, f.simStrip }, owner = addonName, parent = f.titleBar,
        },
    })
end

local function layFold()
    if not frame.fold then return end
    if isFolded() then
        pinTopLeft(frame)
        frame.fold:Apply()
        return
    end
    frame.fold:Apply()
    applySize()
end

local function build()
    local f = CreateFrame("Frame", WIN.NAME, UIParent, "BackdropTemplate")
    f:SetFrameStrata(C.LAYERS.STRATA.WINDOW_PERSISTENT)
    f:SetToplevel(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:Hide()
    frame = f
    applySize()
    applyPoint()
    buildTitle(f)
    buildFooter(f)
    NS.MainWindow.Build(f)
    makeResizable(f)
    NS.ApplySkin(f)
    NS.Skin.Shell(f, { noTopBar = true })
    NS.Skin.Header(f, { bars = { f.titleBar } })
    NS.Modal.Close()   -- its name holds the last place for Escape, which this one takes
    if type(UISpecialFrames) == "table" then tinsert(UISpecialFrames, WIN.NAME) end
    -- A window closed while docked beside Blizzard's Who list opens next time where it was saved.
    f:SetScript("OnHide", function()
        NS.CloseMenu()
        if not f:IsShown() then   -- hidden with the whole interface it is still open
            NS.Debug("UI", "window closed")
            NS.Modal.OwnerGone(W)
        end
        if f._docked then applyPoint() end
    end)
    f.fader = NS.Fader(f, opacity)
    applyLook()
    buildFold(f)
    layFold()
    return f
end

-- ── the strips ──────────────────────────────────────────────────────────────────────────────

--- Show the strip of the mode the addon is in on every open window, and the folded title bar's word. The
--- export dialog's is the library's: an open one reads NS.Window.Mode again, a closed one at its next open.
function W.RefreshStrips()
    local export = NS.ExportWindow and NS.ExportWindow(true)
    local dialog = export and export:GetFrame()
    if dialog and dialog:IsShown() then export:Refresh() end
    for _, o in ipairs(others) do
        if o.frame.modeShown ~= mode() and NS.FadeShown(o.frame) then o.repaint() end
    end
    if not frame then return end
    if not frame._folded then W.ShowStrips(frame) end
    if frame.fold then frame.fold:RefreshMarker() end
end

-- ── painting ────────────────────────────────────────────────────────────────────────────────

-- One paint of the body: the tabs, the active tab's pane and the right pane (modules/MainWindow.lua).
local function paint()
    NS.MainWindow.Paint(frame)
end

--- One repaint of an open window (the perf scenarios and the suites). A no-op while it is closed.
function W.Render()
    if not frame then return end
    W.RefreshStrips()
    if frame._folded or not frame:IsShown() then return end
    local t0 = Perf.on and debugprofilestop()
    if not t0 then return paint() end
    -- the bracket's key is put back to the one it found, on an error too (performance-§3)
    local prev = PerfParent.key
    PerfParent.key = "windowRender"
    local ok, err = pcall(paint)
    PerfParent.key = prev
    Perf.Note("windowRender", debugprofilestop() - t0)
    if not ok then error(err, 0) end
end

-- ── opening and closing ─────────────────────────────────────────────────────────────────────

--- The window frame, or nil before the first show (the suites and the skin-switch test read it).
function W.Frame() return frame end

--- Whether the window is on screen: the LOGICAL state, false from the start of a fade-out.
--- @return boolean
function W.IsShown() return frame ~= nil and NS.FadeShown(frame) end

--- Show the window. Refused while stood down, through the one refusal helper.
--- @return boolean
function W.Show()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return false end
    if W.IsShown() then return true end
    if frame then sizeOpening() end
    local f = frame or build()
    NS.FadeShow(f)
    if NS.State.debug then NS.Debug("UI", "window shown (tab=%s folded=%s)", NS.MainWindow.ActiveTab(), W.IsFolded()) end
    W.Render()
    return true
end

function W.Hide()
    if not frame then return end
    NS.Modal.OwnerGone(W)
    NS.FadeHide(frame)
end

--- Open the window docked beside `anchor` (Blizzard's Who list, opened by hand: modules/WhoHook.lua),
--- its top left on the anchor's top right. The dock is never saved: a drag or a resize saves the
--- place it was dropped, and a close puts the window back at its saved place. A window already open
--- stays where it is. The width is cut to the room right of the anchor (fitDock), so the screen clamp
--- never pushes the window back over the list; a folded one is cut when it expands. With less room than
--- the least width it opens at its own saved or default place, undocked. Refused while stood down, as
--- Show is.
--- @param anchor table
--- @return boolean shown
function W.DockBeside(anchor)
    if W.IsShown() then return true end
    if not W.Show() then return false end
    if type(anchor) ~= "table" then return true end
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", anchor, "TOPRIGHT", WIN.DOCK_GAP, 0)
    frame._docked = anchor
    if fitDock(anchor) then W.Render() end
    return true
end

--- The `toggle` verb, the launcher's Show window entry (toggleWindow) and the Show window binding.
--- @return boolean shown
function W.Toggle()
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return false end
    if W.IsShown() then
        W.Hide()
        return false
    end
    return W.Show()
end

--- Re-apply the stored scale, opacity, lock, size and position, and repaint an open window.
function W.ApplySettings()
    if frame then
        applySize()
        applyPoint()
        applyLook()
        layFold()
    end
    W.Render()
end

--- The minimize mark's click: fold the window to its title bar, or expand it.
--- @return boolean
function W.ToggleFold()
    if not (frame and frame.fold) then return false end
    pinTopLeft(frame)
    return frame.fold:Toggle()
end

--- Whether the window is folded to its title bar now.
function W.IsFolded() return frame ~= nil and frame._folded == true end

--- Master controls' Reset position: the window back to the screen's center (its size is kept).
function W.ResetPosition()
    geometry().point = nil
    if frame then
        applySize()
        applyPoint()
        layFold()
    end
end

--- The stand-down: the window comes down with the addon (slash-commands-§7).
function W.StandDown() W.Hide() end

-- A skin switch repaints an open window.
if NS.Skin and NS.Skin.OnLooksChanged then NS.Skin.OnLooksChanged(function() W.Render() end) end

-- Test mode moved: the strips follow, the export dialog's too with this window closed. On the window's own bus target (architecture-§4); the bus
-- record takes it down with the addon and replays it on the stand-up (core/Bus.lua).
W.__ev = NS.NewBusTarget()
if W.__ev then W.__ev:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, function() W.RefreshStrips() W.Render() end) end

-- ---------------------------------------------------------------------------------------------
-- The key bindings (see the header). Each button is filed under its permanent name.
-- ---------------------------------------------------------------------------------------------
W.TOGGLE_BUTTON = "BetterWhoToggleWindow"
W.LOOK_UP_BUTTON = "BetterWhoLookUpTarget"
do
    BINDING_HEADER_BETTERWHO = C.BRAND
    NS.BINDINGS = {}

    -- The hidden button `name` that runs `press`, bindable as `label`. Answers it: the suites drive it by reference.
    local function bind(name, label, tooltip, press)
        local button = CreateFrame("Button", name, UIParent)
        button:RegisterForClicks("AnyDown")
        button:SetScript("OnClick", press)
        button:Hide()
        local command = ("CLICK %s:LeftButton"):format(name)
        _G["BINDING_NAME_" .. command] = label   -- luacheck: ignore 122 (the client reads it by this built name)
        NS.BINDINGS[#NS.BINDINGS + 1] = { command = command, tooltip = tooltip }
        return button
    end

    W.__toggleButton = bind(W.TOGGLE_BUTTON, L["Toggle Better Who window"], L["Shows or hides the Better Who window."],
        function() W.Toggle() end)
    W.__lookUpButton = bind(W.LOOK_UP_BUTTON, L["Look up your target"],
        L["Opens your target's full card and inspects them, as Better Who on their right-click menu does."],
        function() NS.Hooks.LookUpTarget() end)
end
