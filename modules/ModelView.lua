local _, NS = ...
-- modules/ModelView.lua: NS.ModelView, a model that can be turned, moved and brought nearer: the left button turns it, the
-- right one moves it, the wheel zooms, and a row of buttons does the same and puts it all back. The gear window's
-- picture has it.
--
-- THE BUTTONS are drawn with the game's own art, as its character window has them, in its order (the owner's ruling of
-- 2026-12-27, a documented deviation).
--
-- THE VIEW is { turn, near, x, y }: the angle, the camera's distance as a share of its own, and how far the model stands
-- aside and up. A client puts some of it back as a model loads, so the host calls Apply after each picture. Nothing
-- is stored.
--
-- LOAD ORDER. Conventional: everything is reached at CALL time.

NS.ModelView = NS.ModelView or {}
local MV = NS.ModelView
local L = NS.L

MV.BUTTON = 32
local ICON, LAP, DIM = 16, 6, 0.5             -- the character window's: a mark, how far two buttons lap, a row not pointed at
local STEP, TURN = math.pi / 6, 0.012         -- a press of a button, and a pixel of a drag, as an angle
local ZOOM, NEAREST, FARTHEST = 1.15, 0.35, 2 -- one step of the wheel, and the ends
local UNIT, FAR_ASIDE = 130, 1.5              -- pixels of a drag to one of the model's units, and how far it goes

local function clamp(v, low, high) return math.max(low, math.min(high, v)) end

-- The game's own button of its character window (its ModelSceneControlButtonTemplate, whose clicks need a ModelScene).
local function newButton(bar, atlas, tip, click)
    local b = CreateFrame("Button", nil, bar)
    b:SetSize(MV.BUTTON, MV.BUTTON)
    b:SetHitRectInsets(4, 4, 4, 4)
    b:SetNormalAtlas("common-button-square-gray-up")
    b:SetPushedAtlas("common-button-square-gray-down")
    b.atlas, b.icon = atlas, b:CreateTexture(nil, "OVERLAY")
    b.icon:SetSize(ICON, ICON)
    b.icon:SetPoint("CENTER")
    b.icon:SetAtlas(atlas)
    b:SetScript("OnClick", click)
    b:HookScript("OnEnter", function() bar:SetAlpha(1) end)
    b:HookScript("OnLeave", function() bar:SetAlpha(DIM) end)
    NS.Tip.Attach(b, tip)
    return b
end

local function buttons(view, host)
    local rows = {
        { "common-icon-zoomin", L["Zoom in"], function() view.Zoom(1) end },
        { "common-icon-zoomout", L["Zoom out"], function() view.Zoom(-1) end },
        { "common-icon-rotateleft", L["Turn left"], function() view.Turn(-STEP) end },
        { "common-icon-rotateright", L["Turn right"], function() view.Turn(STEP) end },
        { "common-icon-undo", L["Reset view"], function() view.Reset() end },
    }
    local bar = CreateFrame("Frame", nil, host)
    bar:SetSize(#rows * MV.BUTTON - (#rows - 1) * LAP, MV.BUTTON)
    bar:SetAlpha(DIM)
    bar.buttons = {}
    for i, r in ipairs(rows) do
        bar.buttons[i] = newButton(bar, r[1], r[2], r[3])
        bar.buttons[i]:SetPoint("LEFT", bar, "LEFT", (i - 1) * (MV.BUTTON - LAP), 0)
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
