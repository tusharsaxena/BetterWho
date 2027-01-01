local _, NS = ...
-- modules/InspectStats.lua: NS.InspectStats, an inspected player's statistics (defaults/Statistics.lua says
-- which), read through the client's achievement comparison and stored on the person (Store.SetStatistics).
--
-- WHEN. modules/Inspect.lua hands over each player once their inspect is read and over (After), so this never
-- delays or costs the gear, the talents or the PvP figures; it covers every kind of inspect. Not with
-- `capture.statistics` off, and not again within the inspect's own TTL of the last read, unless the inspect was
-- asked for by hand. It also hands over a player its automatic rules meet whose inspect is still fresh and who
-- has none stored (Missing). Someone who did not answer is not asked again for RETRY seconds, but by hand. The looks
-- of modules/InspectWhen.lua ask for nobody's statistics. Someone read with an older list than
-- NS.STATISTICS_REV (defaults/Statistics.lua) counts as having none, until they are read once more. The next player
-- is asked for SPACING seconds after the last at least.
--
-- WHOSE FIGURES. The client compares with one player at a time and its answers name nobody. So a comparison is
-- asked for only out of combat, while Blizzard's achievement window is shut and nobody else's comparison is
-- up, and only on a unit that still holds the player's GUID. It is read once INSPECT_ACHIEVEMENT_READY names
-- that same GUID. HookComparison tells when anyone else starts or ends one: ours is then lost, whatever it had
-- read is dropped, and the player waits for another turn. What is asked for and gets no answer in
-- READY_TIMEOUT seconds is given up.
--
-- LETTING GO. The comparison is cleared after the read, the timeout and the stand-down, but never when it is
-- not ours any more, nor while the achievement window is open: that window ends its own.
--
-- BLIZZARD'S PANEL. The achievement window's hidden comparison panel hears every answer and raises an error at one it
-- did not ask for (core/CompatStats.lua). It is kept from hearing from our first question on, for an answer may come
-- late, until anyone else compares or the addon stands down.
--
-- THE READ takes STEP statistics a frame, some 90 on WoW Forever and 130 on Retail. The ids of the boss kills are a
-- fixed list on WoW Forever; on Retail the client lists them, once a session, in the same steps, and one whose
-- title names no place is no boss's. A read the client answered with nothing but blanks is stored too, with no figure
-- (`read`): the player was read and has none. One whose every answer was a secret or missing stores nothing.
--
-- WAITING. One asked for by hand goes before all the others and waits as long as it takes. The others wait KEEP
-- seconds at most, long enough for a raid's members one after another though none answers, and in a queue of QUEUE_CAP
-- the oldest of them makes room. Whoever no unit shows any more when their turn comes is dropped; the next inspect of
-- them asks again.

NS.InspectStats = NS.InspectStats or {}
local IS = NS.InspectStats

local TAG = "Inspect"

IS.SPACING       = 1    -- seconds between two comparisons asked for
IS.READY_TIMEOUT = 5    -- seconds to wait for INSPECT_ACHIEVEMENT_READY
IS.RECHECK       = 3    -- seconds between looks while the window or another's comparison is up
IS.FOREIGN_HOLD  = 30   -- seconds another's comparison counts as up when nobody ends it
IS.KEEP          = 300  -- seconds a player nobody asked for by hand waits for a turn at most
IS.QUEUE_CAP     = 40   -- players waiting: a raid's worth
IS.RETRY         = 600  -- seconds before a player who did not answer is asked again, but by hand
IS.STEP          = 40   -- statistics listed or read a frame

local addon = NS.addon

local queue, flight = {}, nil    -- { guid, unit, at, byHand }, those by hand first; the one asked for, with its read's progress
local lastAsk, foreign           -- when the last one was asked for; when someone else's began
local tried = {}                 -- [guid] = when those with none stored were last asked for
local quiet = false              -- true while Blizzard's panel is to hear nothing (BLIZZARD'S PANEL)
local acting = false             -- true inside a call of our own, so the hook knows it
local bosses, listing            -- the boss statistics' ids once listed, and the listing in progress
local timers = {}
local counters = { asked = 0, stored = 0, timeouts = 0, lost = 0, bosses = 0, listed = 0 }

