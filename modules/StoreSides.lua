local _, NS = ...
-- modules/StoreSides.lua: NS.StoreSides, the one-time clean-up of players of the other faction, whom the capture
-- recorded until 2026-12-27 (modules/Capture.lua, YOUR OWN SIDE ONLY). The owner's ruling of that day.
--
-- WHO GOES. The history is the account's, and may have characters of both sides. So the store keeps each
-- character's faction (`sides`, by the key a sighting's `by` has), and a person goes only when their own side is known (what a unit
-- showed, else their race's) and every sighting of them is by a character known to be of the other one. A person
-- who stays without a sighting stays here too (parts.known: a note, a rating, a tag, a group, an inspect, a contact, one of the player's rules),
-- and so does one whose sightings the retention has dropped, since nobody can say who met them.
--
-- WHEN. Once for each character, after its first login with this version, and again only if its faction changes: what
-- one character's side tells may finish what another began. A walk of the store in slices (Store.PeopleWalker), held
-- in combat; one cut short by a stand-down or a logout starts again at the next, for `sides` is written at its end.
--
-- LOAD ORDER. LOAD-BEARING: after modules/StoreClean.lua (parts.known) and core/BetterWho.lua (NS.addon,
-- NS.STAND_UP), read at FILE SCOPE.

NS.StoreSides = NS.StoreSides or {}
local Sides = NS.StoreSides
local Store = NS.Store
local parts = Store.__parts

Sides.DELAY = 15        -- seconds after a stand-up: past the prune's own start
Sides.STEP = 0          -- seconds between two slices
Sides.COMBAT_WAIT = 5   -- seconds between two looks while combat, test mode or a simulation holds it

local OTHER = { Alliance = "Horde", Horde = "Alliance" }

-- Whether every sighting in `list` is by a character of the side other than `side`.
local function metAcross(sides, list, side)
    if not list or #list == 0 then return false end
    for i = 1, #list do
        local s = Store.Unpack(list[i])
        if not (s and s.by and sides[s.by] == OTHER[side]) then return false end
    end
    return true
end

local function visit(jb, key, p)
    local side = OTHER[p.faction or ""] and p.faction or NS.Compat.RaceFaction(p.race)
    if not side or parts.known(p, jb.rules) or not metAcross(jb.sides, jb.root.sightings[key], side) then return end
    parts.dropPerson(jb.root, key)
    jb.gone = jb.gone + 1
end

local job

local step
local function again(delay) NS.addon:ScheduleTimer(step, delay) end

local function held()
    return NS.Compat.InCombatLockdown() or NS.IsTestMode() or (NS.Sim and NS.Sim:IsActive()) or false
end

-- The walk for the character `me` of `faction`, or nil when there is none to make.
local function newJob()
    local me, faction, root = NS.Compat.CharacterKey(), NS.Compat.UnitFaction("player"), parts.home()
    if not (me and OTHER[faction or ""]) or (root.sides and root.sides[me] == faction) then return nil end
    local sides = { [me] = faction }
    for k, v in pairs(root.sides or {}) do sides[k] = sides[k] or v end
    local jb = { root = root, sides = sides, gone = 0, walker = Store.PeopleWalker() }
    jb.visit = function(key, p) visit(jb, key, p) end
    return jb
end

step = function()
    if NS.IsStoodDown() then return end
    if held() then return again(Sides.COMBAT_WAIT) end
    job = job or newJob()
    local jb = job
    if not jb then return end
    jb.rules = parts.rules()   -- at each slice: it may have waited long, and a rule turned on meanwhile counts
    if not jb.walker.Step(Store.CHUNK_MS, jb.visit) then return again(Sides.STEP) end
    job = nil
    jb.root.sides = jb.sides
    if jb.gone > 0 then parts.changed(nil) end
    NS.Debug("Store", "players of the other faction removed: %s", jb.gone)
end

--- Start the clean-up `delay` seconds from now (default Sides.DELAY). It finds out by itself that there is nothing to do.
--- @param delay number|nil
function Sides.Schedule(delay) again(delay or Sides.DELAY) end

NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() job = nil end
NS.STAND_UP[#NS.STAND_UP + 1] = function() Sides.Schedule() end
