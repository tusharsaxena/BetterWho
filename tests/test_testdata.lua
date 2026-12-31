-- tests/test_testdata.lua — test mode's sample world (modules/TestData.lua; preview-mode, BW-TESTSIM):
-- sample people, sightings, groups, gear, guilds and saved searches drawn through the real store, the
-- real history untouched, what is captured meanwhile still recorded, combat and the switch ending it.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, TD = NS.Store, NS.TestData

-- Each case: a real root of its own with one real person, test mode off before and after.
local function fresh(fn)
    return function()
        local real = {}
        local before = Store.Attach(real)
        Store.Record{ name = "Realperson", realm = "Argent Dawn", level = 70, zone = "Durotar", source = "who",
            t = (M.time or os.time)() - 3600 }
        local ok, err = pcall(fn, real)
        if NS.IsTestMode() then NS.ToggleTestMode() end
        NS.Window.Hide()
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local REAL = function() return Store.Key("Realperson", "Argent Dawn") end

-- Every person key in a root, read straight off its table.
local function keysOf(root)
    local out = {}
    for key in pairs(root.people or {}) do out[#out + 1] = key end
    return out
end

local function hasGroups(p) return p.groups ~= nil and #p.groups > 0 end

-- Check one sample person: in view, under a made-up name, and met somehow. Answers their record.
local function checkSample(key)
    local p = Store.Person(key)
    assertTrue(p ~= nil, "the window reads the sample person " .. key)
    assertTrue(tostring(p.name):find("^Sample") or tostring(p.name):find("^Mock"), "a made-up name: " .. tostring(p.name))
    assertTrue(Store.Sightings(key)() ~= nil or hasGroups(p) or p.contacts ~= nil, "sightings, a group or a contact: " .. key)
    return p
end

-- Count what the sample person `p` carries into `n` (groups, gear, notes, guilds, level-ups).
local function tallySample(n, p)
    if hasGroups(p) then n.grouped = n.grouped + 1 end
    if p.inspect and next(p.inspect.items or {}) then n.geared = n.geared + 1 end
    if p.note then n.noted = n.noted + 1 end
    for _, g in ipairs(p.guilds or {}) do if g[2] and g[2] ~= "" then n.guilds[g[2]] = true end end
    if #(p.levels or {}) > 1 then n.ups = n.ups + 1 end
end

test("testsim_sample_world: test mode shows sample people, sightings, groups, gear, guilds and saved searches", fresh(function()
    NS.ToggleTestMode()
    assertTrue(TD.IsShown(), "the sample world is laid over the store")
    local root = TD.Root()
    local keys = keysOf(root)
    assertTrue(#keys >= 30, "a crowd of sample people: " .. #keys)
    local n = { grouped = 0, geared = 0, guilds = {}, noted = 0, ups = 0 }
    for _, key in ipairs(keys) do tallySample(n, checkSample(key)) end
    assertTrue(n.grouped >= 4, "groups with you: " .. n.grouped)
    assertTrue(n.geared >= 5, "gear from an inspect: " .. n.geared)
    assertTrue(n.noted >= 1, "a note")
    assertTrue(n.ups >= 1, "a level-up")
    assertTrue(n.guilds["Sample Company"] and n.guilds["Mock Brigade"], "the sample guilds")
    assertTrue(NS.Saved.Count() >= 3, "saved searches")
    local pinned = false
    for _, e in ipairs(NS.Saved.List()) do if e.pin then pinned = true end end
    assertTrue(pinned, "a pinned saved search")
    -- Every sample search's detail draws: its delta is in Saved.Delta's shape, so DeltaLines reads it.
    local ups = 0
    for _, e in ipairs(NS.Saved.List()) do
        local ok, lines = pcall(NS.Saved.DeltaLines, e)
        assertTrue(ok, "the detail of " .. tostring(e.name) .. " draws: " .. tostring(lines))
        if ok and lines.ups then ups = ups + 1 end
    end
    assertTrue(ups >= 1, "a sample search shows a level-up")
    assertTrue(#NS.WhoRunner.Results() > 0, "the Search tab has a sample search")
    assertTrue(#NS.Saved.Recent() >= 2, "recent searches")
    assertEqual(Store.Person(REAL()), nil, "the real person is out of view")
end))

test("testsim_real_untouched: the real history comes back unchanged when test mode ends", fresh(function(real)
    local before = #keysOf(real)
    NS.ToggleTestMode()
    local sample = keysOf(TD.Root())[1]
    Store.SetNote(sample, "written in test mode")
    Store.Forget(keysOf(TD.Root())[2])
    NS.ToggleTestMode()
    assertFalse(TD.IsShown(), "the sample world is gone")
    assertEqual(#keysOf(real), before, "no sample person reached the real root")
    assertTrue(Store.Person(REAL()) ~= nil, "the real person is back in view")
    assertEqual(Store.Person(sample), nil, "the note stayed with the sample")
    assertEqual(#NS.WhoRunner.Results(), 0, "the sample search is gone")
end))

test("testsim_capture_live: a sighting captured while test mode is on lands in the real history", fresh(function(real)
    NS.ToggleTestMode()
    NS.Capture.FromWho({ name = "Liveone", realm = "Argent Dawn", level = 12, zone = "Durotar", classToken = "MAGE" })
    local key = Store.Key("Liveone", "Argent Dawn")
    assertTrue(real.people[key] ~= nil, "recorded in the real root")
    assertEqual(TD.Root().people[key], nil, "never in the sample root")
    NS.ToggleTestMode()
    assertTrue(Store.Person(key) ~= nil, "in view once test mode ends")
end))

test("testsim_combat_ends: combat ends test mode and takes the sample world away", fresh(function()
    NS.ToggleTestMode()
    assertTrue(TD.IsShown())
    NS.addon:OnEnterCombat()
    assertFalse(NS.IsTestMode(), "combat ended test mode")
    assertFalse(TD.IsShown(), "and the sample world")
    assertTrue(Store.Person(REAL()) ~= nil, "the real history is in view")
end))

test("testsim_purge_refused: Purge history refuses in test mode and empties nothing", fresh(function(real)
    NS.ToggleTestMode()
    local n = #keysOf(TD.Root())
    assertFalse(NS.PageRows.Purge(), "refused")
    assertEqual(#keysOf(TD.Root()), n, "the sample stays")
    NS.ToggleTestMode()
    assertTrue(real.people[REAL()] ~= nil, "the real history stays")
end))

test("testsim_no_invented_id: every sample item link names one of the real items", fresh(function()
    NS.ToggleTestMode()
    local real = {}
    for _, row in ipairs(TD.GEAR) do real[row[2]] = true end
    local seen = 0
    local function check(link)
        local id = tonumber(tostring(link):match("|Hitem:(%d+)"))
        assertTrue(id ~= nil and real[id], "a real item id: " .. tostring(link))
        seen = seen + 1
    end
    for _, p in pairs(TD.Root().people) do
        for _, link in pairs(p.inspect and p.inspect.items or {}) do check(link) end
    end
    assertTrue(seen > 10, "links checked: " .. seen)
end))

-- Every sample person who was inspected, as fn(i, key, person).
local function eachInspected(fn)
    for _, p in ipairs(TD.People()) do
        local key = Store.Key(TD.Who(p).name, TD.Who(p).realm)
        local person = Store.Person(key)
        if person and person.inspect then fn(p.i, key, person) end
    end
end

-- Check that each of `person`'s ranks is a node of their own class, within its most, with the choice the sample
-- build takes. Answers how many choices there were.
local function checkRanks(person)
    local own, choices = {}, 0
    for _, tree in ipairs((select(2, NS.SampleTalents.Set(person.class, person.inspect.spec)))) do
        for _, n in ipairs(tree) do own[n.id] = n end
    end
    for id, rank, entry in person.inspect.ranks:gmatch("(%d+):(%d+):?(%d*)") do
        local n = own[tonumber(id)]
        assertTrue(n ~= nil and tonumber(rank) >= 1 and tonumber(rank) <= n.max, "a real node: " .. id)
        if entry ~= "" then
            choices = choices + 1
            assertEqual(tonumber(entry), NS.SampleTalents.Chosen(n))
        end
    end
    return choices
end

-- Check the drawn tree number `at` of `key`: whole, one talent a place, and its points all spent.
local function checkTree(key, at, tree)
    local spent, places = 0, {}
    for _, n in ipairs(tree.nodes) do
        spent = spent + n.rank
        assertTrue(n.spell ~= nil and n.icon ~= nil, "a spell and its icon")
        assertEqual(places[n.col .. ":" .. n.row], nil, "one talent a place")
        places[n.col .. ":" .. n.row] = true
    end
    assertTrue(#tree.nodes >= 14, "the whole tree")
    -- a hero tree's first talent is free
    assertTrue(spent == tree.points or at == 3 and spent == tree.points + (T.forever and 0 or 1),
        ("%s: %d of %d"):format(key, spent, tree.points))
end

test("testsim_talents: every rank is one of the client's own nodes, spends the split and leaves no real layout", fresh(function(real)
    NS.ToggleTestMode()
    local ranked, split, choices = 0, 0, 0
    eachInspected(function(i, key, person)
        local t = NS.Talents.For(key)
        if i == TD.PLAIN or i == TD.OLD_INSPECT then return assertEqual(t, nil) end
        if not t then return end   -- under the level talents start at
        if not person.inspect.ranks then
            split = split + 1
            for _, tree in ipairs(t.trees) do assertEqual(#tree.nodes, 0) end
            return
        end
        ranked = ranked + 1
        choices = choices + checkRanks(person)
        for at, tree in ipairs(t.trees) do checkTree(key, at, tree) end
    end)
    assertTrue(ranked >= 4 and split >= 3, ranked .. " with ranks, " .. split .. " without")
    assertEqual(choices > 0, not T.forever, "a choice of two on Retail")
    NS.ToggleTestMode()
    -- red under: a sample layout written past the overlay
    assertEqual(real.talentLayouts, nil)
end))

test("testsim_talents: the layouts are made once a session, and test mode's second start draws the same", fresh(function()
    local function drawn()
        local out, layouts = {}, {}
        NS.ToggleTestMode()
        eachInspected(function(i, key, person)
            local s = Store.Statistics(key)
            out[i] = tostring(person.inspect.ranks) .. "|" .. tostring(person.stats and person.stats.p)
                .. "|" .. tostring(s and s.values[588])
        end)
        for key, layout in pairs(TD.Root().talentLayouts) do layouts[key] = layout end
        NS.ToggleTestMode()
        return out, layouts
    end
    local first, made = drawn()
    local second, again = drawn()
    for i, text in pairs(first) do assertEqual(second[i], text, "person " .. i) end
    assertTrue(next(made) ~= nil)
    -- red under: every node's icon asked for again at each start
    for key, layout in pairs(made) do assertTrue(again[key] == layout, key) end
end))

-- As fresh, in test mode, with a client whose statistics list names the sample bosses.
local function withBosses(fn)
    return fresh(function(real)
        local titles = {}
        for i, id in ipairs(TD.BOSSES[NS.SAMPLE_CLIENT]) do titles[i] = { id, "Boss " .. i .. " kills (Hall)" } end
        M.__statistics = { titles }
        NS.ToggleTestMode()
        local ok, err = pcall(fn, real)
        M.__statistics = {}
        if not ok then error(err, 0) end
    end)
end

test("testsim_statistics: the client's own ids, a page of boss kills, and none for the plain one", withBosses(function(real)
    local known, n = {}, 0
    for _, id in ipairs(NS.Statistics.IDs()) do known[id] = true end
    for _, id in ipairs(TD.BOSSES[NS.SAMPLE_CLIENT]) do known[id] = true end
    eachInspected(function(i, key)
        local s = Store.Statistics(key)
        if i == TD.PLAIN or i == TD.OLD_INSPECT or Store.Person(key).inspect.nearby then return assertEqual(s, nil) end
        n = n + 1
        for id in pairs(s.values) do assertTrue(known[id], "a real statistic: " .. id) end
        local shown = NS.Statistics.For(key)
        assertTrue(#shown.summary > 0, "lines for the card: " .. i)
        if i == TD.FRESH then return end
        assertTrue(#shown.pve > 0, "and for PvE: " .. i)
        if i <= 5 then
            assertEqual(#shown.summary, 4)
            assertTrue(#shown.primary == 2 and #shown.secondary == 3 and #shown.instances == 3)
            assertTrue(#shown.combat == 2 and #shown.pvp == (T.forever and 1 or 3) and shown.battlegrounds ~= nil)
        end
        assertTrue(s.values[840] == nil or s.values[840] <= s.values[839], "no more won than played")
    end)
    assertTrue(n > 5)
    NS.ToggleTestMode()
    for _, p in pairs(real.people) do assertEqual(p.stats, nil) end
end))

test("testsim_statistics: the window's own sections, with a battleground never played and figures never read among them", withBosses(function()
    if not T.forever then return end
    local texts, seen = {}, 0
    eachInspected(function(i, key)
        local s = NS.Statistics.Sheet(key)
        if not s then return end
        if i == TD.FRESH then return end
        seen = seen + 1
        for _, id in ipairs({ "reputation", "gear", "collection", "duels", "battlegrounds" }) do
            assertTrue(#s[id] > 0, i .. " " .. id)
            for _, r in ipairs(s[id]) do texts[r.text] = true end
        end
        if i == 1 then
            for _, r in ipairs(s.battlegrounds) do assertTrue(r.note ~= nil or r == s.battlegrounds[1], r.label) end
        end
        if i == TD.SPLIT_ONLY then assertEqual(s.gear[1].text, "not known", "last read by an older version") end
    end)
    assertTrue(seen > 5)
    -- red under: a sample world where every ground was played and every figure read
    assertTrue(texts["0 won · 0 lost"] and texts["not known"])
end))

test("testsim_statistics: a card's sections from them, one of a read before the gear, and a card without PvE", withBosses(function()
    local people = TD.People()
    local function sectionOf(i, id)
        return NS.CardData.Section(NS.CardData.Build(Store.Key(TD.Who(people[i]).name, TD.Who(people[i]).realm)), id)
    end
    assertTrue(sectionOf(TD.SPLIT_ONLY, "statistics").age ~= nil, "one read before the gear")
    assertEqual(sectionOf(1, "statistics").age, nil)
    assertEqual(sectionOf(TD.PLAIN, "pve"), nil, "a card without PvE")
    -- the first is the place test mode says you are in
    assertEqual(#sectionOf(1, "pve").rows, T.forever and 5 or 6)
    assertEqual(#sectionOf(1, "professions").rows, 5, "two crafts and the three anyone can learn")
    if T.forever then
        -- red under: a sample world where every raid line reads 0
        for _, r in ipairs(sectionOf(1, "pve").rows) do assertTrue(r.text ~= "0", r.label) end
    end
end))

test("testsim_fullcard: the sample world shows a block with its figures, one nobody read, one never inspected and one read and empty", withBosses(function()
    local people = TD.People()
    local function sections(i)
        local w = TD.Who(people[i])
        NS.Popup.Show(Store.Key(w.name, w.realm))
        return NS.Popup.Frame().sections
    end
    for _, id in ipairs({ "talents", "professions", "statistics", "pve", "pvp" }) do
        local sec = sections(1)[id]
        assertTrue(sec:IsShown() and not (sec.none and sec.none:IsShown()), id)
        for _, i in ipairs({ TD.PLAIN, TD.UNSEEN }) do
            sec = sections(i)[id]
            assertTrue(sec:IsShown() and sec.none:IsShown(), id)
            assertEqual(sec.none:GetText(), "Not scanned yet", id)
        end
    end
    local function bar(i)
        sections(i)
        local b = NS.Popup.Frame().scan
        return b:IsShown() and b.title:GetText() .. ": " .. b.text:GetText() or "", b.button:IsShown()
    end
    assertEqual(bar(1), "", "read in full")
    assertEqual(bar(TD.PLAIN), "Scan incomplete: Not read: talents, professions, statistics, PvE, PvP. Target them up close to rescan.")
    assertEqual(bar(TD.UNSEEN), "Not scanned yet: Gear, talents, professions, statistics and PvP are unknown. Target them up close to rescan.")
    -- red under: no sample player with the button
    local text, button = bar(TD.PENDING)
    assertEqual(text, "Scan incomplete: Not read: 1 gear slot")
    assertTrue(button)
    assertFalse(NS.Card.Run("rescan", NS.Popup.Key()), "a sample person is not asked about")
    assertEqual(bar(TD.FRESH), "", "a new character read in full")
    for id, words in pairs({ talents = "No talent points spent", professions = "No professions learned", pve = "No boss kills",
        pvp = "No PvP yet" }) do assertEqual(NS.Popup.Frame().sections[id].none:GetText(), words) end
    NS.Popup.Hide()
end))

test("testsim_statistics: every kind of boss there is, in the client's own ids", withBosses(function()
    local kinds, has = NS.Statistics.Bosses(), {}
    for _, id in ipairs(TD.BOSSES[NS.SAMPLE_CLIENT]) do has[kinds[id] or "none"] = true end
    assertTrue(has.dungeon and not has.none)
    for _, kind in ipairs(T.forever and { "raid10", "raid20", "raid40" } or { "raid" }) do assertTrue(has[kind], kind) end
end))

test("testsim_interactions: one person's groups and contacts fill more than the window, every kind and direction among them", fresh(function()
    NS.ToggleTestMode()
    local people = TD.People()
    local key = Store.Key(TD.Who(people[TD.REGULAR]).name, TD.Who(people[TD.REGULAR]).realm)
    local all = NS.CardData.Interactions(key)
    assertEqual(all.groups, 6)
    assertTrue(#all.rows > 20, "rows: " .. #all.rows)
    local got, none = {}, 0
    for _, r in ipairs(all.rows) do
        got[r.text] = true
        if not r.place then none = none + 1 end
    end
    for _, text in ipairs({ "You invited them", "They invited you", "Trade opened", "You asked them to a duel",
        "They asked you to a duel" }) do assertTrue(got[text], text) end
    assertTrue(none > 0, "one with no place, drawn as a dash")
    assertTrue(#NS.CardData.Seen(key) > 1)
    NS.Interactions.Open(key)
    -- the list's room in the 420 px window: less the title, the padding, the filters and the headings
    local list = NS.Interactions.Frame().list
    list.frame:__setGeom(690, 315)
    list:Resize()
    assertTrue(#list.rows > 10 and #list.rows < #all.rows, "the window scrolls")
    NS.ToggleTestMode()
    assertFalse(NS.Interactions.IsShown(), "closed with the sample")
end))

test("testsim_met_by_whisper: one sample person is known by a whisper alone, in the sample search's list", fresh(function()
    NS.ToggleTestMode()
    local p = TD.Whisperer()
    local key = Store.Key(TD.Who(p).name, TD.Who(p).realm)
    assertEqual(Store.SeenCount(key), 0)
    assertEqual(#Store.Contacts(key), 1)
    local listed = false
    for _, row in ipairs(NS.WhoRunner.Results()) do listed = listed or row.key == key end
    assertTrue(listed)
    local m = NS.CardData.Build(key)
    assertFalse(m.stranger)
    assertEqual(#NS.CardData.Section(m, "interactions").rows, 1)
end))

test("testsim_seen_by: \"seen by\" names the library's sample you, never the real character", fresh(function()
    NS.ToggleTestMode()
    local root = TD.Root()
    local me = NS.Compat.CharacterKey()
    for _, name in ipairs(root.intern.chars) do
        assertTrue(name:find("^Sample") ~= nil or name:find("^Mock") ~= nil, "a sample seer: " .. tostring(name))
        assertTrue(name ~= me, "never the real character")
    end
    assertTrue(#root.intern.chars >= 1, "someone saw them")
end))

test("testsim_refuse_during_sim: test mode refuses to start while a simulation runs", fresh(function()
    assertTrue(NS.Sim:Start({ scenario = "world" }), "a session runs")
    assertFalse(NS.ToggleTestMode(), "refused")
    assertFalse(NS.IsTestMode())
    NS.Sim:Stop()
    NS.Sim:HidePanel()
end))

test("testsim_no_sample_literals: no Sample or Mock person literal lives in the shipped code", function()
    local bad = {}
    for _, file in ipairs(T.loadedAddonFiles) do
        if file:match("%.lua$") then
            local f = io.open(file, "r")
            local src = f and f:read("*a") or ""
            if f then f:close() end
            for lit in src:gmatch('"([^"\n]*)"') do
                if lit:match("^Sample%l+") or lit:match("^Mock%l+") or lit:match("Samplerealm") or lit:match("Mockrealm") then
                    bad[#bad + 1] = file .. ": " .. lit
                end
            end
        end
    end
    assertEqual(table.concat(bad, "; "), "", "the people come from LibKa0s-Sim-1.0")
end)

test("testsim_actions_refused: the card's and the recruiting view's actions refuse on a sample person", fresh(function()
    NS.ToggleTestMode()
    local key = next(TD.Root().people)
    for _, action in ipairs({ "whisper", "invite", "friend", "ignore" }) do
        assertFalse(NS.Card.Run(action, key), action .. " refused")
    end
    assertFalse(NS.Guilds.Whisper(key), "Whisper refused")
    assertEqual(TD.Root().people[key].contacted, nil, "not marked contacted")
end))

-- BW-RVW-01 (review F-001): the record packed against the overlay's intern lists while it wrote to the real root,
-- so a real sighting taken in test mode carried the sample root's zone, guild and seen-by ids.
-- red under: addSighting packing with Store.Pack (root(), the overlay) instead of pack(r, ...).
test("testsim_capture_fields_true: a sighting captured in test mode reads back its own zone, guild and seen-by", fresh(function(real)
    NS.ToggleTestMode()
    NS.Capture.FromWho({ name = "Fieldone", realm = "Argent Dawn", level = 21, zone = "Thousand Needles",
        guild = "Review Watch", classToken = "MAGE" })
    NS.ToggleTestMode()
    local key = Store.Key("Fieldone", "Argent Dawn")
    assertTrue(real.sightings[key] ~= nil and #real.sightings[key] == 1, "one real sighting")
    local s = Store.Sightings(key)()
    assertEqual(s.zone, "Thousand Needles", "the zone it was seen in")
    assertEqual(s.guild, "Review Watch", "the guild it was seen in")
    assertEqual(s.by, NS.Compat.CharacterKey(), "seen by the player's own character")
    assertEqual(Store.Person(key).lastZone, "Thousand Needles")
end))

test("testsim_seers_class: test mode's \"seen by\" characters carry a class, and the real store gets none of them", fresh(function(real)
    local seers = TD.Seers()
    NS.ToggleTestMode()
    -- red under: a sample world with no charClass (the Seen by rows uncolored in test mode)
    assertEqual(Store.CharClass(seers.you), NS.Compat.PlayerClass())
    assertEqual(Store.CharClass(seers.alt), seers.altClass)
    assertTrue(seers.altClass ~= nil, "the alt has a class")
    NS.ToggleTestMode()
    assertEqual(Store.CharClass(seers.you), nil, "gone with the sample world")
    assertEqual((real.charClass or {})[seers.you], nil)
end))

test("testsim_gear_slots: a sample person's gear says which slots are empty, one is still loading, one is old", fresh(function()
    NS.ToggleTestMode()
    local n = { inspected = 0, item = 0, empty = 0, pending = 0, old = 0 }
    for _, key in ipairs(keysOf(TD.Root())) do
        local ins = Store.Person(key).inspect
        if ins then n.inspected = n.inspected + 1 end
        if ins and not ins.slots then n.old = n.old + 1 end
        for _, slot in ipairs(ins and ins.slots and NS.Inspect.GEAR_SLOTS or {}) do
            local state = ins.slots[slot]
            n[state] = n[state] + 1
            assertEqual(state == "item", ins.items[slot] ~= nil, key .. " slot " .. slot)
        end
    end
    assertTrue(n.inspected > 5 and n.item > 0 and n.empty > 0, "worn and empty slots")
    -- red under: a sample world with only whole inspects
    assertEqual(n.pending, 1, "one slot not loaded yet")
    assertEqual(n.old, 1, "one inspect from before the slot states")
    NS.ToggleTestMode()
end))

-- What one sample person's record and card carry of the newer facts, added into `n`.
local function tallyShown(n, key)
    local p, v = Store.Person(key), NS.CardData.Build(key)
    if p.title and p.title:find("^%%s") then n.suffix = n.suffix + 1 elseif p.title then n.prefix = n.prefix + 1 end
    if v.verdict.guildRank then n.ranks[v.verdict.guildRank] = true end
    if p.faction then n.faction = n.faction + 1 end
    local talents, pvp = NS.CardData.Section(v, "talents"), NS.CardData.Section(v, "pvp")
    if talents then n.trees[#talents.trees] = (n.trees[#talents.trees] or 0) + 1 end
    if pvp then n.pvp = n.pvp + 1 end
    for _, t in ipairs(v.verdict.tags) do if t.kind == "mplus" then n.mplus = n.mplus + 1 end end
end

test("testsim_shown: sample people wear titles and ranks, with talents, PvP figures and a rating for this client, and one has none of it", fresh(function()
    NS.ToggleTestMode()
    local n = { prefix = 0, suffix = 0, ranks = {}, faction = 0, trees = {}, pvp = 0, mplus = 0 }
    for _, key in ipairs(keysOf(TD.Root())) do tallyShown(n, key) end
    -- red under: a sample world from before the titles
    assertTrue(n.prefix > 3 and n.suffix > 3, "titles before and after the name")
    local ranks = 0
    for _ in pairs(n.ranks) do ranks = ranks + 1 end
    assertTrue(ranks > 2 and n.faction > 30, "ranks and factions")
    assertTrue((n.trees[3] or 0) > 5 and n.pvp > 5, "talents and PvP figures")
    assertEqual(n.mplus > 3, not T.forever, "an M+ rating on Retail alone")

    local people = TD.People()
    local function keyOf(i) return Store.Key(TD.Who(people[i]).name, TD.Who(people[i]).realm) end
    local s = NS.CardData.Section(NS.CardData.Build(keyOf(5)), "talents")
    if T.forever then
        assertEqual(s.trees[1].name .. "," .. s.trees[2].name .. "," .. s.trees[3].name, "Arms,Fury,Protection")
        local spent = s.trees[1].points + s.trees[2].points + s.trees[3].points
        assertEqual(spent, people[5].level - 9, "a point a level from the tenth")
        assertTrue(s.trees[3].points > s.trees[1].points, "a tank's")
    else
        assertEqual(s.trees[2].name, "Protection")
    end
    local p, m = Store.Person(keyOf(TD.PLAIN)), NS.CardData.Build(keyOf(TD.PLAIN))
    assertTrue(p.inspect ~= nil and NS.CardData.Section(m, "gear") ~= nil, "inspected all the same")
    for _, field in ipairs({ "title", "guildRank", "mplus" }) do assertEqual(p[field], nil, field) end
    assertEqual(NS.CardData.Section(m, "talents"), nil)
    assertEqual(NS.CardData.Section(m, "pvp"), nil)
    assertEqual(Store.Person(keyOf(TD.OLD_INSPECT)).inspect.trees, nil, "nor has an inspect from before")
end))

test("testsim_full_menus: enough guilds and zones that their menus open by letter, and names as long as they get", fresh(function()
    NS.ToggleTestMode()
    local guilds, zones, longGuild, longName = {}, {}, 0, 0
    for _, key in ipairs(keysOf(TD.Root())) do
        local p = Store.Person(key)
        for s in Store.Sightings(key) do
            if s.guild and s.guild ~= "" then guilds[s.guild] = true end
            zones[s.zone] = true
        end
        longGuild = math.max(longGuild, #(p.guild or ""))
        longName = math.max(longName, #p.name)
    end
    for _, set in ipairs({ guilds, zones }) do
        local options = {}
        for name in pairs(set) do
            options[#options + 1] = { value = name, label = name }
            assertTrue(set ~= guilds or name:find("^Sample ") ~= nil or name:find("^Mock ") ~= nil, "a made-up guild: " .. name)
        end
        assertTrue(#options > NS.LetterMenu.FLAT, "more than a flat menu holds: " .. #options)
        local rows = NS.LetterMenu.Rows(options, function(o) return { label = o.label } end)
        assertTrue(#rows > 1 and rows[1].submenu ~= nil, "and it splits by letter")
    end
    assertEqual(longGuild, 24, "a guild name as long as the game takes")
    assertTrue(longName >= 12, "a long player name: " .. longName)
end))

test("testsim_heatmap: the sample week has quiet and busy hours, every sighting in the past", fresh(function()
    NS.ToggleTestMode()
    local now, evening, night = (M.time or os.time)(), 0, 0
    for _, key in ipairs(keysOf(TD.Root())) do
        for s in Store.Sightings(key) do
            assertTrue(s.t <= now, "no sighting in the future")
            -- the few guildless sightings of two hours ago follow the clock; the rest keep the sample hours
            if now - s.t > 3 * 3600 then
                local hour = tonumber(os.date("%H", s.t))
                if hour >= 18 then evening = evening + 1 elseif hour < 8 then night = night + 1 end
            end
        end
    end
    assertEqual(night, 0, "quiet at night")
    assertTrue(evening > 100, "busy in the evening: " .. evening)
    local r = NS.Insights.Compute(NS.HistoryView.Stock())
    local shades, n = {}, 0
    for wd = 1, 7 do
        for hour = 0, 23 do
            local shade = NS.Charts.HeatShade(r.heat.cells[wd][hour], r.heat.max)
            if not shades[shade] then shades[shade], n = true, n + 1 end
        end
    end
    -- red under: sightings spread evenly over the day
    assertTrue(n >= 4 and shades[0] and shades[NS.Charts.K.HEAT_STEPS], "the cells take several shades: " .. n)
end))

test("testsim_long_ago: some sample players were last seen more than 30 days ago, inside the days a sighting is kept", fresh(function()
    -- red under: every sample sighting inside the last 30 days, so no date filter but the short ones leaves anyone out
    NS.ToggleTestMode()
    local now, days, away = (M.time or os.time)(), NS.defaults.global.retention.sightingsDays, 0
    for _, key in ipairs(keysOf(TD.Root())) do
        local newest, oldest
        for s in Store.Sightings(key) do
            newest, oldest = math.max(newest or s.t, s.t), math.min(oldest or s.t, s.t)
        end
        if newest and newest < now - 30 * 86400 then away = away + 1 end
        assertTrue(not oldest or oldest > now - days * 86400, key .. ": older than a sighting is kept")
    end
    assertTrue(away >= 3, "people not seen for a month: " .. away)
end))

test("testsim_not_complete: the sample search shows a part that got no answer", fresh(function()
    NS.ToggleTestMode()
    local st = NS.WhoRunner.State()
    -- red under: a sample search whose line has nothing to say
    local lo, hi = tostring(st.noAnswer):match("^level (%d+) to (%d+)$")
    assertTrue(lo ~= nil, tostring(st.noAnswer))
    assertTrue(NS.SearchTab.ProgressLine(st) ~= nil)
    for _, r in ipairs(NS.WhoRunner.Results()) do
        assertTrue(r.level < tonumber(lo) or r.level > tonumber(hi), "nobody listed is in the missing part")
    end
end))

test("testsim_stranger: the sample search's last person has no history, and is still a sample", fresh(function(real)
    NS.ToggleTestMode()
    local rows = NS.WhoRunner.Results()
    assertEqual(#rows, TD.SEARCH_ROWS + 2)   -- the whisperer, then the stranger
    local key = rows[#rows].key
    assertEqual(Store.Person(key), nil, "never seen")
    assertTrue(NS.CardData.Build(key).stranger, "their card is a stranger's")
    -- red under: sampleKeys taken from the sample store alone
    assertTrue(TD.Refused(key), "no action reaches them")
    NS.MainWindow.ShowCard(key)
    Store.SetNote(key, "met in test mode")
    NS.ToggleTestMode()
    assertEqual(NS.MainWindow.CardKey(), nil, "their card closes with the sample")
    assertEqual(real.people[key], nil, "the note went with it")
end))

test("testsim_searches: a saved search with new names, and recent ones of several kinds", fresh(function()
    NS.ToggleTestMode()
    local most = 0
    for _, e in ipairs(NS.Saved.List()) do
        for _, list in ipairs({ e.delta and e.delta.new or {}, e.delta and e.delta.gone or {} }) do
            for _, key in ipairs(list) do assertTrue(Store.Person(key) ~= nil, "a sample person: " .. key) end
        end
        most = math.max(most, NS.Saved.DeltaCount(e, "new"))
    end
    assertTrue(most >= 3, "several new names: " .. most)
    -- red under: a sample list that leaves the start page's tenth row, or a run made elsewhere, unseen
    assertEqual(NS.Saved.Count(), NS.SearchStart.SAVED_ROWS)
    assertEqual(NS.Saved.List()[1].name, "My guild", "the defaults, as every history has")
    assertTrue(NS.Saved.IsElsewhere(NS.Saved.List()[2]), "one whose last run was in another zone")
    local recent = NS.Saved.Recent()
    assertTrue(#recent >= 4, "recent searches: " .. #recent)
    local several = false
    for i, r in ipairs(recent) do
        assertTrue(i == 1 or recent[i - 1].t >= r.t, "newest first")
        several = several or #NS.Saved.Terms(r.text) > 1
    end
    assertTrue(several, "one of several terms")
    local partial = 0
    for _, r in ipairs(recent) do
        -- red under: a dash under Found on every row
        assertTrue(type(r.found) == "number", "how many it found: " .. r.text)
        if r.partial then partial = partial + 1 end
    end
    assertEqual(partial, 1, "one stopped before its end")
end))

-- ── a note being typed as test mode starts or ends ──────────────────────────────────────────────

-- Type `text` into a card's note, the keys still in the box.
local function draft(box, text)
    box:SetFocus()
    box:SetText(text)
end
local function popupNote() return NS.Popup.Frame().note.box end
local function cardNote() return NS.Window.Frame().cardHost.card.sections.note.box end

-- What ends test mode, by name.
local ENDS = {
    { "switch", function() NS.ToggleTestMode() end },
    { "combat", function() NS.addon:OnEnterCombat() end },
    { "standDown", function() NS.SetByPath("enabled", false) end },
}

for _, row in ipairs(ENDS) do
    local name, finish = row[1], row[2]
    -- red under: an Exit that lays the overlay down with the draft still in the box
    test("testsim_draft_" .. name .. ": a note being typed on a sample player goes with the sample", fresh(function(real)
        local ok, err = pcall(function()
            NS.ToggleTestMode()
            local key = keysOf(TD.Root())[1]
            NS.Popup.Show(key)
            NS.MainWindow.ShowCard(key)
            draft(cardNote(), "draft on the card")
            draft(popupNote(), "draft on the popup")
            finish()
            assertFalse(NS.Popup.IsShown(), "the sample's popup closed")
            assertEqual(NS.MainWindow.CardKey(), nil, "and the window card")
            for _, box in ipairs({ popupNote(), cardNote() }) do
                box:GetScript("OnEditFocusLost")(box)
            end
            NS.Popup.Hide()
            assertEqual(#keysOf(real), 1, "no sample person in the real history")
        end)
        NS.SetByPath("enabled", true)
        NS.Popup.Hide()
        NS.MainWindow.ClearCard()
        if not ok then error(err, 0) end
    end))
end

test("testsim_draft_kept: a real player's note being typed waits under the sample world, unsaved", fresh(function(real)
    NS.Popup.Show(REAL())
    draft(popupNote(), "a real draft")
    NS.ToggleTestMode()
    assertEqual(real.people[REAL()].note, nil)
    -- red under: a draft kept by the key alone, which another history has too
    assertEqual(popupNote():GetText(), "")
    assertEqual(TD.Root().people[REAL()], nil)
    -- what is typed now is test mode's; the popup is a real player's, so it stays
    draft(popupNote(), "in test mode")
    popupNote():__fire("OnEnterPressed")
    -- red under: a refusal that takes everyone in the scratch root for a sample
    assertFalse(TD.Refused(REAL()), "a note does not make a real player a sample")
    NS.ToggleTestMode()
    assertTrue(NS.Popup.IsShown(), "a real player's popup stays open")
    assertEqual(popupNote():GetText(), "a real draft", "and has the real draft again")
    assertEqual(real.people[REAL()].note, nil)
    NS.Popup.Hide()
    NS.CardView.DropDrafts(REAL())
end))

-- ── the strip on the windows of their own ───────────────────────────────────────────────────────

local STRIP_H = NS.Widgets.TEST_STRIP.HEIGHT

-- Give the window `f`'s strips their size (a headless frame has none until told) and keep the heights it and
-- its body are set to.
local function measured(f)
    for _, strip in ipairs({ f.strip, f.simStrip }) do strip:__setGeom(400, STRIP_H) end
    for _, part in ipairs({ f, f.body }) do
        rawset(part, "SetHeight", function(self, h) self.tall = h end)
    end
    return f
end

local function unmeasured(f)
    rawset(f, "SetHeight", nil)
    rawset(f.body, "SetHeight", nil)
end

test("testsim_popup_strip: the popup says test mode under its title bar, makes room for it, and ends the mode", fresh(function()
    NS.Popup.Show(REAL())
    local f = measured(NS.Popup.Frame())
    NS.Popup.Show(REAL())
    assertFalse(f.strip:IsShown() or f.simStrip:IsShown(), "a real player, no strip")
    local tall = f.tall
    assertEqual(f.topOffset, 0)
    NS.ToggleTestMode()
    -- red under: an open popup painted before the mode, its made-up answer with no marker
    assertTrue(f.strip:IsShown() and not f.simStrip:IsShown(), "the real player is a stranger here, and the strip says why")
    NS.ToggleTestMode()
    assertFalse(f.strip:IsShown())
    assertEqual(f.tall .. "/" .. f.topOffset, tall .. "/0", "the room given back")

    NS.ToggleTestMode()
    local key = keysOf(TD.Root())[1]
    NS.Popup.Show(key)
    assertTrue(f.strip:IsShown())
    assertEqual(f.topOffset, STRIP_H)
    assertEqual(f.tall - f.body.tall, NS.Skin.Token("title.height") + 2 + STRIP_H, "the popup is a strip taller")
    unmeasured(f)
    -- the strip's own way out, the main window's
    local rows
    local real = M.LibStub("LibKa0s-Widgets-1.0").ContextMenu
    M.LibStub("LibKa0s-Widgets-1.0").ContextMenu = function(_, r) rows = r end
    f.strip:GetScript("OnMouseUp")(f.strip, "RightButton")
    M.LibStub("LibKa0s-Widgets-1.0").ContextMenu = real
    rows[1].onClick()
    assertFalse(NS.IsTestMode())
    assertFalse(NS.Popup.IsShown(), "the sample's popup went with the mode")
    NS.Popup.Hide()
end))

test("testsim_modal_strip: the windows over the cards say test mode, a strip taller, and nothing after it", fresh(function()
    local function each(fn)
        for _, id in ipairs({ "Interactions", "GearWindow", "TalentWindow", "StatsWindow" }) do fn(NS[id], id) end
    end
    NS.ToggleTestMode()
    local sample
    each(function(win, id)
        for _, key in ipairs(keysOf(TD.Root())) do
            if win.Open(key) then break end
        end
        assertTrue(win.IsShown(), id .. " has a sample to show")
        local f = win.Frame()
        assertTrue(f.strip:IsShown() and not f.simStrip:IsShown(), id)
        measured(f)
        win.Open(win.Key())
        assertEqual(f.topOffset, STRIP_H, id)
        if id == "Interactions" then sample = f.tall end
    end)
    NS.ToggleTestMode()
    NS.Interactions.Open(REAL())
    local f = NS.Interactions.Frame()
    assertFalse(f.strip:IsShown())
    assertEqual(f.topOffset, 0)
    assertEqual(f.tall, sample - STRIP_H, "its body keeps its height")
    NS.Interactions.Close()
    each(function(win) unmeasured(win.Frame()) end)
end))

test("testdata_crowd: the crowd is the library's, drawn once, and each caller owns its copy", function()
    local Sim = M.LibStub("LibKa0s-Sim-1.0")
    local real, draws = Sim.SampleCrowd, 0
    local want = real(NS.SAMPLE_CLIENT, 9, 7)
    Sim.SampleCrowd = function(...) draws = draws + 1; return real(...) end
    local ok, a, b = pcall(function() return NS.SampleCrowd(9, 7), NS.SampleCrowd(12, 7) end)
    NS.SampleCrowd(1, TD.SEED)
    Sim.SampleCrowd = real
    assertTrue(ok, a)
    assertEqual(draws, 2, "one draw a seed")
    assertEqual(#a, 9)
    assertEqual(#b, 12)
    for i, row in ipairs(want) do
        for k, v in pairs(row) do assertEqual(a[i][k], v) end
    end
    a[1].name = "changed"
    assertEqual(b[1].name, want[1].name, "another caller's copy")
    assertEqual(NS.SampleCrowd(9, TD.SEED)[1].name, real(NS.SAMPLE_CLIENT, 1, TD.SEED)[1].name, "another seed")
end)

test("testsim_ratings: sample people show every state of the stars, and a group wears its automatic role tags", fresh(function(real)
    NS.ToggleTestMode()
    local by, auto, unrated = {}, 0, 0
    for _, key in ipairs(keysOf(TD.Root())) do
        local n = Store.Rating(key)
        if n then by[n] = (by[n] or 0) + 1 else unrated = unrated + 1 end
        for _, tag in ipairs(Store.Person(key).tags or {}) do if tag.auto then auto = auto + 1 end end
    end
    assertTrue(by[1] ~= nil and by[4] ~= nil and by[5] ~= nil and unrated > 0)
    assertEqual(auto, TD.RAID_LAST - 1)
    -- red under: a sample rating written to the real history
    for _, p in pairs(real.people) do assertTrue(p.rating == nil and p.tags == nil) end
end))

test("testsim_party_full: the sample party summary lists more people than it shows, and one with more tags than a line holds", fresh(function()
    NS.ToggleTestMode()
    local PS = NS.PartySummary
    PS.Reopen()
    local f = PS.Frame()
    -- red under: a sample group that fits, so neither the bar nor the footer's count of the rest is ever seen
    assertEqual(f.footer.left:GetText(), "4 of 9 shown, scroll for more")
    assertTrue(f.list.bar:IsShown())
    local at
    for i, m in ipairs(TD.PartyRun().members) do
        local p = Store.Person(m.key)
        assertTrue(hasGroups(p), i .. ": the group is on their card too")
        if #(p.tags or {}) >= 5 then at = m.key end
    end
    assertTrue(at ~= nil, "someone with many tags")
    f.list.frame:__setGeom(754, 266)   -- four rows of 62 and their gaps
    f.list:Resize()
    local row
    for i, key in ipairs(PS.Keys()) do
        if key == at then
            f.list:SetOffset(math.min(i - 1, 5))
            row = f.list:RowFor(i)
        end
    end
    row.tags.chips[1].text.GetStringWidth = function(fs) return 5 * #fs:GetText() end   -- letters as narrow as they come
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, at)
    local last
    for _, c in ipairs(row.tags.chips) do if c:IsShown() then last = c end end
    -- red under: tags that all fit, so the "+N" is never seen
    assertTrue(tostring(last.text:GetText()):find("^%+%d$") ~= nil, tostring(last.text:GetText()))
    PS.Hide()
end))

test("testsim_words: the sample tags have every tone, and one note is longer than its box", fresh(function()
    NS.ToggleTestMode()
    local tones, longest = {}, 0
    for _, key in ipairs(keysOf(TD.Root())) do
        local p = Store.Person(key)
        for _, t in ipairs(NS.CardData.OwnTags(p)) do tones[t.tone] = true end
        longest = math.max(longest, #(p.note or ""))
    end
    -- red under: no tag in the Bad color, or notes of a few words alone
    for _, tone in ipairs(NS.CardData.TONES) do assertTrue(tones[tone], "a tag that is " .. tone) end
    assertTrue(tones.info, "a role's tag")
    assertTrue(longest > 120 and longest <= 200, "a long note the box can take: " .. longest)
end))

test("testsim_kept: a sample person is marked Always keep and has more reasons than one, and one is not kept", fresh(function(real)
    NS.ToggleTestMode()
    local marked, free = nil, 0
    for _, key in ipairs(keysOf(TD.Root())) do
        if Store.IsKept(key) then marked = key end
        if #NS.StoreKeep.Reasons(Store.Person(key)) == 0 then free = free + 1 end
    end
    assertTrue(marked ~= nil)
    -- red under: a sample lock whose tooltip never shows its list
    assertTrue(#NS.StoreKeep.Reasons(Store.Person(marked)) > 1)
    assertTrue(free > 0, "a card with no lock")
    for _, p in pairs(real.people) do assertEqual(p.kept, nil) end
end))
