local _, NS = ...
-- core/Shared.lua: NS.Shared, the small helpers more than one module needs, each written once. Only what every
-- caller means the same way is here, and none of them takes options: a caller that needs something else keeps its
-- own.
--
-- LOAD ORDER. LOAD-BEARING: Trim is a file-scope upvalue of five modules; the rest are called at CALL time.

NS.Shared = NS.Shared or {}
local Shared = NS.Shared

--- `s` as text without the blanks at its two ends; "" for nil.
--- @param s any
--- @return string
function Shared.Trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

--- "once", "12 times".
--- @param n number
--- @return string
function Shared.Times(n) return n == 1 and NS.L["once"] or NS.L["%d times"]:format(n) end

--- The pixels a VirtualList keeps for its scroll bar, which a header over it leaves free; 0 without the library.
--- @return number
function Shared.BarInset()
    local V = NS.Widgets.VIRTUAL_LIST
    return V and (V.BAR_W + V.BAR_GAP) or 0
end

--- When the day `t` falls in starts, local time. `isdst` is cleared, so the client works out for itself whether
--- midnight had daylight saving time: on the two days a year the clocks change it differs from the hour of `t`.
--- @param t number
--- @return number
function Shared.DayStart(t)
    local d = date("*t", t)
    d.hour, d.min, d.sec, d.isdst = 0, 0, 0, nil
    return time(d)
end

--- What is known of the stored person `p`, a tooltip's facts (NS.Tip): level, race, class, guild and where they were
--- last. Empty for nothing known.
--- @param p table
--- @return table
function Shared.PersonLines(p)
    local L, Fact = NS.L, NS.Tip.Fact
    return NS.Tip.List(Fact(L["Level"], p.level and tostring(p.level)), Fact(L["Race"], p.race),
        Fact(L["Class"], NS.Compat.ClassName(p.class), NS.Tip.Class(p.class)), Fact(L["Guild"], p.guild),
        Fact(L["Zone"], p.lastZone))
end
