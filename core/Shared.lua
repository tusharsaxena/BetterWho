local _, NS = ...
-- core/Shared.lua: NS.Shared, the small helpers more than one module needs, each written once. Only what every
-- caller means the same way is here, and none of them takes options: a caller that needs something else keeps its
-- own.
--
-- LOAD ORDER. Conventional: the modules call these at CALL time.

NS.Shared = NS.Shared or {}
local Shared = NS.Shared

--- When the day `t` falls in starts, local time. `isdst` is cleared, so the client works out for itself whether
--- midnight had daylight saving time: on the two days a year the clocks change it differs from the hour of `t`.
--- @param t number
--- @return number
function Shared.DayStart(t)
    local d = date("*t", t)
    d.hour, d.min, d.sec, d.isdst = 0, 0, 0, nil
    return time(d)
end
