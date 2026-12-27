local _, NS = ...
-- modules/GuildRoster.lua — NS.GuildRoster, the player's own guild out of the game's guild list (feedback round 4,
-- the owner's decision 1 of 2026-12-27). The list has every member online at once, where /who stops at 50 a
-- query. Reads only: modules/WhoRunner.lua runs the search, asks for the list and records what it shows.
--
-- WHICH SEARCHES (Covers). A search whose every query names the player's own guild by its whole name (/who's
-- g- also takes part of one, so anything shorter is left to it) and at most levels or a class besides. The list
-- has no race, and a name, a zone or free words mean /who's own matching; those stay /who's.
--
-- EVERYONE OR NOBODY (Read). A member whose name or presence is secret (Retail combat) could be anyone, so a
-- list with one is not read at all rather than shown as complete. The list has no race and no sex: a member the
-- history knows is given theirs from it.

NS.GuildRoster = NS.GuildRoster or {}
local GR = NS.GuildRoster

local function ownGuild() return (NS.Compat.UnitGuild("player")) end

local function coversOne(spec, own)
    if type(spec.guild) ~= "string" or spec.guild:lower() ~= own then return false end
    if spec.name or spec.race or spec.zone or spec.free then return false end
    return not spec.class or NS.WhoQuery.ClassToken(spec) ~= nil
end

--- Whether the guild list answers the search `specs` whole (WHICH SEARCHES).
--- @param specs table[]
--- @return boolean
function GR.Covers(specs)
    local own = ownGuild()
    if not own then return false end
    for _, spec in ipairs(specs) do
        if not coversOne(spec, own:lower()) then return false end
    end
    return specs[1] ~= nil
end

--- Whether the search `specs` asks for the whole guild, with no level or class to narrow it.
--- @param specs table[]
--- @return boolean
function GR.IsWhole(specs)
    for _, spec in ipairs(specs) do
        if not (spec.minLevel or spec.maxLevel or spec.class) then return true end
    end
    return false
end

-- Whether member `row` is one that `spec` asks for; a level not read is no reason to leave them out.
local function matches(spec, row)
    local lo, hi, class = tonumber(spec.minLevel), tonumber(spec.maxLevel), NS.WhoQuery.ClassToken(spec)
    if row.level and ((lo and row.level < lo) or (hi and row.level > hi)) then return false end
    return not class or row.classToken == class
end

local function matchesAny(specs, row)
    for _, spec in ipairs(specs) do
        if matches(spec, row) then return true end
    end
    return false
end

-- Every member online, or nil for a list that is not loaded or not readable whole (EVERYONE OR NOBODY).
local function online()
    local total, count = NS.Compat.GuildRosterCount()
    local out = {}
    for i = 1, total do
        local row, why = NS.Compat.GuildMember(i)
        if row then
            out[#out + 1] = row
        elseif why == "secret" or (not why and i <= count) then
            return nil
        end
    end
    return out[1] and out or nil   -- the player is online, so an empty answer is no list
end

--- The members online that the search `specs` asks for, in the list's order and NS.Compat.WhoInfo's shape, or nil
--- while there is no list to read.
--- @param specs table[]
--- @return table[]|nil
function GR.Read(specs)
    local rows, guild = online(), ownGuild()
    if not (rows and guild) then return nil end
    local out = {}
    for _, row in ipairs(rows) do
        if matchesAny(specs, row) then
            local p = NS.Store.Person(NS.Store.Key(row.name, row.realm))
            row.guild, row.race, row.sex = guild, p and p.race, p and p.sex
            out[#out + 1] = row
        end
    end
    return out
end
