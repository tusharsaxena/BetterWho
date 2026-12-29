local _, NS = ...
-- modules/PartyRun.lua: NS.PartyRun, which group the player is in and when the party summary is asked for
-- (BetterWho#6). No frames: modules/PartySummary.lua shows what Ask hands it.
--
-- A RUN is a stretch with one group: { start, kind ("dungeon", "raid", "battleground", "world"), map, place,
-- members = { [key] = { joined, left, role, asked } } }. There are two at most:
--   * `run`, the player's own party or raid. It starts when the group forms. Entering an instance names it
--     after that, as modules/Groups.lua names its entries; one left with no boss dead gives the name up to the
--     next one entered.
--   * `match`, the battleground, with the people on the roster in there. The party's run stands still
--     meanwhile and goes on after it, so a roster of strangers in a battleground ends nothing. Going back in
--     within RETURN seconds, with nothing asked yet, is the same match.
--
-- WHEN IT ASKS, whichever comes first:
--   * the client says the run is complete (LFG_COMPLETION_REWARD, CHALLENGE_MODE_COMPLETED,
--     PVP_MATCH_COMPLETE), at once. A client without one of these events rejects its registration, and the
--     other two ways stand in.
--   * the player has been out of the instance for RETURN seconds after a boss died in it (a won
--     ENCOUNTER_END, or BOSS_KILL), or enters another instance. Back sooner is no way out: a corpse run, a
--     reconnect. A battleground needs no boss: leaving it is its end.
--   * the group ends: the player is alone, still so SETTLE seconds later (the client can hand over an empty
--     roster between two real ones), or it holds nobody who was in the run at the last pass.
--
-- NOBODY IS ASKED ABOUT TWICE IN A RUN (`asked` on the member). A run asked about stays asked, whatever comes
-- after: its other bosses, a complete after a pause for repairs, the way out. Its end alone asks once more,
-- about those who were not in the ask and have been there for `minMinutes`, if any.
--
-- THE NEXT RUN has the same people, from the moment they went in, when they
--   * enter another instance;
--   * go back into the same one and something proves it was reset: a boss killed on an earlier visit dies
--     again, or the client says complete and had said so on an earlier visit. With no proof it is the same run.
--     A loading screen inside it (not a login or a /reload) is a visit too: the group finder can bring the
--     player from one copy straight into the next.
-- It takes over who is here, and who left since it began. Someone not asked about yet keeps their time.
--
-- WHAT HOLDS AN ASK: combat, the player dead or a ghost, test mode. The ask waits in `pending` (the newest
-- one alone; more of the same run are added to it) and Deliver tries again as each ends. One that nothing
-- holds is let through before the next is made, and one the settings refuse never takes a waiting one's place. The minute outside
-- does not run for the dead: it starts again as they are back to life. A simulation cannot start in a group or
-- in combat, and has its own root (below), so a real ask waits behind it by itself.
--
-- THE SETTINGS (profile.party). `minMinutes`, the least time someone was with the player to be listed, is
-- read as the ask is made: with nobody there that long there is none. The switches and the kind are read as it
-- is let through, and an ask they refuse is spent. Only one they let through tags the members with their roles
-- (`roleTags`).
--
-- THE ROLE: the one the group assigned, kept while the unit is there; else the role of the inspected
-- specialization (Retail); else what class and talents settle (TreeRole); else none.
--
-- WHAT IS SAVED: `partyRun[character]` = { run, match, pending, seen } in the player's own root
-- (Store.__parts.home, never test mode's sample; docs/schema.md), live and written here alone, and gone once the
-- group is over and nothing waits. The character is NS.Compat.CharacterKey, so an alt neither ends nor goes on
-- with another's run. So a /reload loses neither the start nor a boss, and does not ask twice. The logout, the
-- stand-down and a simulation's start stamp `seen`. The session's first roster pass (`meet`) drops every
-- character's entry with no stamp or one over STALE seconds old, so an old group is never asked about and the
-- table cannot grow, and else goes on with whom NS.Groups' own stamped entries still hold. Before that pass
-- nothing is read or written. A simulation's scratch root has a run of its own, which goes with it. `last` is
-- the session's.
--
-- LOAD ORDER. LOAD-BEARING: after modules/Store.lua (Store.__parts), core/Bus.lua (NS.NewBusTarget),
-- core/BetterWho.lua (NS.FEATURE_EVENTS, NS.STAND_DOWN) and modules/Groups.lua, whose event rows must run
-- before these: its pass tells who is here before the place is looked at.

NS.PartyRun = NS.PartyRun or {}
local PR = NS.PartyRun
local Store, home = NS.Store, NS.Store.__parts.home
local addon = NS.addon
local TAG = "Party"

PR.RETURN = 60    -- seconds outside that are a way out
PR.SETTLE = 3     -- seconds alone that are the group's end
PR.STALE  = 600   -- seconds since the last stamp after which a saved run is an old one

local function weak() return setmetatable({}, { __mode = "k" }) end
local met = weak()    -- root -> the character whose first pass this session has read what was saved there
local last = weak()   -- root -> the run asked about last
local counters = { asked = 0, skipped = 0 }

--- The clock (seconds): the group entries' own, so a suite or a simulation moves both.
--- @return number
function PR.now() return NS.Groups.now() end

-- This character's saved state, or nil: none, or not met yet.
local function saved(make)
    local r = home()
    local me = met[r]
    if not me then return nil end
    if make then
        r.partyRun = r.partyRun or {}
        r.partyRun[me] = r.partyRun[me] or {}
    end
    return r.partyRun and r.partyRun[me]
end

local function tidy()
    local r, s = home(), saved()
    if s and not (s.run or s.match or s.pending) then r.partyRun[met[r]] = nil end
    if r.partyRun and next(r.partyRun) == nil then r.partyRun = nil end
end

-- A second over, so the clock has surely moved by `secs` when the timer fires.
local function arm(secs) addon:ScheduleTimer(PR.Settle, secs + 1) end

-- ── the run ─────────────────────────────────────────────────────────────────────────────────

local function newRun(t, kind, map, place)
    NS.Debug(TAG, "run started: %s, %s", kind, place)
    return { start = t, kind = kind, map = map, place = place, entered = t, visit = 1, bosses = {}, members = {},
        done = kind == "battleground" or nil }
end

local function switchedOn(kind)
    local cfg = NS.db.profile.party
    return cfg.enabled and cfg[kind]
end

-- Have `new` wait to be let through.
local function queue(s, new)
    if s.pending then PR.Deliver() end
    if s.pending and not switchedOn(new.kind) then
        counters.skipped = counters.skipped + 1
        NS.Debug(TAG, "no summary of %s: switched off for a %s, and another waits", new.place, new.kind)
        return
    end
    NS.Debug(TAG, "a summary of %s is due: %s people", new.place, #new.members)
    s.pending = new
end

-- Ask about those of `run` not asked about yet who were there for `minMinutes` as of `t`. Deliver shows it.
local function ask(s, run, t)
    local least = (tonumber(NS.db.profile.party.minMinutes) or 0) * 60
    local list, since = {}, t
    for key, m in pairs(run.members) do
        if not m.asked and (m.left or t) - m.joined >= least then
            m.asked, since = true, math.min(since, m.joined)
            list[#list + 1] = { key = key, joined = m.joined, left = m.left, role = m.role }
        end
    end
    local again, waits = run.asked, s.pending
    run.asked = true
    if #list == 0 then
        if not again then
            counters.skipped = counters.skipped + 1
            NS.Debug(TAG, "no summary of %s: nobody was with you for %s minutes", run.place, least / 60)
        end
    elseif again and waits and waits.start == run.start and waits.kind == run.kind then
        waits.stop = t
        for _, m in ipairs(list) do waits.members[#waits.members + 1] = m end
    else
        queue(s, { start = again and since or run.start, stop = t, kind = run.kind, place = run.place, members = list })
    end
end

-- `s`'s run is over, and one with the same people began at `t`: whoever is here goes on to it, and whoever left
-- since; those who had left before are asked about now.
local function nextRun(s, t, kind, map, place)
    local run, new = s.run, newRun(t, kind, map, place)
    if not run.asked then ask(s, run, run.out or t) end
    for key, m in pairs(run.members) do
        if not m.left or m.left > t then
            new.members[key] = { joined = m.asked and math.max(t, m.joined) or m.joined, left = m.left, role = m.role }
            m.asked = true
        end
    end
    ask(s, run, t)
    s.run = new
end

-- The same people in the same place, reset: a run from when they went in.
local function again(s)
    local run = s.run
    nextRun(s, run.entered, run.kind, run.map, run.place)
end

local function finish(s, t)
    ask(s, s.run, t)
    s.run = nil
end

local function endMatch(s, t)
    local m = s.match
    if m and not m.asked then ask(s, m, m.out or t) end
    s.match = nil
end

local function sameInstance(run, kind, map, place)
    if run.kind ~= kind then return false end
    if run.map and map then return run.map == map end
    return run.place == place
end

-- The player is out of `run`'s instance at `t`. `since` is what the minute outside is told by.
local function leave(run, t)
    if run.out then return end
    run.out, run.since = t, t
    NS.Debug(TAG, "out of %s", run.place)
    if run.done then arm(PR.RETURN) end
end

-- The player's party is in an instance at `t`.
local function enter(s, t, kind, map, place)
    local run = s.run
    if sameInstance(run, kind, map, place) then
        if run.out then
            run.out, run.visit, run.entered = nil, run.visit + 1, t
            NS.Debug(TAG, "back in %s", place)
        end
    elseif run.done or run.asked then
        nextRun(s, t, kind, map, place)
    else
        run.kind, run.map, run.place, run.out = kind, map, place, nil
        run.entered, run.visit, run.bosses = t, 1, {}
        NS.Debug(TAG, "in %s (%s)", place, kind)
    end
end

-- The player is in a battleground at `t`. The party's run stands still: only the instance it was in is left.
local function enterMatch(s, t, map, place)
    local run, m = s.run, s.match
    if run then
        run.alone = nil
        if run.kind ~= "world" then leave(run, t) end
        if run.done and not run.asked then ask(s, run, run.out) end
    end
    local over = m and m.out and (m.asked or t - m.out >= PR.RETURN)
    if m and not over and sameInstance(m, "battleground", map, place) then
        m.out = nil
        return
    end
    endMatch(s, t)
    s.match = newRun(t, "battleground", map, place)
end

-- Whether the player is in a battleground. An instance whose sort the client does not say is the one before.
local function inMatch(s)
    local kind = NS.Compat.InstanceKind()
    if kind then return kind == "battleground" end
    return s.match ~= nil and not s.match.out and (NS.Compat.IsInInstance())
end

-- The run the player is in the middle of.
local function current(s)
    local m = s.match
    return m and not m.out and m or s.run
end

-- Read where the player is into the runs. An instance of a sort the summary does not know says nothing.
local function look(s, t)
    local C = NS.Compat
    local kind, map = C.InstanceKind()
    local place = kind and C.InstanceInfo()
    if kind == "battleground" then return enterMatch(s, t, map, place) end
    if not kind and C.IsInInstance() then return end
    if s.match then leave(s.match, t) end
    if kind then endMatch(s, t) end
    if not s.run then return end
    if kind then return enter(s, t, kind, map, place) end
    if s.run.kind ~= "world" then leave(s.run, t) end
end

-- ── who is in it ────────────────────────────────────────────────────────────────────────────

-- Whether anyone of the group `open` was in `run` at the last pass; alone(), the last word on an empty one,
-- marks them as gone at `stop`.
local function overlaps(run, open)
    for key in pairs(open) do
        local m = run.members[key]
        if m and (not m.left or m.left == run.stop) then return true end
    end
    return false
end

-- Keep the role each member has now: the units are gone when the group is.
local function readRoles(run)
    local C = NS.Compat
    for _, unit in ipairs(C.GroupUnits()) do
        local role = C.UnitRole(unit)
        local guid = role and C.UnitGUID(unit)
        local key = guid and Store.KeyForGUID(guid)
        local m = key and run.members[key]
        if m then m.role = role end
    end
end

-- Bring the run's members to the roster `open`. One who left and was forgotten since goes.
local function follow(run, open, t)
    local people = home().people
    for key in pairs(open) do
        local m = run.members[key]
        if m then m.left = nil else run.members[key] = { joined = t } end
    end
    for key, m in pairs(run.members) do
        if not open[key] then
            m.left = m.left or t
            if not people[key] then run.members[key] = nil end
        end
    end
    readRoles(run)
end

-- The session's first pass over this root: drop what was saved too long ago, whoever's it is. Answers this
-- character's last stamp when there is something worth going on from.
local function meet(t)
    local r = home()
    if met[r] then return nil end
    met[r] = NS.Compat.CharacterKey()
    for who, s in pairs(r.partyRun or {}) do
        local seen = type(s) == "table" and s.seen
        if not seen or t - seen > PR.STALE then r.partyRun[who] = nil end
    end
    local s = saved()
    if not s then return nil end
    local seen = s.seen
    s.seen = nil
    if s.run then s.run.alone = nil end
    arm(PR.RETURN)   -- the timers went with the session
    return seen
end

-- Nobody is with the player: the run is over unless someone is back SETTLE seconds from now.
local function alone(s, t, seen)
    local run = s.run
    if not run or run.alone then return end
    run.alone, run.stop = t, run.stop or seen or t
    for _, m in pairs(run.members) do m.left = m.left or run.stop end
    arm(PR.SETTLE)
end

local onSynced

-- One roster pass: `open` is who is with the player at `t`, `seen` the last session's stamp on its first.
local function pass(s, t, open, seen)
    if inMatch(s) then
        look(s, t)
        return follow(s.match, open, t)
    end
    local m = s.match
    if m then
        leave(m, t)
        -- just out, the client may still name the match's people: ask it again in a moment
        if t - m.out < PR.SETTLE and overlaps(m, open) then
            addon:ScheduleTimer(onSynced, PR.SETTLE + 1)
            return
        end
    end
    if next(open) == nil then return alone(s, t, seen) end
    if s.run and not overlaps(s.run, open) then finish(s, s.run.stop or seen or t) end
    if not s.run then
        local zone = NS.Compat.ZoneText()
        s.run = newRun(t, "world", nil, zone)
    end
    s.run.alone, s.run.stop = nil, nil
    look(s, t)
    follow(s.run, open, t)
end

function onSynced()
    if NS.IsStoodDown() then return end
    local t, open = PR.now(), NS.Groups.Open()
    local seen = meet(t)
    local s = saved(next(open) ~= nil)
    if s then pass(s, t, open, seen) end
    PR.Deliver()
end

-- ── the ask ─────────────────────────────────────────────────────────────────────────────────

-- What the trees of a class are for, in the client's order (WoW Forever). A damage tree of a class that can
-- do more settles nothing, and a feral druid can be either.
local TREE_ROLES = {
    WARRIOR = { false, false, "TANK" }, PALADIN = { "HEALER", "TANK", false },
    PRIEST = { "HEALER", "HEALER", false }, SHAMAN = { false, false, "HEALER" }, DRUID = { false, false, "HEALER" },
}
local ONLY_DAMAGE = { MAGE = true, WARLOCK = true, HUNTER = true, ROGUE = true }

--- The role a class and its talent trees settle, or nil: a class that only deals damage always does, and a
--- healer or tank has more than half of all points in trees of that role.
--- @param class string|nil the class token
--- @param trees table[]|nil { { points } } in the client's order
--- @return string|nil
function PR.TreeRole(class, trees)
    if ONLY_DAMAGE[class] then return "DAMAGER" end
    local roles = TREE_ROLES[class]
    if not (roles and trees and #trees == #roles) then return nil end
    local all, by = 0, { TANK = 0, HEALER = 0 }
    for i, tree in ipairs(trees) do
        local n = tonumber(tree.points) or 0
        all = all + n
        if roles[i] then by[roles[i]] = by[roles[i]] + n end
    end
    for role, n in pairs(by) do
        if n * 2 > all then return role end
    end
    return nil
end

local function roleOf(m)
    if m.role then return m.role end
    local p = home().people[m.key] or {}
    local ins = p.inspect or {}
    return NS.Compat.SpecRole(ins.spec)
        or PR.TreeRole(p.class, NS.Compat.ForClient({ "forever" }) and ins.trees or nil)
end

-- What holds an ask, in the debug line's words, or nil.
local function holder()
    local C = NS.Compat
    return NS.IsStoodDown() and "stood down" or NS.IsTestMode() and "test mode" or C.InCombatLockdown() and "a fight"
        or C.PlayerDead() and "you are dead" or nil
end

-- One line for what became of the ask: what it waits for once, however often the clocks are read.
local function traceAsk(...) NS.DebugChanged("Party.ask", TAG, ...) end

-- The run to show for the ask `p`: its members who are still known. Nil when the settings do not want it, or
-- nobody is left.
local function wanted(p)
    if not switchedOn(p.kind) then
        traceAsk("no summary of %s: switched off for a %s", p.place, p.kind)
        return nil
    end
    local members, people = {}, home().people
    for _, m in ipairs(p.members) do
        if people[m.key] and not NS.Self.Is(m.key) then members[#members + 1] = m end
    end
    if #members == 0 then
        traceAsk("no summary of %s: nobody of it is known any more", p.place)
        return nil
    end
    p.members = members
    return p
end

local function tagRoles(run)
    for _, m in ipairs(run.members) do
        m.role = roleOf(m)
        if m.role then Store.AddRoleTag(m.key, m.role) end
    end
end

--- Let the ask that waits through, unless something holds it (see the header). Answers whether the summary was
--- asked for. Before the session's first roster pass nothing is: what was saved may be an old group's.
--- @return boolean
function PR.Deliver()
    tidy()
    local s = saved()
    if not (s and s.pending) then return false end
    local why = holder()
    if why then
        traceAsk("a summary waits: %s", why)
        return false
    end
    local run = wanted(s.pending)
    s.pending = nil
    tidy()
    if not run then
        counters.skipped = counters.skipped + 1
        return false
    end
    if NS.db.profile.party.roleTags then tagRoles(run) end
    counters.asked = counters.asked + 1
    last[home()] = run
    traceAsk("summary of %s asked for: %s people", run.place, #run.members)
    NS.PartySummary.Ask(run)
    return true
end

-- Whether `run` was left and the minute outside is over. The dead are not out: theirs starts again.
local function isOut(run, t)
    if not run.out or t - run.since < PR.RETURN then return false end
    if not NS.Compat.PlayerDead() then return true end
    run.since = t
    arm(PR.RETURN)
    return false
end

--- Read the clocks: the group's end once it is sure, the way out once the minute is over; then let through what
--- waits. Safe to call at any time.
function PR.Settle()
    if NS.IsStoodDown() then return end
    local s, t = saved(), PR.now()
    if s and s.match and isOut(s.match, t) then endMatch(s, t) end
    local run = s and s.run
    if run and run.alone then
        if t - run.alone >= PR.SETTLE then finish(s, run.stop) end
    elseif run and run.done and not run.asked and isOut(run, t) then
        ask(s, run, run.out)
    end
    PR.Deliver()
end

--- The run the summary was last asked for in this session, { start, stop, kind, place, members = { { key,
--- joined, left, role } } }, or nil. Read it, never write it.
--- @return table|nil
function PR.Last() return last[home()] end

--- The session's counts for the diagnostics report: { kind (of the run followed now, or "none"), members (it
--- has had), asked, skipped (the settings refused it, or nobody was there long enough), held (whether an ask
--- waits) }.
--- @return table
function PR.Counters()
    local s, n = saved() or {}, 0
    local run = current(s)
    for _ in pairs(run and run.members or {}) do n = n + 1 end
    return { kind = run and run.kind or "none", members = n, asked = counters.asked, skipped = counters.skipped,
        held = s.pending ~= nil }
end

--- Forget the session, as a new one starts (the stand-down, the suites). What is saved stays; the next roster
--- pass meets it.
function PR.Reset() met, last = weak(), weak() end

-- ── the events (NS.FEATURE_EVENTS rows; methods of NS.addon) ─────────────────────────────────

-- The saved state and the run the player is in the middle of, or nil.
local function following()
    if NS.IsStoodDown() then return nil end
    local s = saved()
    local run = s and current(s)
    if run then return s, run end
end

addon.OnPartyComplete = function()
    local s, run = following()
    if not run or run.kind == "world" or run.completed == run.visit then return end
    if run.completed then
        again(s)
        run = s.run
    end
    run.completed = run.visit
    NS.Debug(TAG, "complete: %s", run.place)
    if run.asked then return end
    readRoles(run)
    ask(s, run, PR.now())
    PR.Deliver()
end

-- A boss died, `id` nil when it cannot be read. The client can say the same kill twice (both events).
local function bossDied(id)
    local s, run = following()
    if not run or run.kind == "world" or run.out then return end
    if NS.Compat.IsSecret(id) or type(id) ~= "number" then id = nil end
    local before = id and run.bosses[id]
    if run.asked and before and before < run.visit then
        again(s)
        run = s.run
    end
    run.done = true
    if not id or run.bosses[id] ~= run.visit then NS.Debug(TAG, "boss %s down in %s", id or "(unreadable)", run.place) end
    if id then run.bosses[id] = run.visit end
end

-- ENCOUNTER_END: encounterID, name, difficultyID, groupSize, success.
addon.OnPartyEncounter = function(_, _, id, _, _, _, success)
    if NS.Compat.IsSecret(success) or success ~= 1 then return end
    bossDied(id)
end

-- BOSS_KILL: encounterID, name.
addon.OnPartyBossKill = function(_, _, id) bossDied(id) end

-- The party's run in the instance the player is in now, or nil.
local function inside(s)
    local run = s.run
    return run and run.kind ~= "world" and not run.out and not inMatch(s) and run or nil
end

-- PLAYER_ENTERING_WORLD: isInitialLogin, isReloadingUi.
addon.OnPartyWorld = function(_, _, isLogin, isReload)
    local s, t = not NS.IsStoodDown() and saved(), PR.now()
    if s and (inMatch(s) or not (s.run and s.run.alone)) then
        local run = inside(s)
        local visit = run and run.visit
        look(s, t)
        if run and not (isLogin or isReload) and inside(s) == run and run.visit == visit then
            run.visit, run.entered = visit + 1, t
        end
    end
    PR.Deliver()
end

addon.OnPartyRoles = function()
    local _, run = following()
    if run then readRoles(run) end
end

-- Combat is over, or the player is back to life; a ghost's PLAYER_ALIVE says neither.
addon.OnPartyFree = function(_, event)
    local s = not NS.IsStoodDown() and saved()
    if s and event ~= "PLAYER_REGEN_ENABLED" and not NS.Compat.PlayerDead() then
        for _, run in pairs({ s.run, s.match }) do
            if run.out then
                run.since = PR.now()
                if run.done then arm(PR.RETURN) end
            end
        end
    end
    PR.Settle()
end

--- Stamp when Better Who last saw the group: what a saved run's age is told by. The logout's, the stand-down's
--- and, for the real run it sets aside, a simulation's start (modules/Sim.lua).
function PR.Stamp()
    local s = saved()
    if s then s.seen = PR.now() end
end
addon.OnPartyLogout = PR.Stamp

local EV = NS.FEATURE_EVENTS
for _, event in ipairs({ "LFG_COMPLETION_REWARD", "CHALLENGE_MODE_COMPLETED", "PVP_MATCH_COMPLETE" }) do
    EV[#EV + 1] = { event, "OnPartyComplete" }
end
EV[#EV + 1] = { "ENCOUNTER_END", "OnPartyEncounter" }
EV[#EV + 1] = { "BOSS_KILL", "OnPartyBossKill" }
EV[#EV + 1] = { "PLAYER_ENTERING_WORLD", "OnPartyWorld" }
EV[#EV + 1] = { "PLAYER_ROLES_ASSIGNED", "OnPartyRoles" }
for _, event in ipairs({ "PLAYER_REGEN_ENABLED", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do
    EV[#EV + 1] = { event, "OnPartyFree" }
end
EV[#EV + 1] = { "PLAYER_LOGOUT", "OnPartyLogout" }

-- On this file's own bus target (architecture-§4), which the bus record takes down with the addon and replays
-- on the stand-up (core/Bus.lua).
PR.__ev = NS.NewBusTarget()
if PR.__ev then
    PR.__ev:RegisterMessage(NS.MSG.GROUP_SYNCED, onSynced)
    PR.__ev:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, function(_, on) if not on then PR.Settle() end end)
end

NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    PR.Stamp()
    PR.Reset()
end
