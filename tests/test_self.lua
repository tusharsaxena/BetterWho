-- tests/test_self.lua: modules/Self.lua, the player's own character in the history: what is read and how it is stored,
-- when, what holds it, and where the character does not belong. The party summary's case is in test_partyrun, the
-- tooltip's in test_unittip.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local Store, Inspect, Self, addon = NS.Store, NS.Inspect, NS.Self, NS.addon
local T0, DAY = 1800000000, 86400
local STAT = NS.Statistics.IDs()[1]
local HELM = "|cffa335ee|Hitem:19019::::::::60:::::|h[Crown]|h|r"
local HELM2 = "|cffa335ee|Hitem:19020:2543:::::::60:::::|h[Hood]|h|r"

local clock, me   -- the held clock; what the client answers of the player
local function tick(s) clock = clock + s end
local function run() for _ = 1, 40 do if M.__fireTimers() == 0 then return end end error("the timers never ran out", 0) end
local function person() return Store.Person(Self.Key()) end
local function sightings()
    local n = 0
    for _ in Store.Sightings(Self.Key()) do n = n + 1 end
    return n
end
local function fire(method, ...) addon[method](addon, "EVENT", ...) end
-- An event that changes the character, well after the last read, and the read it brings.
local function changed()
    tick(60)
    fire("OnSelfChanged")
    run()
end

-- Put `fields` on the table `t` for one case; answers what puts back what was there.
local function swap(t, fields)
    local was = {}
    for k, v in pairs(fields) do was[k], t[k] = t[k] or false, v end
    return function() for k, v in pairs(was) do t[k] = v or nil end end
end

local function client()
    M.C_ClassTalents, M.C_MajorFactions = M.C_ClassTalents or {}, M.C_MajorFactions or {}
    local link, id = M.GetInventoryItemLink, M.GetInventoryItemID
    local undo = {
        swap(M.C_ClassTalents, { GetActiveConfigID = function() return 501 end }),
        swap(M.C_MajorFactions, { GetMajorFactionProgressionInfo = function(f) return f == 2800 and { renownLevel = me.rank } or nil end }),
        swap(M.C_Traits, {
            HasValidInspectData = function() return false end,   -- nobody was inspected
            ConfigHasStagedChanges = function() return me.staged == true end,
            GenerateImportString = function(c) return c == 501 and me.talents or nil end,
            GetConfigInfo = function(c) return c == 501 and { ID = 501, treeIDs = { 77 } } or nil end,
        }),
        swap(M, {
            GetInventoryItemLink = function(u, s) if u == "player" then return me.items[s] end return link(u, s) end,
            GetInventoryItemID = function(u, s)
                if u ~= "player" then return id(u, s) end
                return me.ids[s] or me.items[s] and tonumber(me.items[s]:match("item:(%d+)")) or nil
            end,
            GetAverageItemLevel = function() return 70, me.ilvl end,
            GetPVPLifetimeStats = function() return me.kills, 0 end,
            GetStatistic = function(s) return me.statistics[s] or "--" end,
            UnitLevel = function() return me.level end,
            IsInGuild = function() return me.guild ~= nil end,
            GetGuildInfo = function() return me.guild end,
            InCombatLockdown = function() return me.fighting == true end,
        }),
    }
    return function() for i = #undo, 1, -1 do undo[i]() end end
end

local function fresh(fn)
    return function()
        local before, zone = Store.Attach({}), M.__context.zone
        local capture, was = NS.db.profile.capture, {}
        for k, v in pairs(capture) do was[k] = v end
        me = { items = { [1] = HELM }, ids = {}, ilvl = 61.5, level = 60, rank = 4, kills = 120, talents = "CAMP",
            statistics = { [STAT] = "289" } }
        clock = 1000
        addon:CancelAllTimers()
        Self.Reset()
        local put = { swap(Self, { Ask = T.askSelf }), swap(Inspect, { now = function() return clock end,
            stamp = function() return T0 + clock end }), client() }
        M.__inspect = { trees = { { name = "Arms", icon = 1, points = 31 }, { name = "Fury", icon = 2, points = 20 } } }
        M.__context.zone = "Westfall"
        local ok, err = pcall(fn)
        if NS.IsTestMode() then NS.ToggleTestMode() end
        for i = #put, 1, -1 do put[i]() end
        for k in pairs(M.__units) do M.__units[k] = nil end
        for k in pairs(capture) do capture[k] = nil end
        for k, v in pairs(was) do capture[k] = v end
        M.__inspect, M.__context.zone = {}, zone
        Self.Reset()
        addon:CancelAllTimers()
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

