local addonName, NS = ...
-- core/Tip.lua — NS.Tip, the one way a control of this addon's windows gets a tooltip.
--
-- `NS.Tip.Attach(frame, text, title, place)`: `text` is a string, or a function of the frame read on
-- every hover, so a tooltip that names a state is never stale; a function that answers nil (or "")
-- shows none. The hover pair is HookScript'd, so a skin's hover tint and a control's own scripts keep
-- running, and a second call on the same frame changes its words and hooks nothing more (a pooled
-- row). A button answers a hover while it is disabled too: that is when a player asks why.
--
-- WHERE IT OPENS (standalone-windows, *Tooltip placement*), through LibKa0s-Tooltip-1.0's ShowLines:
-- `place` "chrome" for a tab, a filter bar's or toolbar's control, a footer mark or a modal's control
-- (centered above it); nil for everything else, a list's column heads included, the body (beside the
-- window, level with the control, else above it). Without the library, the client's own tooltip above the control.
--
-- `NS.Tip.AttachLink(frame, text)` is the same for a frame of the client's hyperlink template (modules/TalentLink.lua): it
-- takes the place of the template's two hover scripts, and leaves its click and its mouse as they are.
--
-- `NS.Tip.Read(frame)` answers what a hover would show now, for the suites.
--
-- LOAD ORDER. Conventional: every window file calls it at CALL time.

NS.Tip = NS.Tip or {}
local Tip = NS.Tip

local Lib = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)
if Lib and type(Lib.ShowLines) ~= "function" then Lib = nil end   -- a copy before Tooltip minor 2

local specs = setmetatable({}, { __mode = "k" })   -- [frame] = { text, title, place }

local function words(v, frame)
    if type(v) == "function" then v = v(frame) end
    return type(v) == "string" and v ~= "" and v or nil
end

--- What a hover over `frame` shows now: its text and its title, or nil for none.
--- @param frame table
--- @return string|nil text, string|nil title
function Tip.Read(frame)
    local spec = specs[frame]
    local text = spec and words(spec.text, frame)
    if not text then return nil end
    return text, words(spec.title, frame)
end

-- The tooltip with no library: above the control, its title (when it has one) over the text.
local function showPlain(frame, text, title)
    local tip = GameTooltip
    if not tip then return end
    tip:SetOwner(frame, "ANCHOR_TOP")
    if title then
        tip:SetText(title)
        tip:AddLine(text, nil, nil, nil, true)
    else
        tip:SetText(text, nil, nil, nil, nil, true)
    end
    tip:Show()
end

local function onEnter(frame)
    local text, title = Tip.Read(frame)
    if not text then return end
    if Lib then
        Lib.ShowLines(frame, title, { text }, specs[frame].place, { skin = addonName })
    else
        showPlain(frame, text, title)
    end
end

local function onLeave(frame)
    if Lib then
        Lib.HideFor(nil, frame)
    elseif GameTooltip and GameTooltip:IsOwned(frame) then
        GameTooltip:Hide()
    end
end

--- Give `frame` a tooltip (see the header). A plain frame takes the mouse from here on.
--- @param frame table
--- @param text string|function a string, or fn(frame) -> string|nil
--- @param title string|function|nil the line over it
--- @param place string|nil "chrome", or nil for a body element
function Tip.Attach(frame, text, title, place)
    if type(frame) ~= "table" then return end
    local hooked = specs[frame] ~= nil
    specs[frame] = { text = text, title = title, place = place }
    if hooked then return end
    if frame.EnableMouse then frame:EnableMouse(true) end
    if frame.SetMotionScriptsWhileDisabled then frame:SetMotionScriptsWhileDisabled(true) end
    frame:HookScript("OnEnter", onEnter)
    frame:HookScript("OnLeave", onLeave)
end

--- Give the links of `frame` a tooltip, in place of the template's own (see the header).
--- @param frame table
--- @param text string|function
function Tip.AttachLink(frame, text)
    specs[frame] = { text = text }
    frame:SetScript("OnHyperlinkEnter", onEnter)
    frame:SetScript("OnHyperlinkLeave", onLeave)
end
