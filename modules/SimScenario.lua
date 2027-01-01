local _, NS = ...
-- modules/SimScenario.lua — the simulator's six scenarios and the world they play in (preview-mode,
-- *The in-game simulator*; BW-TESTSIM). modules/Sim.lua binds the session; this file fills
-- NS.SimHost.SCENARIOS in place (the library reads it at call time) and registers the seam's providers.
--
-- THE PRINCIPLE. A scenario invents the inputs at the edges, never the outcome: it changes the session's
-- world (who stands where, who is in the group, what the server's /who reply holds) and fires the events
-- the client would fire through NS.Sim:Fire, which modules/Sim.lua's `deliver` hands to the same
-- handlers the client's registration calls. The real engine decides the rest: NS.Capture records (or
-- dedupes) each sighting, NS.WhoRunner merges each reply and NS.WhoPlanner splits it, NS.Groups opens,
-- places and closes the group entries, NS.Contacts keeps the contacts, NS.Inspect sends the inspect and reads the
-- gear, the talents and the PvP figures, NS.InspectStats the statistics after it. Nothing here
-- calls a NS.Store writer. Everything lands in the session's scratch root (modules/Sim.lua, H4).
--
-- THE SCENARIOS.
--   who    a search past the 50 cap with scripted replies: sixty people over every level, so the first
--          reply is at the cap and the planner splits it; each step sends the next query (Start, then
--          Continue) and fires the reply the server would send for the query actually sent.
--   guild  two guilds: your own, shown whole from the guild list when it comes, then another one with /who, whose
--          second query gets no reply, so the search ends saying which part is missing.
--   world  a nameplate burst in a town: a crowd arrives, part of it again inside the cooldown
--          (deduped), a target who asks for a duel and a mouseover you invite, a level-up that breaks the cooldown and
--          a change of guild by the same player, another zone, and a capital,
--          where nameplates are left out by default (`capture.cities`); then someone met on the way is inspected,
--          and the sample tooltip shows them with the lines there are for a new player, then the one who changed.
--   group  a dungeon run with contacts: the tank invites you, a group forms, enters the dungeon (the entry takes its name),
--          the tank is inspected (gear, talents, PvP figures, then statistics), a ready check asks for the healer,
--          who is read by a later look once in range (modules/InspectWhen.lua), one member whispers and is answered, one trades,
--          the group breaks up,
--          and a tooltip of our own stands in for the game's over the tank, with the block under it
--          (NS.UnitTip.ShowSample): what the session recorded, so the player may rate or note them first.
--   party  a dungeon run that ends in the party summary: a group forms with its roles, enters the dungeon,
--          an hour passes (the world's `ahead`, on NS.Groups.now while the session runs), the last boss dies,
--          the group breaks up. NS.PartyRun does the rest, a moment later, as in play.
--   scan   what a card says of a player not read yet: a target too far away whose card says so, then an inspect that
--          leaves two slots and the statistics unread, a Rescan that reads the rest, and a new character read in full
--          with nothing to show; then another character who has the first one's name by now, of whom nothing is known, and
--          a target of the other faction, who is left out and whose card says why.
--
-- THE TIMELINE IS PURE. Each `timeline(def, opts)` reads only the def, the sample people and the client's
-- fixed facts (the level cap, the class names) and builds fresh step tables: the who scenario plans its
-- queries ahead with the same planner the runner uses, so the panel lists every step from the start.
--
-- THE PEOPLE are the sample people of modules/TestData.lua (LibKa0s-Sim-1.0's, rule 6); the places are
-- real ones on both clients and the dungeon one both clients hold; the gear is TestData's
-- real items, so no invented id reaches the client. Without the library there are no people and the
-- simulator is the inert stub anyway.

NS.SimHost = NS.SimHost or {}
local Host = NS.SimHost
local L = NS.L
local TD = NS.TestData

local SC = Host.SCENARIOS or { names = {}, defs = {} }
Host.SCENARIOS = SC

Host.WHO_CROWD = 55      -- crowd people in the who scenario (sixty with the five)
Host.WORLD_CROWD = 40    -- crowd people in the world and group scenarios
Host.GUILD_CROWD = 60    -- crowd people in the guild scenario
Host.OWN_GUILD = 12      -- how many of them are in the player's own guild; the rest, past the cap, in another
Host.CAP = 50            -- rows one scripted reply lists (the server's cap, P-WHO3)

-- ── the world (host fields on the session table, H-rulings C.4) ───────────────────────────────

--- The running session's world, or nil while idle.
--- @return table|nil
function Host.World()
    local s = NS.Sim and NS.Sim:Session()
    return s and s.bwWorld or nil
end

--- A fresh world: nobody in sight, alone, outside, in a town that is no capital (where a target and a group are not
--- recorded by default, `capture.cities`), with `people`.
--- @param people table[]
--- @return table
function Host.NewWorld(people)
    local z = TD.ZONES[3]
    return { people = people or {}, units = {}, group = {}, gear = {}, zone = z[1], subzone = z[2],
        instance = nil, difficulty = nil, ahead = 0, reply = { rows = {}, total = 0 }, lastQuery = nil }
end

-- A person in sight as a unit (Compat.UnitPlayer's shape).
local function unitOf(p, over)
    local u = TD.Who(p, over)
    u.visible = true
    return u
end

-- ── the seam's providers (answered only while a session runs) ─────────────────────────────────
--
-- Each answers from the world alone: a unit the world does not hold answers nil, so a real event
-- arriving mid-session (a real nameplate in a city) records nothing into the scratch root.

local P = {}

function P.UnitPlayer(_, unit)
    local w = Host.World()
    local u = w and w.units[unit]
    if not u then return nil end
    local c = {}
    for k, v in pairs(u) do c[k] = v end
    return c
end

function P.UnitGUID(_, unit)
    local w = Host.World()
    local u = w and w.units[unit]
    return u and u.guid or nil
end

-- Who a sample GUID is, as the client answers for a whisper's.
function P.PlayerFacts(_, guid)
    for _, p in ipairs((Host.World() or {}).people or {}) do
        if p.guid == guid then return { class = p.classFile, race = p.race, sex = p.sex, realm = TD.Who(p).realm } end
    end
    return nil
end

function P.UnitLevel(_, unit)
    local w = Host.World()
    local u = w and w.units[unit]
    return u and u.level or nil
end

-- Your own side is the live one; anyone else's is the world's, never the real target's.
function P.UnitFaction(live, unit)
    if unit == "player" then return live(unit) end
    local w = Host.World()
    local u = w and w.units[unit]
    return u and u.faction or nil
end

function P.UnitLoading() return false end

-- Who asks for the duel, while a scenario's request is told.
function P.DuelerGUID() return (Host.World() or {}).dueler end

function P.ZoneText()
    local w = Host.World()
    if not w then return nil, nil end
    return w.zone, w.subzone
end

function P.InstanceInfo()
    local w = Host.World()
    if not (w and w.instance) then return nil, nil end
    return w.instance, w.difficulty
end

function P.IsInInstance()
    local w = Host.World()
    if w and w.instance then return true, "party" end
    return false, "none"
end

function P.InstanceKind()
    local w = Host.World()
    if w and w.instance then return "dungeon", w.instance == TD.DUNGEON and TD.DUNGEON_MAP or nil end
    return nil
end

function P.UnitRole(_, unit)
    local w = Host.World()
    return w and w.roles and w.roles[unit] or nil
end

function P.PlayerDead() return false end

function P.GroupUnits()
    local w, out = Host.World(), {}
    for i, unit in ipairs(w and w.group or {}) do out[i] = unit end
    return out
end

function P.IsInGroup()
    local w = Host.World()
    return w ~= nil and #w.group > 0
end

function P.InCombatLockdown() return false end

-- The player's own guild and its list, in the scenario that has one.
function P.UnitGuild(_, unit)
    local w = Host.World()
    return unit == "player" and w and w.ownGuild or nil
end

function P.InGuild()
    local w = Host.World()
    return w ~= nil and w.ownGuild ~= nil
end

function P.GuildRosterCount()
    local w = Host.World()
    local n = w and w.members and #w.members or 0
    return n, n
end

function P.GuildMember(_, i)
    local w = Host.World()
    local row = w and w.members and w.members[i]
    if not row then return nil end
    return { name = row.name, realm = row.realm, fullName = row.fullName, level = row.level, class = row.class,
        classToken = row.classToken, zone = row.zone }
end

-- The query actually sent is the one the next reply answers.
function P.SendWho(_, text)
    local w = Host.World()
    if w then w.lastQuery = text end
    return true
end

function P.WhoCount()
    local w = Host.World()
    if not w then return 0, 0 end
    return #w.reply.rows, w.reply.total
end

function P.WhoInfo(_, i)
    local w = Host.World()
    local row = w and w.reply.rows[i]
    if not row then return nil end
    local c = {}
    for k, v in pairs(row) do c[k] = v end
    return c
end

-- Only a unit the scenario gave gear to can be inspected, so the queue stays quiet for everyone else. The
-- client's answers come ANSWER seconds after each question.
local ANSWER = 0.3

local function gearOf(unit)
    local w = Host.World()
    return w and w.gear[unit] or nil
end

function P.CanInspect(_, unit) return gearOf(unit) ~= nil end
function P.InInspectRange(_, unit)
    local g = gearOf(unit)
    return g ~= nil and not g.far
end
function P.IsInspectFrameShown() return false end
function P.InspectWindowGUID() return nil end

function P.NotifyInspect(_, unit)
    local w, g = Host.World(), gearOf(unit)
    if not g then return true end
    w.inspected = g
    NS.Sim:After(ANSWER, function()
        NS.Sim:Fire("INSPECT_READY", g.guid)
        NS.Sim:Fire("INSPECT_HONOR_UPDATE")
    end)
    return true
end

function P.InventoryItemLink(_, unit, slot)
    local w = Host.World()
    local g = w and w.gear[unit]
    return g and g.items[slot] or nil
end

-- A sample item's link is there, so its id is the link's own, but for a `late` one: an id alone, so its slot is pending.
function P.InventoryItemID(_, unit, slot)
    local g = gearOf(unit)
    if g and g.late[slot] then return g.late[slot] end
    local link = P.InventoryItemLink(nil, unit, slot)
    return link and tonumber(link:match("|Hitem:(%d+)")) or nil
end

function P.InspectItemLevel(_, unit)
    local w = Host.World()
    local g = w and w.gear[unit]
    return g and g.ilvl or nil
end

function P.PlayerItemLevel() return TD.OWN_ILVL[NS.SAMPLE_CLIENT] end

function P.InspectSpecID(_, unit)
    local w = Host.World()
    local g = w and w.gear[unit]
    return g and g.spec or nil
end

function P.InspectTalents() return nil end   -- a made-up loadout string would not import

-- What the client answers of the player it inspected last: the sample person's own figures.
local function inspected()
    local w = Host.World()
    return w and w.inspected or nil
end

function P.InspectTrees()
    local g = inspected()
    if not g then return nil end
    return g.trees, g.unspent
end

function P.HasInspectPvP() return true end
function P.InspectPvP()
    local g = inspected()
    return g and g.pvp
end

-- Tree `i` as the client tells it from the others: its own group on WoW Forever, and on Retail its own
-- currency or, the third, its own hero tree; each by its number.
local function treeSource(tree, i, forever)
    local out = { name = tree.name, icon = tree.icon }
    if forever then out.group = i
    elseif i < 3 then out.currency = i
    elseif i == 3 then out.sub = i end
    return out
end

-- Keep the talents `nodes` of tree `i` on the inspected figures `g`, where InspectNode and InspectEntry look
-- them up, and add their ids to `ids`.
local function keepNodes(g, i, nodes, ranks, ids)
    for _, node in ipairs(nodes) do
        ids[#ids + 1] = node.id
        g.nodes[node.id] = { tree = i, node = node, rank = ranks[node.id] or 0 }
        for _, c in ipairs(node.choice or {}) do g.entries[c.entry] = c.spell end
    end
end

-- The talents one by one, from modules/SampleTalents.lua.
function P.InspectTalentSource(_, specID, class)
    local g = inspected()
    local key, set = NS.SampleTalents.Set(class, specID)
    if not (g and g.trees and key) then return nil end
    local forever = NS.SAMPLE_CLIENT == "forever"
    local out = { key = key, build = "sample", config = 0, grouped = forever, trees = {}, nodes = {} }
    g.nodes, g.entries = {}, {}
    local ranks = NS.SampleTalents.Ranks(set, g.trees)
    for i, tree in ipairs(g.trees) do
        out.trees[i] = treeSource(tree, i, forever)
        keepNodes(g, i, set[i], ranks, out.nodes)
    end
    return out
end

function P.InspectNode(_, _, id)
    local g = inspected()
    local at = g and g.nodes and g.nodes[id]
    if not at then return nil end
    local node, forever, entries = at.node, NS.SAMPLE_CLIENT == "forever", {}
    for i, c in ipairs(node.choice or {}) do entries[i] = c.entry end
    entries[1] = entries[1] or -id   -- a node with no choice: its one entry, by the node
    return { id = id, rank = at.rank, max = node.max, x = at.tree * 10000 + node.col * 600, y = node.row * 600,
        visible = true, entries = entries, groups = forever and { at.tree } or {},
        sub = not forever and at.tree == 3 and 3 or nil, entry = at.rank > 0 and NS.SampleTalents.Chosen(node) or nil }
end

function P.InspectNodeCurrency(_, _, id)
    local g = inspected()
    return g and g.nodes and g.nodes[id] and g.nodes[id].tree
end

function P.InspectEntry(_, _, entry)
    local g = inspected()
    if not (g and g.nodes) then return nil end
    local spell = entry < 0 and g.nodes[-entry].node.spell or g.entries[entry]
    return spell, spell and NS.Compat.SpellIcon(spell)
end

-- The statistics, as the client's comparison answers them for the unit asked about last.
function P.HasStatistics() return true end
function P.IsAchievementWindowShown() return false end

function P.StartComparison(_, unit)
    local w, g = Host.World(), gearOf(unit)
    if not g then return false end
    w.compared = g
    if g.quiet then return true end   -- the server never answers: modules/InspectStats.lua gives up by itself
    NS.Sim:After(ANSWER, function() NS.Sim:Fire("INSPECT_ACHIEVEMENT_READY", g.guid) end)
    return true
end

-- "4,812g 73s 12c" is the text of an amount, the bare number any other's. With another statistic's figure added where the
-- client adds one (the config's `adds`), as its real answer has it.
function P.ComparisonStatistic(_, id)
    local w = Host.World()
    local all = w and w.compared and w.compared.statistics or {}
    local n = all[id]
    if not n or n < 1 then return "--" end
    n = n + (all[(NS.Statistics.Config().adds or {})[id]] or 0)
    for _, row in ipairs(NS.Statistics.Config().rows) do
        if row.id == id and row.money then
            return ("%dg %ds %dc"):format(math.floor(n / 10000), math.floor(n / 100) % 100, n % 100)
        end
    end
    return tostring(n)
end

function P.StatisticCount(_, category)
    return category == NS.Statistics.Config().bosses.category and #TD.BOSSES[NS.SAMPLE_CLIENT] or 0
end
function P.StatisticAt(_, _, i) return TD.BOSSES[NS.SAMPLE_CLIENT][i] end

-- The client's own answer is about a real player, so a session never asks it.
function P.MythicPlusRating() return nil end
-- A sample person has no Raider.IO profile; the client's addon is never asked about one.
function P.RaiderIOProfile() return nil end

for key, fn in pairs(P) do NS.SimSeam:SetProvider(key, fn) end
Host.PROVIDERS = P

-- ── the who scenario's server ─────────────────────────────────────────────────────────────────

local function lower(s) return type(s) == "string" and s:lower() or nil end

-- Whether `row` matches the /who spec (the filters the planner and the scenario use).
-- Whether `row[field]` equals the spec's filter (`exact`) or holds it (otherwise); no filter matches.
local function fieldMatches(spec, row, field, exact)
    local want = spec[field]
    if not want then return true end
    if exact then return lower(want) == lower(row[field]) end
    return (lower(row[field]) or ""):find(lower(want), 1, true) ~= nil
end

local EXACT_FIELDS = { class = true, race = true, guild = true, name = false, zone = false }

local function matches(spec, row)
    local lo, hi = tonumber(spec.minLevel), tonumber(spec.maxLevel)
    if lo and row.level < lo then return false end
    if hi and row.level > hi then return false end
    for _, field in ipairs({ "class", "race", "guild", "name", "zone" }) do
        if not fieldMatches(spec, row, field, EXACT_FIELDS[field]) then return false end
    end
    return true
end

--- The server's reply to `text` over `rows` (Compat.WhoInfo's shape): the first Host.CAP matches and
--- the total that matched.
--- @param rows table[]
--- @param text string
--- @return table { rows, total }
function Host.Reply(rows, text)
    local spec, out, total = NS.WhoQuery.Parse(text or ""), {}, 0
    for _, row in ipairs(rows) do
        if matches(spec, row) then
            total = total + 1
            if #out < Host.CAP then out[#out + 1] = row end
        end
    end
    return { rows = out, total = total }
end

--- The who scenario's people as /who rows: sixty (or the five and `crowd` more), their levels spread evenly over
--- every level.
--- @param crowd number|nil
--- @return table[]
function Host.WhoRows(crowd)
    local people, rows, maxLevel = TD.People(crowd or Host.WHO_CROWD), {}, NS.Compat.MaxLevel()
    local n = #people
    for i, p in ipairs(people) do
        local w = TD.Who(p)
        local zone = TD.ZONES[(i - 1) % #TD.ZONES + 1][1]
        rows[i] = { name = w.name, realm = w.realm, fullName = p.fullName, guild = p.guild,
            level = n > 1 and 1 + math.floor((i - 1) * (maxLevel - 1) / (n - 1)) or maxLevel,
            race = p.race, class = NS.Compat.ClassName(p.classFile), classToken = p.classFile, zone = zone,
            sex = p.sex }
    end
    return rows
end

--- Fill world `w` for the guild scenario: Host.OWN_GUILD sample people in the player's own guild, the others in
--- another one.
--- @param w table
function Host.FillGuilds(w)
    w.ownGuild, w.members, w.whoRows = TD.GUILDS[1], {}, {}
    for i, row in ipairs(Host.WhoRows(Host.GUILD_CROWD)) do
        -- one in five, so the levels stay spread over both
        local own = i % 5 == 0 and #w.members < Host.OWN_GUILD
        row.guild = TD.GUILDS[own and 1 or 2]
        table.insert(own and w.members or w.whoRows, row)
    end
end

-- The queries the runner will send for `text` over `rows`, in order (the runner's own queue rule:
-- each reply's parts go ahead of the rest).
local function plan(rows, text)
    local queue, out = { NS.WhoQuery.Parse(text) }, {}
    while queue[1] and #out < 40 do
        local spec = table.remove(queue, 1)
        local q = NS.WhoQuery.Format(spec)
        out[#out + 1] = q
        local reply = Host.Reply(rows, q)
        local parts = NS.WhoPlanner.Split(spec, #reply.rows >= Host.CAP or reply.total > #reply.rows, reply.rows)
        for i = #parts, 1, -1 do table.insert(queue, 1, parts[i]) end
    end
    return out
end

--- The who scenario's first query: every level.
--- @return string
function Host.WhoText() return ("1-%d"):format(NS.Compat.MaxLevel()) end

-- ── the ops (play time: change the world, then fire what the client would) ────────────────────

local OPS = {}

-- The capture counters' change across `fn`, as the step's detail.
local function counted(fn)
    local before = NS.Capture.Counters()
    fn()
    local after = NS.Capture.Counters()
    return L["%d new, %d deduped"]:format((after.new or 0) - (before.new or 0),
        (after.deduped or 0) - (before.deduped or 0))
end

-- Send the step's query, the gap before it let pass on the session's clock. False when the runner refuses it.
local function sendQuery(step, w)
    w.ahead = w.ahead + NS.WhoRunner.Wait()
    if step.first then return NS.WhoRunner.Start(step.text) end
    return NS.WhoRunner.Continue()
end

function OPS.whoQuery(step, w)
    if not sendQuery(step, w) then return L["Not sent"] end
    w.reply = Host.Reply(w.whoRows, w.lastQuery)
    NS.Sim:Fire("WHO_LIST_UPDATE")
    return L["%d of %d listed"]:format(#w.reply.rows, w.reply.total)
end

-- A query the server leaves unanswered: the runner's own timeout says so a few seconds later.
function OPS.whoLost(step, w)
    return sendQuery(step, w) and L["No reply"] or L["Not sent"]
end

function OPS.whoStop()
    NS.WhoRunner.Stop()
    return L["%d found"]:format(NS.WhoRunner.State().found)
end

function OPS.guildAsk(step)
    NS.WhoRunner.Start(step.text)
    return NS.WhoRunner.State().asking and L["The list is asked for"] or L["Not sent"]
end

function OPS.guildCame()
    NS.Sim:Fire("GUILD_ROSTER_UPDATE", false)
    return L["%d found"]:format(NS.WhoRunner.State().found)
end

function OPS.nameplates(step, w)
    if step.zone then w.zone, w.subzone = step.zone[1], step.zone[2] end
    return counted(function()
        for n, i in ipairs(step.people) do
            local unit = "nameplate" .. n
            w.units[unit] = unitOf(w.people[i], { level = w.people[i].level + (step.levelUp and 1 or 0), guild = step.guild })
            NS.Sim:Fire("NAME_PLATE_UNIT_ADDED", unit)
        end
    end)
end

local NAMESAKE = "Player-0-0000FFFF"   -- a GUID of nobody else in the sample world

-- With `step.otherside` the person is of the faction you are not; with `step.namesake` it is another character of
-- the same name.
function OPS.unit(step, w)
    local side = step.otherside and (NS.Compat.UnitFaction("player") == "Horde" and "Alliance" or "Horde") or nil
    w.units[step.unit] = unitOf(w.people[step.person], { faction = side, guid = step.namesake and NAMESAKE or nil })
    w.gear[step.unit] = nil   -- the gear of whoever the unit was before
    return counted(function() NS.Sim:Fire(step.event) end)
end

-- The group: party1.. hold `step.members`; the roster event the client sends.
function OPS.join(step, w)
    w.group, w.roles = {}, {}
    for n, i in ipairs(step.members) do
        local unit = "party" .. n
        w.units[unit] = unitOf(w.people[i])
        w.group[n], w.roles[unit] = unit, step.roles and w.people[i].role or nil
    end
    NS.Sim:Fire("GROUP_ROSTER_UPDATE")
    return L["%d in the group"]:format(#w.group)
end

function OPS.enter(step, w)
    w.zone, w.subzone, w.instance, w.difficulty = step.instance, step.sub, step.instance, TD.DIFFICULTY
    NS.Sim:Fire("PLAYER_ENTERING_WORLD", false, false)
    return step.instance
end

function OPS.wait(step, w)
    w.ahead = w.ahead + step.minutes * 60
    return L["%d min"]:format(step.minutes)
end

function OPS.boss()
    NS.Sim:Fire("ENCOUNTER_END", 1, "", 1, 5, 1)   -- any encounter: the summary asks only whether one was won
    return L["Won"]
end

-- Give the unit of `step` gear, so it can be inspected; the last `step.late` items have not loaded, with `step.quiet`
-- the statistics never come, and with `step.uncounted` they come with no figure. Answers how many items, or nil with nobody there.
local function dress(step, w)
    local unit = step.unit
    local u = w.units[unit]
    if not u then return nil end
    local items, late, worn = {}, {}, 0
    for g, row in ipairs(TD.GEAR) do
        if g <= step.slots - (step.late or 0) then
            items[row[1]], worn = TD.Link(row), worn + 1
        elseif g <= step.slots then
            late[row[1]] = row[2]
        end
    end
    local p = w.people[step.person]
    local more = TD.Figures(p)
    w.gear[unit] = { guid = u.guid, items = items, ilvl = (TD.ILVL[NS.SAMPLE_CLIENT] or TD.ILVL.retail) + worn,
        spec = p.specID, trees = more.trees, unspent = more.unspent, pvp = more.pvp,
        statistics = step.uncounted and {} or TD.Statistics(p),
        late = late, quiet = step.quiet, far = step.far }
    return worn
end

function OPS.inspect(step, w)
    local worn = dress(step, w)
    if not worn then return L["Nobody there"] end
    NS.Inspect.Request(step.unit, true)
    return L["%d items"]:format(worn)
end

-- The full card of the step's person, and Rescan on it, as a click does.
function OPS.card(step, w)
    local u = TD.Who(w.people[step.person])
    NS.Popup.Show(NS.Store.Key(u.name, u.realm))
    return w.people[step.person].fullName
end

function OPS.rescan(step, w)
    local worn, u = dress(step, w), TD.Who(w.people[step.person])
    if not worn then return L["Nobody there"] end
    NS.Card.Run("rescan", NS.Store.Key(u.name, u.realm))
    return L["%d items"]:format(worn)
end

-- The group is asked for by itself; the member of this step is out of range.
function OPS.readyCheck(step, w)
    if not dress(step, w) then return L["Nobody there"] end
    NS.Sim:Fire("READY_CHECK")
    return L["Too far away"]
end

function OPS.approach(step, w)
    local g = w.gear[step.unit]
    if not g then return L["Nobody there"] end
    g.far = nil
    return L["In range"]
end

-- A person as chat names them on this client.
local function chatName(p)
    local u = TD.Who(p)
    return u.realm and u.name .. "-" .. u.realm or u.name
end

-- What a whisper, an invite, a duel and a trade window bring (no word is said, for none is read). A whisper with
-- `out` is the player's own, and so is an invite, which the client says in a system line.
function OPS.whisper(step, w)
    local p = w.people[step.person]
    local name = chatName(p)
    NS.Sim:Fire(step.out and "CHAT_MSG_WHISPER_INFORM" or "CHAT_MSG_WHISPER", "", name, "", "", name, "", 0, 0, "", 0, 0, p.guid)
    return p.fullName
end

function OPS.invited(step, w)
    local p = w.people[step.person]
    NS.Sim:Fire("PARTY_INVITE_REQUEST", chatName(p), false, false, true, false, false, false, p.guid)
    return p.fullName
end

function OPS.invite(step, w)
    local p = w.people[step.person]
    local line = NS.Compat.GlobalString("ERR_INVITE_PLAYER_S")
    NS.Sim:Fire("CHAT_MSG_SYSTEM", type(line) == "string" and line:format(chatName(p)) or "")
    return p.fullName
end

function OPS.duel(step, w)
    local p = w.people[step.person]
    w.dueler = p.guid
    NS.Sim:Fire("DUEL_REQUESTED", chatName(p))
    w.dueler = nil
    return p.fullName
end

function OPS.trade(step, w)
    w.units.NPC = unitOf(w.people[step.person])   -- what the client calls the unit traded with
    NS.Sim:Fire("TRADE_SHOW")
    w.units.NPC = nil
    return w.people[step.person].fullName
end

function OPS.leave(step, w)
    w.group, w.instance, w.difficulty = {}, nil, nil
    w.zone, w.subzone = step.zone[1], step.zone[2]
    NS.Sim:Fire("GROUP_ROSTER_UPDATE")
    NS.Sim:Fire("PLAYER_ENTERING_WORLD", false, false)
    return L["Group left"]
end

function OPS.hover(step, w)
    local added = NS.UnitTip.ShowSample(w.people[step.person].guid)
    if added == nil then return L["Nobody there"] end
    return added and L["Block added"] or L["No block: nothing to show, or the tooltip settings"]
end

--- Play one step: its op changes the world and fires its events. Answers the step's detail.
--- @param step table
--- @return string|nil
function Host.PlayStep(step)
    local w = Host.World()
    local op = step and OPS[step.op]
    if not (w and op) then return nil end
    NS.UnitTip.HideSample()   -- the last step's
    return op(step, w)
end

-- ── the scenarios ─────────────────────────────────────────────────────────────────────────────

local function step(op, label, tip, fields)
    local s = { kind = op, op = op, label = label, tip = { tip } }
    for k, v in pairs(fields or {}) do s[k] = v end
    return s
end

local function range(a, b)
    local out = {}
    for i = a, b do out[#out + 1] = i end
    return out
end

SC.defs.who = {
    label = L["A /who search past the 50 cap"],
    people = function() return {} end,
    fill = function(w) w.whoRows = Host.WhoRows() end,
    timeline = function()
        local steps = {}
        for i, q in ipairs(plan(Host.WhoRows(), Host.WhoText())) do
            steps[i] = step("whoQuery", i == 1 and L["Search: %s"]:format(q) or L["Continue: %s"]:format(q),
                i == 1 and L["Sends the first query; the reply is at the cap, so the planner splits it."]
                    or L["Sends the next query the planner queued, then the server's reply."],
                { text = q, first = i == 1 })
        end
        return steps
    end,
}

SC.defs.guild = {
    label = L["Your own guild, and another one"],
    people = function() return {} end,
    fill = Host.FillGuilds,
    timeline = function()
        local own, other = NS.Guilds.WhoText(TD.GUILDS[1]), NS.Guilds.WhoText(TD.GUILDS[2])
        return {
            step("guildAsk", L["Search: %s"]:format(own), L["Your own guild: the game's guild list is asked for, and no /who is sent."],
                { text = own }),
            step("guildCame", L["The guild list comes"], L["Everyone online in your guild shows at once."]),
            step("whoQuery", L["Search: %s"]:format(other),
                L["Another guild needs /who: the reply is at the cap, and Continue counts down to the next one."],
                { text = other, first = true }),
            step("whoLost", L["A part gets no answer"], L["The next query is sent and no reply comes, so a few seconds later the line says which part is missing."]),
            step("whoStop", L["Stop"], L["The search ends, and still says it is not complete."]),
        }
    end,
}

SC.defs.world = {
    label = L["A crowd in a town"],
    people = function() return TD.People(Host.WORLD_CROWD) end,
    timeline = function()
        -- no capital: nameplates there are left out by default (capture.cities), as the last step shows
        local town, other = TD.ZONES[3], TD.ZONES[4]
        return {
            step("nameplates", L["Twelve players pass by"], L["Twelve nameplates appear: each is a new sighting."],
                { people = range(1, 12), zone = town }),
            step("nameplates", L["Fourteen more, six seen again"],
                L["The six seen a moment ago are inside the cooldown, so they are deduped."], { people = range(7, 20) }),
            step("unit", L["Target a player"], L["The target is recorded as well."],
                { unit = "target", person = 21, event = "PLAYER_TARGET_CHANGED" }),
            step("duel", L["The target asks for a duel"], L["The request goes on their card."], { person = 21 }),
            step("unit", L["Mouse over a player"], L["The mouseover is recorded as well."],
                { unit = "mouseover", person = 22, event = "UPDATE_MOUSEOVER_UNIT" }),
            step("invite", L["You invite that player"], L["The invite goes on their card. Nobody is really asked."], { person = 22 }),
            step("nameplates", L["A player levels up"],
                L["A new level breaks the cooldown, so the sighting is kept and the Search tab marks the level-up."],
                { people = { 7 }, levelUp = true }), -- under the cap (TestData puts every third one at it)
            step("nameplates", L["They join another guild"],
                L["Their card and the Guilds tab say which guild they left and which they joined."],
                { people = { 7 }, levelUp = true, guild = TD.GUILDS[2] }),
            step("nameplates", L["Six of them in another zone"],
                L["A new zone is a new sighting, inside the cooldown or not."], { people = range(1, 6), zone = other }),
            step("nameplates", L["A crowd in a capital city"],
                L["Nameplates in a capital city are left out unless In capital cities says Everyone, so by default nobody is added."],
                { people = range(23, 30), zone = TD.ZONES[1] }),
            step("inspect", L["Inspect one of them"], L["The gear of someone you met a moment ago goes on their card."],
                { unit = "mouseover", person = 22, slots = 6 }),
            step("hover", L["Point at that player"], L["A sample of the game's tooltip shows them, with what the inspect read under it."],
                { person = 22 }),
            step("hover", L["Point at the one who leveled up"],
                L["The lines about their levels and guilds show when the Tooltip settings have them on."], { person = 7 }),
        }
    end,
}

SC.defs.group = {
    label = L["A dungeon run with a whisper and a trade"],
    people = function() return TD.People(Host.WORLD_CROWD) end,
    timeline = function()
        local city = TD.ZONES[1]
        return {
            step("invited", L["The tank invites you"], L["The invite goes on the tank's card."], { person = 5 }),
            step("join", L["A group forms"], L["Four players join you: each gets a group entry and a sighting."],
                { members = { 2, 3, 4, 5 } }),
            step("enter", L["Enter the dungeon"], L["The group entries take the dungeon's name."],
                { instance = TD.DUNGEON, sub = TD.DUNGEON_SUB }),
            step("inspect", L["Inspect the tank"], L["The tank's gear goes on the card, then the talents, the PvP figures and the statistics."],
                { unit = "party4", person = 5, slots = 8 }),
            step("readyCheck", L["A ready check"],
                L["The group is inspected at a ready check. The healer is too far away, so they are tried again later."],
                { unit = "party3", person = 4, slots = 6, far = true }),
            step("approach", L["The healer comes closer"],
                L["Within a few seconds the healer is tried again, and their gear goes on the card."], { unit = "party3" }),
            step("whisper", L["The healer whispers you"], L["The whisper goes on the healer's card, without its words."],
                { person = 4 }),
            step("whisper", L["You whisper back"], L["The two whispers are one talk on the card. Nothing is really sent."],
                { person = 4, out = true }),
            step("trade", L["You trade with the mage"], L["The trade goes on the mage's card."], { person = 3 }),
            step("leave", L["The group breaks up"], L["Every entry closes when you leave the dungeon alone."],
                { zone = city }),
            step("hover", L["Point at the tank"], L["A sample of the game's tooltip shows the tank, with what you know under it."],
                { person = 5 }),
        }
    end,
}

SC.defs.party = {
    label = L["A group ends and is rated"],
    people = function() return TD.People(Host.WORLD_CROWD) end,
    timeline = function()
        return {
            step("join", L["A group forms"], L["Four players join you, each with the role the group gave them."],
                { members = { 2, 3, 4, 5 }, roles = true }),
            step("enter", L["Enter the dungeon"], L["The group entries take the dungeon's name."],
                { instance = TD.DUNGEON, sub = TD.DUNGEON_SUB }),
            step("wait", L["An hour passes"], L["The clock of the group moves on: the summary shows how long you were together."],
                { minutes = 72 }),
            step("boss", L["The last boss dies"], L["A boss was killed, so leaving the dungeon is the end of the run."]),
            step("leave", L["The group breaks up"], L["A few seconds later the party summary opens."],
                { zone = TD.ZONES[1] }),
        }
    end,
}

SC.defs.scan = {
    label = L["A card before and after a scan"],
    people = function() return TD.People(Host.WORLD_CROWD) end,
    timeline = function()
        local someone, new, foe = 21, TD.FRESH, 23
        return {
            step("unit", L["Target a player"], L["The target is recorded as well."],
                { unit = "target", person = someone, event = "PLAYER_TARGET_CHANGED" }),
            step("card", L["Open their card"], L["Nothing of them was read and they are too far away, so the bar on the card has no button."],
                { person = someone }),
            step("inspect", L["An inspect reads only a part"],
                L["Two items have not loaded and the statistics do not come. Seconds later the bar says what is missing and offers Rescan."],
                { unit = "target", person = someone, slots = 9, late = 2, quiet = true }),
            step("rescan", L["Rescan them"], L["Everything is read this time, so the bar goes away."],
                { unit = "target", person = someone, slots = 9 }),
            step("unit", L["Target a new character"], L["The target is recorded as well."],
                { unit = "target", person = new, event = "PLAYER_TARGET_CHANGED" }),
            step("card", L["Open their card"], L["Not scanned yet either."], { person = new }),
            step("inspect", L["An inspect reads all there is"],
                L["No bar is left. The blocks say that there is nothing in them, not that they were not read."],
                { unit = "target", person = new, slots = 2, uncounted = true }),
            step("unit", L["Somebody else has the first name now"],
                L["Another character with the name of the first player you targeted. The game tells them apart."],
                { unit = "target", person = someone, namesake = true, event = "PLAYER_TARGET_CHANGED" }),
            step("card", L["Open their card"], L["Nothing the first one wore is on it: not scanned yet."], { person = someone }),
            step("unit", L["Target a player of the other faction"], L["They are left out of your history."],
                { unit = "target", person = foe, otherside = true, event = "PLAYER_TARGET_CHANGED" }),
            step("card", L["Open their card"], L["The bar says that players of the other faction cannot be inspected."], { person = foe }),
        }
    end,
}

SC.names = { "who", "guild", "world", "group", "party", "scan" }
