local _, NS = ...
-- core/PoolSetup.lua — NS.Pool from LibKa0s-Pool-1.0: the frame pools the Better Who window's lists
-- draw their rows from.

local Pool = LibStub and LibStub("LibKa0s-Pool-1.0", true)

-- Degrade, never error: the same three members on a plain free list.
NS.Pool = Pool or {
    New = function() return { free = {}, active = {} } end,
    Acquire = function(pool, factory)
        local o = table.remove(pool.free)
        if not o then o = factory() end
        pool.active[#pool.active + 1] = o
        o:Show()
        return o
    end,
    ReleaseAll = function(pool, before)
        local active = pool.active
        for i = #active, 1, -1 do
            local o = active[i]
            if before then before(o) end
            o:Hide()
            pool.free[#pool.free + 1] = o
            active[i] = nil
        end
    end,
    Counts = function(pool) return #pool.free, #pool.active end,
}
