-- tests/test_scanbar.lua: modules/ScanBar.lua, the bar on both cards that says what was not read: its Rescan, how it
-- keeps up with the range and the reads while a card is open, and that its timer runs only while there is such a bar.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, CD, Popup, SB = NS.Store, NS.CardData, NS.Popup, NS.ScanBar
local NOW = os.time({ year = 2026, month = 12, day = 24, hour = 12 })
local ME = { name = "Dae'gun", realm = "Argent Dawn", guid = "Player-1-0A" }
local SWORD = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r"

local world   -- what the client answers: { near, fight, reading, statistics }

-- The clock stands at NOW: the stand-up arms the prune, which would drop what NOW dates once NOW is old.
local function fresh(fn)
    return function()
        local before, realNow, C, clock = Store.Attach({}), CD.now, NS.Compat, M.time
        M.time = function(t) if t then return os.time(t) end return NOW end
        CD.now = function() return NOW end
        NS.addon:CancelAllTimers()
        NS.StandDown()
        NS.StandUp()
        world = { near = false }
        local real = { C.InInspectRange, C.InCombatLockdown, C.CanInspect, C.HasStatistics, NS.Inspect.IsReading,
            NS.InspectStats.IsAsked, NS.Inspect.Request, NS.Print, NS.Card.UnitFor }
        world.asked = 0
        C.InInspectRange = function() world.asked = world.asked + 1 return world.near end
        C.InCombatLockdown = function() return world.fight == true end
        C.CanInspect = function() return true end
        C.HasStatistics = function() return true end
        NS.Inspect.IsReading = function() return world.reading == true end
        NS.InspectStats.IsAsked = function() return world.statistics == true end
        NS.Inspect.Request = function() world.requests = (world.requests or 0) + 1 return "queued" end
        NS.Print = function() end
        local ok, err = pcall(fn)
        C.InInspectRange, C.InCombatLockdown, C.CanInspect, C.HasStatistics, NS.Inspect.IsReading, NS.InspectStats.IsAsked,
            NS.Inspect.Request, NS.Print, NS.Card.UnitFor = unpack(real, 1, 9)
        M.__units.target, M.__context.faction = nil, nil
        Popup.Hide()
        NS.Window.Hide()
        NS.MainWindow.ClearCard()
        NS.addon:CancelAllTimers()
        CD.now, M.time = realNow, clock
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function target(over)
    M.__units.target = { name = ME.name, realm = ME.realm, guid = ME.guid, level = 60, class = "Warrior", classToken = "WARRIOR",
        race = "Orc" }
    for k, v in pairs(over or {}) do M.__units.target[k] = v end
end

local function seen(over)
    local s = { name = ME.name, realm = ME.realm, guid = ME.guid, level = 60, race = "Orc", class = "WARRIOR", zone = "Orgrimmar",
        source = "who", t = NOW - 86400 }
    for k, v in pairs(over or {}) do s[k] = v end
    Store.Record(s)
    return Store.Key(ME.name, ME.realm)
end

local function gearOnly()
    Store.SetInspect(ME, { t = NOW, ilvl = 61, items = { [16] = SWORD }, slots = { [16] = "item" } })
end

-- Read in full.
local function whole()
    local slots = {}
    for _, s in ipairs(NS.Inspect.GEAR_SLOTS) do slots[s] = s == 16 and "item" or "empty" end
    Store.SetInspect(ME, { t = NOW, ilvl = 61, items = { [16] = SWORD }, slots = slots, unspent = true, pvp = { kills = 0 } })
    Store.SetStatistics(ME, { t = NOW, values = { [98] = 5 } })
end

local function bar() return Popup.Frame().scan end
local function second() M.__fireTimers() end

test("scanbar_reach: the button comes with the player in range and goes with them, and nothing is painted without a change", fresh(function()
    local key = seen()
    gearOnly()
    target()
    Popup.Show(key)
    assertEqual(bar().title:GetText(), "Scan incomplete")
    assertFalse(bar().button:IsShown())
    assertTrue(bar().text:GetText():find("Target them up close to rescan.", 1, true) ~= nil)
    second()
    local paints = Popup.__paints
    second()
    second()
    -- red under: the card painted again every second
    assertEqual(Popup.__paints, paints)
    world.near = true
    second()
    assertTrue(bar().button:IsShown())
    assertEqual(Popup.__paints, paints + 1)
    assertEqual(bar().text:GetText():find("Target them", 1, true), nil)
    world.near = false
    second()
    assertFalse(bar().button:IsShown())
    M.__units.target = nil
    second()
    assertFalse(bar().button:IsShown())
end))

test("scanbar_rescan: the button runs the card's Rescan, and the bar says scanning at once and what is missing after", fresh(function()
    local key = seen()
    gearOnly()
    target()
    world.near = true
    Popup.Show(key)
    world.requests = 0
    NS.Inspect.Request = function() world.requests, world.reading = world.requests + 1, true return "queued" end
    bar().button:__fire("OnClick", "LeftButton")
    assertEqual(world.requests, 1)
    -- red under: a second before the click shows
    assertEqual(bar().title:GetText(), "Scanning…")
    assertFalse(bar().button:IsShown())
    world.reading, world.statistics = false, true
    second()
    assertEqual(bar().text:GetText(), "Reading professions, statistics, PvE")
    world.statistics = false
    second()
    assertEqual(bar().title:GetText(), "Scan incomplete", "it ended with nothing: the button is back")
    assertTrue(bar().button:IsShown())
    assertEqual(world.requests, 1, "a look never asks for an inspect")
    whole()
    assertFalse(bar():IsShown())
    assertFalse(Popup.Frame().sections.talents.link:IsShown())
end))

