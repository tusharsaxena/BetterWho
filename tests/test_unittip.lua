-- tests/test_unittip.lua: modules/UnitTip.lua, the block under the game's unit tooltip (BetterWho#5), and its
-- client reads in core/CompatTooltip.lua. The tooltip is a stand-in whose lines are named globals, as the client's.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, UnitTip = NS.Store, NS.UnitTip
local T0 = 1800000000
local MIN, HOUR, DAY = 60, 3600, 86400
local GUID = "Player-1-0A"
local KEY = Store.Key("Sefa", "Argent Dawn")

-- A tooltip of the client's shape: lines on named font strings, scripts hooked, a clear that fires them.
local function newTip(name)
    local tip = { lines = {}, scripts = {}, shown = true, adds = 0 }
    local function put(left, right)
        tip.adds = tip.adds + 1
        tip.lines[#tip.lines + 1] = { left, right }
        M[name .. "TextLeft" .. #tip.lines] = M.CreateFrame("Frame"):CreateFontString()
    end
    function tip.AddLine(_, left) put(left) end
    function tip.AddDoubleLine(_, left, right) put(left, right) end
    function tip.NumLines() return #tip.lines end
    function tip.GetName() return name end
    function tip.IsShown() return tip.shown end
    function tip.IsForbidden() return tip.forbidden == true end
    function tip.CreateTexture() return M.CreateFrame("Frame"):CreateTexture() end
    function tip.GetUnit() return nil, tip.unit end
    function tip.HasScript(_, s) return s ~= "OnTooltipSetUnit" or tip.unitScript == true end
    function tip.HookScript(_, s, fn)
        tip.scripts[s] = tip.scripts[s] or {}
        table.insert(tip.scripts[s], fn)
    end
    function tip.fire(s, ...) for _, fn in ipairs(tip.scripts[s] or {}) do fn(tip, ...) end end
    function tip.clear()
        tip.fire("OnTooltipCleared")
        tip.lines = {}
    end
    return tip
end

-- One hover: the client clears the tooltip and fills it. Answers the block's lines as "left|right".
local function hover(tip, data)
    tip.clear()
    UnitTip.OnUnit(tip, data or { guid = GUID })
    local out = {}
    for i, l in ipairs(tip.lines) do
        local text = l[1] .. (l[2] and "|" .. l[2] or "")
        out[i] = text:gsub("|cff%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "*")
    end
    return table.concat(out, "\n")
end

local function sighting(t, zone, over)
    local s = { name = "Sefa", realm = "Argent Dawn", guid = GUID, class = "WARRIOR", level = 60, zone = zone,
        source = "target", t = t }
    for k, v in pairs(over or {}) do s[k] = v end
    Store.Record(s)
end

-- Each case: an empty history, the clock at T0, the default settings, a fresh GameTooltip; all put back after.
local function fresh(fn)
    return function()
        local before, realNow, realTip = Store.Attach({}), NS.CardData.now, M.GameTooltip
        local cfg, was = NS.db.profile.tooltip, {}
        for k, v in pairs(cfg) do was[k] = v end
        NS.CardData.now = function() return T0 end
        M.GameTooltip = newTip("BWFakeTip")
        UnitTip.ApplySettings()
        local ok, err = pcall(fn, M.GameTooltip, cfg)
        for k, v in pairs(was) do cfg[k] = v end
        for k in pairs(M.__units) do M.__units[k] = nil end
        NS.CardData.now, M.GameTooltip = realNow, realTip
        M.TooltipDataProcessor, M.IsShiftKeyDown = nil, nil
        Store.Attach(before)
        UnitTip.ApplySettings()
        if not ok then error(err, 0) end
    end
end

test("unittip_known: every line in the mockup's order, under a spacer", fresh(function(tip)
    sighting(T0 - 2 * HOUR, "Azshara")
    sighting(T0, "Durotar")
    Store.SetRating(KEY, 4)
    Store.AddRoleTag(KEY, "TANK")
    Store.AddTag(KEY, "Friendly", "good")
    Store.SetNote(KEY, "Knows every pull.\nWaits for mana.")
    local who = { name = "Sefa", realm = "Argent Dawn", guid = GUID }
    Store.OpenGroup(who, T0 - 3 * DAY - HOUR, { zone = "Durotar", instance = "The Deadmines" })
    Store.CloseGroup(KEY, T0 - 3 * DAY)
    Store.SetInspect({ name = "Sefa", realm = "Argent Dawn", guid = GUID, class = "WARRIOR" }, { t = T0 - 2 * DAY,
        ilvl = 61.4, items = {}, trees = { { name = "Arms", points = 5 }, { name = "Fury", points = 5 },
            { name = "Protection", points = 41 } } })
    local headline = NS.Talents.For(KEY).headline
    local seen = Store.SeenCount(KEY)
    -- red under: a line out of order, the present sighting read as the last, a second line of the note
    assertEqual(hover(tip), table.concat({ " ", "Better Who|*****", "Tank, Friendly", "“Knows every pull.”",
        "Grouped 1×|The Deadmines, 3 d ago", "Last seen|Azshara, 2 h ago · " .. seen .. "×",
        "Item level 61|" .. headline .. " · 2 d ago" }, "\n"))
end))

test("unittip_now: someone seen only in this encounter gets no block, a rating or a note makes one", fresh(function(tip)
    sighting(T0 - 2 * MIN, "Durotar")
    -- red under: "Last seen now", from the sighting the pointer itself just made
    assertEqual(hover(tip), "")
    Store.AddRoleTag(KEY, "HEALER")
    assertEqual(hover(tip), "", "a role tag alone makes nobody known")
    Store.SetRating(KEY, 2)
    assertEqual(hover(tip), " \nBetter Who|*****\nHealer")
end))

test("unittip_encounter: in a group, last seen is from before the group began; pruned sightings leave the line out", fresh(function(tip, cfg)
    cfg.groups = false
    sighting(T0 - 4 * DAY, "Westfall")
    sighting(T0 - 2 * HOUR, "Durotar")
    Store.OpenGroup({ name = "Sefa", realm = "Argent Dawn", guid = GUID }, T0 - 2 * HOUR, { zone = "Durotar" })
    sighting(T0 - HOUR, "Ashenvale")
    sighting(T0, "Ashenvale")
    -- red under: an hour into a run, a groupmate "last seen" an hour ago
    assertTrue(hover(tip):find("Last seen|Westfall, 4 d ago", 1, true) ~= nil, hover(tip))
    Store.Attach({})
    sighting(T0 - 90 * DAY, "Westfall")
    sighting(T0, "Durotar")
    Store.Prune(T0, nil)
    UnitTip.ApplySettings()
    assertEqual(hover(tip), "", "the only older sighting was pruned")
end))

test("unittip_switches: each line has its switch, and with nothing left there is no header", fresh(function(tip, cfg)
    sighting(T0 - 2 * DAY, "Durotar")
    Store.SetRating(KEY, 5)
    Store.SetNote(KEY, "Good")
    cfg.rating, cfg.note = false, false
    UnitTip.ApplySettings()
    assertEqual(hover(tip), " \nBetter Who\nLast seen|Durotar, 2 d ago · 1×")
    cfg.seen = false
    UnitTip.ApplySettings()
    -- red under: a lone header under every known player
    assertEqual(hover(tip), "")
    cfg.rating = true
    UnitTip.ApplySettings()
    assertEqual(hover(tip), " \nBetter Who|*****")
    cfg.enabled = false
    assertEqual(hover(tip), "")
end))

test("unittip_note_cut: a long note is cut by letters, never inside one", fresh(function(tip)
    sighting(T0, "Durotar")
    Store.SetNote(KEY, ("é"):rep(UnitTip.NOTE_MAX + 5))
    -- red under: a cut by bytes, half a letter at the end
    assertTrue(hover(tip):find("“" .. ("é"):rep(UnitTip.NOTE_MAX) .. "…”", 1, true) ~= nil)
end))

test("unittip_combat: combat shows it unless its switch is off", fresh(function(tip, cfg)
    sighting(T0 - 2 * DAY, "Durotar")
    local real = M.InCombatLockdown
    M.InCombatLockdown = function() return true end
    local on = hover(tip)
    cfg.combat = false
    local off = hover(tip)
    M.InCombatLockdown = real
    assertTrue(on ~= "")
    assertEqual(off, "")
end))

test("unittip_who: secrets, creatures, the player and another character of the name get no block", fresh(function(tip)
    sighting(T0 - 2 * DAY, "Durotar")
    assertTrue(hover(tip) ~= "")
    assertEqual(hover(tip, { guid = "Creature-0-1-2-3-4-5" }), "")
    assertEqual(hover(tip, { guid = M.__playerGUID }), "")
    M.__units.mouseover = { name = "Sefa", realm = "Argent Dawn", guid = "Player-1-0B" }
    -- red under: the old character's note under a stranger who took the name
    assertEqual(hover(tip, { guid = "Player-1-0B" }), "")
    M.__units.mouseover = { name = "Sefa", realm = "Argent Dawn", player = false }
    assertEqual(hover(tip, {}), "")
    tip.forbidden = true
    assertEqual(hover(tip), "")
end))

test("unittip_secret: an unreadable name and GUID is no block and no error, a name that may be read is enough", fresh(function(tip)
    sighting(T0 - 2 * DAY, "Durotar")
    local undoValue, undoType = T.kit.installSecretValue(M), T.kit.installSecretType(M)
    local ok, err = pcall(function()
        local refused = UnitTip.Counters().refused
        M.__units.mouseover = { name = T.secret("Sefa"), guid = T.secret(GUID) }
        assertEqual(hover(tip, { guid = T.secret(GUID) }), "")
        assertEqual(UnitTip.Counters().refused, refused + 1)
        M.__units.mouseover.player = T.secret(true)
        assertEqual(hover(tip, { guid = T.secret(GUID) }), "")
        assertEqual(UnitTip.Counters().refused, refused + 2, "a secret player flag")
        tip.unit = T.secret("party1")
        assertEqual(hover(tip, T.secret({})), "")
        M.__units.mouseover = { name = "Sefa", realm = "Argent Dawn", guid = T.secret(GUID) }
        assertTrue(hover(tip, { guid = T.secret(GUID) }) ~= "", "a name that may be read is enough")
        M.__units.mouseover, M.__units.party1, tip.unit = nil, { name = "Sefa", realm = "Argent Dawn", guid = GUID }, "party1"
        assertTrue(hover(tip, {}) ~= "", "the tooltip's own unit")
    end)
    undoType()
    undoValue()
    if not ok then error(err, 0) end
end))

test("unittip_name: someone known from /who alone is found by name", fresh(function(tip)
    sighting(T0 - 2 * DAY, "Durotar", { guid = false, source = "who" })
    assertEqual(Store.Person(KEY).guid, nil)
    M.__units.mouseover = { name = "Sefa", realm = "Argent Dawn", guid = GUID }
    -- red under: a lookup by GUID alone, which a /who row does not give
    assertTrue(hover(tip) ~= "")
end))

test("unittip_kept: a repeat hover reads no history; a change, the settings and a minute make the lines again", fresh(function(tip)
    sighting(T0 - 2 * DAY, "Durotar")
    local real, reads = Store.SeenCount, 0
    Store.SeenCount = function(...) reads = reads + 1 return real(...) end
    local ok, err = pcall(function()
        for _ = 1, 5 do assertTrue(hover(tip) ~= "") end
        -- red under: lines made again at every fill, five times a second
        assertEqual(reads, 1)
        Store.SetNote(KEY, "Good")
        assertTrue(hover(tip):find("Good", 1, true) ~= nil, "a change is seen at once")
        assertEqual(reads, 2)
        UnitTip.ApplySettings()
        hover(tip)
        assertEqual(reads, 3)
        NS.CardData.now = function() return T0 + UnitTip.CACHE_S end
        hover(tip)
        assertEqual(reads, 4)
        NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, nil)
        hover(tip)
        assertEqual(reads, 5)
    end)
    Store.SeenCount = real
    if not ok then error(err, 0) end
end))

test("unittip_once: a second fill call without a clear adds nothing, and nothing is written", fresh(function(tip)
    sighting(T0 - 2 * DAY, "Durotar")
    M.__resetSvWrites()
    local text = hover(tip)
    local adds = tip.adds
    -- red under: two blocks when a client calls twice for one fill
    assertFalse(UnitTip.OnUnit(tip, { guid = GUID }))
    assertEqual(tip.adds, adds)
    assertTrue(text ~= "")
    assertEqual(Store.SeenCount(KEY), 1)
    assertEqual(#M.__svWrites(), 0)
end))

test("unittip_modifier: the key it waits for, and a press or release fills the tooltip again", fresh(function(tip, cfg)
    sighting(T0 - 2 * DAY, "Durotar")
    M.__units.mouseover = { name = "Sefa", realm = "Argent Dawn", guid = GUID }
    local down, asked = false, 0
    M.IsShiftKeyDown = function() return down end
    tip.RefreshData = function() asked = asked + 1 end
    local function press(key) NS.addon:OnTipModifier("MODIFIER_STATE_CHANGED", key, 1) end
    press("LSHIFT")
    assertEqual(asked, 0, "no key is waited for")
    cfg.modifier = "shift"
    assertEqual(hover(tip), "")
    down = true
    assertTrue(hover(tip) ~= "")
    press("RSHIFT")
    assertEqual(asked, 1)
    press("LCTRL")
    assertEqual(asked, 1, "another key")
    M.__units.mouseover.guid = "Player-1-0C"
    M.__units.mouseover.name = "Nobody"
    press("LSHIFT")
    -- red under: every stranger's tooltip filled again at each key press
    assertEqual(asked, 1)
    tip.shown = false
    press("LSHIFT")
    assertEqual(asked, 1)
end))

test("unittip_hook: a post call where the client has them, else the script, never both, only GameTooltip", function()
    local function boot(postCalls, script)
        local calls, tip = {}, nil
        local iNS = T.enableAddon({ mock = function(m)
            tip = newTip("BWHookTip")
            tip.unitScript = script
            m.GameTooltip = tip
            m.Enum = m.Enum or {}
            m.Enum.TooltipDataType = { Unit = 2 }
            m.TooltipDataProcessor = postCalls and { AddTooltipPostCall = function(kind, fn)
                calls[#calls + 1] = { kind, fn }
            end } or nil
        end })
        return iNS, calls, tip
    end
    local iNS, calls, tip = boot(true, true)
    assertEqual(iNS.UnitTip.Counters().hook, "postcall")
    assertEqual(calls[1][1], 2)
    -- red under: both ways hooked, two blocks
    assertEqual(tip.scripts.OnTooltipSetUnit, nil)
    iNS.Store.Record({ name = "Sefa", realm = "Argent Dawn", guid = GUID, zone = "Durotar", source = "who", t = os.time() - DAY })
    calls[1][2](newTip("BWOtherTip"), { guid = GUID })
    assertEqual(iNS.UnitTip.Counters().drawn, 0, "another addon's tooltip is left alone")
    calls[1][2](tip, { guid = GUID })
    assertEqual(iNS.UnitTip.Counters().drawn, 1)
    tip.clear()
    iNS.SetByPath("enabled", false)
    calls[1][2](tip, { guid = GUID })
    assertEqual(#tip.lines, 0, "a stood-down addon adds nothing")
    iNS.SetByPath("enabled", true)
    calls[1][2](tip, { guid = GUID })
    assertTrue(#tip.lines > 0, "back with the addon")
    assertEqual(#calls, 1)

    iNS, calls, tip = boot(false, true)
    assertEqual(iNS.UnitTip.Counters().hook, "script")
    iNS.SetByPath("enabled", false)
    iNS.SetByPath("enabled", true)
    assertEqual(#tip.scripts.OnTooltipSetUnit, 1, "hooked once")
    assertEqual(#calls, 0)
    iNS = boot(false, false)
    assertEqual(iNS.UnitTip.Counters().hook, "none")
end)

test("unittip_no_library: without LibKa0s-TooltipBlock-1.0 there is no block and no error", function()
    local iNS, m = T.newAddon()
    m.__libs["LibKa0s-TooltipBlock-1.0"] = nil
    assertEqual(m.LibStub("LibKa0s-TooltipBlock-1.0", true), nil)
    iNS.UnitTip = nil
    T.Loader.loadAll({ "modules/UnitTip.lua" }, iNS, m)
    iNS.addon:OnInitialize()
    iNS.UnitTip.Install()
    assertFalse(iNS.UnitTip.OnUnit(newTip("BWBareTip"), { guid = GUID }))
    iNS.addon:OnTipModifier("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    assertEqual(iNS.UnitTip.Counters().hook, "none")
end)

test("unittip_raiderio: Raider.IO's score on Retail, where that addon answers", fresh(function(tip)
    sighting(T0 - 2 * DAY, "Durotar")
    local real = M.RaiderIO
    M.RaiderIO = { GetProfile = function() return { mythicKeystoneProfile = { currentScore = 2431 } } end }
    local text = hover(tip)
    M.RaiderIO = real
    assertEqual(text:find("Raider.IO|2431", 1, true) ~= nil, not T.forever)
end))

test("unittip_perf: the block's fill is noted while a capture is on", fresh(function(tip)
    sighting(T0 - 2 * DAY, "Durotar")
    local P, seen = NS.Perf, 0
    local real = P.Note
    P.Note = function(key) if key == "unitTip" then seen = seen + 1 end end
    hover(tip)
    assertEqual(seen, 0)
    P.on = true
    hover(tip)
    P.on, P.Note = false, real
    -- red under: a bucket declared and never reached
    assertEqual(seen, 1)
end))

test("unittip_sim: the group scenario ends on a sample tooltip with the block, gone with the session", function()
    Store.Attach(nil)
    local realCreate, sample, last = M.CreateFrame, nil, nil
    local ok, err = pcall(function()
        M.CreateFrame = function(kind, ...)
            local f = realCreate(kind, ...)
            if kind == "GameTooltip" then sample = f end
            return f
        end
        assertTrue(NS.Sim:Start({ scenario = "group" }))
        for _ = 1, 30 do
            local s = NS.Sim:Step()
            for _ = 1, 4 do M.__fireTimers() end
            if not s then break end
            last = s
        end
        assertEqual(last.op, "hover")
        -- red under: a step that shows the game's lines and never the block
        assertEqual(NS.Sim:Steps()[#NS.Sim:Steps()].detail, "Block added")
        assertTrue(sample and sample:IsShown())
        NS.Sim:Stop()
        assertFalse(sample:IsShown())
    end)
    M.CreateFrame = realCreate
    if NS.Sim:IsActive() then NS.Sim:Stop() end
    NS.Sim:HidePanel()
    NS.Window.Hide()
    if not ok then error(err, 0) end
end)
