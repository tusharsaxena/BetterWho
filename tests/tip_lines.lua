-- tests/tip_lines.lua: what a hover draws. `lines(m, frame)` hovers `frame` in the client `m` and answers the lines the
-- library was handed (LibKa0s-Tooltip-1.0's ShowLines) and the title, nil for none; `lines.at(list, words)` is the first of
-- them holding `words`, and `lines.code(NS, token)` the markup in front of words in the skin's `token`.
return setmetatable({
    at = function(list, words)
        for _, l in ipairs(list or {}) do
            local text = type(l) == "table" and l[1] or l
            if text:find(words, 1, true) then return type(l) == "table" and l or { l } end
        end
        error("no line says " .. words, 2)
    end,
    code = function(NS, token)
        local r, g, b = NS.SkinColor(token)
        local function hex(v) return math.floor(v * 255 + 0.5) end
        return ("|cff%02x%02x%02x"):format(hex(r), hex(g), hex(b))
    end,
}, { __call = function(_, m, frame)
    local lib = m.LibStub("LibKa0s-Tooltip-1.0")
    local real, got = lib.ShowLines, {}
    lib.ShowLines = function(_, title, lines) got = { lines, title } end
    local ok, err = pcall(function()
        frame:__fire("OnEnter")
        frame:__fire("OnLeave")
    end)
    lib.ShowLines = real
    if not ok then error(err, 0) end
    return got[1], got[2]
end })