test("scanbar_timer: it runs only while a bar is on the screen, and the stand-down ends it", fresh(function()
    local key = seen()
    assertFalse(SB.IsWatching())
    Popup.Show(key)
    assertTrue(SB.IsWatching())
    Popup.Hide()
    second()
    -- red under: a timer for a closed card
    assertFalse(SB.IsWatching())
    Popup.Show(key)
    assertTrue(SB.IsWatching())
    whole()
    second()
    assertFalse(SB.IsWatching(), "nothing missing")
    Store.Attach({})
    seen()
    Popup.Show(key)
    assertTrue(SB.IsWatching())
    NS.StandDown()
    assertFalse(SB.IsWatching())
    NS.StandUp()
end))

test("scanbar_combat: a fight asks for no range and offers no button, and says when there is one again", fresh(function()
    local key = seen()
    gearOnly()
    target()
    world.near = true
    Popup.Show(key)
    world.fight = true
    second()
    assertFalse(bar().button:IsShown())
    assertTrue(bar().text:GetText():find("You can rescan them after the fight.", 1, true) ~= nil)
    world.asked = 0
    second()
    -- red under: a protected call every second of a fight
    assertEqual(world.asked, 0)
    world.fight = false
    second()
    assertTrue(bar().button:IsShown())
end))

test("scanbar_otherside: no button and no promise for the other faction, in sight or on record", fresh(function()
    M.__context.faction = "Alliance"
    local key = seen({ faction = "Horde" })
    local real = NS.Capture.IsOtherSidePlayer
    NS.Capture.IsOtherSidePlayer = function(p) return p.faction == "Horde" end
    local ok, err = pcall(function()
        Popup.Show(key)
        assertFalse(bar().button:IsShown())
        assertTrue(bar().text:GetText():find("Players of the other faction cannot be inspected.", 1, true) ~= nil, bar().text:GetText())
    end)
    NS.Capture.IsOtherSidePlayer = real
    if not ok then error(err, 0) end
end))

test("scanbar_mouse: a player under the mouse alone is not in reach, for the button is somewhere else", fresh(function()
    local key = seen()
    gearOnly()
    world.near = true
    NS.Card.UnitFor = function(_, lasting) return not lasting and "mouseover" or nil end
    Popup.Show(key)
    assertFalse(bar().button:IsShown())
end))

test("scanbar_own: your own card can always be scanned again, whatever the statistics setting", fresh(function()
    local key, saved = NS.Self.Key(), NS.db.profile.capture.statistics
    local real = NS.Self.IsReading
    NS.Self.IsReading = function() return world.reading == true end
    NS.db.profile.capture.statistics = false
    local ok, err = pcall(function()
        world.fight = true
        Popup.Show(key)
        assertEqual(table.concat(bar().scan.missing, ","), "gear,talents,professions,statistics,pve,pvp")
        assertTrue(bar().button:IsShown())
        world.reading = true
        second()
        assertEqual(bar().title:GetText(), "Scanning…")
    end)
    NS.Self.IsReading, NS.db.profile.capture.statistics = real, saved
    if not ok then error(err, 0) end
end))

test("scanbar_guest: someone shown and not kept has their bar while the card is open", fresh(function()
    local key = Store.Key(ME.name, ME.realm)
    target()
    world.near = true
    Popup.Show(key)
    local f = Popup.Frame()
    assertTrue(bar():IsShown() and bar().button:IsShown(), "a stranger")
    assertFalse(f.sections.talents:IsShown())
    Store.ShowInspect({ name = ME.name, realm = ME.realm, guid = ME.guid, level = 60, class = "WARRIOR" },
        { t = NOW, ilvl = 61, items = { [16] = SWORD }, slots = { [16] = "item" } })
    Popup.Show(key)
    assertTrue(bar():IsShown())
end))

test("scanbar_window: the card in the window has the same bar and keeps up by itself", fresh(function()
    local key = seen()
    gearOnly()
    target()
    NS.MainWindow.ShowCard(key)
    local card = NS.Window.Frame().cardHost.card
    assertEqual(card.scan.title:GetText(), "Scan incomplete")
    assertFalse(card.scan.button:IsShown())
    assertEqual(card.sections.talents.none:GetText(), "Not scanned yet")
    assertFalse(card.sections.whereabouts.none ~= nil and card.sections.whereabouts.none:IsShown())
    world.near = true
    second()
    assertTrue(card.scan.button:IsShown())
    whole()
    assertFalse(card.scan:IsShown())
    assertEqual(card.sections.talents.none:GetText(), "No talent points spent")
end))

test("scanbar_color: the words not read yet are in the skin's warning tone, the read ones muted", fresh(function()
    local key, tokens = seen(), {}
    Popup.Show(key)
    local none = Popup.Frame().sections.talents.none
    local real = NS.Skin.Text
    NS.Skin.Text = function(fs, token, ...) if fs == none then tokens[#tokens + 1] = token end return real(fs, token, ...) end
    local ok, err = pcall(whole)
    NS.Skin.Text = real
    if not ok then error(err, 0) end
    assertEqual(tokens[#tokens], "text.muted")
end))
