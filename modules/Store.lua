local _, NS = ...
-- modules/Store.lua — NS.Store, the one owner of Better Who's persistent history (spec §6): the
-- person key, the sighting record and its cooldown, the person summary, notes and tags, retention
-- (prune and the caps), forget and purge. Capture, the /who runner and the hooks write through
-- Record; the UI reads through Person, Sightings and AllSightings and listens for
-- NS.MSG.PERSON_UPDATED. Nothing else touches the tables below.
--
-- THE ROOT is BetterWhoDB.global (account-wide, spec §6): `people[key]` (the summary, a plain
-- table), `sightings[key]` (an array of packed strings, oldest first), `guids[guid] = key`,
-- `intern` (the zone, guild and "seen by" name lists the packed strings index) and `groupsOpen[key]`
-- (the people whose newest group entry is still open, so a new session can close the stale ones
-- without walking everyone), and `saved` (the saved searches, `{ list, nextId }`: modules/Saved.lua owns
-- what is in it and reaches it through Store.SavedSearches; prune and purge never touch it). Store.Attach
-- swaps in another root (the suites, the offline perf scenarios and a simulation build their own).
--
-- THE OVERLAY (test mode, modules/TestData.lua). Store.Overlay lays a sample root over the real one:
-- every read and every write the player makes (a note, a tag, Forget, a saved search) goes to the
-- overlay, while the capture engine's own writes and reads (Record, SetInspect, the group writes,
-- OpenGroups, Prune) keep going to the real root, so whatever Better Who sees while test mode is on
-- is still recorded. KeyForGUID asks the overlay, then the real root.
--
-- GROUPS WITH YOU (spec §6.6) live on the person, `groups = {{start, stop, seen, zone, instance,
-- difficulty, loot = {{t, link}}}}`, oldest first; modules/Groups.lua decides when an entry opens and
-- closes and writes through OpenGroup, CloseGroup, GroupPlace, GroupLoot and StampGroups. At most one
-- entry per person is open, and it is always the newest.
--
-- THE INSPECT CACHE (spec §5's Gear) lives on the person too, `inspect = {t, ilvl, items, spec,
-- talents}`, the last read only; modules/Inspect.lua decides when and writes through SetInspect.
--
-- THE KEY (spec §6.2) is an identity, never displayed: "Name-realm" with the name's letters folded
-- to a capital and lower case and the realm stripped of spaces and hyphens and lowercased, the
-- player's own realm filled in when a source gives none. With regional names (WoW Forever,
-- forever-quirks-§4) a character is its whole name and the key is that name alone, each word folded.
-- The GUID is stored on the person and indexed, so a name-only /who result and a GUID-bearing unit
-- with the same name are one person. ASCII and the Latin-1 letters (U+00C0..U+00FE) fold.
--
-- THE ENCODING (docs/schema.md): a sighting is one string, "t,zone,sub,level,guild,src,by", each
-- number base 36, zone/sub/guild/by ids into `intern`. An empty field is unknown; guild "0" is
-- guildless. Race, class and sex live on the person (spec §6.1). No coordinates, ever.
--
-- UNKNOWN IS NOT A CHANGE. A nil level or guild (a source that cannot read it, or a secret value
-- skipped) never breaks the cooldown and never overwrites what is known; guild "" is a known
-- "no guild".

NS.Store = NS.Store or {}
local Store = NS.Store

local DAY = 86400
-- The global cap (spec §6.5, builder's call): the 150k-sighting perf target. BW-PERF's scenarios
-- measure load, prune and render at this size.
Store.GLOBAL_CAP = 150000
-- AllSightings walks this many people per step at most, inside the step's time budget.
Store.CHUNK_PEOPLE = 400
-- A StatsWalker step sizes this many intern entries at most.
Store.STATS_ENTRIES = 2000
Store.CHUNK_MS = 4
-- Groups with you (builder's call): the newest GROUPS_CAP entries per person, and the first
-- LOOT_CAP items per entry (a long farm group stops listing, it never grows without bound).
Store.GROUPS_CAP = 50
Store.LOOT_CAP = 30

local SOURCE_CODE = { who = "w", nameplate = "n", target = "t", mouseover = "m", group = "g", inspect = "i" }
local SOURCE_NAME = {}
for name, code in pairs(SOURCE_CODE) do SOURCE_NAME[code] = name end

local attached   -- a root Store.Attach handed in, else BetterWhoDB.global
local overlay    -- the sample root Store.Overlay laid over it (test mode), else nil

-- ── the root ─────────────────────────────────────────────────────────────────────────────────

local function ensure(r)
    r.people = r.people or {}
    r.sightings = r.sightings or {}
    r.guids = r.guids or {}
    r.groupsOpen = r.groupsOpen or {}
    r.saved = r.saved or { list = {}, nextId = 1 }
    local i = r.intern or {}
    r.intern = i
    i.zones, i.guilds, i.chars = i.zones or {}, i.guilds or {}, i.chars or {}
    return r
end

-- The real root: what the capture engine writes (see THE OVERLAY).
local function home()
    if attached then return ensure(attached) end
    local db = NS.db
    if not db then attached = {} return ensure(attached) end
    return ensure(db.global)
end

-- The root the window reads and the player's own writes land in: the overlay, else the real root.
local function root()
    if overlay then return ensure(overlay) end
    return home()
end

local pruneState   -- the running Prune pass (see Store.Prune)

--- Use `tbl` as the store's root from now on (nil: BetterWhoDB.global again). Answers the root that
--- was attached before. For the suites and the offline perf scenarios.
--- @param tbl table|nil
--- @return table|nil
function Store.Attach(tbl)
    local before = attached
    attached = tbl
    pruneState = nil
    return before
end

--- Lay `tbl` over the store (nil: take the overlay away). Answers the overlay that was there before.
--- Reads and the player's writes go to it; the capture engine's still go to the real root (THE
--- OVERLAY). Test mode's (modules/TestData.lua).
--- @param tbl table|nil
--- @return table|nil
function Store.Overlay(tbl)
    local before = overlay
    overlay = tbl
    return before
end

--- Create the store's tables (the schema step 2 migration, core/Database.lua).
function Store.EnsureTables(r)
    ensure(r)
end

--- The saved searches' table, `{ list = {entry...}, nextId }`, made on first use. Live: modules/Saved.lua
--- is its only writer (docs/schema.md).
--- @return table
function Store.SavedSearches()
    return root().saved
end

-- ── values ───────────────────────────────────────────────────────────────────────────────────

local function isSecret(v) return NS.Compat.IsSecret(v) end

local function plainString(v)
    if isSecret(v) or type(v) ~= "string" then return nil end
    return v
end

local function plainNumber(v)
    if isSecret(v) or type(v) ~= "number" or v ~= v then return nil end
    return v
end

local function plainText(v)
    v = plainString(v)
    if v == "" then return nil end
    return v
end

-- Squeeze runs of whitespace to one space and trim the ends.
local function squeeze(s)
    return (s:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end

-- Latin-1 letters in UTF-8: C3 80..9E capitals, C3 A0..BE small (C3 97 and C3 B7 are signs).
local function lowerLatin(c)
    if c ~= "\151" then return "\195" .. string.char(c:byte() + 32) end
end

local function lower(s)
    return (s:lower():gsub("\195([\128-\158])", lowerLatin))
end

-- A word with its first letter a capital and the rest lower case.
local function foldWord(w)
    w = lower(w)
    local b1, b2 = w:byte(1, 2)
    if b1 and b1 >= 97 and b1 <= 122 then
        return string.char(b1 - 32) .. w:sub(2)
    end
    if b1 == 195 and b2 and b2 >= 160 and b2 <= 190 and b2 ~= 183 then
        return "\195" .. string.char(b2 - 32) .. w:sub(3)
    end
    return w
end

local function foldName(name)
    return (name:gsub("%S+", foldWord))
end

local function foldRealm(realm)
    realm = plainString(realm)
    if not realm then return nil end
    realm = lower((realm:gsub("[%s%-]", "")))
    if realm == "" then return nil end
    return realm
end

local function ownRealm()
    return NS.Compat.RealmKey()
end

-- The display name and realm a source gave, trimmed and split ("Name-Realm" on a realm client).
local function splitName(name, realm)
    name = plainString(name)
    if not name then return nil end
    name = squeeze(name)
    if name == "" then return nil end
    if NS.Compat.RegionalNames() then return name, nil end
    realm = plainText(realm)
    if not realm then
        local n, r = name:match("^([^%-]+)%-(.+)$")
        if n then name, realm = squeeze(n), r end
    end
    return name, realm and squeeze(realm) or nil
end

--- The person key for a name and realm (spec §6.2, docs/schema.md). `name` may be "Name-Realm";
--- `realm` nil or "" means the player's own. Nil for a missing, blank or secret name.
--- @param name string
--- @param realm string|nil
--- @return string|nil
function Store.Key(name, realm)
    local n, r = splitName(name, realm)
    if not n then return nil end
    if NS.Compat.RegionalNames() then return foldName(n) end
    n = foldName((n:gsub("%s", "")))
    r = foldRealm(r) or foldRealm(ownRealm())
    if not r then return n end
    return n .. "-" .. r
end

-- ── interning and the packed sighting ────────────────────────────────────────────────────────

local reverse = setmetatable({}, { __mode = "k" })   -- list -> { [value] = id }, built on first use

local function index(list)
    local idx = reverse[list]
    if not idx then
        idx = {}
        for i, v in ipairs(list) do idx[v] = i end
        reverse[list] = idx
    end
    return idx
end

local function intern(list, value)
    local idx = index(list)
    local id = idx[value]
    if not id then
        id = #list + 1
        list[id] = value
        idx[value] = id
    end
    return id
end

local function b36(n)
    n = math.floor(n)
    if n == 0 then return "0" end
    local digits, out = "0123456789abcdefghijklmnopqrstuvwxyz", {}
    while n > 0 do
        local d = n % 36
        out[#out + 1] = digits:sub(d + 1, d + 1)
        n = (n - d) / 36
    end
    return string.reverse(table.concat(out))
end

local function un36(s)
    if s == nil or s == "" then return nil end
    return tonumber(s, 36)
end

local function idField(list, value)
    if value == nil then return "" end
    return b36(intern(list, value))
end

--- A sighting packed into the store's string form (docs/schema.md). `s` is
--- { t, zone?, subzone?, level?, guild?, source, by? }. Interns into the attached root.
--- @param s table
--- @return string
function Store.Pack(s)
    local i = root().intern
    local guild = ""
    if s.guild == "" then guild = "0" elseif s.guild ~= nil then guild = b36(intern(i.guilds, s.guild)) end
    return table.concat({
        b36(s.t), idField(i.zones, s.zone), idField(i.zones, s.subzone),
        s.level and b36(s.level) or "", guild, SOURCE_CODE[s.source] or "", idField(i.chars, s.by),
    }, ",")
end

local PACKED = "^([^,]+),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*)$"

--- A packed sighting decoded: { t, zone, subzone, level, guild, source, by }. Nil when malformed.
--- @param packed string
--- @return table|nil
function Store.Unpack(packed)
    if type(packed) ~= "string" then return nil end
    local t, z, sz, lvl, g, src, by = packed:match(PACKED)
    t = un36(t)
    if not t then return nil end
    local i = root().intern
    local guild
    if g == "0" then guild = "" elseif g ~= "" then guild = i.guilds[un36(g)] end
    return {
        t = t, zone = i.zones[un36(z) or 0], subzone = i.zones[un36(sz) or 0], level = un36(lvl),
        guild = guild, source = SOURCE_NAME[src], by = i.chars[un36(by) or 0],
    }
end

local function packedT(packed)
    return un36(packed:match("^[^,]*"))
end

-- ── messages ─────────────────────────────────────────────────────────────────────────────────

local function changed(key)
    if NS.bus and NS.MSG then NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, key) end
end

-- ── the record ───────────────────────────────────────────────────────────────────────────────

local function config()
    local p = NS.db and NS.db.profile
    local d = NS.defaults.profile
    local cap, ret = p and p.capture or d.capture, p and p.retention or d.retention
    return cap.cooldown or d.capture.cooldown, ret.sightingsDays or d.retention.sightingsDays,
        ret.peopleDays or d.retention.peopleDays, ret.perPerson or d.retention.perPerson
end

local function newPerson(key, t)
    return { key = key, firstSeen = t, levels = {}, guilds = {}, tags = {} }
end

-- Whether a stored sighting in `zoneId` falls inside the cooldown before `t` (newest first; the
-- list is capped, so the walk is bounded).
local function insideCooldown(list, zoneId, t, cooldown)
    if not zoneId then return false end
    local want = b36(zoneId)
    for i = #list, 1, -1 do
        local st, z = list[i]:match("^([^,]*),([^,]*)")
        st = un36(st)
        if st and t - st < cooldown and t >= st then
            if z == want then return true end
        elseif st and t - st >= cooldown then
            return false
        end
    end
    return false
end

-- The person's identity and the facts that live on the person (race, class, sex).
local function updateIdentity(p, name, realm, s)
    p.name = name
    if not NS.Compat.RegionalNames() then p.realm = realm or p.realm or ownRealm() end
    local guid = plainText(s.guid)
    if guid then p.guid = guid end
    p.class = plainText(s.class) or p.class
    p.race = plainText(s.race) or p.race
    p.sex = plainNumber(s.sex) or p.sex
    return guid
end

-- Level and guild milestones; answers whether either changed from a known value.
local function updateMilestones(p, level, guild, t)
    local broke = false
    if level and level ~= p.level then
        broke = p.level ~= nil
        p.levels[#p.levels + 1] = { t, level }
        p.firstLevel = p.firstLevel or level
        p.level = level
    end
    if guild and guild ~= p.guild then
        broke = broke or p.guild ~= nil
        p.guilds[#p.guilds + 1] = { t, guild }
        p.guild = guild
    end
    return broke
end

local function resolveKey(r, s)
    local name, realm = splitName(s.name, s.realm)
    if name then return Store.Key(name, realm), name, realm end
    local guid = plainText(s.guid)
    local key = guid and r.guids[guid]
    local p = key and r.people[key]
    if p then return key, p.name, p.realm end
    return nil
end

-- lastSeen and lastZone follow every report, kept or deduped; firstSeen the earliest.
local function touch(p, t, zone)
    if not p.lastSeen or t >= p.lastSeen then
        p.lastSeen = t
        p.lastZone = zone or p.lastZone
    end
    if p.firstSeen == nil or t < p.firstSeen then p.firstSeen = t end
end

-- Store `sighting` on `key` unless the cooldown in its zone holds and nothing broke it; answers
-- whether it was stored. The per-person cap drops the oldest.
local function addSighting(r, key, broke, sighting)
    local cooldown, _, _, perPerson = config()
    local list = r.sightings[key]
    if not list then
        list = {}
        r.sightings[key] = list
    end
    local zoneId = sighting.zone and index(r.intern.zones)[sighting.zone]
    if not broke and insideCooldown(list, zoneId, sighting.t, cooldown) then return false end
    list[#list + 1] = Store.Pack(sighting)
    while #list > perPerson do table.remove(list, 1) end
    return true
end

--- Record one sighting (spec §6.1-§6.3). `s` = { name, realm?, guid?, level?, guild?, race?, class?,
--- sex?, zone, subzone?, source, t, by? }; `source` is who|nameplate|target|mouseover|group|inspect,
--- `by` the character that saw it (default: the player's). Every call updates the person's
--- lastSeen and lastZone; a sighting is stored only past the cooldown in that zone or on a level or
--- guild change. A secret field is dropped; a secret or missing name (with no known GUID) skips.
--- @param s table
--- @return string "new"|"deduped"|"skipped"
function Store.Record(s)
    if type(s) ~= "table" then return "skipped" end
    local t, source = plainNumber(s.t), plainString(s.source)
    if not (t and SOURCE_CODE[source]) then return "skipped" end
    local r = home()
    local key, name, realm = resolveKey(r, s)
    if not key then return "skipped" end

    local p = r.people[key]
    if not p then
        p = newPerson(key, t)
        r.people[key] = p
    end
    local guid = updateIdentity(p, name, realm, s)
    if guid then r.guids[guid] = key end
    local level, guild = plainNumber(s.level), plainString(s.guild)
    local broke = updateMilestones(p, level, guild, t)
    local zone = plainText(s.zone)
    touch(p, t, zone)

    local stored = addSighting(r, key, broke, {
        t = t, zone = zone, subzone = plainText(s.subzone), level = level, guild = guild, source = source,
        by = plainText(s.by) or NS.Compat.CharacterKey(),
    })
    changed(key)
    return stored and "new" or "deduped"
end

-- ── reads ────────────────────────────────────────────────────────────────────────────────────

--- The person summary for `key`, or nil. The live table: read it, never write it (the setters below
--- are the only writers). Shape: docs/schema.md.
--- @param key string
--- @return table|nil
function Store.Person(key)
    if type(key) ~= "string" then return nil end
    return root().people[key]
end

--- The key a GUID was last seen under, or nil.
--- @param guid string
--- @return string|nil
function Store.KeyForGUID(guid)
    guid = plainText(guid)
    if not guid then return nil end
    return root().guids[guid] or (overlay and home().guids[guid]) or nil
end

--- An iterator over `key`'s sightings, newest first, each decoded (Store.Unpack's shape).
--- @param key string
--- @return function
function Store.Sightings(key)
    local list = type(key) == "string" and root().sightings[key] or nil
    local i = list and #list + 1 or 0
    return function()
        while list and i > 1 do
            i = i - 1
            local s = Store.Unpack(list[i])
            if s then return s end
        end
        return nil
    end
end

local function clock()
    return debugprofilestop and debugprofilestop() or os.clock() * 1000
end

local function snapshotKeys(r)
    local keys = {}
    for key in pairs(r.sightings) do keys[#keys + 1] = key end
    return keys
end

-- Append `key`'s sightings (newest first) that `filter` keeps to `chunk`, each carrying `.key`.
local function collect(r, key, filter, chunk)
    local p, list = r.people[key], r.sightings[key]
    if not list then return end
    for i = #list, 1, -1 do
        local s = Store.Unpack(list[i])
        if s then
            s.key = key
            if not filter or filter(s, p) then chunk[#chunk + 1] = s end
        end
    end
end

-- Run `fn` next frame (C_Timer.After), or now with no timer API.
local function later(fn)
    if C_Timer and C_Timer.After then
        C_Timer.After(0, fn)
    else
        return fn()
    end
end

--- Walk every sighting in steps (one per frame through C_Timer.After, straight through without
--- it): `filter(sighting, person)` keeps a sighting (nil filter keeps all), `chunkFn(list)` gets
--- each step's kept sightings (each carries `.key`), `doneFn(total)` the kept count at the end.
--- Answers a handle whose Cancel() stops the walk.
--- @param filter function|nil
--- @param chunkFn function|nil
--- @param doneFn function|nil
--- @return table
function Store.AllSightings(filter, chunkFn, doneFn)
    local walker, total = Store.Walker(filter), 0
    local handle = { stopped = false }
    function handle.Cancel() handle.stopped = true end
    local function step()
        if handle.stopped then return end
        local chunk, done = walker.Step(Store.CHUNK_MS)
        total = total + #chunk
        if #chunk > 0 and chunkFn then chunkFn(chunk) end
        if not done then return later(step) end
        if doneFn then doneFn(total) end
    end
    step()
    return handle
end

--- The walk AllSightings steps, for a caller that drives its own steps (the History tab's gather,
--- the export's stepped build): `walker.Step(budgetMs)` answers the next step's kept sightings (each
--- whole person, newest first, each carrying `.key`) and whether the walk is done. A step stops at
--- CHUNK_PEOPLE people or `budgetMs`; a nil budget walks to the end in one call. The keys are
--- snapshotted when the walker is made.
--- @param filter function|nil
--- @return table { Step = fn(budgetMs) -> chunk, done }
function Store.Walker(filter)
    local r = root()
    local keys, pos = snapshotKeys(r), 1
    local walker = {}
    function walker.Step(budgetMs)
        local start, chunk, walked = clock(), {}, 0
        while pos <= #keys and (budgetMs == nil
                or (walked < Store.CHUNK_PEOPLE and clock() - start < budgetMs)) do
            collect(r, keys[pos], filter, chunk)
            pos, walked = pos + 1, walked + 1
        end
        return chunk, pos > #keys
    end
    return walker
end

--- A walk over the person summaries in steps, for a caller that tallies people rather than sightings
--- (the Guilds tab): `walker.Step(budgetMs, fn)` calls `fn(key, person)` for the next people (the live
--- tables: read them, never write them) and answers whether the walk is done. A step stops at
--- CHUNK_PEOPLE people or `budgetMs`; a nil budget walks to the end in one call. The keys are
--- snapshotted when the walker is made, and a person forgotten since is skipped.
--- @return table { Step = fn(budgetMs, fn) -> done }
function Store.PeopleWalker()
    local r = root()
    local keys, pos = {}, 1
    for key in pairs(r.people) do keys[#keys + 1] = key end
    local walker = {}
    function walker.Step(budgetMs, fn)
        local start, walked = clock(), 0
        while pos <= #keys and (budgetMs == nil
                or (walked < Store.CHUNK_PEOPLE and clock() - start < budgetMs)) do
            local key = keys[pos]
            local p = r.people[key]
            if p then fn(key, p) end
            pos, walked = pos + 1, walked + 1
        end
        return pos > #keys
    end
    return walker
end

--- How many sightings are stored for `key` (the recruiting view's Seen ×).
--- @param key string
--- @return number
function Store.SightingCount(key)
    local list = type(key) == "string" and root().sightings[key] or nil
    return list and #list or 0
end

-- ── notes, tags, contact ─────────────────────────────────────────────────────────────────────

-- The person for `key`, created bare when a note or tag lands on someone never seen.
local function personFor(key)
    if type(key) ~= "string" or key == "" then return nil end
    local r = root()
    local p = r.people[key]
    if not p then
        p = newPerson(key, nil)
        p.name = key:match("^[^%-]+") or key
        r.people[key] = p
    end
    return p
end

--- Set (or with nil / "" clear) the note on `key`. Notes are never pruned.
function Store.SetNote(key, text)
    local p = personFor(key)
    if not p then return end
    text = plainString(text)
    p.note = (text and text ~= "") and text or nil
    changed(key)
end

--- Add a tag { text, tone } to `key`. Tags are never pruned.
function Store.AddTag(key, text, tone)
    text = plainText(text)
    local p = text and personFor(key)
    if not p then return end
    p.tags = p.tags or {}
    p.tags[#p.tags + 1] = { text = text, tone = plainText(tone) }
    changed(key)
end

--- Remove `key`'s tag number `i`.
function Store.RemoveTag(key, i)
    local p = Store.Person(key)
    if not (p and p.tags and p.tags[i]) then return end
    table.remove(p.tags, i)
    changed(key)
end

--- Mark `key` as contacted at time `t`.
function Store.MarkContacted(key, t)
    local p = personFor(key)
    if not p then return end
    p.contacted = plainNumber(t)
    changed(key)
end

-- ── the inspect cache (modules/Inspect.lua decides, this writes) ──────────────────────────────

--- Store an inspect of the player `who` describes (Compat.UnitPlayer's shape: name, realm?, guid?,
--- class?, race?, sex?) as their `inspect` = { t, ilvl, items = {[slot] = link}, spec, talents },
--- replacing the last one. The person is created when never seen. A secret or non-item link, and
--- any other secret field, is dropped; a read with neither an item nor an item level stores nothing.
--- Answers the key, or nil when nothing was stored.
--- @param who table
--- @param data table { t, ilvl?, items?, spec?, talents? }
--- @return string|nil
function Store.SetInspect(who, data)
    if type(who) ~= "table" or type(data) ~= "table" then return nil end
    local t = plainNumber(data.t)
    if not t then return nil end
    local items, any = {}, false
    for slot, link in pairs(type(data.items) == "table" and data.items or {}) do
        link = plainText(link)
        if type(slot) == "number" and link and link:find("|Hitem:", 1, true) then
            items[slot], any = link, true
        end
    end
    local ilvl = plainNumber(data.ilvl)
    if not (any or ilvl) then return nil end
    local r = home()
    local key, name, realm = resolveKey(r, who)
    if not key then return nil end
    local p = r.people[key]
    if not p then
        p = newPerson(key, nil)
        r.people[key] = p
    end
    local guid = updateIdentity(p, name, realm, who)
    if guid then r.guids[guid] = key end
    p.inspect = { t = t, ilvl = ilvl, items = items, spec = plainNumber(data.spec),
        talents = plainText(data.talents) }
    changed(key)
    return key
end

-- ── groups with you (spec §6.6; modules/Groups.lua decides, these write) ──────────────────────

-- `key`'s open group entry (always the newest), or nil.
local function openEntry(r, key)
    local p = r.people[key]
    local g = p and p.groups and p.groups[#p.groups]
    if g and g.stop == nil then return g, p end
    return nil, p
end

--- Open a group entry at `t` for the member `who` describes (Compat.UnitPlayer's shape: name, realm?,
--- guid?, class?, race?, sex?) in `place` = { zone?, instance?, difficulty? }, or continue the one
--- already open (a roster pass that changes nothing, a /reload inside the group). The person is
--- created when the member was never seen. Answers the key, and true when a new entry opened; nil
--- for a secret or missing name with no known GUID. Level and guild are a sighting's business.
--- @param who table
--- @param t number
--- @param place table|nil
--- @return string|nil key, boolean|nil opened
function Store.OpenGroup(who, t, place)
    t = plainNumber(t)
    if type(who) ~= "table" or not t then return nil end
    local r = home()
    local key, name, realm = resolveKey(r, who)
    if not key then return nil end
    local open, p = openEntry(r, key)
    if open then
        open.seen = nil
        r.groupsOpen[key] = true
        return key, false
    end
    if not p then
        p = newPerson(key, nil)
        r.people[key] = p
    end
    local guid = updateIdentity(p, name, realm, who)
    if guid then r.guids[guid] = key end
    place = type(place) == "table" and place or {}
    p.groups = p.groups or {}
    p.groups[#p.groups + 1] = { start = t, zone = plainText(place.zone), instance = plainText(place.instance),
        difficulty = plainText(place.difficulty), loot = {} }
    while #p.groups > Store.GROUPS_CAP do table.remove(p.groups, 1) end
    r.groupsOpen[key] = true
    changed(key)
    return key, true
end

--- Close `key`'s open group entry at `t` (nil: where it was last stamped, else its start). Answers
--- whether one was open.
--- @param key string
--- @param t number|nil
--- @return boolean
function Store.CloseGroup(key, t)
    local r = home()
    if type(key) ~= "string" then return false end
    r.groupsOpen[key] = nil
    local g = openEntry(r, key)
    if not g then return false end
    g.stop = plainNumber(t) or g.seen or g.start
    if g.stop < g.start then g.stop = g.start end
    g.seen = nil
    changed(key)
    return true
end

--- Name the instance `key`'s open group went into, unless the entry already names one.
--- @param key string
--- @param instance string
--- @param difficulty string|nil
--- @return boolean whether the entry changed
function Store.GroupPlace(key, instance, difficulty)
    instance = plainText(instance)
    local g = instance and type(key) == "string" and openEntry(home(), key)
    if not g or g.instance then return false end
    g.instance, g.difficulty = instance, plainText(difficulty)
    changed(key)
    return true
end

--- Add the item `link` that `key` received at `t` to their open group entry. Answers whether it was
--- stored (no open entry, a secret or non-item link, or a full entry store nothing).
--- @param key string
--- @param t number
--- @param link string
--- @return boolean
function Store.GroupLoot(key, t, link)
    t, link = plainNumber(t), plainText(link)
    if not (t and link and link:find("|Hitem:", 1, true)) or type(key) ~= "string" then return false end
    local g = openEntry(home(), key)
    if not g then return false end
    g.loot = g.loot or {}
    if #g.loot >= Store.LOOT_CAP then return false end
    g.loot[#g.loot + 1] = { t, link }
    changed(key)
    return true
end

--- Stamp `t` on every open group entry: the time a session or a running addon last saw the group,
--- which a stale entry closes at when the next session finds the member gone (the logout, the
--- stand-down).
--- @param t number
function Store.StampGroups(t)
    t = plainNumber(t)
    if not t then return end
    local r = home()
    for key in pairs(r.groupsOpen) do
        local g = openEntry(r, key)
        if g then g.seen = t else r.groupsOpen[key] = nil end
    end
end

--- The keys whose newest group entry is open (a fresh list).
--- @return string[]
function Store.OpenGroups()
    local r, out = home(), {}
    for key in pairs(r.groupsOpen) do
        if openEntry(r, key) then out[#out + 1] = key else r.groupsOpen[key] = nil end
    end
    return out
end

-- ── retention ────────────────────────────────────────────────────────────────────────────────

local function keeps(p)
    return p ~= nil and ((p.note ~= nil and p.note ~= "") or (p.tags ~= nil and #p.tags > 0))
end

-- When the person was last with the player: last seen, or the newest group's end (or its last
-- stamp, or now for one still open), whichever is later. A member grouped out of sight has no
-- sighting, and the group alone keeps them.
local function lastActive(p, now)
    local t = p.lastSeen or 0
    local g = p.groups and p.groups[#p.groups]
    if g then
        local gt = g.stop or (g.seen and math.max(g.seen, g.start or 0)) or now
        if gt and gt > t then t = gt end
    end
    -- an inspect made where sightings are not recorded (a capital with the switch off) is still a
    -- meeting: it keeps the person as a group does
    local it = p.inspect and p.inspect.t
    if it and it > t then t = it end
    return t
end

local function dropPerson(r, key)
    local p = r.people[key]
    if p and p.guid and r.guids[p.guid] == key then r.guids[p.guid] = nil end
    r.groupsOpen[key] = nil
    r.people[key] = nil
    r.sightings[key] = nil
end

-- Drop from `list` every sighting older than `cutoff`, then down to `cap`; answers the count left.
local function trim(list, cutoff, cap, hist)
    local n = 0
    for i = 1, #list do
        local v = list[i]
        local t = packedT(v)
        if t and t >= cutoff then
            n = n + 1
            list[n] = v
        end
    end
    for i = #list, n + 1, -1 do list[i] = nil end
    while #list > cap do table.remove(list, 1) end
    if hist then
        for i = 1, #list do
            local h = math.floor((packedT(list[i]) or 0) / 3600)
            hist[h] = (hist[h] or 0) + 1
        end
    end
    return #list
end

-- Phase 1, per key: the sightings window, the per-person cap, the stale people; builds the hour
-- histogram the global cap reads.
local function pruneOne(r, st, key)
    local p, list = r.people[key], r.sightings[key]
    if p and not keeps(p) and lastActive(p, st.now) < st.peopleCutoff then
        dropPerson(r, key)
        st.removed = true
        return
    end
    if list then
        local before = #list
        st.total = st.total + trim(list, st.sightCutoff, st.perPerson, st.hist)
        if #list ~= before then st.removed = true end
        if #list == 0 then r.sightings[key] = nil end
    end
end

-- The hour before which every sighting goes so the total fits the global cap.
local function capCutoff(st)
    local hours = {}
    for h in pairs(st.hist) do hours[#hours + 1] = h end
    table.sort(hours)
    local over = st.total - Store.GLOBAL_CAP
    for _, h in ipairs(hours) do
        over = over - st.hist[h]
        if over <= 0 then return (h + 1) * 3600 end
    end
    return math.huge
end

local function startPrune(r, now)
    local _, sightDays, peopleDays, perPerson = config()
    local keys = {}
    for key in pairs(r.people) do keys[#keys + 1] = key end
    for key in pairs(r.sightings) do
        if not r.people[key] then keys[#keys + 1] = key end
    end
    return {
        root = r, keys = keys, pos = 1, phase = 1, total = 0, hist = {}, perPerson = perPerson, now = now,
        sightCutoff = now - sightDays * DAY, peopleCutoff = now - peopleDays * DAY,
    }
end

-- One bounded slice of the running pass; answers true when the pass has finished.
local function pruneSlice(st, budgetMs, start)
    local r = st.root
    while st.pos <= #st.keys do
        local key = st.keys[st.pos]
        st.pos = st.pos + 1
        if st.phase == 1 then
            pruneOne(r, st, key)
        else
            local list = r.sightings[key]
            if list then
                trim(list, st.capCutoff, st.perPerson)
                if #list == 0 then r.sightings[key] = nil end
            end
        end
        if st.pos % 32 == 0 and clock() - start >= budgetMs then return false end
    end
    if st.phase == 1 and st.total > Store.GLOBAL_CAP then
        st.phase, st.pos, st.removed = 2, 1, true
        st.capCutoff = capCutoff(st)
        return false
    end
    return true
end

--- Prune for at most `budgetMs` (spec §6.5): sightings older than Keep sightings for, the per-person
--- cap, people not seen for Keep people for (never one with a note or tag), then the global cap,
--- oldest first. Resumable: call once per frame until it answers true. The keys are snapshot when a
--- pass starts, so records made between slices are safe (a person added mid-pass waits for the next).
--- @param now number
--- @param budgetMs number
--- @return boolean done
function Store.Prune(now, budgetMs)
    local r = home()
    if not pruneState or pruneState.root ~= r then pruneState = startPrune(r, now) end
    local st = pruneState
    if not pruneSlice(st, budgetMs or 5, clock()) then return false end
    pruneState = nil
    if st.removed then changed(nil) end
    return true
end

--- Delete one of `key`'s sightings, the one stored at time `t` (the History tab's row menu). The
--- person's summary stays. Answers whether a sighting went.
--- @param key string
--- @param t number
--- @return boolean
function Store.DeleteSighting(key, t)
    local r = root()
    local list = type(key) == "string" and r.sightings[key] or nil
    if not list or type(t) ~= "number" then return false end
    for i = #list, 1, -1 do
        if packedT(list[i]) == t then
            table.remove(list, i)
            if #list == 0 then r.sightings[key] = nil end
            changed(key)
            return true
        end
    end
    return false
end

--- Forget `key` entirely: summary, sightings, note and tags. Answers whether anything was there.
--- @param key string
--- @return boolean
function Store.Forget(key)
    local r = root()
    if type(key) ~= "string" or not (r.people[key] or r.sightings[key]) then return false end
    dropPerson(r, key)
    changed(key)
    return true
end

--- Purge all history (spec §6.5): every sighting and every person summary, groups with you
--- included. A person with a note or tag keeps the note, the tags and who they are (name, realm,
--- GUID, race, class, sex); their history goes. PERSON_UPDATED fires once with a nil key (everyone changed).
function Store.Purge()
    local r = root()
    local kept = {}
    for key, p in pairs(r.people) do
        if keeps(p) then
            kept[key] = { key = key, guid = p.guid, name = p.name, realm = p.realm, class = p.class,
                race = p.race, sex = p.sex, note = p.note, tags = p.tags, levels = {}, guilds = {} }
        end
    end
    r.people, r.sightings, r.guids, r.groupsOpen = kept, {}, {}, {}
    for key, p in pairs(kept) do
        if p.guid then r.guids[p.guid] = key end
    end
    r.intern = nil
    ensure(r)
    pruneState = nil
    changed(nil)
end

local function personBytes(p)
    local bytes = 160 + #(p.note or "") + 24 * (#(p.levels or {}) + #(p.guilds or {}))
    for _, g in ipairs(p.groups or {}) do
        bytes = bytes + 96
        for _, l in ipairs(g.loot or {}) do bytes = bytes + 40 + #(l[2] or "") end
    end
    return bytes
end

local function listBytes(list, from, to)
    local bytes = 0
    for i = from, to do bytes = bytes + #list[i] + 24 end
    return bytes
end

--- Counts and an estimate of the store's size in bytes, in steps (the History and Insights tabs'
--- footers): `walker.Step(budgetMs)` sizes the next people, sighting lists or intern entries and
--- answers whether it is done; `walker.Result()` answers { people, sightings, bytes } once done. A
--- step stops at CHUNK_PEOPLE people or lists, or STATS_ENTRIES intern entries, or `budgetMs`; a nil
--- budget sizes everything in one call. The keys are snapshotted when the walker is made, and a person
--- or list gone since is skipped.
--- @return table { Step = fn(budgetMs) -> done, Result = fn() -> table|nil }
function Store.StatsWalker()
    local r = root()
    local people, sightings, bytes = 0, 0, 0
    local pkeys, skeys, lists = {}, {}, {}
    for key in pairs(r.people) do pkeys[#pkeys + 1] = key end
    for key in pairs(r.sightings) do skeys[#skeys + 1] = key end
    for _, list in pairs(r.intern) do lists[#lists + 1] = list end
    local phase, pos, entry, done = 1, 1, 1, false
    local walker = {}
    function walker.Step(budgetMs)
        local start, walked = clock(), 0
        local function more() return budgetMs == nil or (walked < Store.CHUNK_PEOPLE and clock() - start < budgetMs) end
        while phase == 1 and pos <= #pkeys and more() do
            local p = r.people[pkeys[pos]]
            if p then people, bytes = people + 1, bytes + personBytes(p) end
            pos, walked = pos + 1, walked + 1
        end
        if phase == 1 and pos > #pkeys then phase, pos = 2, 1 end
        while phase == 2 and pos <= #skeys and more() do
            local list = r.sightings[skeys[pos]]
            if list then sightings, bytes = sightings + #list, bytes + listBytes(list, 1, #list) end
            pos, walked = pos + 1, walked + 1
        end
        if phase == 2 and pos > #skeys then phase, pos = 3, 1 end
        while phase == 3 and pos <= #lists and more() do
            local list = lists[pos]
            local to = budgetMs == nil and #list or math.min(#list, entry + Store.STATS_ENTRIES - 1)
            bytes = bytes + listBytes(list, entry, to)
            entry, walked = to + 1, walked + 1
            if entry > #list then pos, entry = pos + 1, 1 end
        end
        if phase == 3 and pos > #lists then done = true end
        return done
    end
    function walker.Result()
        if not done then return nil end
        return { people = people, sightings = sightings, bytes = bytes }
    end
    return walker
end

--- Counts and an estimate of the store's size in bytes: { people, sightings, bytes }, in one call (a
--- StatsWalker run to its end). Walks every list, so it is for the diagnostics and the settings page,
--- never a frame loop: the tabs' footers step a StatsWalker.
--- @return table
function Store.Stats()
    local w = Store.StatsWalker()
    w.Step(nil)
    return w.Result()
end
