local _, NS = ...
-- modules/StoreKeep.lua: NS.StoreKeep, who the clean-up never deletes, however long unseen (the owner's rules of
-- 2026-12-27, Data > History > *Never delete*). Another file of NS.Store, not another owner.
--
-- TWO QUESTIONS, kept apart. What Purge leaves is the player's own words: a rating, a note, a tag they typed, the
-- *Always keep* mark (modules/Store.lua's `keeps`). What the prune, the people cap, the cap on nearby inspects and the
-- capital clean-up pass over is those and everyone a rule keeps (Keep.Keeps). A kept person's single sightings still expire.
--
-- THE RULES (RULES, in the order the lock's tooltip says them), each a setting of `global.retention.keep`:
--   grouped    at least `groupedMin` groups with the player (the store has the newest GROUPS_CAP of them)
--   contact    a whisper, an invite, a trade or a duel, either way, or one from the recruiting view
--   guild      last seen in the guild of any of the player's characters (THE GUILDS)
--   inspected  an inspect the nearby pass alone did not make (`inspect.nearby`)
--   often      at least `oftenMin` Times seen
-- Keep.Rules reads the settings once into a small table; a pass asks everyone by that one, so nothing is made a
-- person. A setting being asked about counts as it was before (Store.HoldLimit).
--
-- THE GUILDS. `charGuild[character]` is the guild of each of the player's characters, by its "seen by" name, as
-- modules/Store.lua's `charClass` is; one in no guild has no entry. It is written at login and at PLAYER_GUILD_UPDATE, and a name
-- that cannot be read (not loaded yet, a secret) leaves the known one. It goes only when the client says there is no guild,
-- LOOK seconds later, for a login can say so before it knows. No history: neither the prune nor Purge touches it. A
-- person's guild is stored with no realm, and its members can be of several, so on Retail a guild of the same name on another
-- realm counts too: someone kept too many, never one too few.
--
-- THE COUNTS (Count, CountLost) walk everyone a slice of Store.CHUNK_MS a frame; another of the same name, or the
-- stand-down, drops the one under way and its answer never comes. Stood down there is no frame to wait for: one call.
--
-- LOAD ORDER. LOAD-BEARING: after modules/Store.lua and modules/StoreWalk.lua (Store.__parts, which it adds `kept` and
-- `rules` to) and core/BetterWho.lua (NS.addon, NS.FEATURE_EVENTS, NS.STAND_UP, NS.STAND_DOWN), all at FILE SCOPE.

NS.StoreKeep = NS.StoreKeep or {}
local Keep = NS.StoreKeep
local Store, L = NS.Store, NS.L
local parts = Store.__parts
local DAY = 86400

Keep.LOOK = 5   -- seconds after a login or a change of guild: before the prune starts (Capture.PRUNE_DELAY)

-- ── the rules ────────────────────────────────────────────────────────────────────────────────

-- { its setting, on(p, v), say(p) }: whether this one keeps `p`, going by `v` (Keep.Rules), and the reason in words.
local RULES = {
    { "grouped", function(p, min) return type(p.groups) == "table" and #p.groups >= min end,
        function(p) return L["grouped %d×"]:format(#p.groups) end },
    { "contact", function(p) return p.contacts ~= nil or p.contacted ~= nil end,
        function() return L["in contact with you"] end },
    { "guild", function(p, mine) return p.guild ~= nil and mine[p.guild] == true end,
        function() return L["in your guild"] end },
    { "inspected", function(p) return type(p.inspect) == "table" and not p.inspect.nearby end,
        function() return L["inspected"] end },
    { "often", function(p, min) return type(p.seen) == "number" and p.seen >= min end,
        function(p) return L["seen %d×"]:format(p.seen) end },
}

local function guildsOf(r)
    local set = {}
    for _, guild in pairs(type(r.charGuild) == "table" and r.charGuild or {}) do set[guild] = true end
    return set
end

-- The setting `name` in `from`, or as it was held while it is being asked about (all but `free`); the default for none and
-- for a damaged one.
local function read(from, name, free, held)
    if held and name ~= free and held[name] ~= nil then return held[name] end
    local default = NS.defaults.global.retention.keep[name]
    if type(from[name]) == type(default) then return from[name] end
    return default
end

-- What each of RULES goes by, in its order: false for one that is off, else a minimum, the guilds, or true.
local function rulesFrom(from, r, free, held)
    return {
        read(from, "grouped", free, held) and read(from, "groupedMin", free, held),
        read(from, "contact", free, held),
        read(from, "guild", free, held) and guildsOf(r),
        read(from, "inspected", free, held),
        read(from, "often", free, held) and read(from, "oftenMin", free, held),
    }
end

--- The rules of now, for Keep.Keeps and Keep.ByRule. `free` names a setting read as it is stored though it is being asked
--- about; `r` is the root whose guilds count (default: the real history).
--- @param free string|nil
--- @param r table|nil
--- @return table one entry for each rule, in order: false for one that is off
function Keep.Rules(free, r)
    local from = NS.db and NS.db.global.retention.keep or NS.defaults.global.retention.keep
    return rulesFrom(from, r or parts.home(), free, parts.held)
end

--- Whether one of the rules `r` keeps the person `p`.
--- @param p table
--- @param r table Keep.Rules' answer
--- @return boolean
function Keep.ByRule(p, r)
    for i = 1, #RULES do
        if r[i] and RULES[i][2](p, r[i]) then return true end
    end
    return false
end

--- Whether anything keeps the person `p`: the player's own words, the mark, or one of the rules `r`.
--- @param p table
--- @param r table|nil Keep.Rules' answer (default: the rules of now)
--- @return boolean
function Keep.Keeps(p, r) return parts.keeps(p) or Keep.ByRule(p, r or Keep.Rules()) end

parts.kept, parts.rules = Keep.Keeps, Keep.Rules

local function hasOwnTag(p)
    for _, tag in ipairs(p.tags or {}) do if not tag.auto then return true end end
    return false
end

--- Every reason the person `p` is kept, in words and in order: their own words first, then the rules. Empty for
--- someone nothing keeps.
--- @param p table|nil
--- @return string[]
function Keep.Reasons(p)
    local out = {}
    if not p then return out end
    if p.rating ~= nil then out[1] = L["rated"] end
    if p.note ~= nil and p.note ~= "" then out[#out + 1] = L["has a note"] end
    if hasOwnTag(p) then out[#out + 1] = L["tagged"] end
    if p.kept then out[#out + 1] = L["marked Always keep"] end
    local r = Keep.Rules()
    for i, rule in ipairs(RULES) do
        if r[i] and rule[2](p, r[i]) then out[#out + 1] = rule[3](p) end
    end
    return out
end

-- Whether the rules `new` may leave someone out that `old` keep.
local function keepsLess(old, new)
    for i = 1, #RULES do
        local a, b = old[i], new[i]
        if a and (not b or (type(a) == "number" and b > a)) then return true end
    end
    return false
end

--- Whether the default rules may leave someone out that the rules of now keep.
--- @return boolean
function Keep.DefaultsKeepLess()
    return keepsLess(Keep.Rules(), rulesFrom(NS.defaults.global.retention.keep, parts.home()))
end

--- A rule changed: a prune under way starts over by the new ones.
function Keep.Changed() parts.restartPrune() end

-- ── the counts ───────────────────────────────────────────────────────────────────────────────

local jobs = {}   -- name -> the walk under way

local function walk(name, root, visit, done)
    local job = Store.PeopleWalker(root)
    jobs[name] = job
    local function step()
        if jobs[name] ~= job then return end
        if not job.Step(not NS.IsStoodDown() and Store.CHUNK_MS or nil, visit) then
            NS.addon:ScheduleTimer(step, 0)
            return
        end
        jobs[name] = nil
        done()
    end
    step()
end

--- Count the people on show and those kept: `done(kept, people)`, at once for a small history.
--- @param done function
function Keep.Count(done)
    local r, kept, people = Keep.Rules(), 0, 0
    walk("count", nil, function(_, p)
        people = people + 1
        if Keep.Keeps(p, r) then kept = kept + 1 end
    end, function() done(kept, people) end)
end

--- Drop a count under way: nobody waits for its answer any more.
function Keep.StopCount() jobs.count = nil end

--- Count the people of the real history the next prune would delete once the setting `name`, held as it was, counts
--- as it is stored: kept by it alone, and unseen past *Keep people for* or, with more people than the store holds, among
--- those the people cap takes (the prune's own way: modules/Store.lua's tally and peopleCut). It goes by the other settings as they
--- are when it starts, so whoever asks counts again once one of them changes (settings/PageRows.lua).
--- @param name string
--- @param done function done(n, capped, limit): how many, how many of them the people cap takes, and the people it
---   leaves: Store.PEOPLE_CAP, or fewer when the history's file has no room for as many (THE BUDGET)
function Keep.CountLost(name, done)
    -- a simulation has its own history attached, and the real one is what the change is about
    local root = NS.Sim:IsActive() and NS.db.global or parts.home()
    local old, new = Keep.Rules(nil, root), Keep.Rules(name, root)
    if not keepsLess(old, new) then return done(0, 0) end
    local now = NS.Capture.now()
    local cutoff, lost = parts.peopleCutoff(now), 0
    local left = { people = 0, weight = 0, loose = 0, looseWeight = 0, phist = {}, nearby = 0, nhist = {} }
    local freed = {}   -- by the day last seen: those the cap may take whom the setting kept
    walk(name, root, function(_, p)
        local active, kept = parts.lastActive(p, now), Keep.Keeps(p, new)
        local mine = not kept and Keep.ByRule(p, old)
        if not kept and active < cutoff then
            if mine then lost = lost + 1 end
            return
        end
        parts.tally(left, p, active, kept)
        local d = math.floor(active / DAY)
        if mine then freed[d] = (freed[d] or 0) + 1 end
    end, function()
        local capped, stay, last, heavy = 0, left.people, parts.peopleCut(root, left)
        if last then
            for d, n in pairs(left.phist) do if d * DAY < last then stay = stay - n end end
            for d, n in pairs(freed) do if d * DAY < last then capped = capped + n end end
        end
        done(lost + capped, capped, heavy and stay or Store.PEOPLE_CAP)
    end)
end

NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() jobs = {} end

-- ── the player's guilds (THE GUILDS) ─────────────────────────────────────────────────────────

--- Write down the guild of the character logged in. One that cannot be read changes nothing; with `sure`, no guild
--- clears it.
--- @param sure boolean|nil
function Keep.LookAtGuild(sure)
    local me = NS.Compat.CharacterKey()
    if not me then return end
    local r, guild = parts.home(), NS.Compat.UnitGuild("player")
    if guild then
        r.charGuild = r.charGuild or {}
        r.charGuild[me] = guild
    elseif sure and r.charGuild and NS.Compat.InGuild() == false then
        r.charGuild[me] = nil
    end
end

local lookTimer

local function lookSoon()
    if NS.IsStoodDown() then return end
    Keep.LookAtGuild(false)
    if lookTimer then return end
    lookTimer = NS.addon:ScheduleTimer(function()
        lookTimer = nil
        Keep.LookAtGuild(true)
    end, Keep.LOOK)
end

function NS.addon.OnKeepGuild() lookSoon() end
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_GUILD_UPDATE", "OnKeepGuild" }
NS.STAND_UP[#NS.STAND_UP + 1] = lookSoon
-- the stand-down cancels the timer (core/BetterWho.lua)
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() lookTimer = nil end
