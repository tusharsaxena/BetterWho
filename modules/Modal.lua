local _, NS = ...
-- modules/Modal.lua — NS.Modal, the small windows opened over the cards for one person: every interaction
-- (modules/Interactions.lua), every kept sighting (modules/Whereabouts.lua), the gear (modules/GearWindow.lua),
-- the talents (modules/TalentWindow.lua), the statistics (modules/StatsWindow.lua).
--
-- `Modal.New{ name, title = fn(key), width, height, build = fn(frame, body), paint = fn(frame, body, key) }`
-- answers a handle `{ Open(key, owner), Close(), IsShown(), Key(), Frame() }`. The frame is built on the first Open,
-- `build` once, `paint` at each Open and each change to the person; a `paint` that answers false has nothing
-- to show, and the window does not open or closes. `body` is the room under the title bar, inside the padding.
--
-- ONE AT A TIME. Opening one closes another, and the search builder.
--
-- ITS OWNER is what the card it was opened from stands in, NS.Window or NS.Popup, and it goes with it: the
-- owner calls `Modal.OwnerGone(itself)` as it closes, and the window as it folds. The other one closing
-- leaves it. An Open that names no owner (a window's own filter) keeps the one it has.
--
-- THE LAYER (frame-layering-§1, C.LAYERS): the modal tier, over the Better Who window and the full card,
-- toplevel and clamped, dragged by its title bar; where it is dropped holds for the session. No shade: the
-- card under it stays in use. A companion window (standalone-windows): its title bar has the close alone,
-- and reads the addon's bare name, then what the window shows. Nothing in it is secure, so it opens and
-- closes in combat.
--
-- ESCAPE closes it alone. The client's walk over UISpecialFrames hides every name there at once, so while a
-- modal is open the window's, the popup's and the party summary's names stand aside there (UNDER), its own in the last one's place:
-- they are back once it hides, behind the walk that hid it. One built while a modal is open joins the list
-- already standing aside (AddUnder).
--
-- BESIDE THE GAME'S TALENTS (StandAside). The client opens a window of its own by closing the others, every name in
-- UISpecialFrames among them. So when See talents is pressed (modules/TalentLink.lua) all our names stand aside there
-- (ASIDE) until the button is up and the game's talent window is gone again: our windows stay, and Escape closes the
-- talents first. The window is looked at a few times a second, not hooked: nothing of ours is on its open or its close.
--
-- TEST MODE AND A SIMULATION: the Better Who window's strips under the title bar (NS.Window.AddStrips), the
-- frame as much taller, so `body` keeps its height.
--
-- ONE WORLD. A change to the person repaints it (NS.MSG.PERSON_UPDATED, theirs or everyone's); a person no
-- longer in the history in view (forgotten, or test mode or a simulation came or went) closes it.
--
-- LOAD ORDER. After core/BetterWho.lua (NS.STAND_DOWN), which it appends a step to at FILE SCOPE, and
-- core/Bus.lua (NS.MSG, NS.NewBusTarget), its bus target's maker; modules/Interactions.lua, modules/Whereabouts.lua,
-- modules/GearWindow.lua, modules/TalentWindow.lua and modules/StatsWindow.lua make their windows from it at FILE SCOPE.

NS.Modal = NS.Modal or {}
local Modal = NS.Modal
local C = NS.Constants

Modal.PAD = 12
local UNDER = "BetterWhoUnder:"   -- before a name standing aside in UISpecialFrames: names no frame

local ASIDE = "BetterWhoAside:"   -- and beside the game's talents
local LOOK_S = 0.2                -- between two looks at the game's talent window

local current   -- the open window's record, or nil
local repaint

-- ── Escape (see the header) ─────────────────────────────────────────────────────────────────

local aside = false   -- our names stand aside (BESIDE THE GAME'S TALENTS)

-- Every name of ours that stands in the list put aside, or with `back` those put aside given back.
local function swapAll(back)
    for i, n in ipairs(type(UISpecialFrames) == "table" and UISpecialFrames or {}) do
        if back and n:sub(1, #ASIDE) == ASIDE then
            UISpecialFrames[i] = n:sub(#ASIDE + 1)
        elseif not back and n:find("^BetterWho") and not n:find(":", 1, true) then
            UISpecialFrames[i] = ASIDE .. n
        end
    end
end

--- Give Escape our names back now, whatever is open.
function Modal.StandBack()
    if aside then swapAll(true) end
    aside = false
end

--- Put the name `to` in `from`'s place in the list, aside as the others are. In place: the client's own walk over the
--- list goes on past it.
--- @param from string
--- @param to string
function Modal.SwapEscape(from, to)
    swapAll(true)
    for i, n in ipairs(type(UISpecialFrames) == "table" and UISpecialFrames or {}) do
        if n == from then
            UISpecialFrames[i] = to
            break
        end
    end
    if aside then swapAll() end
end

local function look()
    if not aside then return end
    if NS.Compat.MouseHeld() or NS.Compat.TalentWindowShown() then
        swapAll()   -- a window of ours that opened or closed meanwhile
        NS.addon:ScheduleTimer(look, LOOK_S)
    else
        Modal.StandBack()
    end
end

--- Our windows stay open while the game opens its talents (see the header).
function Modal.StandAside()
    if aside then return end
    aside = true
    swapAll()
    NS.addon:ScheduleTimer(look, LOOK_S)
end

-- Put `name` in the list; answers the name whose place it took, nil when it took none's.
local function standIn(name)
    swapAll(true)
    local list, at = UISpecialFrames, nil
    if type(list) ~= "table" then return nil end
    for i, n in ipairs(list) do
        if n == C.WINDOW.NAME or n == C.POPUP.NAME or n == C.SUMMARY.NAME then list[i], at = UNDER .. n, i end
    end
    if not at then
        list[#list + 1] = name
        return nil
    end
    local was = list[at]:sub(#UNDER + 1)
    list[at] = name
    return was
end

local function indexOf(list, name)
    for i, n in ipairs(type(list) == "table" and list or {}) do if n == name then return i end end
    return nil
end

local function standBack(name, was)
    swapAll(true)
    local list = UISpecialFrames
    local at = indexOf(list, name)
    if not at then return end
    for i, n in ipairs(list) do
        if n:sub(1, #UNDER) == UNDER then list[i] = n:sub(#UNDER + 1) end
    end
    if was then list[at] = was else table.remove(list, at) end
end

-- ── the frame ───────────────────────────────────────────────────────────────────────────────

-- Off the screen: Escape's place given back.
local function gone(m)
    if current == m then current = nil end
    standBack(m.spec.name, m.stoodFor)
    m.stoodFor = nil
    if aside then swapAll() end
end

local function build(m)
    local spec = m.spec
    local f = CreateFrame("Frame", spec.name, UIParent, "BackdropTemplate")
    f:SetFrameStrata(C.LAYERS.STRATA.MODAL)
    f:SetToplevel(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetSize(spec.width, spec.height)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:Hide()
    NS.UI.TitleBar(f, { companion = true, close = function() m.Close() end, repaint = function() repaint() end })
    f.body = CreateFrame("Frame", nil, f)
    f.body:SetPoint("TOPLEFT", f.top, "TOPLEFT", Modal.PAD - 1, -Modal.PAD)
    f.body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -Modal.PAD, Modal.PAD)
    spec.build(f, f.body)
    NS.ApplySkin(f)
    NS.Skin.Shell(f, { noTopBar = true })
    NS.Skin.Header(f, { bars = { f.titleBar } })
    -- hidden with the whole interface (Alt-Z) it is still open
    f:SetScript("OnHide", function(self) if not self:IsShown() then gone(m) end end)
    f.fader = NS.Fader(f, function() return NS.GetSetting("alpha") or 1 end)
    m.frame = f
    return f
end

-- `room`, the screen's width or height, over what a window of `size` needs of it; nil when it cannot be read.
local function fit(room, size)
    if NS.Compat.IsSecret(room) or type(room) ~= "number" or room <= 0 then return nil end
    return room / (size + 2 * Modal.PAD)
end

-- The addon's own scale, less when a window this size would not fit the screen at it.
local function scaleFor(width, height)
    local scale = NS.GetSetting("scale") or 1
    return math.min(scale, fit(UIParent:GetWidth(), width) or scale, fit(UIParent:GetHeight(), height) or scale)
end

-- Fill the window for its person; false with nothing to show.
local function paint(m)
    local f = m.frame
    m.height = m.spec.height + NS.Window.ShowStrips(f)
    f:SetHeight(m.height)
    f.title:SetText(C.BRAND_SHORT .. " · " .. m.spec.title(m.key))
    return m.spec.paint(f, f.body, m.key) ~= false
end

-- ── the handle ──────────────────────────────────────────────────────────────────────────────

local function open(m, key, owner)
    if type(key) ~= "string" or key == "" then return false end
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return false end
    local f = m.frame or build(m)
    m.key = key
    if not paint(m) then
        NS.Debug("UI", "%s of %s: nothing to show", m.spec.name, key)
        m.Close()
        return false
    end
    NS.Debug("UI", "%s of %s opened", m.spec.name, key)
    if owner or current ~= m then m.owner = owner end
    if current ~= m then
        if current then current.Close() end
        NS.SearchBuilder.Close()   -- its name holds the window's place for Escape
        current, m.stoodFor = m, standIn(m.spec.name)
        if aside then swapAll() end
    end
    f:SetScale(scaleFor(m.spec.width, m.height))
    NS.FadeShow(f)
    f:Raise()
    NS.RaiseStaticPopups()
    return true
end

--- A window over the cards for one person (see the header).
--- @param spec table { name, title, width, height, build, paint }
--- @return table { Open(key, owner) -> boolean, Close(), IsShown() -> boolean, Key() -> string|nil,
---   Frame() -> table|nil }
function Modal.New(spec)
    local m = { spec = spec }
    function m.Open(key, owner) return open(m, key, owner) end
    function m.Close()
        if not m.IsShown() then return end
        gone(m)
        NS.FadeHide(m.frame)
    end
    function m.IsShown() return m.frame ~= nil and NS.FadeShown(m.frame) == true end
    function m.Key() return m.key end
    function m.Frame() return m.frame end
    return m
end

--- Put the window `name` in Escape's list, once, as it is built: standing aside while a modal is open.
--- @param name string
function Modal.AddUnder(name)
    if type(UISpecialFrames) == "table" then tinsert(UISpecialFrames, current and UNDER .. name or name) end
end

--- Close the open window, if any.
function Modal.Close() if current then current.Close() end end

--- *Master scale* and *Master opacity* on the open window at once. It keeps its place on the screen: the offsets it hangs
--- by count in its own scale.
function Modal.ApplySettings()
    if not current then return end
    local f, scale = current.frame, scaleFor(current.spec.width, current.height)
    local was = f:GetScale()
    local point, on, onPoint, x, y = f:GetPoint(1)
    f:SetScale(scale)
    if type(was) == "number" and type(x) == "number" and type(y) == "number" then f:SetPoint(point, on, onPoint, x * was / scale, y * was / scale) end
    NS.ApplyOpacity(f)
end

--- `owner` closed or folded: the window opened from its card goes with it (see ITS OWNER).
--- @param owner table NS.Window or NS.Popup
function Modal.OwnerGone(owner)
    if current and current.owner == owner then current.Close() end
end

function repaint()
    if current and not paint(current) then current.Close() end
end

-- A skin switch repaints it open: some of its colors are markup.
if NS.Skin and NS.Skin.OnLooksChanged then NS.Skin.OnLooksChanged(repaint) end

-- See ONE WORLD. On this file's own bus target (architecture-§4), which the bus record takes down with the
-- addon and replays on the stand-up (core/Bus.lua).
Modal.__ev = NS.NewBusTarget()
if Modal.__ev then
    Modal.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, function(_, key)
        if not current or (key ~= nil and key ~= current.key) then return end
        if NS.Store.Person(current.key) then repaint() else current.Close() end
    end)
end

-- The stand-down: it comes down with the addon (slash-commands-§7).
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = Modal.Close
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = Modal.StandBack
