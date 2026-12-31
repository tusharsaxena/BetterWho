-- tests/perf_windows.lua: the frame budgets (performance-§13) of every window but the main one, of a person's card,
-- of a simulation's start and of the settings bodies this addon draws itself. Run by tests/perf.lua after the 150k
-- scenarios and judged by the same budget run (tests/_kit/perf_budget.lua). OUTSIDE the green gate, like tests/perf.lua.
--
-- AN INSTANCE OF ITS OWN, so no scenario here changes the state or the figures of the ones in the other two files. Its
-- history is test mode's sample world attached as the real one (never BetterWhoDB), with one sample person filled to
-- the most a history holds: 500 sightings (the top of *Maximum sightings per person*), 50 groups and 50 contacts.
--
-- THE SCENARIOS (each prints one budget: line):
--   popupOpen, interactionsOpen, whereaboutsOpen, gearOpen, talentsOpen, statisticsOpen
--                       the full card and the five windows over the cards: the first open of a session, which builds
--                       the frame, on that person
--   partySummaryOpen    the party summary's first open, forty people (a raid), four rows in view
--   searchBuilderOpen   the search builder's first open over the Search tab
--   cardFirst           a person's card put in the main window's right pane the first time, which builds it
--   cardPerson          another person's card, there and back between the fullest one and a sparse one
--   popupPerson         the same two in an open full card
--   simStart            a simulation's start, each scenario in turn; the dearest is the figure
--   settings*           Capture > Never record with forty zones and Data > History with its tools: the page's first draw,
--                       the click onto the tab (Data has one tab, so its whole body drawn again)
--
-- CEILINGS: bytes and client API calls, the figures measured 2026-12-27 on both client profiles, two runs each: the
-- larger client plus about 2%, bytes rounded up to the next 100 and API calls up; the settings' widgets, a count
-- no run changes, exact. A figure that has to grow moves its row in the same commit, and the commit says why.

local P = {}

-- Re-pinned the same day (feedback 5) for popupOpen, popupPerson, cardFirst, cardPerson and simStart: the item level's
-- color and what it is against yours, the marks and the words about the gear, the guild's members met, the line over
-- Interactions, the lock, and five start searches with ten rows on show. Most of the calls are the skin's GetLocale, one
-- for each color read.

-- popupPerson, cardPerson and simStart re-pinned 2026-12-30 (scan states): the bar of what is not read asks who the
-- target and the focus are, and its box and the words in the blocks read the skin's colors (474, 549 and 290 calls).

-- interactionsOpen, whereaboutsOpen and partySummaryOpen re-pinned 2026-12-27 (feedback 6): a hover frame over each column
-- head, count and header figure, and over the two lines of each summary row, made with the window (990,684, 1,469,644 and
-- 1,966,427 bytes; 1,172, 1,250 and 722 calls).

-- gearOpen and statisticsOpen re-pinned the same day (feedback 6): the gear window has the card's header, a third line and a
-- rank for each slot and starts the count of the slots; both have hover frames over their figures (1,716,283 and
-- 1,178,147 bytes; 1,085 and 921 calls).

-- gearOpen again (feedback 7): the picture's five buttons and its controls (1,805,465 bytes, 1,092 calls).

-- popupOpen, partySummaryOpen, cardFirst and simStart re-pinned 2026-12-31 (save boxes): each note and tag line is built
-- with a Save button and an edge of its own, two boxes in each summary row (2,551,197, 2,542,792, 2,580,432 and 950,689
-- bytes; 1,372, 914, 1,443 and 298 calls). Once, with the window: popupPerson and cardPerson kept their ceilings.

-- popupOpen, popupPerson, cardFirst, cardPerson and simStart re-pinned 2026-12-31 (test data): the sample people wear more
-- tags, four more chips on the two cards measured, each with its colors (2,607,893, 665,234, 2,637,056, 766,260 and 951,201 bytes;
-- 1,419, 494, 1,490, 573 and 306 calls). The code they measure did not change.

