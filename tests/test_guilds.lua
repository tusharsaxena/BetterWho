-- tests/test_guilds.lua — modules/Guilds.lua and modules/GuildsTab.lua (BW-GUILDS, spec §8): the guild list
-- and its counts, the "left" rule, the No guild recruiting view (its filters, the contacted mark) and its
-- Whisper and Guild invite, which never send anything by themselves; the tab's drawing and /who all of.
local T = _G.BW_TEST
local tipLines = dofile("tests/tip_lines.lua")
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, G, GT = NS.Store, NS.Guilds, NS.GuildsTab
local H, D = 3600, 86400
-- A fixed evening, a Thursday: 24-Dec-2026 21:30 local time. Every figure is computed at it.
local NOW = os.time({ year = 2026, month = 12, day = 24, hour = 21, min = 30, sec = 0 })
local CAP = NS.Compat.MaxLevel()

local function record(name, over)
    local s = { name = name, realm = "Realm", level = CAP, guild = "RUNT", race = "Orc", class = "ROGUE", sex = 2,
        zone = "Blackrock Mountain", source = "who", t = NOW - H }
    for k, v in pairs(over or {}) do s[k] = v end
    if s.guild == false then s.guild = nil end
    assert(Store.Record(s) ~= "skipped", "recorded " .. name)
    return Store.Key(name, "Realm")
end

-- RUNT: Stabbz (cap, an hour ago), Verse (cap, 10 days ago), Fuel (cap - 11, 40 days ago).
-- Stormchasers: Adeline (cap, 2 hours ago). Unguilded: Mendsalot (cap, a priest who left Hordemar 3 days
-- ago), Barkbark (cap - 2, a druid never seen guilded), Holypally (cap - 5, a priest seen 2 days ago,
-- with a note) and Oldtimer (cap - 30, a warrior seen 20 days ago). Mystery's guild was never read.
local function seed()
    record("Stabbz")
    record("Verse", { t = NOW - 10 * D, class = "HUNTER", zone = "Booty Bay" })
    record("Fuel", { t = NOW - 40 * D, level = CAP - 11, class = "DRUID", zone = "Tanaris" })
    record("Adeline", { t = NOW - 2 * H, guild = "Stormchasers", class = "DRUID", zone = "Winterspring" })
    record("Mendsalot", { t = NOW - 20 * D, guild = "Hordemar", class = "PRIEST", zone = "Orgrimmar" })
    record("Mendsalot", { t = NOW - 3 * D, guild = "", class = "PRIEST", zone = "Winterspring" })
    record("Mendsalot", { t = NOW - 60, guild = "", class = "PRIEST", zone = "Winterspring", source = "target" })
    record("Barkbark", { t = NOW - H, level = CAP - 2, guild = "", class = "DRUID", zone = "Burning Steppes" })
    local holy = record("Holypally", { t = NOW - 2 * D, level = CAP - 5, guild = "", class = "PRIEST",
        zone = "Tanaris" })
    Store.SetNote(holy, "Asked, maybe later")
    record("Oldtimer", { t = NOW - 20 * D, level = CAP - 30, guild = "", class = "WARRIOR", zone = "Duskwood" })
    record("Mystery", { t = NOW - H, guild = false, class = "MAGE" })
end

