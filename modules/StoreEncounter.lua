local _, NS = ...
-- modules/StoreEncounter.lua: the history store's file for who is near the player now and since when, and for
-- whom a name means now. Another file of NS.Store, not another owner: it writes through the store's own parts
-- (Store.__parts). The unit tooltip reads it (modules/UnitTip.lua).
--
-- AN ENCOUNTER lasts while someone keeps being seen near the player: a sighting from a unit (never a /who row)
-- less than Store.ENCOUNTER seconds after the one before, or a nameplate that is still up, which the client
-- reports once as it appears and once as it goes (PlateUp, PlateDown). It is kept for the session alone, per
-- root and person, with when it began and when the person was last seen before that. After a /reload the first
-- sighting picks a running one up from the sightings kept, which lie up to the cooldown apart while someone
-- stands by; the logout moves the last time of everyone whose nameplate is up (PlatesNear). A sighting costs two lookups here, a new encounter one small table.
--
-- ANOTHER CHARACTER. A name can pass to someone else, and only the GUID tells. The inspect and the statistics go
-- then. The note, the rating, the tags, the groups and the contacts are the player's own record and stay, with
-- `person.former = { guid, t, seen }`: whose they are, since when the name is another's, and the times seen by
-- then. Store.Bearer leaves them out. The mark goes when the player rates, notes or tags under the name again
-- (modules/StoreNotes.lua), and when the earlier GUID is back. A person whose GUID was not known is taken for
-- the same one.
--
-- LOAD ORDER. LOAD-BEARING: after modules/Store.lua, whose Store.__parts it reads and adds to, and
-- core/BetterWho.lua (NS.STAND_DOWN), both at FILE SCOPE.

local Store = NS.Store
local parts = Store.__parts

--- Seconds without a sighting after which the next one is another encounter.
Store.ENCOUNTER = 300

local START, LAST, SEEN, ZONE = 1, 2, 3, 4   -- an encounter: { when it began, last seen, seen before it, where }

local live = setmetatable({}, { __mode = "k" })   -- root -> { began = its first sighting this session, by = { [key] = encounter } }
local plates, upSince = {}, {}                    -- [unit] = the GUID of the nameplate it is, [GUID] = since when it is up

-- ── the encounter ────────────────────────────────────────────────────────────────────────────

-- When the encounter a /reload cut short began, for someone last seen just before `from`; else `from`.
local function resumed(r, key, p, from, began)
    local edge, start = p.lastSeen, from
    if not edge or from - edge >= Store.ENCOUNTER or (began and edge >= began) then return from end
    local list, apart = r.sightings[key] or {}, Store.ENCOUNTER + parts.cooldown()
    for i = #list, 1, -1 do
        local s = Store.Unpack(list[i])
        if s and s.source ~= "who" then
            if edge - s.t >= apart then break end
            edge, start = s.t, s.t
        end
    end
    return start
end

-- `key`'s encounter for a look or a sighting at `t`: the one running, else a new one, not kept yet.
local function encounter(r, key, p, t, guid)
    local state = live[r]
    local e = state and state.by[key]
    local from = math.min(guid and upSince[guid] or t, t)
    if e and from - e[LAST] < Store.ENCOUNTER then return e end
    local seen = p.lastSeen
    if e and seen and e[LAST] > seen then seen = e[LAST] end   -- a nameplate went later
    return { resumed(r, key, p, from, state and state.began), t, seen, p.lastZone }
end

--- A sighting of `key` at `t` from `source`, before its facts are laid over the person `p` (Store.Record). A
--- /who row says nothing of who is near.
function parts.near(r, key, p, t, guid, source)
    if source == "who" then return end
    local state = live[r]
    if not state then
        state = { began = t, by = {} }
        live[r] = state
    end
    local e = encounter(r, key, p, t, guid)
    if t > e[LAST] then e[LAST] = t end
    state.by[key] = e
end

--- Forget the encounter with `key`, or with a nil key every one (Forget player, the prune, Purge).
function parts.dropNear(r, key)
    local state = live[r]
    if key == nil then live[r] = nil elseif state then state.by[key] = nil end
end

--- The encounter with `key` as of `now`: when it began (`now` for one that begins with this look), and when and
--- where they were last seen before it, nil when that is not known.
--- @param key string
--- @param now number
--- @return number start, number|nil seen, string|nil zone
function Store.Encounter(key, now)
    local p = Store.Person(key)
    if not p then return now end
    local e = encounter(parts.root(), key, p, now, p.guid)
    return e[START], e[SEEN], e[ZONE]
end

--- The nameplate `unit` of the player `guid` came up at `t`.
--- @param unit string
--- @param guid string
--- @param t number
function Store.PlateUp(unit, guid, t)
    if plates[unit] then upSince[plates[unit]] = nil end
    if not guid then return end
    plates[unit], upSince[guid] = guid, t
end

--- The nameplate `unit` went at `t`: its player was near until then.
--- @param unit string
--- @param t number
function Store.PlateDown(unit, t)
    local guid = plates[unit]
    if not guid then return end
    local r = parts.home()
    local state, up = live[r], upSince[guid] or t
    local e = state and state.by[r.guids[guid]]
    if e and up - e[LAST] < Store.ENCOUNTER and t > e[LAST] then e[LAST] = t end
    plates[unit], upSince[guid] = nil, nil
end

--- The session ends at `t`: whoever has a nameplate up was near until now, and the next session's first
--- sighting goes by the stored last time.
--- @param t number
function Store.PlatesNear(t)
    local r = parts.home()
    local state = live[r]
    for guid, up in pairs(upSince) do
        local key = r.guids[guid]
        local e, p = state and state.by[key], r.people[key]
        if e and p and up - e[LAST] < Store.ENCOUNTER and t > (p.lastSeen or t) then p.lastSeen = t end
    end
end

-- ── another character of the name ────────────────────────────────────────────────────────────

--- The name of `p` is found on the character `guid` at `t`, and was another's (see the header).
function parts.passed(p, guid, t)
    p.inspect, p.stats = nil, nil
    local f = p.former
    if f and f.guid == guid then
        p.former = nil
    else
        p.former = { guid = f and f.guid or p.guid, t = t, seen = p.seen }
    end
end

--- What of `p` is about the character who bears the name now: `p` itself, or with an earlier one marked
--- (ANOTHER CHARACTER) a copy with no note, rating, tag or contact and only the groups that came after. Read it, never write it.
--- @param p table
--- @return table
function Store.Bearer(p)
    local f = p.former
    if not f then return p end
    local out = {}
    for k, v in pairs(p) do out[k] = v end
    out.note, out.rating, out.tags, out.contacts, out.groups = nil, nil, nil, nil, {}
    out.firstSeen = math.max(f.t, p.firstSeen or f.t)   -- a purge forgets the sightings, not the mark
    out.seen = math.max(1, (p.seen or 0) - (f.seen or 0))
    for _, g in ipairs(p.groups or {}) do
        if g.start >= f.t then out.groups[#out.groups + 1] = g end
    end
    return out
end

-- Down, no nameplate's going is heard.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() plates, upSince = {}, {} end