P.CEILINGS = {
    popupOpen           = { bytes = 2660100, api = 1448 },
    interactionsOpen    = { bytes = 1010500, api = 1196 },
    whereaboutsOpen     = { bytes = 1499100, api = 1275 },
    gearOpen            = { bytes = 1842000, api = 1114 },
    talentsOpen         = { bytes = 3043100, api = 1672 },
    statisticsOpen      = { bytes = 1201800, api = 940 },
    popupPerson         = { bytes = 701400, api = 504 },
    partySummaryOpen    = { bytes = 2593700, api = 933 },
    searchBuilderOpen   = { bytes = 750200, api = 326 },
    cardFirst           = { bytes = 2689800, api = 1520 },
    cardPerson          = { bytes = 807200, api = 585 },
    simStart            = { bytes = 1002700, api = 313 },
    settingsCaptureOpen = { bytes = 192500, api = 8, widgets = 10 },
    settingsZonesTab    = { bytes = 1221300, api = 2, widgets = 126 },
    settingsZonesRedraw = { bytes = 1308900, api = 2, widgets = 126 },
    -- 26 widgets more since Never delete's rows and headings (feedback round 5, task K); its open also takes the first
    -- slice of the count of who is kept, whose api calls are the slice's clock
    -- Both re-pinned 2026-12-31 (settings review D-8): the note under Stored history is a schema row, so the library gives it
    -- a line of its own, one widget more than the text the page drew itself (488,300 and 426,609 bytes).
    settingsDataOpen    = { bytes = 498100, api = 80, widgets = 46 },
    settingsDataRedraw  = { bytes = 435200, api = 3, widgets = 44 },
}

local ZONES, RAID, FILL = 40, 40, { sightings = 500, groups = 50, contacts = 50 }
local VIEW = 400   -- a list's height
local DAY = 86400

-- ── the world ───────────────────────────────────────────────────────────────────────────────

-- An enabled instance on a mock of its own, its client calls counted.
local function instance(ctx)
    local m, NS = ctx.buildMocks(), {}
    _G.BetterWhoDB, _G.BetterWhoPerfDB = nil, nil
    ctx.Loader.loadAll(ctx.Loader.libKa0sFiles(), NS, m)
    ctx.Loader.loadAll(ctx.Loader.tocFiles("BetterWho.toc"), NS, m)
    NS.addon:OnInitialize()
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    NS.addon:CancelAllTimers()
    return NS, m
end