-- Each case: a fresh store with the seed, the tab back to stock, the window shut. The clock stands at NOW:
-- the tab reads it for its day filters, and the seed is dated from it.
local function fresh(fn)
    return function()
        local before, clock = Store.Attach({}), M.time
        M.time = function(t) if t then return os.time(t) end return NOW end
        GT.ResetState()
        seed()
        local ok, err = pcall(fn)
        NS.Window.Hide()
        GT.ResetState()
        M.time = clock
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function names(rows)
    local out = {}
    for _, r in ipairs(rows) do out[#out + 1] = r.name end
    return table.concat(out, ",")
end

-- ── the cases ───────────────────────────────────────────────────────────────────────────────────

test("guilds_list_counts: Seen, the level-cap count, Active 7 d and Last seen; No guild on top", fresh(function()
    local r = G.Compute(NOW)
    local list = G.List(r, { now = NOW })
    assertEqual(names(list), "No guild,RUNT,Stormchasers", "No guild first, then most members seen")
    local none, runt, storm = list[1], list[2], list[3]
    assertTrue(none.noGuild, "the recruiting entry")
    assertEqual(none.seen, 4, "Mystery's guild was never read, so Mystery is in no list")
    assertEqual(none.max, 1, "Mendsalot is at the level cap")
    assertEqual(runt.seen, 3)
    assertEqual(runt.max, 2, "Stabbz and Verse are at the cap")
    assertEqual(runt.active, 1, "only Stabbz was seen in the last 7 days")
    assertEqual(runt.last, NOW - H)
    assertEqual(storm.seen, 1)
    assertEqual(r.players, 8, "every person whose guild is known")
    assertEqual(G.ListFooter(list), "2 guilds · 8 players", "Hordemar has no one left in it")

    -- the Seen window narrows the counts and drops a guild with no one left in it
    local month = G.List(r, { now = NOW, within = 30 })
    assertEqual(month[2].name, "RUNT")
    assertEqual(month[2].seen, 2, "Fuel was last seen 40 days ago")
    assertEqual(month[1].seen, 4, "No guild keeps everyone seen in the window")
    local week = G.List(r, { now = NOW, within = 7 })
    assertEqual(names(week), "No guild,RUNT,Stormchasers")
    assertEqual(week[2].seen, 1)

    -- the text filter and the sort; No guild stays on top
    assertEqual(names(G.List(r, { now = NOW, text = "storm" })), "No guild,Stormchasers")
    assertEqual(names(G.List(r, { now = NOW, sort = "name" })), "No guild,RUNT,Stormchasers")
    assertEqual(names(G.List(r, { now = NOW, sort = "last", desc = false })), "No guild,Stormchasers,RUNT",
        "Stormchasers was last seen 2 h ago, RUNT 1 h ago: the oldest first")
    assertEqual(names(G.List(r, { now = NOW, sort = "last", desc = true })), "No guild,RUNT,Stormchasers")

    -- the detail of one guild
    local d = G.Detail(r, "RUNT", NOW)
    assertEqual(d.seen, 3)
    assertEqual(d.first, NOW - 40 * D, "RUNT was first seen on Fuel")
    assertEqual(d.levels.top, 2)
    assertEqual(d.levels.near, 0)
    assertEqual(d.levels.under, 1, "Fuel is 11 under the cap")
    assertEqual(d.classes[1].token, "DRUID", "a tie goes to the token first in order")
    assertEqual(#d.classes, 3)
    assertEqual(d.zones[1], "Blackrock Mountain")
    assertEqual(names(d.members), "Stabbz,Verse,Fuel", "members seen, most recent first")
    assertTrue(d.hours ~= nil and d.hours.from ~= nil, "the busiest hours")
    assertEqual(G.WhoText("RUNT"), 'g-"RUNT"')
end))

test("guilds_list_grouped_zone: how many members you grouped with and where they are most often seen; both sort",
    fresh(function()
        local function group(name, ago)
            local key = Store.OpenGroup({ name = name, realm = "Realm" }, NOW - ago, { zone = "Stratholme" })
            Store.CloseGroup(key, NOW - ago + H)
        end
        group("Stabbz", 2 * D)
        group("Stabbz", D)
        group("Verse", 11 * D)
        record("Zoner", { zone = "Tanaris" })
        local r = G.Compute(NOW)
        local list = G.List(r, { now = NOW })
        local none, runt, storm = list[1], list[2], list[3]
        assertEqual(runt.grouped, 2, "members, not groups")
        assertEqual(runt.zone, "Tanaris", "Fuel and Zoner; the others are alone in theirs")
        assertEqual(storm.grouped, 0)
        assertEqual(storm.zone, "Winterspring", "one guild's zones never leak into the next")
        assertEqual(none.grouped, 0)
        -- the Seen window: without Fuel, last seen 40 days ago, three zones hold one member each
        local month = G.List(r, { now = NOW, within = 30 })[2]
        assertEqual(month.zone, "Blackrock Mountain", "a tie goes to the name first in order")
        assertEqual(G.List(r, { now = NOW, within = 1 })[2].grouped, 1, "Verse is out of the window")
        assertEqual(names(G.List(r, { now = NOW, sort = "grouped", desc = true })), "No guild,RUNT,Stormchasers")
        assertEqual(names(G.List(r, { now = NOW, sort = "grouped" })), "No guild,Stormchasers,RUNT")
        assertEqual(names(G.List(r, { now = NOW, sort = "zone" })), "No guild,RUNT,Stormchasers")
        assertEqual(names(G.List(r, { now = NOW, sort = "zone", desc = true })), "No guild,Stormchasers,RUNT")
        -- a guild with no known zone is last both ways
        Store.Person(Store.Key("Adeline", "Realm")).lastZone = nil
        assertEqual(names(G.List(r, { now = NOW, sort = "zone" })), "No guild,RUNT,Stormchasers")
        assertEqual(names(G.List(r, { now = NOW, sort = "zone", desc = true })), "No guild,RUNT,Stormchasers")
    end))

test("guilds_list_live: a member is counted as they stand now, not as the tally found them", fresh(function()
    local r = G.Compute(NOW)
    record("Stabbz", { guild = "Stormchasers", t = NOW - 60 })
    Store.Forget(Store.Key("Verse", "Realm"))
    local fuel = Store.Person(Store.Key("Fuel", "Realm"))
    fuel.lastSeen, fuel.lastZone, fuel.groups = nil, "", {}
    local runt = G.List(r, { now = NOW, text = "runt" })[2]
    -- red under: a member counted without looking at their guild, or a forgotten one read
    assertEqual(runt.seen, 1, "Stabbz has moved on and Verse is forgotten")
    assertEqual(runt.active, 0)
    assertEqual(runt.last, nil)
    assertEqual(runt.grouped, 0, "an empty list of groups is none")
    assertEqual(runt.zone, nil, "nor is an empty zone one")
    -- red under: someone never seen passing the Seen window
    assertEqual(#G.List(r, { now = NOW, text = "runt", within = 3650 }), 1, "no last seen is outside any window")
end))

test("guilds_columns: the Guild column stops at its maximum, and what is left is shared", fresh(function()
    -- red under: one flexible column that takes every spare pixel
    NS.MainWindow.Open("guilds")
    local columns = GT.Drawn().pane.listView.header.columns
    local function widths(total)
        local at, last = GT.ColumnLayout(columns, total), 0
        for _, c in ipairs(columns) do
            assertTrue(at[c.key].x > last, c.key .. " after the one before")
            last = at[c.key].x + at[c.key].w
        end
        assertTrue(last <= total and total - last < 20, "across the pane at " .. total .. ": " .. last)
        return at
    end
    local small = widths((NS.SplitPane.Widths(1200 - 2 * NS.Constants.WINDOW.INSET)) - 12)
    assertTrue(small.name.w >= 150 and small.zone.w >= 140, "names fit at 1200: " .. small.name.w .. " " .. small.zone.w)
    assertTrue(small.name.w <= 230 and small.zone.w <= 230)
    local wide = widths(1500)
    assertEqual(wide.name.w, 230)
    assertEqual(wide.zone.w, 230)
    assertTrue(wide.seen.w > small.seen.w, "the counts take the rest")
    -- columns with no maximum share the room as before: 262 less three gaps and the 50
    local plain = GT.ColumnLayout({ { key = "a", flex = 1 }, { key = "b", width = 50 }, { key = "c", flex = 3 } }, 262)
    assertEqual(plain.a.w, 50)
    assertEqual(plain.b.w, 50)
    assertEqual(plain.c.w, 150)
end))

test("guilds_left_rule: last seen in the guild, later seen in another or in none", fresh(function()
    local mend = Store.Person(Store.Key("Mendsalot", "Realm"))
    assertEqual(G.LeftAt(mend, "Hordemar"), NOW - 3 * D, "seen unguilded after Hordemar")
    local name, at = G.LastGuild(mend)
    assertEqual(name, "Hordemar")
    assertEqual(at, NOW - 3 * D)
    assertEqual(G.LastGuildText(name, at, NOW), "Hordemar (left 3 d ago)")
    assertEqual(G.LastGuildText(nil, nil, NOW), "never guilded")

    -- a move to another guild is leaving too; coming back is not; an unread guild changes nothing
    record("Swapper", { t = NOW - 9 * D, guild = "Hordemar" })
    record("Swapper", { t = NOW - 5 * D, guild = "RUNT" })
    record("Boomer", { t = NOW - 9 * D, guild = "Hordemar" })
    record("Boomer", { t = NOW - 6 * D, guild = "" })
    record("Boomer", { t = NOW - 4 * D, guild = "Hordemar" })
    record("Quiet", { t = NOW - 9 * D, guild = "Hordemar" })
    record("Quiet", { t = NOW - 2 * D, guild = false })
    local function p(n) return Store.Person(Store.Key(n, "Realm")) end
    assertEqual(G.LeftAt(p("Swapper"), "Hordemar"), NOW - 5 * D)
    assertEqual(G.LeftAt(p("Swapper"), "RUNT"), nil, "still in RUNT")
    assertEqual(G.LeftAt(p("Boomer"), "Hordemar"), nil, "back in Hordemar")
    assertEqual(G.LeftAt(p("Quiet"), "Hordemar"), nil, "an unread guild is no change")
    assertEqual(G.LeftAt(p("Stabbz"), "Hordemar"), nil, "never in it")
    assertEqual(G.LastGuild(p("Barkbark")), nil, "never seen guilded")

    -- the guild's detail counts who joined and who left in the last 30 days
    local d = G.Detail(G.Compute(NOW), "Hordemar", NOW)
    assertEqual(d.left, 2, "Mendsalot and Swapper; Boomer came back")
    assertEqual(d.seen, 2, "Boomer and Quiet are still in Hordemar as far as anyone saw")
    local runt = G.Detail(G.Compute(NOW), "RUNT", NOW)
    assertEqual(runt.joined, 1, "Swapper came over from Hordemar")
end))

test("recruit_filters: level, class, seen within and the search narrow the unguilded", fresh(function()
    local r = G.Compute(NOW)
    local rows, total = G.Recruits(r, {}, NOW)
    assertEqual(total, 4, "every unguilded player")
    assertEqual(names(rows), "Mendsalot,Barkbark,Holypally,Oldtimer", "most recently seen first")
    local mend = rows[1]
    assertEqual(mend.level, CAP)
    assertEqual(mend.class, "PRIEST")
    assertEqual(mend.seen, 3, "three sightings")
    assertEqual(mend.zone, "Winterspring")
    assertEqual(mend.lastGuild, "Hordemar")
    assertEqual(rows[3].note, "Asked, maybe later")

    assertEqual(names((G.Recruits(r, { level = { CAP - 5, CAP } }, NOW))), "Mendsalot,Barkbark,Holypally")
    assertEqual(names((G.Recruits(r, { classes = { PRIEST = true, DRUID = true } }, NOW))),
        "Mendsalot,Barkbark,Holypally")
    assertEqual(names((G.Recruits(r, { classes = { PRIEST = true } }, NOW))), "Mendsalot,Holypally")
    assertEqual(names((G.Recruits(r, { within = 7 }, NOW))), "Mendsalot,Barkbark,Holypally")
    assertEqual(names((G.Recruits(r, { within = 1 }, NOW))), "Mendsalot,Barkbark")
    assertEqual(names((G.Recruits(r, { text = "PALLY" }, NOW))), "Holypally", "the search ignores case")
    assertEqual(names((G.Recruits(r, { level = { CAP - 5, CAP }, classes = { PRIEST = true }, within = 7 }, NOW))),
        "Mendsalot,Holypally", "the mockup's Priest and Druid filters, together")

    -- the level menu's bands are the cap, cap - 5 to the cap, cap - 10 to the cap, and under that
    local bands = G.LevelBands()
    assertEqual(bands[1].value[1], CAP)
    assertEqual(bands[2].value[1], CAP - 5)
    assertEqual(bands[#bands].value[2], CAP - 11)
end))

test("recruit_contacted_hidden: a contacted player hides until Contacted: Show", fresh(function()
    local key = Store.Key("Barkbark", "Realm")
    Store.MarkContacted(key, NOW - D)
    local r = G.Compute(NOW)
    local rows, total = G.Recruits(r, {}, NOW)
    assertEqual(names(rows), "Mendsalot,Holypally,Oldtimer", "hidden by default")
    assertEqual(total, 4, "the total still counts them")
    local shown = G.Recruits(r, { showContacted = true }, NOW)
    assertEqual(names(shown), "Mendsalot,Barkbark,Holypally,Oldtimer")
    assertEqual(shown[2].contacted, NOW - D, "with the date")
    assertEqual(G.RecruitFooter(3, 4), "3 of 4 unguilded players match")
end))

test("recruit_whisper_prefills_never_sends: Whisper opens the chat box with the message; Invite when permitted",
    fresh(function()
        local real = { open = NS.Compat.OpenWhisper, can = NS.Compat.CanGuildInvite, inv = NS.Compat.GuildInvite,
            send = M.SendChatMessage, info = M.C_ChatInfo }
        local opened, invited, sent = {}, {}, 0
        local canInvite = false
        NS.Compat.OpenWhisper = function(name, text) opened[#opened + 1] = { name, text } return true end
        NS.Compat.CanGuildInvite = function() return canInvite end
        NS.Compat.GuildInvite = function(name) invited[#invited + 1] = name return true end
        M.SendChatMessage = function() sent = sent + 1 end
        M.C_ChatInfo = { SendChatMessage = function() sent = sent + 1 end }
        local ok, err = pcall(function()
            local key = Store.Key("Mendsalot", "Realm")
            NS.db.profile.recruit.message = "Hi {name}, want a guild? {name}!"
            assertTrue(G.Whisper(key, NOW), "whispered")
            assertEqual(#opened, 1)
            assertEqual(opened[1][1], NS.CardData.ChatName(key), "to the player's chat name")
            assertEqual(opened[1][2], "Hi Mendsalot, want a guild? Mendsalot!", "{name} substituted everywhere")
            assertEqual(sent, 0, "nothing was sent")
            assertEqual(Store.Person(key).contacted, NOW, "marked contacted with the date")

            -- the default message carries {name}
            assertTrue(NS.defaults.profile.recruit.message:find("{name}", 1, true) ~= nil)

            -- Guild invite: refused (and its button hidden) unless the player can invite
            local bark = Store.Key("Barkbark", "Realm")
            assertFalse(G.CanInvite())
            assertFalse(G.Invite(bark, NOW), "refused without the permission")
            assertEqual(#invited, 0)
            assertEqual(Store.Person(bark).contacted, nil)
            canInvite = true
            assertTrue(G.Invite(bark, NOW))
            assertEqual(invited[1], NS.CardData.ChatName(bark))
            assertEqual(Store.Person(bark).contacted, NOW)
            assertEqual(sent, 0, "nothing was sent")
        end)
        NS.db.profile.recruit.message = NS.defaults.profile.recruit.message
        NS.Compat.OpenWhisper, NS.Compat.CanGuildInvite, NS.Compat.GuildInvite = real.open, real.can, real.inv
        M.SendChatMessage, M.C_ChatInfo = real.send, real.info
        if not ok then error(err, 0) end
    end))

test("guilds: the Compat seams open a whisper and type into the box, and invite through C_GuildInfo", function()
    local real = { util = M.ChatFrameUtil, tell = M.ChatFrame_SendTell, active = M.ChatEdit_GetActiveWindow,
        gi = M.C_GuildInfo, gin = M.GuildInvite, can = M.CanGuildInvite }
    local told, typed, invited
    local box = { Insert = function(_, text) typed = text end }
    M.ChatFrameUtil = { SendTell = function(name) told = name end, GetActiveWindow = function() return box end }
    M.C_GuildInfo = { Invite = function(name) invited = name end }
    M.CanGuildInvite = function() return true end
    local ok, err = pcall(function()
        assertTrue(NS.Compat.OpenWhisper("First Surname", "Hello there"))
        assertEqual(told, "First Surname", "the whisper target is set whole, spaces and all")
        assertEqual(typed, "Hello there", "the message typed into the open box, never sent")
        assertFalse(NS.Compat.OpenWhisper(nil, "x"), "no name, nothing")
        assertTrue(NS.Compat.CanGuildInvite())
        assertTrue(NS.Compat.GuildInvite("Zul-Realm"))
        assertEqual(invited, "Zul-Realm")
        M.C_GuildInfo, M.GuildInvite = nil, function(name) invited = "old:" .. name end
        assertTrue(NS.Compat.GuildInvite("Zul"))
        assertEqual(invited, "old:Zul", "the older global when C_GuildInfo has no Invite")
        M.CanGuildInvite = nil
        assertFalse(NS.Compat.CanGuildInvite(), "no API, no invite")
    end)
    M.ChatFrameUtil, M.ChatFrame_SendTell, M.ChatEdit_GetActiveWindow = real.util, real.tell, real.active
    M.C_GuildInfo, M.GuildInvite, M.CanGuildInvite = real.gi, real.gin, real.can
    if not ok then error(err, 0) end
end)

test("guilds: the tally walks the people a step at a time and lands once", fresh(function()
    local real = Store.CHUNK_PEOPLE
    Store.CHUNK_PEOPLE = 2
    local ok, err = pcall(function()
        local landed
        local job = G.NewWalk(NOW)
        NS.Reads.New({ name = "test", step = job.Step, done = function() landed = job.Result() end }).Start()
        assertEqual(landed, nil, "ten people take five steps")
        for _ = 1, 20 do if landed then break end M.__fireTimers() end
        assertTrue(landed ~= nil, "landed")
        assertEqual(landed.players, 8)
        local again
        local read = NS.Reads.New({ name = "test", step = G.NewWalk(NOW).Step, done = function() again = true end })
        read.Start()
        read.Cancel()
        for _ = 1, 20 do M.__fireTimers() end
        assertEqual(again, nil, "a canceled run never lands")
    end)
    Store.CHUNK_PEOPLE = real
    if not ok then error(err, 0) end
end))

test("guilds_list_steps: the guild list is read a step at a time and lands G.List's rows", fresh(function()
    -- red under: a list that reads every member of every guild in one frame (BW-PERF)
    for i = 1, 300 do record("Bulk" .. i, { guild = "" }) end
    local r = G.Compute(NOW)
    local whole = G.List(r, { now = NOW, within = 30 })
    local realClock, ms = M.debugprofilestop, 0
    M.debugprofilestop = function() ms = ms + 1 return ms end
    local steps, job, done = 0, G.NewList(r, { now = NOW, within = 30 }), false
    local ok, err = pcall(function()
        repeat
            steps = steps + 1
            done = job.Step(0.5)
        until done or steps > 1000
    end)
    M.debugprofilestop = realClock
    if not ok then error(err, 0) end
    assertTrue(done, "the list landed")
    assertTrue(steps >= 3, "300 unguilded members take steps, got " .. steps)
    local rows = job.Result()
    assertEqual(#rows, #whole, "the same rows")
    for i, row in ipairs(whole) do
        assertEqual(rows[i].guild, row.guild)
        assertEqual(rows[i].seen, row.seen)
        assertEqual(rows[i].active, row.active)
    end
end))

-- Run `job` to the end with a clock that moves 1 ms a read, `budget` ms a step; answers the steps taken.
local function stepped(job, budget)
    local realClock, ms = M.debugprofilestop, 0
    M.debugprofilestop = function() ms = ms + 1 return ms end
    local steps, done = 0, false
    local ok, err = pcall(function()
        repeat
            steps = steps + 1
            done = job.Step(budget)
        until done or steps > 5000
    end)
    M.debugprofilestop = realClock
    if not ok then error(err, 0) end
    assertTrue(done, "the job landed")
    return steps
end

test("guilds_recruits_steps: the recruiting view is read a step at a time and lands G.Recruits' rows (BetterWho#2)",
    fresh(function()
        -- red under: a recruiting view read in one call on the click that opens it
        for i = 1, 300 do record("Bulk" .. i, { guild = "", t = NOW - i * 60 }) end
        local r = G.Compute(NOW)
        local f = { within = 30 }
        local whole, total = G.Recruits(r, f, NOW)
        local job = G.NewRecruits(r, f, NOW)
        local steps = stepped(job, 0.5)
        assertTrue(steps >= 3, "300 unguilded players take steps, got " .. steps)
        local rows, n = job.Result()
        assertEqual(n, total, "the same total")
        assertEqual(names(rows), names(whole), "the same rows, in the same order")
        for i, row in ipairs(whole) do
            assertEqual(rows[i].seen, row.seen)
            assertEqual(rows[i].lastGuild, row.lastGuild)
        end
    end))

test("guilds_detail_steps: a guild's detail is read a step at a time and lands G.Detail's (BetterWho#2)",
    fresh(function()
        for i = 1, 300 do record("Bulk" .. i, { guild = "", t = NOW - i * 60, class = i % 2 == 0 and "MAGE" or "PRIEST" }) end
        local r = G.Compute(NOW)
        local whole = G.Detail(r, G.NO_GUILD, NOW, 30)
        local job = G.NewDetail(r, G.NO_GUILD, NOW, 30)
        local steps = stepped(job, 0.5)
        assertTrue(steps >= 3, "300 members take steps, got " .. steps)
        local d = job.Result()
        assertEqual(d.seen, whole.seen)
        assertEqual(names(d.members), names(whole.members), "the same members, in the same order")
        assertEqual(d.classes[1].token, whole.classes[1].token)
        assertEqual(d.classes[1].n, whole.classes[1].n)
        assertEqual(G.LevelText(d.levels), G.LevelText(whole.levels))
        assertEqual(table.concat(d.zones, ","), table.concat(whole.zones, ","))
        assertEqual(G.HoursText(d.hours), G.HoursText(whole.hours))
        assertEqual(G.NewDetail(r, "Nobody", NOW, 30), nil, "a guild the tally never saw has no detail")
    end))

test("guilds: the tab reads the recruiting view and the detail in steps, and lands them with a repaint (BetterWho#2)",
    fresh(function()
        for i = 1, 300 do record("Bulk" .. i, { guild = "", t = NOW - i * 60 }) end
        NS.MainWindow.Open("guilds")
        for _ = 1, 50 do if not GT.Loading() then break end M.__fireTimers() end
        assertFalse(GT.Loading(), "the tally and the list landed")
        local realClock, ms = M.debugprofilestop, 0
        M.debugprofilestop = function() ms = ms + 1 return ms end
        local ok, err = pcall(function()
            GT.Select("")
            NS.Window.Render()
            -- red under: the view read whole inside the paint
            assertTrue(GT.Loading(), "the recruiting view is still being read after the paint")
            for _ = 1, 500 do if not GT.Loading() then break end M.__fireTimers() end
            assertFalse(GT.Loading(), "it lands")
        end)
        M.debugprofilestop = realClock
        if not ok then error(err, 0) end
        NS.Window.Render()
        local d = GT.Drawn()
        local whole = G.Recruits(GT.Result(), {}, M.time())
        assertEqual(#d.items, #whole, "the landed rows are the view's")
        assertEqual(d.detail.title:GetText(), NS.L["No guild"])
        assertTrue(d.detail.placeholder ~= nil and not d.detail.placeholder:IsShown(), "the detail landed too")
    end))

test("guilds_open: a guild opened from a card is scrolled to and marked in the list, whatever hides it there", fresh(function()
    for i = 1, 60 do record("Bulk" .. i, { guild = ("Guild %02d"):format(i), t = NOW - i * 60 }) end
    record("Longago", { guild = "Old Guard", t = NOW - 60 * D })
    -- the list twelve rows high
    local function landed(guild)
        for _ = 1, 50 do if not GT.Loading() then break end M.__fireTimers() end
        local d = GT.Drawn()
        for _, row in ipairs(d.rows) do
            if row.item.guild == guild then return row, d end
        end
        return nil, d
    end
    NS.MainWindow.Open("guilds")
    local _, d = landed()
    local frame = d.list.frame
    local height = rawget(frame, "GetHeight")
    rawset(frame, "GetHeight", function() return 12 * GT.ROW_H end)
    d.list:Resize()
    GT.SetListFilter("sort", "name")
    if d.items[2].name > d.items[3].name then GT.SetListFilter("sort", "name") end
    local ok, err = pcall(function()
        assertEqual(landed("Guild 40"), nil, "far down the list")
        GT.Open("Guild 40")
        local row, now = landed("Guild 40")
        -- red under: the detail alone, the list where it was
        assertTrue(row ~= nil and row.pickMark:IsShown(), "in view and marked")
        local at = now.list:GetOffset()
        assertTrue(at > 0)
        -- a guild in view already moves nothing, and a scroll of the player's own stands
        GT.Open("Guild 41")
        landed()
        assertEqual(now.list:GetOffset(), at)
        now.list:SetOffset(0)
        NS.Window.Render()
        assertEqual(now.list:GetOffset(), 0, "once, not at every paint")
        -- words in the filter box, and the recruiting view, that leave it out
        now.pane.listView.box:SetText("Storm")
        GT.SetListFilter("text", "Storm")
        GT.Open("Guild 40")
        assertTrue(landed("Guild 40") ~= nil, "unfiltered")
        assertEqual(now.pane.listView.box:GetText(), "")
        GT.Select("")
        GT.Open("Guild 40")
        assertTrue(landed("Guild 40") ~= nil, "back from the recruits")
        -- nobody of it seen in the period
        GT.Open("Old Guard")
        row, now = landed("Old Guard")
        assertTrue(row ~= nil and row.pickMark:IsShown(), "found at any time")
        assertEqual(now.pane.listView.seenButton.text:GetText(), "Seen: Any time")
        -- one no tally has
        GT.Open("Nowhere")
        assertEqual(landed("Nowhere"), nil)
    end)
    rawset(frame, "GetHeight", height)
    d.list:Resize()
    d.pane.listView.box:SetText("")
    if not ok then error(err, 0) end
end))

test("guilds: a busy store does not keep restarting the reads; the detail still lands (review of BetterWho#2)",
    fresh(function()
        for i = 1, 300 do record("Bulk" .. i, { guild = "", t = NOW - i * 60 }) end
        NS.MainWindow.Open("guilds")
        for _ = 1, 50 do if not GT.Loading() then break end M.__fireTimers() end
        -- a frame runs only the timers timed for the next frame; the RELOAD_S re-reads wait
        local function frame()
            local due, later = M.__timers, {}
            M.__timers = setmetatable({}, getmetatable(due))
            for _, t in ipairs(due) do
                if t.delay == 0 then t.fn() else later[#later + 1] = t end
            end
            for _, t in ipairs(later) do M.__timers[#M.__timers + 1] = t end
        end
        local function reloads()
            local n = 0
            for _, t in ipairs(M.__timers) do if t.delay == GT.RELOAD_S then n = n + 1 end end
            return n
        end
        local realClock, ms = M.debugprofilestop, 0
        M.debugprofilestop = function() ms = ms + 1 return ms end
        local ok, err = pcall(function()
            GT.Select("")
            NS.Window.Render()
            -- a sighting arrives every frame (nameplates in a capital)
            for _ = 1, 500 do
                if not GT.Loading() then break end
                NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, nil)
                frame()
            end
            -- red under: every store change in the views' key, so each landing starts the reads again
            assertFalse(GT.Loading(), "the reads land while sightings keep arriving")
            assertEqual(reloads(), 1, "one re-read timed for the held store change")
            local d = GT.Drawn()
            assertTrue(d.detail.detail ~= nil and d.detail.detail.noGuild == true, "No guild's detail landed")
            -- the timed re-read folds the held change in and reads again, once
            M.__fireTimers()
            assertTrue(GT.Loading(), "the held store change is read at the timed re-read")
            for _ = 1, 500 do if not GT.Loading() then break end frame() end
            assertFalse(GT.Loading())
            assertEqual(reloads(), 0, "nothing more held")
        end)
        M.debugprofilestop = realClock
        if not ok then error(err, 0) end
    end))

test("guilds: the tab lists the guilds, opens the recruiting view and runs /who all of from a click",
    fresh(function()
        local real = { start = NS.WhoRunner.Start, open = NS.Compat.OpenWhisper, can = NS.Compat.CanGuildInvite }
        local ran, opened, ranOn
        NS.WhoRunner.Start = function(text)
            ran = text
            -- where the click still is when the query goes out (WoW Forever refuses a SendWho sent after the
            -- click's own button was hidden by a tab switch: ADDON_ACTION_BLOCKED)
            ranOn = { tab = NS.MainWindow.ActiveTab(), shown = GT.Drawn().detail.who:IsShown() }
            return true
        end
        NS.Compat.OpenWhisper = function(name) opened = name return true end
        NS.Compat.CanGuildInvite = function() return false end
        local ok, err = pcall(function()
            NS.MainWindow.Open("guilds")
            for _ = 1, 20 do if not GT.Loading() then break end M.__fireTimers() end
            NS.Window.Render()
            local d = GT.Drawn()
            assertEqual(d.mode, "list")
            assertEqual(names(d.items), "No guild,RUNT,Stormchasers", "the stock Seen window is the last 30 days")
            assertEqual(NS.Window.Frame().foot.left:GetText(), "2 guilds · 7 players")

            -- a guild row shows its detail on the right
            GT.Select("RUNT")
            d = GT.Drawn()
            assertTrue(d.detail ~= nil and d.detail:IsShown(), "the detail view")
            assertEqual(d.detail.title:GetText(), "<RUNT>")
            assertTrue(d.detail.who:IsShown(), "/who all of RUNT")
            d.detail.who:GetScript("OnClick")(d.detail.who, "LeftButton")
            assertEqual(ran, 'g-"RUNT"', "a guild search, from the click")
            assertEqual(NS.MainWindow.ActiveTab(), "search", "on the Search tab")
            assertEqual(ranOn.tab, "guilds", "the query is sent before the tab switch")
            assertTrue(ranOn.shown, "while the clicked button is still on show")

            -- No guild opens the recruiting view
            NS.MainWindow.Open("guilds")
            d = GT.Drawn()
            assertTrue(d.detail.placeholder:IsShown() and not d.detail.body:IsShown(),
                "come back to, the tab has no guild selected: only its pick text")
            GT.Select("")
            NS.Window.Render()
            d = GT.Drawn()
            assertEqual(d.mode, "recruit")
            assertEqual(names(d.items), "Mendsalot,Barkbark,Holypally,Oldtimer")
            assertEqual(NS.Window.Frame().foot.left:GetText(), "4 of 4 unguilded players match")
            assertFalse(d.detail.who:IsShown(), "no /who all of for No guild")
            d.list.frame:__setGeom(600, 200)   -- the list measures its viewport for its pool of rows
            d.list:Resize()
            d = GT.Drawn()
            local row = d.rows[1]
            assertTrue(row ~= nil and row.whisper:IsShown(), "a Whisper button on each row")
            assertFalse(row.invite:IsShown(), "Guild invite only when the player can invite")
            row.whisper:GetScript("OnClick")(row.whisper, "LeftButton")
            assertEqual(opened, NS.CardData.ChatName(row.item.key))
            NS.Window.Render()
            assertEqual(names(GT.Drawn().items), "Barkbark,Holypally,Oldtimer", "contacted, so hidden")
            GT.SetRecruitFilter("showContacted", true)
            assertEqual(names(GT.Drawn().items), "Mendsalot,Barkbark,Holypally,Oldtimer")
            GT.SetRecruitFilter("class", "PRIEST")
            assertEqual(names(GT.Drawn().items), "Mendsalot,Holypally", "a class toggled into the set")
            GT.SetRecruitFilter("class", "DRUID")
            assertEqual(names(GT.Drawn().items), "Mendsalot,Barkbark,Holypally", "and another")
            GT.SetRecruitFilter("class", "PRIEST")
            assertEqual(names(GT.Drawn().items), "Barkbark", "toggled out again")
            GT.SetRecruitFilter("class", nil)
            assertEqual(#GT.Drawn().items, 4, "Any clears the set")

            GT.Back()
            assertEqual(GT.Drawn().mode, "list")
        end)
        NS.WhoRunner.Start, NS.Compat.OpenWhisper, NS.Compat.CanGuildInvite = real.start, real.open, real.can
        if not ok then error(err, 0) end
    end))

-- Open the tab with every read landed, both lists measured for a pool of rows. Answers GT.Drawn().
local function openTab()
    NS.MainWindow.Open("guilds")
    for _ = 1, 20 do if not GT.Loading() then break end M.__fireTimers() end
    local d = GT.Drawn()
    d.list.frame:__setGeom(600, 200)
    d.list:Resize()
    if d.detail and d.detail.list then
        d.detail.list.frame:__setGeom(330, 200)
        d.detail.list:Resize()
    end
    return GT.Drawn()
end

-- Run `fn` with class colors on the client (the harness has none).
local function withClassColors(fn)
    return fresh(function()
        local real = M.RAID_CLASS_COLORS
        M.RAID_CLASS_COLORS = { PRIEST = { r = 0.9, g = 0.8, b = 0.7 }, ROGUE = { r = 1, g = 0.9, b = 0.4 },
            DRUID = { r = 1, g = 0.5, b = 0.1 }, HUNTER = { r = 0.6, g = 0.8, b = 0.4 } }
        local ok, err = pcall(fn)
        M.RAID_CLASS_COLORS = real
        if not ok then error(err, 0) end
    end)
end

local function rgb(r, g, b) return ("%.2f %.2f %.2f"):format(r or -1, g or -1, b or -1) end

test("guilds: with no guild picked the right pane is the pick text alone, every heading and line hidden", fresh(function()
    -- red under: a heading, a rule or a key label built on the pane itself, outside the part that hides
    local host, onHost = M.CreateFrame("Frame", nil, M.UIParent), {}
    for _, make in ipairs({ "CreateFontString", "CreateTexture" }) do
        local real = host[make]
        rawset(host, make, function(self, ...)
            local region = real(self, ...)
            onHost[#onHost + 1] = region
            return region
        end)
    end
    local realFrame, frames = M.CreateFrame, {}
    M.CreateFrame = function(kind, name, parent, ...)
        local f = realFrame(kind, name, parent, ...)
        if parent == host then frames[#frames + 1] = f end
        return f
    end
    local ok, err = pcall(GT.BuildDetail, host)
    M.CreateFrame = realFrame
    if not ok then error(err, 0) end
    assertEqual(#onHost, 1, "one region on the pane")
    assertTrue(onHost[1] == host.placeholder, "the pick text")
    assertEqual(#frames, 1, "and one frame")
    assertTrue(frames[1] == host.body, "that holds the rest")

    local d = openTab()
    assertTrue(d.detail.placeholder:IsShown(), "nothing picked: the pick text")
    assertEqual(d.detail.placeholder:GetText(), NS.L["Pick a guild to see who you have seen in it."])
    assertFalse(d.detail.body:IsShown(), "and nothing else")
    GT.Select("RUNT")
    d = GT.Drawn()
    assertTrue(d.detail.body:IsShown() and not d.detail.placeholder:IsShown(), "a guild picked: its detail alone")
end))

test("guilds: left on the recruiting view, the tab is come back to on the guild list", fresh(function()
    openTab()
    GT.SetRecruitFilter("class", "PRIEST")
    GT.Select("")
    assertEqual(GT.Drawn().mode, "recruit")
    NS.MainWindow.SelectTab("guilds")
    assertEqual(GT.Drawn().mode, "recruit", "its own tab picked again leaves nothing")
    NS.MainWindow.SelectTab("search")
    NS.MainWindow.SelectTab("guilds")
    -- red under: the recruits listed beside "Pick a guild to see who you have seen in it."
    assertEqual(GT.Drawn().mode, "list")
    GT.Select("")
    assertEqual(names(GT.Drawn().items), "Mendsalot,Holypally", "the recruiting filters stood")
end))

test("guilds: while a picked guild is read, or with no one unguilded, the empty pane says so", fresh(function()
    NS.MainWindow.Open("guilds")
    for _ = 1, 20 do if not GT.Loading() then break end M.__fireTimers() end
    local host = GT.Drawn().detail
    local realDetail = G.NewDetail
    G.NewDetail = function() return { Step = function() return false end, Result = function() end } end
    GT.Select("RUNT")
    local reading = host.loading:IsShown() and not host.placeholder:IsShown() and host.loading.label:GetText()
    GT.Cancel()
    G.NewDetail = function() return nil end
    GT.Select("")
    local recruit = host.placeholder:GetText()
    G.NewDetail = realDetail
    assertEqual(reading, NS.L["Reading your sightings..."], "not the pick text over a guild already picked")
    assertEqual(recruit, NS.L["Pick a player to see their card."], "beside the recruits, a player is what to pick")
end))

test("guilds: the class mix names each class with its count and share, on the bar and in words", withClassColors(function()
    openTab()
    GT.Select("RUNT")
    GT.SetListFilter("within", 0)
    local d = GT.Drawn().detail
    local druid = NS.Compat.ClassName("DRUID")
    local text, title = NS.Tip.Read(d.mixBars[1])
    assertEqual(title, NS.Tip.Person(druid, "DRUID"), "in its color")
    assertEqual(text, "Members seen: 1 of 3 (33%)")
    local code = "|cffff801a"
    local words = d.mixText:GetText()
    assertEqual(words:sub(1, #code + #druid + 4), code .. druid .. " 1|r", "in the class's color")
    assertEqual(select(2, words:gsub("|r", "")), 3, "every class in it")
    d.mixBars[1].n, d.mixBars[1].seen = 1, 900
    assertEqual((NS.Tip.Read(d.mixBars[1])), "Members seen: 1 of 900 (under 1%)", "never 0%")
end))

test("guilds: names wear their class color, in the recruits and in a guild's members", withClassColors(function()
    openTab()
    GT.Select("")
    local d = openTab()
    local row = d.rows[1]
    assertEqual(row.item.name, "Mendsalot")
    assertEqual(rgb(row.cells.name:GetTextColor()), rgb(NS.Compat.ClassColor("PRIEST")))
    GT.Back()
    GT.Select("RUNT")
    d = openTab()
    local member = d.detail.list.rows[1]
    assertEqual(member.item.name, "Stabbz")
    assertEqual(rgb(member.cells.name:GetTextColor()), rgb(NS.Compat.ClassColor("ROGUE")))
end))

test("guilds: the Class menu's rows wear their class color", withClassColors(function()
    local realMenu, rows = NS.ContextMenu, nil
    NS.ContextMenu = function(_, r) rows = r end
    local ok, err = pcall(function()
        openTab()
        GT.Select("")
        local button = GT.Drawn().pane.recruitView.class
        button:__fire("OnClick", "LeftButton")
    end)
    NS.ContextMenu = realMenu
    if not ok then error(err, 0) end
    assertEqual(rows[1].color, nil, "Any has none")
    for _, r in ipairs(rows) do
        if r.label == NS.Compat.ClassName("PRIEST") then
            assertEqual(rgb(unpack(r.color)), rgb(NS.Compat.ClassColor("PRIEST")))
            return
        end
    end
    error("no Priest row")
end))

test("recruit_seen_lifetime: a recruit's Seen is the lifetime count their card shows, not the sightings kept", fresh(function()
    local key = Store.Key("Mendsalot", "Realm")
    Store.DeleteSighting(key, NOW - 3 * D)
    local r = G.Recruits(G.Compute(NOW), {}, NOW)
    for _, row in ipairs(r) do
        if row.key == key then
            local kept = 0
            for _ in Store.Sightings(key) do kept = kept + 1 end
            assertEqual(kept, 2, "two kept")
            assertEqual(row.seen, 3, "seen three times")
            assertEqual(row.seen, Store.SeenCount(key))
            return
        end
    end
    error("no Mendsalot")
end))

test("guilds: every control says what it does, and a row what its cells hold", fresh(function()
    local lib = M.LibStub("LibKa0s-Tooltip-1.0")
    local realShow, place = lib.ShowLines, nil
    lib.ShowLines = function(_, _, _, kind) place = kind or "body" end
    local ok, err = pcall(function()
        local function tip(frame, what, want)
            local text = NS.Tip.Read(frame)
            assertTrue(type(text) == "string", what .. " has a tooltip")
            frame:__fire("OnEnter")
            assertEqual(place, want or "body", what .. "'s place")
            frame:__fire("OnLeave")
            return text
        end
        local function heads(head, what)
            for _, c in ipairs(head.columns) do
                if c.key ~= "actions" then tip(head.cols[c.key], what .. " " .. c.key) end
            end
        end
        local d = openTab()
        local v = d.pane.listView
        tip(v.box, "the guild filter", "chrome")
        tip(v.seenButton, "Seen", "chrome")
        heads(v.header, "the guild list")
        local lastLine = "\n" .. NS.L["Click to list the players without a guild, to recruit from."]
        assertEqual(NS.Tip.Read(d.rows[1]):sub(-#lastLine), lastLine)
        local storm = d.rows[3]
        assertEqual(storm.cells.grouped:GetText(), "0")
        assertEqual(storm.cells.zone:GetText(), "Winterspring")
        local text, title = NS.Tip.Read(storm)
        assertEqual(title, "Stormchasers", "the name in full")
        assertEqual(text, "Players seen: 1\nAt the level cap: 1\nSeen in the last 7 days: 1\nGrouped with you: 0\nUsual zone: Winterspring\nLast seen: "
            .. storm.cells.last:GetText() .. "\n"
            .. NS.L["Click to see who you have seen in it."], "every cell, whatever its room")
        GT.Select("RUNT")
        d = openTab()
        tip(d.detail.who, "/who all of")
        -- red under: an arrow typed into the words
        assertEqual(d.detail.who.text:GetText(), "/who all of RUNT")
        assertEqual(d.detail.who.mark:GetTexture(), NS.Icon("chevron-right"))
        assertEqual((d.detail.who.mark:GetPoint(1)), "RIGHT")
        assertEqual(d.detail.who:GetBackdropColor(), (NS.Skin.Color("btnPrimary.bg")), "the detail's next step")
        heads(d.detail.header, "the members")
        for id, line in pairs(d.detail.kvRows) do tip(line, id) end
        local member = d.detail.list.rows[1]
        assertTrue(tip(member, "a member"):find("\nWhere: Blackrock Mountain\n" .. NS.L["Click to open their card."], 1, true) ~= nil)
        GT.Select("")
        d = openTab()
        v = d.pane.recruitView
        assertEqual(v.back.text:GetText(), "Guilds")
        assertEqual(v.back.mark:GetTexture(), NS.Icon("chevron-left"))
        assertEqual((v.back.mark:GetPoint(1)), "LEFT")
        for _, k in ipairs({ "back", "box", "level", "class", "seen", "contacted" }) do tip(v[k], k, "chrome") end
        heads(v.header, "the recruits")
        assertEqual(tip(d.rows[1], "a recruit"):find("Your rating", 1, true), nil, "not rated")
        Store.SetRating(d.rows[1].item.key, 1)
        assertTrue(tip(d.rows[1], "a recruit"):find("\nYour rating: 1 star\n" .. NS.L["Click to open their card."], 1, true) ~= nil)
        tip(d.rows[1].whisper, "Whisper")
        tip(d.rows[1].invite, "Invite")
        GT.SetRecruitFilter("class", "PRIEST")
        GT.SetRecruitFilter("class", "DRUID")
        GT.SetRecruitFilter("class", "WARRIOR")
        assertTrue(NS.Tip.Read(v.class):find(NS.Compat.ClassName("WARRIOR"), 1, true) ~= nil,
            "the classes the label has no room for")
        -- red under: a member's tooltip with no title in their color, or the picked classes with no label
        lib.ShowLines = realShow
        assertTrue(tipLines.at(tipLines(M, v.class), "Picked:") ~= nil)
        local it = d.rows[1].item
        assertEqual(select(2, NS.Tip.Read(d.rows[1])), NS.Tip.Person(it.name, it.class))
        assertEqual(tipLines.at(tipLines(M, d.rows[1]), "Click to open their card.").token, "gtip.muted", "under the rating")
    end)
    lib.ShowLines = realShow
    if not ok then error(err, 0) end
end))
