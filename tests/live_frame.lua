-- tests/live_frame.lua: a mock frame that remembers its scale, its opacity and its one point, as the client's does.
-- `local undo = dofile("tests/live_frame.lua")(frame)`; `undo()` takes the memory off again.
local NAMES = { "SetScale", "GetScale", "SetAlpha", "GetAlpha", "ClearAllPoints", "SetPoint", "GetPoint" }

return function(f)
    local was, scale, alpha, point = {}, 1, 1, nil
    for _, name in ipairs(NAMES) do was[name] = rawget(f, name) or false end
    rawset(f, "SetScale", function(_, v) scale = v end)
    rawset(f, "GetScale", function() return scale end)
    rawset(f, "SetAlpha", function(_, v) alpha = v end)
    rawset(f, "GetAlpha", function() return alpha end)
    rawset(f, "ClearAllPoints", function() point = nil end)
    rawset(f, "SetPoint", function(_, ...) point = { ... } end)
    rawset(f, "GetPoint", function() if point then return unpack(point, 1, 5) end end)
    return function()
        for _, name in ipairs(NAMES) do rawset(f, name, was[name] or nil) end
    end
end