-- The mock lays nothing out, so a list would have no height and draw no row: give every list this instance makes a
-- viewport VIEW tall, about what a window has on screen. Answers the lists, newest last.
local function layLists(NS)
    local lists, make = {}, NS.Widgets.VirtualList
    NS.Widgets.VirtualList = function(...)
        local list = make(...)
        list.frame:__setGeom(700, VIEW)
        list:Resize()
        lists[#lists + 1] = list
        return list
    end
    return lists
end

-- `NS`'s sample people as its history, and their keys in order.
local function attachWorld(NS)
    local root, keys = NS.TestData.Build(os.time()), {}
    NS.Store.Attach(root)
    for key in pairs(root.people) do keys[#keys + 1] = key end
    table.sort(keys)
    return keys
end

-- The first of `keys` every window over the cards has something to show about.
local function fullest(NS, keys)
    for _, key in ipairs(keys) do
        if NS.CardData.Statistics(key) and NS.Talents.For(key) then return key end
    end
    error("no sample person has statistics and talents")
end

-- The person `key` filled to the most a history holds (FILL), each entry in a place of its own.
local function fill(NS, key, now)
    local p, Store = NS.Store.Person(key), NS.Store
    local who = { name = p.name, realm = p.realm, class = p.class, level = p.level }
    NS.SetByPath("global.retention.perPerson", FILL.sightings)
    local start = now - 20 * DAY
    for i = 1, FILL.sightings do
        Store.Record{ name = p.name, realm = p.realm, class = p.class, level = p.level, zone = "Zone " .. i % 60,
            subzone = "Sub " .. i % 90, source = "target", t = start + i * 3000 }
    end
    for i = 1, FILL.groups do
        local t = start + i * 7200
        Store.OpenGroup(who, t, { zone = "Zone " .. i })
        Store.CloseGroup(key, t + 1800)
        Store.AddContact(who, { t = t + 60, kind = i % 2 == 0 and "whisper" or "invite", zone = "Zone " .. i })
    end
end

-- A run of `n` people, as modules/PartyRun.lua hands one over.
local function raid(keys, n, now)
    local members = {}
    for i = 1, n do members[i] = { key = keys[i], joined = now - 7200 } end
    return { start = now - 7200, stop = now, kind = "raid", place = "Sample Spire", members = members }
end

-- ── the scenarios ───────────────────────────────────────────────────────────────────────────

local function windows(w)
    local NS, key = w.NS, w.key
    w.check("open", "popupOpen", function() assert(NS.Popup.Show(key)) end)
    for _, d in ipairs({ { "interactionsOpen", NS.Interactions }, { "whereaboutsOpen", NS.Whereabouts },
        { "gearOpen", NS.GearWindow }, { "talentsOpen", NS.TalentWindow }, { "statisticsOpen", NS.StatsWindow } }) do
        w.check("open", d[1], function() assert(d[2].Open(key, NS.Popup)) end)
        local list = d[2].Frame().list
        assert(not list or list:RowFor(10), d[1] .. " filled its rows")
    end
    NS.Modal.Close()
    local turn = 0
    w.check("transition", "popupPerson", function()
        turn = turn + 1
        assert(NS.Popup.Show(turn % 2 == 1 and w.sparse or key))
    end, { iters = 20 })
    NS.Popup.Hide()
    w.check("open", "partySummaryOpen", function() assert(NS.PartySummary.Open(raid(w.keys, RAID, w.now))) end)
    assert(NS.PartySummary.Frame().list:RowFor(4), "partySummaryOpen filled its rows")
    NS.PartySummary.Hide()
end

local function mainWindow(w)
    local NS = w.NS
    assert(NS.MainWindow.Open("search"))
    w.check("open", "searchBuilderOpen", function() assert(NS.SearchBuilder.Open({ spec = "10-20" })) end)
    NS.SearchBuilder.Close()
    w.check("frame", "cardFirst", function() assert(NS.MainWindow.ShowCard(w.key)) end)
    local turn = 0
    w.check("transition", "cardPerson", function()
        turn = turn + 1
        assert(NS.MainWindow.ShowCard(turn % 2 == 1 and w.sparse or w.key))
    end, { iters = 20 })
end

-- The main window stays shown: a start repaints it over the session's own history.
local function simulation(w)
    local NS, turn = w.NS, 0
    local names = NS.SimHost.SCENARIOS.names
    local function stop()
        if NS.Sim:IsActive() then NS.Sim:Stop() end
    end
    w.check("transition", "simStart", function()
        turn = turn + 1
        assert(NS.Sim:Start({ scenario = names[(turn - 1) % #names + 1] }))
    end, { iters = 2 * #names, setup = stop })
    stop()
    NS.Sim:HidePanel()
    NS.Window.Hide()
end

-- The page `key` drawn the first time, as the settings window shows it.
local function drawPage(NS, key)
    local ctx = NS.Helpers.__panelFor(key)
    ctx.panel:Show()
    ctx.panel:__fire("OnShow")
    return ctx
end

local function tabButton(ctx, at) return ctx.__tabLayout.buttons[at] end

local function settings(w)
    local NS, ctx = w.NS, nil
    local gui, widgets = NS.Helpers.AceGUI, 0
    local create = gui.Create
    gui.Create = function(...)
        widgets = widgets + 1
        return create(...)
    end
    local function draw(kind, name, fn, iters)
        w.check(kind, name, fn, { iters = iters, counters = { widgets = function() return widgets end } })
    end
    for i = 1, ZONES do assert(NS.PageRows.AddZone("Sample Zone " .. i)) end
    draw("open", "settingsCaptureOpen", function() ctx = drawPage(NS, "capture") end)
    draw("transition", "settingsZonesTab", function() tabButton(ctx, 2):__fire("OnClick") end)
    assert(ctx.activeTab == NS.PageRows.ZONES_TAB, "the zone list is the tab shown")
    draw("transition", "settingsZonesRedraw", function() NS.Helpers.RefreshPanel(ctx, true) end, 10)
    draw("open", "settingsDataOpen", function() ctx = drawPage(NS, "data") end)
    draw("transition", "settingsDataRedraw", function() NS.Helpers.RefreshPanel(ctx, true) end, 10)
end

--- Run every scenario. `ctx`: { B, PB, Loader, buildMocks, settle = tests/perf_bigdata.lua's P.Settle }.
function P.Run(ctx)
    local NS, m = instance(ctx)
    local api = ctx.PB.countCalls(m)
    local keys, now = attachWorld(NS), os.time()
    local w = { NS = NS, m = m, keys = keys, key = fullest(NS, keys), now = now }
    fill(NS, w.key, now)
    w.lists = layLists(NS)
    w.sparse = keys[1] ~= w.key and keys[1] or keys[2]
    function w.check(kind, name, fn, spec)
        spec = spec or {}
        spec.counters, spec.ceilings = spec.counters or {}, P.CEILINGS[name]
        spec.counters.api = api.count
        local setup = spec.setup
        spec.setup = function()
            if setup then setup() end
            ctx.settle()
        end
        ctx.B:check(kind, name, fn, spec)
    end
    windows(w)
    mainWindow(w)
    simulation(w)
    settings(w)
end

return P
