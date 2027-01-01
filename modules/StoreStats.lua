local _, NS = ...
-- modules/StoreStats.lua: the history store's third file, not another owner: it writes through the store's
-- own parts (Store.__parts). Two fields:
--
-- person.stats = { t, p, guid, rev }: what the client answered of someone's statistics. `t` is when, `rev` with which
-- list of ids (NS.STATISTICS_REV, absent before there was one), `p` one string of
-- "id:value" pairs joined by ",", both base 36, by statistic id; money in copper. It is "" for someone who was read
-- and has no figure, so nobody's `stats` is missing but those never read. A blank or a zero is not stored, and a read never takes away a figure it has no answer for: these counts only grow. That holds for one
-- character: `guid` is whose they are, and a read of another who took the name starts from nothing. They live and
-- go with the person's inspect (modules/Store.lua's prune), and with the person (Forget, Purge): nobody without
-- an inspect gets any, so an answer that comes after a Forget brings nobody back. A guest's (modules/StoreInspect.lua)
-- stay with the guest.
--
-- global.talentLayouts[key] = { build, trees = {{ name, icon }}, nodes = {{ id, tree, col, row, max, spell,
-- icon, entries }} }: where each talent stands in its tree, once per class (WoW Forever) or class and
-- specialization (Retail). The game's own data and nobody's history, so neither prune nor Purge touches it.
--
-- WHICH ROOT. Writes, and what the capture engine decides by, go to the real history past test mode's overlay;
-- what the window reads asks the overlay first (modules/Store.lua, THE OVERLAY).
--
-- LOAD ORDER. LOAD-BEARING: after modules/Store.lua, whose Store.__parts it reads at FILE SCOPE; the parts
-- modules/StoreInspect.lua adds, isAnother and guestRoot, are read at CALL time.

local Store = NS.Store
local parts = Store.__parts
local plainNumber, plainText, b36 = parts.plainNumber, parts.plainText, parts.b36

-- Base 36 read digit by digit: tonumber(s, 36) goes through a 32-bit long on Windows, and copper passes that
-- at 429,496 gold.
local function unpack36(s)
    local n = 0
    for i = 1, #s do
        local c = s:byte(i)
        n = n * 36 + (c <= 57 and c - 48 or c - 87)
    end
    return n
end

local function decode(packed)
    local values = {}
    if type(packed) ~= "string" then return values end
    for id, value in packed:gmatch("([0-9a-z]+):([0-9a-z]+)") do values[unpack36(id)] = unpack36(value) end
    return values
end

local function encode(values)
    local ids, out = {}, {}
    for id in pairs(values) do ids[#ids + 1] = id end
    table.sort(ids)
    for i, id in ipairs(ids) do out[i] = b36(id) .. ":" .. b36(values[id]) end
    return table.concat(out, ",")
end

-- The figures of a read worth keeping: a statistic's id and a plain number above 0. Nil with none, but {} for a `read`
-- the client answered.
local function plainFigures(given, read)
    local out = {}
    for id, n in pairs(type(given) == "table" and given or out) do
        n = plainNumber(n)
        if type(id) == "number" and n and n >= 1 then out[id] = n end
    end
    return (next(out) or read == true) and out or nil
end

--- Store statistics of the player `who` describes (Compat.UnitPlayer's shape) read at `data.t`:
--- `data.values[id] = n`, plain numbers above 0; none of them stores nothing, but for a `read` the
--- client answered. A figure known before stays where this read has none, unless it was another character's. Someone
--- never seen, or with no inspect, gets none. Answers the key, or nil when nothing was stored.
--- @param who table
--- @param data table { t, values, rev?, read? }
--- @return string|nil
function Store.SetStatistics(who, data)
    if type(who) ~= "table" or type(data) ~= "table" then return nil end
    local t, fresh = plainNumber(data.t), plainFigures(data.values, data.read)
    if not (t and fresh) then return nil end
    local r = parts.home()
    local key, name, realm = parts.resolveKey(r, who)
    r = parts.guestRoot(r, key) or r
    local p = key and r.people[key]
    if not (p and p.inspect) then return nil end
    parts.unitPerson(r, key, name, realm, who, t)
    if not p.inspect then return nil end   -- `who` is another character than the one inspected
    local guid, old = plainText(who.guid), p.stats or {}
    if parts.isAnother(old, guid) then old = {} end
    local values = decode(old.p)
    for id, n in pairs(fresh) do values[id] = n end
    p.stats = { t = t, p = encode(values), guid = guid or old.guid, rev = plainNumber(data.rev) }
    parts.changed(key)
    return key
end

--- `key`'s stored statistics as { t, rev, values = {[id] = n} } (a fresh table), or nil with none.
--- @param key string
--- @return table|nil
function Store.Statistics(key)
    local p = Store.Person(key)
    if not (p and p.stats) then return nil end
    return { t = p.stats.t, rev = p.stats.rev, values = decode(p.stats.p) }
end

--- Take out of every person's stored figures in `people` what the client adds to a statistic (Statistics.Untangle).
--- The migration's alone (core/Database.lua, 11 -> 12): a record stored since has it taken out already.
--- @param people table
function Store.UntangleStatistics(people)
    for _, p in pairs(people) do
        local packed = type(p.stats) == "table" and p.stats.p
        local values = packed and decode(packed)
        if values and NS.Statistics.Untangle(values) then p.stats.p = encode(values) end
    end
end

--- When the capture engine last stored statistics of the player with `guid`, and with which list; or nil.
--- @param guid string
--- @return number|nil t, number|nil rev
function Store.StatisticsAt(guid)
    local r = parts.home()
    local key = r.guids[guid]
    local p = key and r.people[key]
    if not (p and p.stats) or parts.isAnother(p.stats, guid) then return nil end
    return p.stats.t, p.stats.rev
end

--- Keep the talent layout `layout` under `key`.
--- @param key string
--- @param layout table
function Store.SetTalentLayout(key, layout)
    local r = parts.home()
    r.talentLayouts = r.talentLayouts or {}
    r.talentLayouts[key] = layout
end

--- The talent layout kept under `key`, or nil. `engine`: the real history's alone, past test mode's overlay.
--- @param key string|nil
--- @param engine boolean|nil
--- @return table|nil
function Store.TalentLayout(key, engine)
    if not key then return nil end
    local own, shown = parts.home().talentLayouts, parts.root().talentLayouts
    if not engine and shown and shown[key] then return shown[key] end
    return own and own[key] or nil
end

--- How many people have statistics, and how many talent layouts are kept. Walks everyone, so it is for the
--- diagnostics report alone.
--- @return number people, number layouts
function Store.StatisticsCount()
    local r, people, layouts = parts.home(), 0, 0
    for _, p in pairs(r.people) do
        if p.stats then people = people + 1 end
    end
    for _ in pairs(r.talentLayouts or {}) do layouts = layouts + 1 end
    return people, layouts
end