--- The session's counts for the diagnostics report: { asked, stored, timeouts, lost (taken over, in combat or
--- gone before the read ended), queued }, and of the last read how many boss kill figures it got (`bosses`) of
--- those it asked for (`listed`).
--- @return table
function IS.Counters()
    local out = { queued = #queue }
    for k, v in pairs(counters) do out[k] = v end
    return out
end

local function cancel(name)
    if timers[name] then addon:CancelTimer(timers[name]) end
    timers[name] = nil
end

local function after(name, delay, fn)
    if timers[name] then return end
    timers[name] = addon:ScheduleTimer(function()
        timers[name] = nil
        fn()
    end, delay)
end

local function isOn()
    local capture = NS.db and NS.db.profile.capture
    return not (capture and capture.statistics == false)
end

local function now() return NS.Inspect.now() end

-- ── reading a statistic ──────────────────────────────────────────────────────────────────────

-- A whole number with or without separators between its thousands (a comma, a dot, an apostrophe or a space),
-- or nil: a decimal is no count.
local function whole(s)
    s = s:match("^%s*(.-)%s*$")
    if s:match("^%d+$") then return tonumber(s) end
    local head, sep = s:match("^(%d%d?%d?)([,%.' ])%d%d%d")
    if not head then return nil end
    local digits = head
    local rest = s:sub(#head + 1)
    while rest ~= "" do
        local group = rest:sub(1, 1) == sep and rest:match("^.(%d%d%d)")
        if not group then return nil end
        digits, rest = digits .. group, rest:sub(5)
    end
    return tonumber(digits)
end

local COINS = {
    { mark = "\1", worth = 10000, art = "gold", letter = "g", symbol = "GOLD_AMOUNT_SYMBOL" },
    { mark = "\2", worth = 100, art = "silver", letter = "s", symbol = "SILVER_AMOUNT_SYMBOL" },
    { mark = "\3", worth = 1, art = "copper", letter = "c", symbol = "COPPER_AMOUNT_SYMBOL" },
}

-- A texture or an atlas as its coin's mark, or a byte no number holds.
local function coinMark(art)
    art = art:lower()
    for _, c in ipairs(COINS) do
        if art:find(c.art, 1, true) then return c.mark end
    end
    return "?"
end

local function plainPattern(s) return (s:gsub("%W", "%%%0")) end

-- `s` with every coin, drawn or lettered, as its mark.
local function markCoins(s)
    s = s:gsub("|T(.-)|t", coinMark):gsub("|A(.-)|a", coinMark)
    for _, c in ipairs(COINS) do
        local symbol = NS.Compat.GlobalString(c.symbol)
        if type(symbol) == "string" and not NS.Compat.IsSecret(symbol) and symbol ~= "" then
            s = s:gsub("(%d)%s*" .. plainPattern(symbol), "%1" .. c.mark)
        end
        s = s:gsub("(%d)%s*" .. c.letter, "%1" .. c.mark)
    end
    return s
end

-- An amount of marked coins in copper, or nil when any of it is not one.
local function copper(s)
    local total, seen = 0, {}
    local rest = s:gsub("([^\1\2\3]+)([\1\2\3])", function(amount, mark)
        local n = whole(amount)
        for _, c in ipairs(COINS) do
            if c.mark == mark then
                if not n or seen[mark] then return "?" end
                seen[mark], total = true, total + n * c.worth
            end
        end
        return ""
    end)
    if rest:find("%S") then return nil end
    return total
end

--- A statistic as the client writes it, as a whole number, money in copper: "31,770", "4,812g 5s", coins drawn
--- as textures or atlases. Nil for "--", an empty text and anything that is no such number.
--- @param v string|number|nil
--- @return number|nil
function IS.Parse(v)
    if type(v) == "number" then return v >= 0 and math.floor(v) or nil end
    if type(v) ~= "string" then return nil end
    local s = v:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    -- the spaces and the apostrophe other languages part thousands with
    s = s:gsub("\194\160", " "):gsub("\226\128\175", " "):gsub("\226\128\137", " "):gsub("\226\128\153", "'")   -- glyph: data
    s = markCoins(s)
    if s:find("[\1\2\3]") then return copper(s) end
    return whole(s)
end

-- ── what to read ─────────────────────────────────────────────────────────────────────────────

-- The id of statistic `i` of `category` when it counts a boss's kills, or nil: a title with no place is none's
-- ("Has Died"). One with no title yet stays, and is not drawn while it has none.
local function bossAt(category, i)
    local id, title = NS.Compat.StatisticAt(category, i)
    if title and not select(2, NS.Statistics.BossTitle(title)) then return nil end
    return id
end

-- List the next boss statistics; answers how many entries it looked at, and the ids once they are all there. A
-- category the client answers empty (not loaded yet) is not kept, so the next read lists it again.
local function listBosses(budget)
    local fixed = NS.Statistics.FixedBosses()
    if fixed then
        bosses = fixed
        return 0, fixed
    end
    listing = listing or { i = 1, out = {} }
    local st, category = listing, NS.Statistics.Config().bosses.category
    local count, looked = NS.Compat.StatisticCount(category), 0
    while looked < budget and st.i <= count do
        st.out[#st.out + 1] = bossAt(category, st.i)
        st.i, looked = st.i + 1, looked + 1
    end
    if st.i <= count then return looked end
    listing = nil
    if #st.out > 0 then bosses = st.out end
    return looked, st.out
end

-- The ids of one read, the rows' and then the bosses', and how many are the rows'.
local function idsOf(bossIDs)
    local out = {}
    for i, id in ipairs(NS.Statistics.IDs()) do out[i] = id end
    local rows = #out
    for _, id in ipairs(bossIDs) do out[#out + 1] = id end
    return out, rows
end

-- ── the flight ───────────────────────────────────────────────────────────────────────────────

local pump

-- The flight is over: the comparison let go when it is still ours to let go, and the next player's turn.
local function endFlight(keepComparison)
    flight = nil
    cancel("ready")
    cancel("step")
    if not keepComparison and not NS.Compat.IsAchievementWindowShown() then
        acting = true
        NS.Compat.ClearComparison()
        acting = false
    end
    if #queue > 0 then after("pump", IS.SPACING, pump) end
end

-- How many of those waiting were asked for by hand; they are the first.
local function countByHand()
    local n = 0
    while queue[n + 1] and queue[n + 1].byHand do n = n + 1 end
    return n
end

-- Put `job` behind the others of its rank, or before them when it is `next`. A crowd that fills the queue loses its
-- oldest; with none of it there, one nobody asked for by hand finds no place.
local function enqueue(job, next)
    local hands = countByHand()
    if #queue >= IS.QUEUE_CAP then
        if queue[hands + 1] then table.remove(queue, hands + 1) elseif not job.byHand then return end
    end
    local from, to = job.byHand and 1 or hands + 1, job.byHand and hands + 1 or #queue + 1
    table.insert(queue, next and from or to, job)
end

-- The flight was lost to combat, the window or someone else (`why`): its player waits for another turn.
local function lose(why, keepComparison)
    counters.lost = counters.lost + 1
    NS.Debug(TAG, "statistics of %s lost, asked again later: %s", flight.job.guid, why)
    enqueue(flight.job, true)
    endFlight(keepComparison)
end

local function store(f, unit)
    NS.Statistics.Untangle(f.values)
    local who = NS.Compat.UnitPlayer(unit)
    local key = who and NS.Store.SetStatistics(who, { t = NS.Inspect.stamp(), values = f.values, rev = NS.STATISTICS_REV,
        read = f.heard })
    if key then counters.stored, tried[f.job.guid] = counters.stored + 1, nil end
    counters.bosses, counters.listed = f.bosses, #f.ids - f.rows
    NS.Debug(TAG, "statistics of %s: %s, %d of %d boss kills", key or f.job.guid,
        key and "stored" or "nothing to store", counters.bosses, counters.listed)
end

-- Ask for the statistic the read stands at. `heard` is whether the client answered any, a blank too.
local function readOne(f)
    local id = f.ids[f.at]
    local text = NS.Compat.ComparisonStatistic(id)
    local n = IS.Parse(text)
    f.values[id], f.heard = n, f.heard or text ~= nil
    if n and f.at > f.rows then f.bosses = f.bosses + 1 end
    f.at = f.at + 1
end

-- One frame's share of the read.
local function step()
    local f = flight
    if not f then return end
    if NS.Compat.InCombatLockdown() then return lose("a fight") end
    if NS.Compat.IsAchievementWindowShown() then return lose("the achievement window") end
    local unit = NS.Inspect.UnitFor(f.job.guid, f.job.unit)
    if not unit then
        counters.lost = counters.lost + 1
        NS.Debug(TAG, "statistics of %s lost: gone before the read ended", f.job.guid)
        return endFlight()
    end
    local left = IS.STEP
    if not f.ids then
        local looked, listed = 0, bosses
        if not listed then looked, listed = listBosses(left) end
        left = left - looked
        f.at, f.bosses = 1, 0
        if listed then f.ids, f.rows = idsOf(listed) end
    end
    while f.ids and f.ids[f.at] and left > 0 do
        readOne(f)
        left = left - 1
    end
    if not f.ids or f.ids[f.at] then return after("step", 0, step) end
    store(f, unit)
    endFlight()
end

-- The next player waiting whose unit still holds them; those gone or waiting too long are dropped (WAITING).
local function pick()
    while queue[1] do
        local job = table.remove(queue, 1)
        local unit = (job.byHand or now() - job.at < IS.KEEP) and NS.Inspect.UnitFor(job.guid, job.unit)
        if unit then return job, unit end
        NS.Debug(TAG, "statistics of %s dropped: gone, or waited too long", job.guid)
    end
    return nil
end

-- Whether a comparison of someone else's is up, or Blizzard's window is open.
local function taken()
    if foreign and now() - foreign >= IS.FOREIGN_HOLD then foreign = nil end
    return foreign ~= nil or NS.Compat.IsAchievementWindowShown()
end

pump = function()
    if flight or #queue == 0 or NS.IsStoodDown() or NS.Compat.InCombatLockdown() then return end
    if not isOn() then
        queue = {}
        return
    end
    if taken() then return after("pump", IS.RECHECK, pump) end
    local wait = lastAsk and lastAsk + IS.SPACING - now() or 0
    if wait > 0 then return after("pump", wait, pump) end
    local job, unit = pick()
    if not job then return end
    flight = { job = job, values = {} }
    lastAsk, counters.asked = now(), counters.asked + 1
    tried[job.guid] = lastAsk
    after("ready", IS.READY_TIMEOUT, function()
        counters.timeouts = counters.timeouts + 1
        NS.Debug(TAG, "statistics of %s: no reply", job.guid)
        endFlight()
    end)
    quiet = true
    NS.Compat.QuietComparisonPanel()
    acting = true
    local asked = NS.Compat.StartComparison(unit)
    acting = false
    if not asked and flight and flight.job == job then
        NS.Debug(TAG, "statistics of %s not asked for: the client takes no comparison now", job.guid)
        endFlight(true)
    end
end

-- Blizzard's panel hears again.
local function unquiet()
    quiet = false
    NS.Compat.RestoreComparisonPanel()
end

-- When the player with `guid` was last read with the list of now, or nil.
local function readAt(guid)
    local t, rev = NS.Store.StatisticsAt(guid)
    return t and (rev or 0) >= NS.STATISTICS_REV and t or nil
end

-- Whether the player with `guid` was asked and gave nothing less than RETRY seconds ago.
local function isSilent(guid) return tried[guid] ~= nil and now() - tried[guid] < IS.RETRY end

--- Whether the player with `guid` has no statistics stored, or only an older list's, and they are worth asking for
--- now, their inspect being fresh (WHEN). O(1): a crowd's events ask it.
--- @param guid string
--- @return boolean
function IS.Missing(guid)
    if not isOn() or readAt(guid) or not NS.Compat.HasStatistics() then return false end
    return not isSilent(guid)
end

-- The place in the queue of the player with `guid`, or nil.
local function placeOf(guid)
    for i, job in ipairs(queue) do
        if job.guid == guid then return i end
    end
    return nil
end

-- Whether the player with `guid` was read or asked so short ago that only a request by hand asks again (WHEN).
local function isRecent(guid)
    local last = readAt(guid)
    return isSilent(guid) or (last ~= nil and NS.Inspect.stamp() - last < NS.Inspect.TTL)
end

--- The inspect of the player with `guid`, last seen as `unit`, is read and over: read their statistics next
--- (WHEN).
--- @param guid string
--- @param unit string
--- @param byHand boolean|nil the inspect was asked for by hand: read them however new the stored ones are, before all others
function IS.After(guid, unit, byHand)
    if NS.IsStoodDown() or not isOn() or not NS.Compat.HasStatistics() then return end
    if not byHand and isRecent(guid) then return end
    if flight and flight.job.guid == guid then
        flight.job.byHand = flight.job.byHand or byHand   -- should this read be lost
        return
    end
    local at = placeOf(guid)
    local job = at and queue[at]
    if job and (job.byHand or not byHand) then
        job.unit, job.at = unit, now()
        return
    end
    if job then table.remove(queue, at) end
    enqueue({ guid = guid, unit = unit, at = now(), byHand = byHand })
    after("pump", 0, pump)
end

--- Whether the player with `guid` is queued for their statistics or being read.
--- @param guid string
--- @return boolean
function IS.IsAsked(guid)
    return (flight ~= nil and flight.job.guid == guid) or placeOf(guid) ~= nil
end

--- Whether statistics are read at all: true, else why not: "off" (the setting) or "never" (a client without them).
--- @return boolean|string
function IS.Reads()
    if not NS.Compat.HasStatistics() then return "never" end
    return isOn() or "off"
end

--- Drop everyone waiting whom nobody asked for by hand (Inspect.DropAutomatic).
function IS.DropAutomatic()
    for i = #queue, countByHand() + 1, -1 do table.remove(queue, i) end
end

--- Someone set or cleared the client's comparison (the hook). Our own calls are not news; anyone else's ends
--- the flight, whose figures are theirs now or nobody's.
--- @param what string "set" or "clear"
function IS.OnComparison(what)
    if acting or NS.IsStoodDown() then return end
    foreign = what == "set" and now() or nil
    if foreign then unquiet() end
    if flight then lose("another comparison", true) end
end

--- Forget the queue, the flight and the timers (the stand-down, the suites). What is stored stays.
function IS.Reset()
    queue, tried = {}, {}
    if flight then endFlight() end
    for name in pairs(timers) do cancel(name) end
    lastAsk, foreign, bosses, listing = nil, nil, nil, nil
    unquiet()
end

-- ── the events (NS.FEATURE_EVENTS rows; methods of NS.addon) ─────────────────────────────────

addon.OnStatisticsReady = function(_, _, guid)
    local f = flight
    if not f or f.answered or NS.Compat.IsSecret(guid) or guid ~= f.job.guid then return end
    f.answered = true
    cancel("ready")
    step()
end

addon.OnStatisticsAddonLoaded = function(_, _, name)
    if quiet and name == "Blizzard_AchievementUI" then NS.Compat.QuietComparisonPanel() end
end

addon.OnStatisticsRegen = function()
    if #queue > 0 then after("pump", 0, pump) end
end

local EV = NS.FEATURE_EVENTS
EV[#EV + 1] = { "INSPECT_ACHIEVEMENT_READY", "OnStatisticsReady" }
EV[#EV + 1] = { "PLAYER_REGEN_ENABLED", "OnStatisticsRegen" }
EV[#EV + 1] = { "ADDON_LOADED", "OnStatisticsAddonLoaded" }

-- Installed once, at load: a hook cannot be removed, so it checks the latch itself.
NS.Compat.HookComparison(function(what) IS.OnComparison(what) end)

NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() IS.Reset() end
