local _, NS = ...
-- modules/Store.lua — NS.Store, the one owner of Better Who's persistent history (spec §6): the
-- person key, the sighting record and its cooldown, the person summary, notes and tags, retention
-- (prune and the caps), forget and purge. Capture, the /who runner and the hooks write through
-- Record; the UI reads through Person, Sightings and the walks (modules/StoreWalk.lua) and listens for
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
-- difficulty, sub}}`, oldest first (older ones have no sub-zone; `sub` is in the instance once one names the
-- entry); modules/Groups.lua decides when an entry opens and
-- closes and writes through OpenGroup, CloseGroup, GroupPlace and StampGroups. At most one
-- entry per person is open, and it is always the newest.
--
-- CONTACTS WITH YOU live there as well, `contacts`, an array of packed strings; modules/StoreContacts.lua,
-- another of this store's files, writes and reads them.
--
-- THE INSPECT CACHE (spec §5's Gear) lives on the person too, `inspect = {t, ilvl, items, slots,
-- partial, spec, talents, trees, treesT, pvp, nearby}`, the last read only; modules/Inspect.lua decides when and
-- writes through Store.SetInspect, which is modules/StoreInspect.lua's, this store's other file (its seam is
-- Store.__parts). `nearby` marks one only the nearby pass asked for: the prune keeps the newest
-- NEARBY_CAP of those and drops the inspect, never the person, past that (nearbyOnly says whose may go).
-- `stats`, the statistics read after an inspect, goes with it (modules/StoreStats.lua, which writes it).
--
-- WHAT A UNIT SHOWS (the title, the guild rank, the faction, the Mythic+ rating) lives on the person and
-- follows every unit source, a deduped sighting too; a /who row knows none of it and changes none. The
-- title is a pattern (Compat.UnitTitle) that only Store.Titled (modules/StoreInspect.lua) may fill in.
--
-- TIMES SEEN is a lifetime count on the person, `seen`: Record raises it by one each time it stores a
-- new sighting (never for one inside the cooldown), and only the clean-up of capital nameplates
-- (modules/StoreClean.lua) lowers it. The per-person cap, the prune and a deleted row leave it alone; it
-- goes with the person (Forget) and with the history (Purge). Schema step 4 starts it from the sightings still kept (BackfillSeen).
--
-- THE PLAYER'S CHARACTERS: `charClass[name]` is the class token of each of the player's own characters,
-- by the "seen by" name (Compat.CharacterKey), stamped at login (a STAND_UP step, at the end). It is
-- not history, so neither prune nor Purge touches it.
--
-- THE KEY (spec §6.2) is an identity, never displayed: "Name-realm" with the name's letters folded
-- to a capital and lower case and the realm stripped of spaces and hyphens and lowercased, the
-- player's own realm filled in when a source gives none. With regional names (WoW Forever,
-- forever-quirks-§4) a character is its whole name and the key is that name alone, each word folded.
-- The GUID is stored on the person and indexed, so a name-only /who result and a GUID-bearing unit
-- with the same name are one person. ASCII and the Latin-1 letters (U+00C0..U+00FE) fold.
--
-- THE BUDGET. BetterWhoDB is one file, which the client loads as one Lua chunk, and Lua 5.1 lets a chunk hold
-- 262,143 different constants (every string and number written in it). A file with more does not load ("constant
-- table overflow"): the addon would start empty and write that over the history at logout. PEOPLE_CAP and
-- GLOBAL_CAP together pass it, so the prune adds up about how many constants the people it leaves take (weigh)
-- and trims the sightings, then the people, to CONSTANT_BUDGET. People who are kept stay whatever they weigh.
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
-- The people cap (BetterWho#3, builder's call): the person summaries the perf scenarios measure. Keep
-- people for bounds them by time; in a people-heavy year (most players seen once) this bounds them by
-- count too, the people last with the player longest ago going first, never one who is kept
-- (modules/StoreKeep.lua).
Store.PEOPLE_CAP = 30000
-- The constants the history may take in its file (THE BUDGET), by the weights below. What is left of Lua's
-- 262,143 is for the rest of the file (settings, talent layouts, searches: about 2,000; a perf capture) and for
-- what a session adds until the next login's prune: a new player with one sighting is 5, so about 12,000 of them.
Store.CONSTANT_BUDGET = 200000
-- The sightings the budget always leaves; past that the people make room, never one who is kept.
Store.SIGHTINGS_FLOOR = 10000
-- A walk's step (modules/StoreWalk.lua) takes this many people at most, inside its time budget.
Store.CHUNK_PEOPLE = 400
-- A StatsWalker step sizes this many intern entries at most.
Store.STATS_ENTRIES = 2000
Store.CHUNK_MS = 4
-- Walker.Process: the walk's first share of a step's budget (the rest is the caller's work on the
-- chunk), and the floors that keep a walk moving (BW-PERF; docs/performance.md).
Store.WALK_SHARE = 0.4
Store.WALK_MIN_SHARE = 0.05
Store.WALK_MIN_MS = 0.25
-- Groups with you (builder's call): the newest GROUPS_CAP entries per person.
Store.GROUPS_CAP = 50
-- Inspects only the nearby pass asked for (builder's call): a crowd's gear would outgrow the history.
Store.NEARBY_CAP = 500

local SOURCE_CODE = { who = "w", nameplate = "n", target = "t", mouseover = "m", group = "g", inspect = "i" }
local SOURCE_NAME = {}
for name, code in pairs(SOURCE_CODE) do SOURCE_NAME[code] = name end

local attached   -- a root Store.Attach handed in, else BetterWhoDB.global
local overlay    -- the sample root Store.Overlay laid over it (test mode), else nil

-- ── the root ─────────────────────────────────────────────────────────────────────────────────

-- Whether every table of the root is there already.
local function isMade(r)
    local i = r.intern
    if not (r.people and r.sightings and r.guids and r.groupsOpen and r.saved and i) then return false end
    return (i.zones and i.guilds and i.chars) and true or false
end

local function ensure(r)
    -- every read goes through here (Store.Person once a row, 30,000 a Guilds list): a made root
    -- answers after reads alone (BW-PERF)
    if isMade(r) then return r end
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
local pruneRules   -- who that pass keeps (modules/StoreKeep.lua); nil once a rule changed under it

-- THE ROSTER (BW-PERF), runtime only and never saved: per root, every key that has a person or a
-- sighting list, in an append-only array `list[1..n]` with `has[key]`. Every write that creates a
-- person or a list appends its key (track), so a walk or a prune pass takes the first n keys as its
-- snapshot without copying anything (the copy was a 30,000-key pass in one frame: 3 ms warm, past
-- 20 ms headless after a collect). A key whose person and list are gone stays until the prune
-- compacts the roster (a resumable walk over the array, its last phase), and every walker skips it.
-- Built from the tables on a root's first need: at load for the player's own (Store.Warm, from
-- OnInitialize, on the loading screen), on first use for any other root.
local rosters = setmetatable({}, { __mode = "k" })
local warmed   -- Store.Warm's figures (Store.LoadStats)

local function roster(r)
    local ro = rosters[r]
    if not ro then
        local list, has, n = {}, {}, 0
        for key in pairs(r.people) do
            n = n + 1
            list[n], has[key] = key, true
        end
        for key in pairs(r.sightings) do
            if not has[key] then
                n = n + 1
                list[n], has[key] = key, true
            end
        end
        ro = { list = list, has = has, n = n, dead = 0 }
        rosters[r] = ro
    end
    return ro
end

-- A key that now has a person or a list joins the roster (and the compaction in flight, if any).
local function track(r, key)
    local ro = rosters[r]
    if not ro then return end   -- not built yet: the build reads the tables
    if not ro.has[key] then
        local n = ro.n + 1
        ro.list[n], ro.has[key], ro.n = key, true, n
    end
    local c = ro.compact
    if c and not c.has[key] then
        local n = c.n + 1
        c.list[n], c.has[key], c.n = key, true, n
    end
end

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

--- What the store reads now: the player's own history, or the sample world test mode or a simulation laid
--- over it. To compare only, so a tab knows that its rows came from another one. Never read or written.
--- @return table
function Store.World() return root() end

--- Create the store's tables (the schema step 2 migration, core/Database.lua).
function Store.EnsureTables(r)
    ensure(r)
end

--- Build the roster of the store's own root now (THE ROSTER): OnInitialize calls it at load, on the
--- loading screen, so no frame pays for the build. The build's figures are kept for LoadStats.
function Store.Warm()
    local r = home()
    if rosters[r] then return end
    local now = debugprofilestop or function() return os.clock() * 1000 end
    local kb, t = collectgarbage("count"), now()
    local people = roster(r).n
    warmed = { ms = now() - t, mb = math.max(0, collectgarbage("count") - kb) / 1024, people = people }
end

--- What the login's build of the roster took (the diagnostics report's line, performance-§14); nil before it.
--- @return table|nil { ms, mb, people }
function Store.LoadStats() return warmed end

--- The roster's size and how many of its keys are gone since its last compaction (the suites, the
--- diagnostics). Builds the roster when it is not built yet.
--- @return number n, number dead
function Store.RosterStats()
    local ro = roster(root())
    return ro.n, ro.dead
end

--- The saved searches' table, `{ list = {entry...}, nextId }`, made on first use. Live: modules/Saved.lua
--- is its only writer (docs/schema.md).
--- @return table
function Store.SavedSearches()
    return root().saved
end

--- The recent searches' list, newest first. Live: modules/Saved.lua is its only writer
--- (docs/schema.md); `make` puts an empty one in the root for it to write.
--- @param make boolean|nil
--- @return table[]
function Store.RecentSearches(make)
    local r = root()
    if make then r.recentSearches = r.recentSearches or {} end
    return r.recentSearches or {}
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

-- `s` packed against root `r`'s intern lists. The record passes the root it writes the string into
-- (the real one, also in test mode), so the ids always index that root's lists (BW-RVW-01).
local function pack(r, s)
    local i = r.intern
    local guild = ""
    if s.guild == "" then guild = "0" elseif s.guild ~= nil then guild = b36(intern(i.guilds, s.guild)) end
    return table.concat({
        b36(s.t), idField(i.zones, s.zone), idField(i.zones, s.subzone),
        s.level and b36(s.level) or "", guild, SOURCE_CODE[s.source] or "", idField(i.chars, s.by),
    }, ",")
end

--- A sighting packed into the store's string form (docs/schema.md). `s` is
--- { t, zone?, subzone?, level?, guild?, source, by? }. Interns into the root the window reads (the
--- overlay in test mode); the record packs into the root it writes.
--- @param s table
--- @return string
function Store.Pack(s)
    return pack(root(), s)
end

local PACKED = "^([^,]+),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*)$"

--- A packed sighting decoded: { t, zone, subzone, level, guild, source, by }. Nil when malformed.
--- @param packed string
--- @return table|nil
function Store.Unpack(packed)
    return Store.UnpackInto(packed, nil)
end

--- Store.Unpack into `s` (nil: a new table): every field written, the walk's own (key, name, race,
--- class, up) cleared. For a walk that reuses its rows (Store.Walker's `reuse`). Nil when malformed.
--- @param packed string
--- @param s table|nil
--- @return table|nil
function Store.UnpackInto(packed, s)
    if type(packed) ~= "string" then return nil end
    local t, z, sz, lvl, g, src, by = packed:match(PACKED)
    t = un36(t)
    if not t then return nil end
    local i = root().intern
    local guild
    if g == "0" then guild = "" elseif g ~= "" then guild = i.guilds[un36(g)] end
    if s then
        s.t, s.zone, s.subzone, s.level = t, i.zones[un36(z) or 0], i.zones[un36(sz) or 0], un36(lvl)
        s.guild, s.source, s.by = guild, SOURCE_NAME[src], i.chars[un36(by) or 0]
        s.key, s.name, s.race, s.class, s.up = nil, nil, nil, nil, nil
        return s
    end
    -- the fields a walk adds (key; the History and Insights reads' name, race, class and level-up
    -- mark) are named nil here, so the table is made at its final size and never grows a second time
    -- (BW-PERF: a rehash per sighting, 150,000 a read)
    return {
        t = t, zone = i.zones[un36(z) or 0], subzone = i.zones[un36(sz) or 0], level = un36(lvl),
        guild = guild, source = SOURCE_NAME[src], by = i.chars[un36(by) or 0],
        key = nil, name = nil, race = nil, class = nil, up = nil,
    }
end

-- A packed sighting's time, read digit by digit: the prune reads it twice a sighting, and a
-- substring per read was 150,000 short strings of garbage a pass (BW-PERF).
local byte = string.byte
local function packedT(packed)
    local c = byte(packed, 1)
    if not c or c == 44 then return nil end
    local n, i = 0, 1
    repeat
        if c >= 48 and c <= 57 then
            n = n * 36 + c - 48
        elseif c >= 97 and c <= 122 then
            n = n * 36 + c - 87
        else
            return nil
        end
        i = i + 1
        c = byte(packed, i)
    until c == nil or c == 44
    return n
end

-- ── messages ─────────────────────────────────────────────────────────────────────────────────

local function changed(key)
    NS.PersonFacts.Changed(key)
    if NS.bus and NS.MSG then NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, key) end
end

--- Tell that the person `key` changed, or with nil that everyone did: the one sender of NS.MSG.PERSON_UPDATED. The counts
--- over everyone are put right first, so whoever hears it reads the new ones.
--- @param key string|nil
function Store.Changed(key) changed(key) end

-- ── the record ───────────────────────────────────────────────────────────────────────────────

local held = {}   -- a retention limit's name -> the confirmed value, while a lower one is being asked about

--- Go by `value` for the retention limit `name` (sightingsDays, peopleDays, perPerson, or a setting of
--- modules/StoreKeep.lua's rules) whatever is stored, or with nil by the stored one again. settings/PageRows.lua
--- holds one while its question is open, so neither the prune nor a new sighting deletes by a value nobody confirmed.
--- @param name string
--- @param value number|boolean|nil
function Store.HoldLimit(name, value) held[name] = value end

local function limit(ret, name)
    return held[name] or ret[name] or NS.defaults.global.retention[name]
end

local function config()
    local p, g = NS.db and NS.db.profile, NS.db and NS.db.global
    local d = NS.defaults.profile
    local cap, ret = p and p.capture or d.capture, g and g.retention or NS.defaults.global.retention
    return cap.cooldown or d.capture.cooldown, limit(ret, "sightingsDays"), limit(ret, "peopleDays"),
        limit(ret, "perPerson")
end

-- A person with every fact a /who row and a sighting give is sixteen fields, which is one table size: a
-- seventeenth doubles the table (640 bytes a person, 30,000 at the cap). A person met as a unit pays it for
-- their faction, title and rank; the rest stay under it, so `tags` is made by the first tag (AddTag) and
-- its readers take nil for none, and a bare name stores no title.
local function newPerson(key, t)
    return { key = key, firstSeen = t, levels = {}, guilds = {} }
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

-- Set `p[field]` to `v` unless `v` is unknown (nil); answers whether that changed it.
local function put(p, field, v)
    if v == nil or p[field] == v then return false end
    p[field] = v
    return true
end

-- The title a source gave: a pattern sets it, a plain false (the bare name) clears it, nil says nothing.
local function putTitle(p, title)
    if isSecret(title) then return false end
    if title ~= false then return put(p, "title", plainText(title)) end
    local had = p.title ~= nil
    p.title = nil
    return had
end

-- The person's identity and the facts that live on the person (race, class, sex, title, faction).
-- `t` is when it was read. Answers the GUID given, and whether anything changed.
local function updateIdentity(p, name, realm, s, t)
    local news = put(p, "name", name)
    if not NS.Compat.RegionalNames() then news = put(p, "realm", realm or p.realm or ownRealm()) or news end
    local guid = plainText(s.guid)
    -- another character of this name: what was the old one's is not theirs (modules/StoreEncounter.lua)
    if guid and p.guid and p.guid ~= guid then Store.__parts.passed(p, guid, t) end
    news = put(p, "guid", guid) or news
    news = put(p, "class", plainText(s.class)) or news
    news = put(p, "race", plainText(s.race)) or news
    news = put(p, "sex", plainNumber(s.sex)) or news
    news = put(p, "faction", plainText(s.faction)) or news
    news = putTitle(p, s.title) or news
    return guid, news
end

-- The rank a source gave with the guild `guild`: kept only while that is the person's guild (a rank is a
-- word in one guild's own list). Answers whether it changed.
local function putRank(p, guild, rank)
    rank = plainText(rank)
    if not rank or guild == nil or guild == "" or p.guild ~= guild then return false end
    return put(p, "guildRank", rank)
end

-- The Mythic+ rating seen at `t`; answers whether the rating changed.
local function putRating(p, score, t)
    score = plainNumber(score)
    if not score or score <= 0 then return false end
    local m = p.mplus
    if m and m.score == score then
        m.t = math.max(m.t or t, t)
        return false
    end
    p.mplus = { score = score, t = t }
    return true
end

-- Level and guild milestones; answers whether either changed from a known value. Another guild, or
-- none, takes the rank held in the old one with it.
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
        p.guild, p.guildRank = guild, nil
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

-- lastSeen and lastZone follow every report, kept or deduped; firstSeen the earliest. Answers whether
-- any of them moved.
local function touch(p, t, zone)
    local news = false
    if not p.lastSeen or t >= p.lastSeen then
        news = put(p, "lastSeen", t)
        news = put(p, "lastZone", zone) or news
    end
    if p.firstSeen == nil or t < p.firstSeen then news = put(p, "firstSeen", t) or news end
    return news
end

-- Store `sighting` on `key` unless the cooldown in its zone holds and nothing broke it; answers
-- whether it was stored. The per-person cap drops the oldest.
local function addSighting(r, key, broke, sighting)
    local cooldown, _, _, perPerson = config()
    local list = r.sightings[key]
    if not list then
        list = {}
        r.sightings[key] = list
        track(r, key)
    end
    local zoneId = sighting.zone and index(r.intern.zones)[sighting.zone]
    if not broke and insideCooldown(list, zoneId, sighting.t, cooldown) then return false end
    list[#list + 1] = pack(r, sighting)
    while #list > perPerson do table.remove(list, 1) end
    return true
end

-- Lay a report's facts over `p`; answers whether one is news, and whether one breaks the cooldown.
local function updateFacts(p, s, t, zone, level, guild)
    local news = (level ~= nil and p.level == nil) or (guild ~= nil and p.guild == nil)
    local broke = updateMilestones(p, level, guild, t)
    news = putRank(p, guild, s.guildRank) or news
    news = putRating(p, s.mplus, t) or news
    return touch(p, t, zone) or news, broke
end

--- Record one sighting (spec §6.1-§6.3). `s` = { name, realm?, guid?, level?, guild?, race?, class?,
--- sex?, title?, guildRank?, faction?, mplus?, zone, subzone?, source, t, by? }; `source` is
--- who|nameplate|target|mouseover|group|inspect, `by` the character that saw it (default: the player's),
--- `title` Compat.UnitTitle's answer (false clears a stored one) and `mplus` a rating. Every call updates
--- the person's lastSeen and lastZone and the facts it knows (nil changes nothing); a sighting is stored
--- only past the cooldown in that zone or on a level or guild change. PERSON_UPDATED goes out when anything
--- changed. A secret field is dropped; a secret or missing name (with no known GUID) skips.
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
        track(r, key)
    end
    local guid, news = updateIdentity(p, name, realm, s, t)
    if guid then r.guids[guid] = key end
    Store.__parts.near(r, key, p, t, guid, source)
    local zone, level, guild = plainText(s.zone), plainNumber(s.level), plainString(s.guild)
    local learned, broke = updateFacts(p, s, t, zone, level, guild)
    local stored = addSighting(r, key, broke, {
        t = t, zone = zone, subzone = plainText(s.subzone), level = level, guild = guild, source = source,
        by = plainText(s.by) or NS.Compat.CharacterKey(),
    })
    if stored then p.seen = (p.seen or 0) + 1 end
    if stored or news or learned then changed(key) end
    return stored and "new" or "deduped"
end

--- The level and guild of `who` (Compat.UnitPlayer's shape) at `t` for someone the history knows, with no sighting: the
--- player's own character in a zone never recorded (modules/Self.lua).
--- @param who table
--- @param t number
function Store.Learn(who, t)
    local r = home()
    local key = resolveKey(r, who)
    local p = key and r.people[key]
    if not p then return end
    local level, guild = p.level, p.guild
    updateMilestones(p, plainNumber(who.level), plainString(who.guild), t)
    putRank(p, plainText(who.guild), who.guildRank)
    if p.level ~= level or p.guild ~= guild then changed(key) end
end

-- ── reads ────────────────────────────────────────────────────────────────────────────────────

--- The person summary for `key`, or nil. The live table: read it, never write it (the setters below
--- are the only writers). Shape: docs/schema.md. For someone the history does not know it is the guest,
--- who is shown and not kept (modules/StoreInspect.lua).
--- @param key string
--- @return table|nil
function Store.Person(key)
    if type(key) ~= "string" then return nil end
    local r = root()
    local p = r.people[key]
    if p then return p end
    local g = Store.__parts.guestRoot(r, key)
    return g and g.people[key] or nil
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

-- A walk's snapshot: the roster's array and its length now (THE ROSTER). The array only grows at
-- its end until a compaction replaces it, so its first n keys never move.
local function snapshotKeys(r)
    local ro = roster(r)
    return ro.list, ro.n
end

--- How many times `key` was seen, over the person's whole life in the store (TIMES SEEN): 0 for
--- someone never seen.
--- @param key string
--- @return number
function Store.SeenCount(key)
    local p = Store.Person(key)
    return p and p.seen or 0
end

--- Start TIMES SEEN on root `r` for people stored before it was counted (schema step 4,
--- core/Database.lua): the sightings still kept, and at least 1 for a person with a first or last seen
--- time. A count already there is never lowered, so a second run changes nothing.
--- @param r table
function Store.BackfillSeen(r)
    ensure(r)
    for key, p in pairs(r.people) do
        local list = r.sightings[key]
        local n = list and #list or 0
        if n == 0 and (p.firstSeen or p.lastSeen) then n = 1 end
        if n > (p.seen or 0) then p.seen = n end
    end
end

-- ── the player's own characters ──────────────────────────────────────────────────────────────

--- Remember that the player's own character `name` (a sighting's "seen by" name) is of class `token`.
--- A missing or secret name or class changes nothing.
--- @param name string
--- @param token string
function Store.SetCharClass(name, token)
    name, token = plainText(name), plainText(token)
    if not (name and token) then return end
    local r = home()
    r.charClass = r.charClass or {}
    r.charClass[name] = token
end

-- A "seen by" name's person key, worked out once a session (a list asks for every row).
local ownKeys = {}

--- The class token of the player's own character `name`: the one kept at its login, else the one on that
--- character's own person record (it was seen, or grouped with), else nil. Asks the overlay, then the real root.
--- @param name string
--- @return string|nil
function Store.CharClass(name)
    name = plainText(name)
    if not name then return nil end
    local own = home().charClass
    local sample = overlay and overlay.charClass
    local token = sample and sample[name] or own and own[name]
    if token then return token end
    local key = ownKeys[name] or Store.Key(name)
    if not key then return nil end
    ownKeys[name] = key
    local p = root().people[key] or home().people[key]
    return p and p.class or nil
end

--- The keys of the player's own characters, those that have logged in here and the one being played: { [key] = true }.
--- @return table
function Store.OwnKeys()
    local out = {}
    for name in pairs(home().charClass or {}) do
        ownKeys[name] = ownKeys[name] or Store.Key(name)
        if ownKeys[name] then out[ownKeys[name]] = true end
    end
    local here = NS.Self.Key()
    if here then out[here] = true end
    return out
end

-- The person for `key`, created bare when a note, a tag or a rating lands on someone never seen
-- (modules/StoreNotes.lua).
local function personFor(key)
    if type(key) ~= "string" or key == "" then return nil end
    local r = root()
    local p = r.people[key]
    if not p then
        p = newPerson(key, nil)
        p.name = key:match("^[^%-]+") or key
        r.people[key] = p
        track(r, key)
    end
    return p
end

-- ── groups with you (spec §6.6; modules/Groups.lua decides, these write) ──────────────────────

-- The person at `key` in `r`, created when never seen, their identity brought up to `who`'s
-- (Compat.UnitPlayer's shape), read at `t`: a group entry's and an inspect's writer.
local function unitPerson(r, key, name, realm, who, t)
    local p = r.people[key]
    if not p then
        p = newPerson(key, nil)
        r.people[key] = p
        track(r, key)
    end
    local guid = updateIdentity(p, name, realm, who, t)
    if guid then r.guids[guid] = key end
    putRank(p, plainText(who.guild), who.guildRank)
    return p
end

--- What modules/StoreWalk.lua, StoreInspect.lua, StoreStats.lua, StoreNotes.lua, StoreEncounter.lua, StoreContacts.lua,
--- StoreKeep.lua (which adds `kept` and `rules`) and StoreClean.lua, this store's other files, write through. Nothing else may use it.
Store.__parts = { home = home, root = root, b36 = b36, resolveKey = resolveKey, unitPerson = unitPerson, putRating = putRating,
    personFor = personFor, clock = clock, snapshotKeys = snapshotKeys, changed = changed, plainNumber = plainNumber, plainText = plainText,
    cooldown = function() return (config()) end, un36 = un36, held = held,
    zoneId = function(r, zone) return idField(r.intern.zones, zone) end }

-- `key`'s open group entry (always the newest), or nil.
local function openEntry(r, key)
    local p = r.people[key]
    local g = p and p.groups and p.groups[#p.groups]
    if g and g.stop == nil then return g, p end
    return nil, p
end

--- Open a group entry at `t` for the member `who` describes (Compat.UnitPlayer's shape: name, realm?,
--- guid?, class?, race?, sex?) in `place` = { zone?, sub?, instance?, difficulty? }, or continue the one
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
    local open = openEntry(r, key)
    if open then
        open.seen = nil
        r.groupsOpen[key] = true
        return key, false
    end
    local p = unitPerson(r, key, name, realm, who, t)
    place = type(place) == "table" and place or {}
    p.groups = p.groups or {}
    p.groups[#p.groups + 1] = { start = t, zone = plainText(place.zone), instance = plainText(place.instance),
        difficulty = plainText(place.difficulty), sub = plainText(place.sub) }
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

--- Name the instance `key`'s open group went into, unless the entry already names one, and the sub-zone they
--- entered it in: an entry's sub-zone is always one of the place that names it.
--- @param key string
--- @param instance string
--- @param difficulty string|nil
--- @param sub string|nil
--- @return boolean whether the entry changed
function Store.GroupPlace(key, instance, difficulty, sub)
    instance = plainText(instance)
    local g = instance and type(key) == "string" and openEntry(home(), key)
    if not g or g.instance then return false end
    g.instance, g.difficulty, g.sub = instance, plainText(difficulty), plainText(sub)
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

-- Whether the player's own words keep `p` from the prune and Purge: a note, a rating, a tag they typed or the
-- *Always keep* mark. An automatic tag (modules/StoreNotes.lua) keeps nobody. What the player set to be kept
-- besides (modules/StoreKeep.lua, `parts.kept`) holds the prune and the caps off, never Purge.
local function keeps(p)
    if p == nil then return false end
    if p.kept or (p.note ~= nil and p.note ~= "") or p.rating ~= nil then return true end
    if not p.tags then return false end   -- the prune asks this of everyone: no table made to walk (BW-PERF)
    for _, tag in ipairs(p.tags) do
        if not tag.auto then return true end
    end
    return false
end

-- Whether `p`'s inspect is one only the nearby pass asked for and nothing else keeps: the cap on those
-- drops the oldest. Whatever keeps the person (`kept`, already asked), or a group with the player, keeps it.
local function nearbyOnly(p, kept)
    return p ~= nil and p.inspect ~= nil and p.inspect.nearby == true and not kept
        and not (p.groups and #p.groups > 0)
end

-- When the person was last with the player: last seen, or the newest group's end (or its last
-- stamp, or now for one still open), whichever is later. A member grouped out of sight has no
-- sighting, and the group alone keeps them. Someone only ever in contact counts from the first one, as from
-- a /who row, and no later contact moves it.
local function lastActive(p, now)
    local t = p.lastSeen or p.firstSeen or 0
    local g = p.groups and p.groups[#p.groups]
    if g then
        local gt = g.stop or (g.seen and math.max(g.seen, g.start or 0)) or now
        if gt and gt > t then t = gt end
    end
    -- an inspect made where sightings are not recorded (a capital with the switch off) is still a
    -- meeting: it keeps the person as a group does
    local read = p.inspect or p.stats
    local it = read and read.t
    if it and it > t then t = it end
    return t
end

-- An emptied sighting list goes; a key with no person left then counts as gone in the roster.
local function dropList(r, key)
    r.sightings[key] = nil
    local ro = rosters[r]
    if ro and not r.people[key] then ro.dead = ro.dead + 1 end
end

local function dropPerson(r, key)
    local ro = rosters[r]
    if ro and (r.people[key] or r.sightings[key]) then ro.dead = ro.dead + 1 end
    local p = r.people[key]
    if p and p.guid and r.guids[p.guid] == key then r.guids[p.guid] = nil end
    r.groupsOpen[key] = nil
    Store.__parts.dropNear(r, key)
    r.people[key] = nil
    r.sightings[key] = nil
end

Store.__parts.keeps, Store.__parts.dropPerson, Store.__parts.dropList = keeps, dropPerson, dropList
Store.__parts.lastActive = lastActive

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

-- What the prune under way has removed, for its one debug line; of those, what a cap or the budget took (`room...`).
local wentPeople, wentSightings, roomPeople, roomSightings = 0, 0, 0, 0
local lastRoot, lastSightings, lastConstants   -- what the last prune that ended counted (Store.Size)

-- Drop `key` in a prune, counted.
local function pruneAway(r, key)
    wentPeople, wentSightings = wentPeople + 1, wentSightings + #(r.sightings[key] or "")
    dropPerson(r, key)
end

-- About how many constants the person `p` takes in the file (THE BUDGET), a high guess for most: the key, the GUID
-- and the first and last seen; an inspect's links, ranks, loadout and time; the statistics and theirs. What people
-- share (a zone, a class, a level) is not counted, and a guild's name counts once, in `intern`. The prune asks this of
-- everyone, so it reads no table most people have: the level and guild stamps of those who leveled alone.
local WEIGHT = { person = 4, inspect = 20, stats = 2, group = 3 }
local NONE = {}

local function weigh(p)
    local n = WEIGHT.person
    if p.level ~= p.firstLevel then   -- the first stamp of each is the first seen
        n = n + math.max(0, #(p.levels or NONE) + #(p.guilds or NONE) - 2)
    end
    if p.groups then n = n + WEIGHT.group * #p.groups end
    if p.contacts then n = n + #p.contacts end
    if p.tags then n = n + #p.tags end
    if p.note ~= nil then n = n + 1 end
    if p.inspect ~= nil then n = n + WEIGHT.inspect end
    if p.stats ~= nil then n = n + WEIGHT.stats end
    return n
end
Store.__parts.weigh = weigh

-- Count one of the people a prune leaves in `m` (the pass, or modules/StoreKeep.lua's count): how many and their
-- `weight`; of those the people cap may drop the same (`loose`, `looseWeight`) and how many by the day last met
-- (`phist`); and the times of the nearby inspects their cap may drop.
local function tally(m, p, active, kept)
    local w = weigh(p)
    m.people, m.weight = m.people + 1, m.weight + w
    if not kept then
        local d = math.floor(active / DAY)
        m.phist[d], m.loose, m.looseWeight = (m.phist[d] or 0) + 1, m.loose + 1, m.looseWeight + w
    end
    if nearbyOnly(p, kept) then
        local at = p.inspect.t or 0
        m.nearby, m.nhist[at] = m.nearby + 1, (m.nhist[at] or 0) + 1
    end
end
Store.__parts.tally = tally

-- Phase 1, per key: the sightings window, the per-person cap, the stale people; builds the hour
-- histogram the global cap reads and the tally of the people left.
local function pruneOne(r, st, key)
    local p, list = r.people[key], r.sightings[key]
    if p then
        local active, kept = lastActive(p, st.now), Store.__parts.kept(p, pruneRules)
        if not kept and active < st.peopleCutoff then
            pruneAway(r, key)
            st.removed = true
            return
        end
        tally(st, p, active, kept)
    end
    if list then
        local before = #list
        st.total = st.total + trim(list, st.sightCutoff, st.perPerson, st.hist)
        if #list ~= before then st.removed, wentSightings = true, wentSightings + before - #list end
        if #list == 0 then dropList(r, key) end
    end
end

-- The time before which everything counted in `hist` (by whole `unit` seconds) goes, so that at least
-- `over` of it does: the sightings' hours for the global cap, the people's days for the people cap, the
-- seconds of the nearby inspects for theirs.
local function cutoffOf(hist, over, unit)
    local steps = {}
    for h in pairs(hist) do steps[#steps + 1] = h end
    table.sort(steps)
    for _, h in ipairs(steps) do
        over = over - hist[h]
        if over <= 0 then return (h + 1) * unit end
    end
    return math.huge
end

-- The budget left for people and sightings once the interned names have theirs.
local function budget(r)
    local i = r.intern
    return Store.CONSTANT_BUDGET - #i.zones - #i.guilds - #i.chars
end

-- What the people of the tally `m` weigh once the cap on nearby inspects has run.
local function peopleWeight(m)
    return m.weight - math.max(0, m.nearby - Store.NEARBY_CAP) * WEIGHT.inspect
end

-- How far the people of `m` are over: by count, and by weight with SIGHTINGS_FLOOR left to the sightings.
local function peopleOver(r, m)
    return m.people - Store.PEOPLE_CAP, peopleWeight(m) - (budget(r) - Store.SIGHTINGS_FLOOR)
end

-- The time before which the people cap takes whoever is not kept, nil with no one too many, and whether it is their
-- weight that is over. modules/StoreKeep.lua's count reads it too, so a question says what the prune does.
local function peopleCut(r, m)
    local many, heavy = peopleOver(r, m)
    -- by weight, as many as weigh that much on the average: a second table by the day would cost every pass
    if heavy > 0 and m.loose > 0 then many = math.max(many, math.ceil(heavy * m.loose / m.looseWeight)) end
    if many <= 0 then return nil end
    return cutoffOf(m.phist, many, DAY), heavy > 0
end
Store.__parts.peopleCut = peopleCut

-- The sightings this pass leaves: GLOBAL_CAP, or what the people leave of the budget when that is less.
local function sightingsCap(st)
    return math.min(Store.GLOBAL_CAP, math.max(Store.SIGHTINGS_FLOOR, budget(st.root) - peopleWeight(st)))
end

local function startPrune(r, now)
    local _, sightDays, peopleDays, perPerson = config()
    local keys, n = snapshotKeys(r)
    pruneRules = pruneRules or Store.__parts.rules()   -- a second pass goes by the first one's
    return {
        root = r, keys = keys, n = n, pos = 1, phase = 1, total = 0, hist = {}, perPerson = perPerson, now = now,
        sightCutoff = now - sightDays * DAY, peopleCutoff = now - peopleDays * DAY, people = 0, phist = {},
        nearby = 0, nhist = {}, weight = 0, loose = 0, looseWeight = 0,
    }
end

--- The rules of who is kept changed (modules/StoreKeep.lua): a pass under way starts over by the new ones.
function Store.__parts.restartPrune() pruneRules = nil end

--- The time before which someone last with the player goes, as of `now`.
function Store.__parts.peopleCutoff(now) return now - select(3, config()) * DAY end

-- Phase 2, per key: the people cap (a person last with the player before its cutoff goes, never one who is
-- kept), then the nearby inspects' cap (the inspect goes, the person stays), then the global
-- cap's cutoff on what is left. The tally follows, so the pass knows what it ended with (tellOver).
local function capOne(r, st, key)
    local p = r.people[key]
    local kept = p ~= nil and Store.__parts.kept(p, pruneRules)
    if st.peopleCap and p and not kept and lastActive(p, st.now) < st.peopleCap then
        local n = #(r.sightings[key] or NONE)
        st.weight, st.total = st.weight - weigh(p), st.total - n
        roomPeople, roomSightings = roomPeople + 1, roomSightings + n
        pruneAway(r, key)
        return
    end
    if st.nearbyCap and nearbyOnly(p, kept) and (p.inspect.t or 0) < st.nearbyCap then
        st.weight = st.weight - weigh(p)
        p.inspect, p.stats = nil, nil
        st.weight = st.weight + weigh(p)
    end
    local list = st.capCutoff and r.sightings[key]
    if list then
        local went = #list - trim(list, st.capCutoff, st.perPerson)
        wentSightings, roomSightings, st.total = wentSightings + went, roomSightings + went, st.total - went
        if #list == 0 then dropList(r, key) end
    end
end

-- Phase 3: the roster compacted, a resumable walk over its array (THE ROSTER). Keys that joined
-- since it started joined the new array too (track), so none is lost and none is listed twice.
local function compactSlice(r, budgetMs, start)
    local ro = roster(r)
    local c = ro.compact
    if not c then
        c = { list = {}, has = {}, n = 0, pos = 1 }
        ro.compact = c
    end
    while c.pos <= ro.n do
        local key = ro.list[c.pos]
        c.pos = c.pos + 1
        if not c.has[key] and (r.people[key] or r.sightings[key]) then
            local n = c.n + 1
            c.list[n], c.has[key], c.n = key, true, n
        end
        if c.pos % 64 == 0 and clock() - start >= budgetMs then return false end
    end
    ro.list, ro.has, ro.n, ro.dead, ro.compact = c.list, c.has, c.n, 0, nil
    return true
end

-- Whether the roster is worth compacting: a quarter of it gone, and more than a few.
local function wantsCompact(r)
    local ro = rosters[r]
    return ro ~= nil and (ro.compact ~= nil or (ro.dead > 64 and ro.dead * 4 > ro.n))
end

-- Phase 2 for a pass over a cap: what goes, by the cutoffs of the caps that are over.
local function startCaps(st)
    st.phase, st.pos, st.removed = 2, 1, true
    -- the people cap first: the sightings of the people it drops would still count toward the global
    -- cap's cutoff, so with both over, this pass drops people and the next pass (Store.Prune starts it
    -- at once) measures the sightings again. That second pass applies both, so people who are kept
    -- past the people cap never restart it again.
    st.peopleCap = (peopleCut(st.root, st))
    if st.nearby > Store.NEARBY_CAP then st.nearbyCap = cutoffOf(st.nhist, st.nearby - Store.NEARBY_CAP, 1) end
    local over = st.total - sightingsCap(st)
    if over <= 0 then return end
    if st.peopleCap and not st.second then
        st.again = true
    else
        st.capCutoff = cutoffOf(st.hist, over, 3600)
    end
end

-- Whether what phase 1 left is over any cap.
local function overCaps(st)
    if st.total > sightingsCap(st) or st.nearby > Store.NEARBY_CAP then return true end
    local many, heavy = peopleOver(st.root, st)
    return many > 0 or heavy > 0
end

-- How big the prune left the history, for the report.
local function noteSize(st)
    lastRoot, lastSightings = st.root, st.total
    lastConstants = st.weight + st.total + Store.CONSTANT_BUDGET - budget(st.root)
end

--- How big the player's own history is: its people now, and as the last prune since the login left it its sightings and
--- about how many of CONSTANT_BUDGET's constants it takes (nil before one ended).
--- @return number people, number|nil sightings, number|nil constants
function Store.Size()
    local r = home()
    local ro = roster(r)
    if lastRoot ~= r then return ro.n - ro.dead end
    return ro.n - ro.dead, lastSightings, lastConstants
end

-- The one line of a prune that ended over the budget: the people it may not drop take more than all of it.
local function tellOver(st)
    local takes, most = st.weight + st.total, budget(st.root)
    if takes <= most then return end
    NS.Debug("Store", "prune over budget: about %s constants of %s, %s of them for the people left", takes, most,
        st.weight)
end

-- One bounded slice of the running pass; answers true when the pass has finished.
local function pruneSlice(st, budgetMs, start)
    local r = st.root
    while st.phase < 3 and st.pos <= st.n do
        local key = st.keys[st.pos]
        st.pos = st.pos + 1
        if st.phase == 1 then pruneOne(r, st, key) else capOne(r, st, key) end
        -- every eighth key: a pass's first people are the dearest, nothing having touched their memory yet
        if st.pos % 8 == 0 and clock() - start >= budgetMs then return false end
    end
    if st.phase == 1 and overCaps(st) then
        -- the cutoffs sort every hour of the window: a slice of their own, not the end of a full one
        if st.counted then startCaps(st) else st.counted = true end
        return false
    end
    if st.phase < 3 and wantsCompact(r) then
        st.phase = 3
        if clock() - start >= budgetMs then return false end
    end
    if st.phase == 3 then return compactSlice(r, budgetMs, start) end
    return true
end

--- Prune for at most `budgetMs` (spec §6.5): sightings older than Keep sightings for, the per-person
--- cap, people not seen for Keep people for (never one who is kept, modules/StoreKeep.lua), then the people cap
--- (the least recently met first, whole days, never one who is kept), the nearby inspects past
--- NEARBY_CAP (the oldest first, the person kept) and the global cap, oldest first, both caps lower when the
--- history would outgrow its file (THE BUDGET), then the roster compacted when a quarter of it is gone. Resumable:
--- call once per frame until it answers true. A pass walks the roster as it was when the pass started (THE ROSTER),
--- so records made between slices are safe (a person added mid-pass waits for the next).
--- @param now number
--- @param budgetMs number
--- @return boolean done
function Store.Prune(now, budgetMs)
    local r = home()
    -- the clock starts before a new pass's key snapshot, so the first slice spends its budget on
    -- the snapshot and stops (BW-PERF: about 5 ms over 30,000 people headless)
    local start = clock()
    if not pruneState or pruneState.root ~= r then
        pruneRules, wentPeople, wentSightings, roomPeople, roomSightings = nil, 0, 0, 0, 0
        pruneState = startPrune(r, now)
    elseif not pruneRules then
        local removed = pruneState.removed
        pruneState = startPrune(r, now)
        pruneState.removed = removed
    end
    local st = pruneState
    if not pruneSlice(st, budgetMs or 5, start) then return false end
    pruneState = nil
    if st.again then
        -- both caps were over: the people cap ran; a fresh pass trims the sightings to the global cap
        pruneState = startPrune(r, now)
        pruneState.removed, pruneState.second = true, true
        return false
    end
    local ro = roster(r)
    NS.DebugChanged("Store.prune", "Store",
        "prune over: %s people (%s to make room) and %s sightings (%s to make room) removed, %s people left",
        wentPeople, roomPeople, wentSightings, roomSightings, ro.n - ro.dead)
    noteSize(st)
    tellOver(st)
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
            if #list == 0 then dropList(r, key) end
            NS.Debug("Store", "one sighting of %s deleted", key)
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
    local r, p = root(), Store.Person(key)
    if type(key) ~= "string" or not (p or r.sightings[key]) then return false end
    if NS.Inspect then NS.Inspect.Forget(p and p.guid or key) end
    dropPerson(r, key)
    Store.__parts.dropGuest(key)
    NS.Debug("Store", "forgot %s", key)
    changed(key)
    return true
end

--- Purge all history (spec §6.5): every sighting and every person summary, groups with you
--- included, and the recent searches, whose text can hold a player's name (the saved ones stay). A
--- person the player rated, noted, tagged or marked *Always keep* keeps that and who they are (name, realm, GUID,
--- race, class, sex); their history goes. With `everyone` they go too. PERSON_UPDATED fires once with a nil key
--- (everyone changed).
--- @param everyone boolean|nil
function Store.Purge(everyone)
    local r = root()
    if NS.Inspect then NS.Inspect.Forget(nil) end
    local kept, n = {}, 0
    for key, p in pairs(r.people) do
        if not everyone and keeps(p) then
            n = n + 1
            kept[key] = { key = key, guid = p.guid, name = p.name, realm = p.realm, class = p.class,
                race = p.race, sex = p.sex, note = p.note, tags = p.tags,
                rating = p.rating, kept = p.kept, noAuto = p.noAuto, former = p.former, levels = {}, guilds = {} }
            if p.former then p.former.seen = nil end
        end
    end
    r.people, r.sightings, r.guids, r.groupsOpen = kept, {}, {}, {}
    for key, p in pairs(kept) do
        if p.guid then r.guids[p.guid] = key end
    end
    r.intern, r.recentSearches = nil, nil
    ensure(r)
    rosters[r] = nil   -- rebuilt from the kept people on its next need
    NS.Debug("Store", "history purged, everyone=%s: %s people kept", everyone == true, n)
    pruneState = nil
    Store.__parts.dropNear(r, nil)
    Store.__parts.dropGuest(nil)
    changed(nil)
end

-- THE PLAYER'S CHARACTERS: this one, at every login (and stand-up).
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    Store.SetCharClass(NS.Compat.CharacterKey(), NS.Compat.PlayerClass())
end
