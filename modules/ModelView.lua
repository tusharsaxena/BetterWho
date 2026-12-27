local _, NS = ...
-- modules/ModelView.lua: NS.ModelView, a model that can be turned, moved and brought nearer: the left button turns it, the
-- right one moves it, the wheel zooms, and a row of buttons does the same and puts it all back. The gear window's
-- picture has it.
--
-- THE VIEW is { turn, near, x, y }: the angle, the camera's distance as a share of its own, and how far the model stands
-- aside and up. A client puts some of it back as a model loads, so the host calls Apply after each picture. Nothing
-- is stored.
--
-- LOAD ORDER. Conventional: everything is reached at CALL time.

NS.ModelView = NS.ModelView or {}
local MV = NS.ModelView
local L = NS.L

MV.BUTTON = 22
local GAP = 4
local STEP, TURN = math.pi / 6, 0.012         -- a press of a button, and a pixel of a drag, as an angle
local ZOOM, NEAREST, FARTHEST = 1.15, 0.35, 2 -- one step of the wheel, and the ends
local UNIT, FAR_ASIDE = 130, 1.5              -- pixels of a drag to one of the model's units, and how far it goes

local function clamp(v, low, high) return math.max(low, math.min(high, v)) end

local function buttons(view, host)
    local rows = {
        { "arrow-circle-left", L["Turn left"], function() view.Turn(-STEP) end },
        { "arrow-circle-right", L["Turn right"], function() view.Turn(STEP) end },
        { "zoom-in", L["Zoom in"], function() view.Zoom(1) end },
        { "zoom-out", L["Zoom out"], function() view.Zoom(-1) end },
        { "reset", L["Reset view"], function() view.Reset() end },
    }
    local bar = CreateFrame("Frame", nil, host)
    bar:SetSize(#rows * MV.BUTTON + (#rows - 1) * GAP, MV.BUTTON)
    bar.buttons = {}
    for i, r in ipairs(rows) do
        local b = NS.UI.Button(bar, MV.BUTTON, "", r[3], { height = MV.BUTTON, icon = r[1], tip = r[2] })
        b:SetPoint("LEFT", bar, "LEFT", (i - 1) * (MV.BUTTON + GAP), 0)
        bar.buttons[i] = b
    end
    return bar
end

--- Give `model` its controls, their row of buttons in `host` (`bar`, for the host to place). Answers the view: `Apply()`,
--- `Reset()`, `Turn(angle)`, `Zoom(steps)`, `Move(x, y)` in pixels.
--- @param model table
--- @param host table
--- @return table
function MV.New(model, host)
    local view = {}
    local held, lastX, lastY   -- the button of a drag, and where the mouse was

    function view.Apply() NS.Compat.SetModelView(model, view.turn, view.near, view.x, view.y) end
    function view.Reset()
        view.turn, view.near, view.x, view.y = 0, 1, 0, 0
        view.Apply()
    end
    function view.Turn(by)
        view.turn = (view.turn + by) % (2 * math.pi)
        view.Apply()
    end
    function view.Zoom(steps)
        view.near = clamp(view.near / ZOOM ^ steps, NEAREST, FARTHEST)
        view.Apply()
    end
    function view.Move(x, y)
        local unit = view.near / UNIT   -- as many pixels whatever the zoom
        view.x = clamp(view.x + x * unit, -FAR_ASIDE, FAR_ASIDE)
        view.y = clamp(view.y + y * unit, -FAR_ASIDE, FAR_ASIDE)
        view.Apply()
    end

    local function stop()
        held = nil
        model:SetScript("OnUpdate", nil)
    end
    local function follow()
        if not NS.Compat.MouseHeld(held) then return stop() end   -- let go outside the game's window
        local x, y = NS.Compat.CursorPosition(model)
        if not x then return end
        if held == "LeftButton" then view.Turn((x - lastX) * TURN) else view.Move(x - lastX, y - lastY) end
        lastX, lastY = x, y
    end
    model:EnableMouse(true)
    model:EnableMouseWheel(true)
    model:SetScript("OnMouseDown", function(_, button)
        if held or button ~= "LeftButton" and button ~= "RightButton" then return end
        lastX, lastY = NS.Compat.CursorPosition(model)
        if not lastX then return end
        held = button
        NS.Tip.Hide(model)
        model:SetScript("OnUpdate", follow)
    end)
    model:SetScript("OnMouseUp", function(_, button) if button == held then stop() end end)
    model:HookScript("OnHide", stop)
    model:SetScript("OnMouseWheel", function(_, delta) view.Zoom(delta) end)
    view.turn, view.near, view.x, view.y = 0, 1, 0, 0
    view.bar = buttons(view, host)
    return view
end