test("self_stored: your own character is stored as an inspected one, with no inspect sent", fresh(function()
    local asked = #M.__notified
    changed()
    local p = person()
    -- red under: a history without you
    assertTrue(p and p.inspect ~= nil, "in the history")
    local i = p.inspect
    assertEqual(p.guid, M.UnitGUID("player"))
    assertEqual(p.level, 60)
    assertEqual(i.items[1], HELM)
    assertEqual(i.slots[2], "empty")
    assertEqual(i.ilvl, 61.5)
    assertEqual(i.trees[1].points, 31)
    assertEqual(i.talents, "CAMP")
    assertEqual(i.pvp.honor, 4)
    assertEqual(i.pvp.kills, 120)
    assertEqual(Store.Statistics(Self.Key()).values[STAT], 289)
    assertEqual(sightings(), 1, "on the History tab")
    assertEqual(Store.Sightings(Self.Key())().source, "inspect")
    assertEqual(#M.__notified, asked)
end))

-- The skill list WoW Forever's client answers: { id, rank, parent?, header? } each.
local function skills(list)
    return swap(M, { C_SkillInfo = {
        GetNumSkillLines = function() return #list end,
        GetSkillLineInfo = function(i)
            local s = list[i]
            return { name = "line", isHeader = s.header == true, rank = s[2], maxRank = 300, skillID = s[1], parentSkillLineID = s.parent }
        end,
        GetSkillLineInfoByID = function(id) return { rank = id == 185 and 280 or 1, skillID = id } end,
    } })
end

test("self_skills_folded: a line under a folded header is asked for by itself, and only one learned for sure", fresh(function()
    me.statistics[1524] = "275"
    local undo = skills({ { 356, 290 } })
    changed()
    undo()
    local values = Store.Statistics(Self.Key()).values
    assertEqual(values[1524], 280, "Cooking, folded away")
    assertEqual(values[1537], nil, "Mining, never learned")
end))

test("self_skills: a skill the statistics still have at its login figure shows as it is now", fresh(function()
    local FISHING, COOKING, MINING, ALCHEMY = 1519, 1524, 1537, 1527
    me.statistics[FISHING], me.statistics[COOKING], me.statistics[ALCHEMY] = "265", "300", "120"
    local undo = skills({ { 0, 0, header = true }, { 356, 265 }, { 2592, 290, parent = 356 }, { 185, 1 }, { 186, 12 } })
    changed()
    undo()
    local values = Store.Statistics(Self.Key()).values
    -- red under: the statistic alone, which the client does not move with the skill (the owner, 2026-12-31: 265 for 290)
    assertEqual(values[FISHING], 290, "the live rank, a child line's too")
    assertEqual(values[COOKING], 300, "never under the highest reached")
    assertEqual(values[MINING], 12, "learned since the login")
    assertEqual(values[ALCHEMY], 120, "one given up keeps its statistic")
end))

-- BetterWho#13, the owner 2027-01-02: First Aid 131 and Alchemy 130 read 261, over the live rank
test("self_first_aid: an alchemist's own First Aid is the skill, not the statistic with the Alchemy in it", fresh(function()
    me.statistics[281], me.statistics[1527] = "261", "130"
    local undo = skills({ { 129, 131 }, { 171, 130 } })
    changed()
    undo()
    local values = Store.Statistics(Self.Key()).values
    assertEqual(values[281], 131)
    assertEqual(values[1527], 130)
    me.statistics[281] = "260"   -- a point of First Aid since the login: the live rank is the higher one
    undo = skills({ { 129, 132 }, { 171, 130 } })
    changed()
    undo()
    assertEqual(Store.Statistics(Self.Key()).values[281], 132)
end))

test("self_skills_none: a client with no skill list, or a broken one, keeps the statistics", fresh(function()
    me.statistics[1519] = "265"
    for _, api in ipairs({ {}, { GetNumSkillLines = function() error("no") end, GetSkillLineInfo = function() end },
        { GetNumSkillLines = function() return 2 end, GetSkillLineInfo = function(i) return i == 1 and { rank = "x", skillID = 356 } or nil end } }) do
        local undo = swap(M, { C_SkillInfo = api })
        changed()
        undo()
        assertEqual(Store.Statistics(Self.Key()).values[1519], 265)
    end
end))

test("self_opened: the window's card reads you each time it opens, and not again as it is painted", fresh(function()
    changed()
    local reads, real = 0, Self.Rescan
    Self.Rescan = function() reads = reads + 1 return real() end
    local ok, err = pcall(function()
        NS.MainWindow.ShowCard(Self.Key(), "history")
        run()
        NS.Window.Render()
        assertEqual(reads, 1, "opened once, painted again by its own read")
        me.ilvl = 66
        NS.MainWindow.ClearCard()
        NS.MainWindow.ShowCard(Self.Key(), "history")
        run()
        assertEqual(reads, 2, "opened again")
        assertEqual(person().inspect.ilvl, 66)
        NS.Window.Hide()
        NS.Window.Frame().cardHost:__fire("OnHide")   -- the client's; the fakes fire none for a child
        run()
        NS.Window.Show()
        assertEqual(reads, 3, "the window opened on it")
    end)
    Self.Rescan = real
    NS.MainWindow.ClearCard()
    NS.Window.Hide()
    run()
    if not ok then error(err, 0) end
end))

test("self_ranks: the talents one by one are read from your own build", fresh(function()
    M.__inspect.nodes = { { ID = 11, posX = 1200, posY = 300, activeRank = 5, maxRanks = 5, entryIDs = { 110 },
        groupIDs = { 1 }, activeEntry = { entryID = 110 }, isVisible = true } }
    changed()
    assertTrue(tostring(person().inspect.ranks):find("11:5", 1, true) ~= nil, "the rank is stored")
end))

test("self_refresh: a burst of events is one read, and what changed is read again", fresh(function()
    changed()
    local reads, own = 0, NS.Compat.PlayerItemLevel
    NS.Compat.PlayerItemLevel = function() reads = reads + 1 return own() end
    me.items[1], me.ilvl = HELM2, 63
    tick(60)
    for _ = 1, 5 do fire("OnSelfChanged") end
    run()
    NS.Compat.PlayerItemLevel = own
    assertEqual(reads, 1, "one read")
    assertEqual(person().inspect.items[1], HELM2)
    assertEqual(person().inspect.ilvl, 63)
    me.items[1], me.ilvl = nil, 0
    changed()
    -- red under: the old gear on a character that took it all off
    assertEqual(person().inspect.items[1], nil, "nothing worn is known, not missing")
    assertEqual(person().inspect.slots[1], "empty")
    assertEqual(person().inspect.ilvl, nil)
end))

test("self_spacing: two reads are SPACING seconds apart, and a change during one brings another", fresh(function()
    local begun, at = {}, NS.Talents.Begin
    NS.Talents.Begin = function(...) begun[#begun + 1] = clock return at(...) end
    local delay
    local undo = swap(addon, { ScheduleTimer = (function(real) return function(self, fn, d) delay = d return real(self, fn, d) end end)(addon.ScheduleTimer) })
    changed()
    tick(1)
    fire("OnSelfChanged")
    local wait = delay
    run()
    me.items, me.ids = {}, { [1] = 19019 }
    tick(60)
    fire("OnSelfChanged")
    M.__fireTimers()
    fire("OnSelfChanged")
    run()
    undo()
    NS.Talents.Begin = at
    assertEqual(wait, Self.SPACING - 1)
    assertEqual(#begun, 4, "the change during the third read brings a fourth")
end))

test("self_unspent: with every point taken back the old split goes", fresh(function()
    changed()
    M.__inspect.trees[1].points, M.__inspect.trees[2].points = 0, 0
    changed()
    assertEqual(person().inspect.trees, nil)
    assertTrue(person().inspect.unspent, "and it is known that there is none")
    M.__inspect.trees[1].points = 1
    changed()
    assertEqual(person().inspect.unspent, nil)
end))

test("self_reading: a read due or under way says so, and test mode's hold does not", fresh(function()
    assertEqual(Self.IsReading(), false)
    Self.Rescan()
    assertTrue(Self.IsReading())
    changed()
    assertEqual(Self.IsReading(), false)
    -- red under: a bar on your own card that says scanning for as long as the mode is on (your card asks for a read as it opens)
    NS.ToggleTestMode()
    Self.Rescan()
    assertEqual(Self.IsReading(), false, "asked for in test mode")
    M.__fireTimers()
    assertEqual(Self.IsReading(), false, "held by test mode")
    NS.ToggleTestMode()
    assertTrue(Self.IsReading(), "due now that the mode is over")
    local undo = swap(NS.Sim, { IsActive = function() return true end })
    local held = Self.IsReading()
    undo()
    assertEqual(held, false, "held by a simulation")
    run()
    assertEqual(Self.IsReading(), false)
end))

test("self_guild_late: a login that knows no guild yet is no one leaving it", fresh(function()
    me.guild = "Alpha"
    changed()
    local n = sightings()
    me.guild = nil
    tick(60)
    fire("OnSelfGuild")
    M.__fireTimers()
    me.guild = "Alpha"
    fire("OnSelfGuild")
    run()
    -- red under: "" between two Alphas
    assertEqual(#person().guilds, 1)
    assertEqual(sightings(), n)
    me.guild = nil
    fire("OnSelfGuild")
    run()
    assertEqual(person().guild, "", "left for real")
end))

test("self_events: each key event asks, and a unit's only for you", fresh(function()
    local asked, rows = 0, {}
    Self.Ask = function() asked = asked + 1 end
    for _, row in ipairs(NS.FEATURE_EVENTS) do
        if row[2]:find("^OnSelf") then rows[row[1]] = row[2] end
    end
    for _, e in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_TALENT_UPDATE",
        "TRAIT_CONFIG_UPDATED", "SKILL_LINES_CHANGED", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "BOSS_KILL" }) do
        assertEqual(rows[e], "OnSelfChanged", e)
    end
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_GUILD_UPDATE" }) do assertEqual(rows[e], "OnSelfGuild", e) end
    for _, e in ipairs({ "UNIT_NAME_UPDATE", "UNIT_INVENTORY_CHANGED" }) do assertEqual(rows[e], "OnSelfUnit", e) end
    fire("OnSelfUnit", "party1")
    fire("OnSelfUnit", T.secret("player"))
    assertEqual(asked, 0)
    fire("OnSelfUnit", "player")
    assertEqual(asked, 1)
end))

test("self_combat: a fight holds the read, and its end makes it", fresh(function()
    me.fighting = true
    changed()
    assertEqual(person(), nil, "nothing in the fight")
    me.fighting = false
    fire("OnSelfRegen")
    run()
    assertTrue(person() ~= nil, "read once it ended")
end))

test("self_test_mode: test mode's world is never taken for you, and the read comes after it", fresh(function()
    NS.ToggleTestMode()
    tick(60)
    fire("OnSelfChanged")
    for _ = 1, 3 do M.__fireTimers() end
    NS.ToggleTestMode()
    assertEqual(person(), nil)
    run()
    assertTrue(person() ~= nil)
end))

test("self_pending: an item the client has not loaded is read again", fresh(function()
    me.items, me.ids = {}, { [1] = 19019 }
    tick(60)
    fire("OnSelfChanged")
    M.__fireTimers()
    assertEqual(person().inspect.slots[1], "pending")
    me.items[1] = HELM
    run()
    assertEqual(person().inspect.items[1], HELM)
    assertEqual(person().inspect.slots[1], "item")
end))

test("self_staged: talents placed and not applied yet are not your build", fresh(function()
    changed()
    me.staged, me.talents = true, "OTHER"
    M.__inspect.trees[1].points = 40
    changed()
    assertEqual(person().inspect.talents, "CAMP")
    assertEqual(person().inspect.trees[1].points, 31)
    me.staged = false
    changed()
    assertEqual(person().inspect.talents, "OTHER", "applied")
end))

test("self_sightings: one a day, and one for a new level or guild", fresh(function()
    changed()
    changed()
    assertEqual(sightings(), 1, "a second read the same day adds none")
    tick(3600)
    me.level = 61
    changed()
    assertEqual(sightings(), 2, "a level")
    tick(3600)
    me.guild = "Alpha"
    changed()
    assertEqual(sightings(), 3, "a guild")
    tick(DAY)
    changed()
    assertEqual(sightings(), 4, "a day on")
end))

test("self_switches: no switch of the inspects or the targets rules it; a zone never recorded has no sighting", fresh(function()
    local c = NS.db.profile.capture
    c.inspect, c.statistics, c.target = false, false, false
    c.zones = { "Westfall" }
    changed()
    assertTrue(person().inspect ~= nil and Store.Statistics(Self.Key()) ~= nil, "read")
    assertEqual(sightings(), 0)
    assertEqual(person().level, 60, "the level all the same")
    assertEqual(person().guild, "")
end))

test("self_who: your own /who row is not recorded", fresh(function()
    local you = NS.Compat.OwnPlayer()
    assertEqual(NS.Capture.FromWho({ name = you.name, realm = you.realm, level = 60, zone = "Westfall" }), "skipped")
    assertEqual(person(), nil)
end))

test("self_forgotten: forgotten, you stay out until a Rescan; Purge only empties", fresh(function()
    changed()
    Store.Forget(Self.Key())
    changed()
    -- red under: a character that comes back a minute after Forget
    assertEqual(person(), nil)
    assertTrue(NS.Card.Run("rescan", Self.Key()), "by hand")
    run()
    assertTrue(person() ~= nil)
    Store.Purge(true)
    assertEqual(person(), nil, "purged")
    run()
    assertTrue(person() ~= nil, "back after a purge, with no event")
    me.fighting = true
    changed()
    Store.Purge(true)
    run()
    me.fighting = false
    fire("OnSelfRegen")
    run()
    assertTrue(person() ~= nil, "back after a purge in a fight")
    -- forgotten between two frames of a read
    tick(60)
    me.items[1], me.ids[1] = nil, 19019
    fire("OnSelfChanged")
    M.__fireTimers()
    Store.Forget(Self.Key())
    run()
    assertEqual(person(), nil, "the read stores nothing more")
end))

test("self_card: Rescan and Inspect need no target", fresh(function()
    changed()
    me.ilvl = 66
    assertTrue(NS.Card.Run("inspect", Self.Key()))
    run()
    assertEqual(person().inspect.ilvl, 66)
    me.ilvl, me.fighting = 67, true
    assertTrue(NS.Card.Run("rescan", Self.Key()))
    run()
    assertEqual(person().inspect.ilvl, 66, "not in the fight")
    me.fighting = false
    fire("OnSelfRegen")
    tick(60)
    run()
    assertEqual(person().inspect.ilvl, 67)
end))

test("self_guilds: you are no recruit, and not one of the guild's people you met", fresh(function()
    changed()
    Store.Record{ name = "Anna", realm = "Realm", level = 50, guild = "", race = "Human", class = "ROGUE",
        zone = "Westfall", source = "who", t = T0 }
    assertEqual(person().guild, NS.Guilds.NO_GUILD, "you have no guild")
    local rows, total = NS.Guilds.Recruits(NS.Guilds.Compute(T0 + clock), {}, T0 + clock)
    assertEqual(total, 1)
    assertEqual(rows[1].name, "Anna")
    -- another character of yours, which has logged in here
    Store.SetCharClass("Zul", "MAGE")
    Store.Record{ name = "Zul", level = 30, guild = "", class = "MAGE", zone = "Westfall", source = "inspect", t = T0 }
    assertEqual(select(2, NS.Guilds.Recruits(NS.Guilds.Compute(T0 + clock), {}, T0 + clock)), 1, "nor your alts")
    me.guild = "Alpha"
    changed()
    Store.Record{ name = "Berta", realm = "Realm", guid = "Player-1-0B", level = 50, guild = "Alpha", race = "Human", class = "ROGUE",
        zone = "Westfall", source = "who", t = T0 + clock }
    NS.PersonFacts.Ready()
    run()
    assertEqual(NS.PersonFacts.GuildMet(Store.Key("Berta", "Realm")).n, 1, "Berta alone")
end))

test("self_enabled: login reads you in the running addon, and a disabled one does not", function()
    for _, off in ipairs({ false, true }) do
        local iNS, m = T.enableAddon{ self = true }
        if off then iNS.SetByPath("enabled", false) end
        m.__fire("PLAYER_EQUIPMENT_CHANGED", 1, false)
        for _ = 1, 60 do if m.__fireTimers() == 0 then break end end
        assertEqual(iNS.Store.Person(iNS.Self.Key()) ~= nil, not off, off and "disabled" or "enabled")
    end
end)
