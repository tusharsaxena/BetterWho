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
    local tip = { lines = {}, scripts = {}, shown = true, adds = 0, shows = 0 }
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
    function tip.Show() tip.shown, tip.shows = true, tip.shows + 1 end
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

-- The tooltip's lines as "left|right".
local function linesOf(tip)
    local out = {}
    for i, l in ipairs(tip.lines) do
        local text = l[1] .. (l[2] and "|" .. l[2] or "")
        out[i] = text:gsub("|cff%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "*")
    end
    return table.concat(out, "\n")
end

-- One hover: the client clears the tooltip and fills it. Answers the block's lines.
local function hover(tip, data)
    tip.clear()
    UnitTip.OnUnit(tip, data or { guid = GUID })
    return linesOf(tip)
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

-- Better Who after a /reload, on the same history.
local function reload()
    local r = Store.Attach({})
    local copy = {}
    for k, v in pairs(r) do copy[k] = v end
    Store.Attach(copy)
    UnitTip.ApplySettings()
end

test("unittip_own: your own character's tooltip shows what is stored, and nothing about you and them", fresh(function(tip)
    local you = NS.Compat.OwnPlayer()
    local key = Store.SetInspect(you, { t = T0, ilvl = 61, items = {} })
    Store.Record{ name = you.name, realm = you.realm, guid = you.guid, class = you.class, level = 60, zone = "Durotar",
        source = "inspect", t = T0 - DAY }
    Store.SetRating(key, 4)
    local cfg = NS.db.profile.tooltip
    for _, id in ipairs({ "seen", "groups", "against", "history", "levels", "guildmet" }) do cfg[id] = "always" end
    local text = hover(tip, { guid = you.guid })
    -- red under: no block on your own frame
    assertTrue(text:find("Better Who", 1, true) ~= nil, text)
    assertTrue(text:find("61", 1, true) ~= nil, "the item level: " .. text)
    assertTrue(text:find("Last seen", 1, true) == nil, "you have not met yourself: " .. text)
    assertTrue(text:find("Durotar", 1, true) == nil, text)
end))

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
    local seen, read = Store.SeenCount(KEY), NS.Talents.For(KEY)
    local build = T.forever and "WARRIOR (5/5/41)" or read.headline
    -- red under: a line out of order, the present sighting read as the last, a second line of the note
    assertEqual(hover(tip), table.concat({ " ", "Better Who|*****", " ", "General", build .. "|Item level 61", "Social",
        "Last seen|Azshara, 2 h ago · " .. seen .. "×", "Grouped 1×|The Deadmines, 3 d ago", "Tank, Friendly", "“Knows every pull.”",
        " ", "Hold Shift for 1 more" }, "\n"))
end))

test("unittip_now: someone met just now has the lines there are, and no Last seen", fresh(function(tip)
    sighting(T0 - 2 * MIN, "Durotar")
    -- red under: "Last seen now", from the sighting the pointer itself just made
    assertEqual(hover(tip), "", "nothing to say yet")
    Store.AddRoleTag(KEY, "HEALER")
    -- red under: the lines kept for players you already know
    assertEqual(hover(tip), " \nBetter Who\n \nSocial\nHealer")
    Store.SetRating(KEY, 2)
    assertEqual(hover(tip), " \nBetter Who|*****\n \nSocial\nHealer")
end))

test("unittip_encounter: in a group, last seen is from before the group began; pruned sightings leave the line out", fresh(function(tip, cfg)
    cfg.when = { groups = "never" }
    sighting(T0 - 4 * DAY, "Westfall")
    sighting(T0 - 2 * HOUR, "Durotar")
    Store.OpenGroup({ name = "Sefa", realm = "Argent Dawn", guid = GUID }, T0 - 2 * HOUR, { zone = "Durotar" })
    sighting(T0 - HOUR, "Ashenvale")
    sighting(T0, "Ashenvale")
    -- red under: an hour into a run, a groupmate "last seen" an hour ago
    assertTrue(hover(tip):find("Last seen|Westfall, 4 d ago", 1, true) ~= nil, hover(tip))
    Store.Attach({})
    sighting(T0 - 100 * DAY, "Westfall")
    sighting(T0, "Durotar")
    Store.Prune(T0, nil)
    UnitTip.ApplySettings()
    -- the encounter remembers when they were last seen before it, the pruned sighting or not
    assertTrue(hover(tip):find("Last seen|Westfall, 3 months ago", 1, true) ~= nil, hover(tip))
    reload()
    assertEqual(hover(tip), "", "after a /reload nothing says when")
end))

-- The mouse on Sefa at `at` seconds after T0, as the client does it: a sighting, then a fill.
local function point(tip, at, over)
    NS.CardData.now = function() return T0 + at end
    sighting(T0 + at, "Durotar", over)
    return hover(tip, { guid = over and over.guid or GUID })
end

local WARRIOR = { name = "Sefa", realm = "Argent Dawn", guid = GUID, class = "WARRIOR" }

test("unittip_inspect_new: a new player's gear shows as soon as it is read, whoever asked for it", fresh(function(tip)
    assertEqual(point(tip, 0), "")
    Store.SetInspect(WARRIOR, { t = T0 + 2, ilvl = 61, items = {}, nearby = true })
    -- red under: no lines for a stranger, the owner's own first report
    assertEqual(point(tip, 3), " \nBetter Who\n \nGeneral\nWARRIOR|Item level 61\n \nHold Shift for 1 more")
    assertEqual(Store.Person(KEY).inspect.first, nil, "nothing asks for the first inspect's date any more")
end))

-- The mouse on Sefa, whose tooltip the client has filled once with the unit it names.
local function pointedAt(tip)
    M.Enum.TooltipDataType = M.Enum.TooltipDataType or { Unit = 2 }
    M.TooltipDataProcessor = { AddTooltipPostCall = function() end }
    UnitTip.Install()
    M.__units.mouseover = { name = "Sefa", realm = "Argent Dawn", guid = GUID }
    tip.unit = "mouseover"
    tip.clear()
    tip:AddLine("Sefa")
    UnitTip.OnUnit(tip, { guid = GUID })
end

test("unittip_late: an inspect that lands while the tooltip is up adds its lines, without filling it again", fresh(function(tip, cfg)
    local refilled = 0
    tip.RefreshData = function() refilled = refilled + 1 end
    pointedAt(tip)
    sighting(T0, "Durotar")
    assertEqual(linesOf(tip) .. tip.shows, "Sefa0", "a sighting has nothing to say")
    Store.SetInspect(WARRIOR, { t = T0, ilvl = 61, items = {} })
    -- red under: a new hover needed
    assertEqual(linesOf(tip), "Sefa\n \nBetter Who\n \nGeneral\nWARRIOR|Item level 61\n \nHold Shift for 1 more")
    assertEqual(tip.shows, 1, "shown again, so it takes the new size")
    -- a line that is there stays as it is, a new one goes under the block's last
    Store.SetInspect(WARRIOR, { t = T0, ilvl = 62, items = {} })
    assertEqual(tip.shows, 1)
    Store.SetNote(KEY, "Fine")
    assertEqual(linesOf(tip), "Sefa\n \nBetter Who\n \nGeneral\nWARRIOR|Item level 61\n \nHold Shift for 1 more\nSocial\n“Fine”")
    assertEqual(hover(tip), " \nBetter Who\n \nGeneral\nWARRIOR|Item level 62\nSocial\n“Fine”\n \nHold Shift for 1 more", "in order at the next fill")
    -- another addon's line under ours: ours would stand apart, so it waits
    tip:AddLine("Not ours")
    Store.AddTag(KEY, "Friendly", "good")
    assertEqual(linesOf(tip):find("Friendly", 1, true), nil)
    assertEqual(refilled, 0, "never by Blizzard's own refill")
    cfg.enabled = false
end))

test("unittip_late: not in combat, not for another's tooltip or an item's, nor once the mouse has left", fresh(function(tip, cfg)
    local n = 0
    local function lands(why)
        n = n + 1
        Store.SetInspect(WARRIOR, { t = T0 + n, ilvl = 60 + n, items = {} })
        assertEqual(linesOf(tip) .. tip.shows, "Sefa0", why)
        Store.Forget(KEY)
    end
    local real = M.InCombatLockdown
    M.InCombatLockdown = function() return true end
    pointedAt(tip)
    lands("in combat")
    M.InCombatLockdown = real
    M.__units.party1 = { name = "Sefa", realm = "Argent Dawn", guid = GUID }
    tip.unit = "party1"
    M.__units.mouseover = nil
    -- red under: a tooltip fading out held on the screen
    lands("the mouse has left")
    M.__units.mouseover = { name = "Zul", realm = "Argent Dawn", guid = "Player-1-0B" }
    lands("on someone else")
    pointedAt(tip)
    tip.unit = nil
    -- red under: the lines under a spell's tooltip, the mouse on a unit frame's aura
    lands("a tooltip of no unit")
    pointedAt(tip)
    tip.shown = false
    lands("not up")
    tip.shown = true
    cfg.modifier = "shift"
    lands("the key is not held")
    cfg.modifier = "none"
    M.__units.mouseover.guid = T.secret(GUID)
    lands("a GUID that may not be read")
    M.__units.mouseover.guid = GUID
    Store.SetInspect(WARRIOR, { t = T0, ilvl = 61, items = {} })
    assertTrue(linesOf(tip):find("Item level 61", 1, true) ~= nil, "with none of these in the way it lands")
end))

test("unittip_refilled: a tooltip filled again has the block again, told by the client or not", fresh(function(tip)
    sighting(T0 - 2 * DAY, "Durotar")
    pointedAt(tip)
    local text = linesOf(tip)
    assertTrue(text:find("Better Who", 1, true) ~= nil)
    pointedAt(tip)
    assertEqual(linesOf(tip), text)
    -- red under: a block taken for still there after a clear no script told of
    tip.lines = {}
    tip:AddLine("Sefa")
    UnitTip.OnUnit(tip, { guid = GUID })
    assertEqual(linesOf(tip), text)
end))

test("unittip_stand_together: no Last seen while they keep being seen, then the time before", fresh(function(tip)
    for at = 0, 40 * MIN, MIN do
        -- red under: "Last seen 6 min ago" about someone who never left
        assertEqual(point(tip, at), "", at / MIN .. " min")
    end
    reload()
    assertEqual(point(tip, 41 * MIN), "", "nor after a /reload")
    assertEqual(point(tip, 45 * MIN), "")
    -- gone for ten minutes: the last time is when they were last there, not when they were first recorded
    assertTrue(point(tip, 55 * MIN):find("Last seen|Durotar, 10 min ago", 1, true) ~= nil, hover(tip))
    assertTrue(point(tip, 58 * MIN):find("Last seen|Durotar, 13 min ago", 1, true) ~= nil, hover(tip))
end))

test("unittip_plate_reload: a nameplate up for long before a /reload is still the same encounter", fresh(function(tip)
    sighting(T0, "Durotar", { source = "nameplate" })
    Store.PlateUp("nameplate1", GUID, T0)
    Store.PlatesNear(T0 + 10 * MIN)
    Store.PlateDown("nameplate1", T0 + 10 * MIN)
    reload()
    -- red under: last seen when the plate appeared, after a /reload
    assertEqual(point(tip, 10 * MIN + 5), "")
end))

test("unittip_purged_name: after a purge the new bearer of a noted name has only what is theirs", fresh(function(tip)
    local NEW = { guid = "Player-1-0B", class = "PRIEST" }
    sighting(T0 - 90 * DAY, "Westfall")
    Store.SetNote(KEY, "Left mid-boss")
    sighting(T0 - 60 * DAY, "Durotar", NEW)
    Store.Purge()
    assertEqual(point(tip, 0, NEW), "")
    Store.SetInspect({ name = "Sefa", realm = "Argent Dawn", guid = NEW.guid, class = "PRIEST" },
        { t = T0 + 2, ilvl = 61, items = {}, nearby = true })
    -- red under: the earlier one's note, or the day the name passed as a last sighting
    assertEqual(hover(tip, NEW), " \nBetter Who\n \nGeneral\nPRIEST|Item level 61\n \nHold Shift for 1 more")
end))

test("unittip_who_row: a /who row is no meeting, and does not start or stretch one", fresh(function(tip)
    sighting(T0 - 3 * DAY, "Westfall")
    for at = 0, 10 * MIN, 2 * MIN do sighting(T0 + at, "Orgrimmar", { source = "who", guid = false }) end
    local text = point(tip, 12 * MIN)
    assertTrue(text:find("Last seen|Orgrimmar, 12 min ago", 1, true) ~= nil, text)
    assertEqual(Store.Encounter(KEY, T0 + 12 * MIN), T0 + 12 * MIN)
end))

test("unittip_plate: a nameplate that stays up is standing together, unhovered", fresh(function(tip)
    local addon, realNow, zone = NS.addon, NS.Capture.now, M.__context.zone
    local at = 0
    NS.Capture.now = function() return T0 + at end
    NS.CardData.now = NS.Capture.now
    M.__context.zone = "Durotar"
    local ok, err = pcall(function()
        local function plate(up)
            M.__units.nameplate3 = { name = "Sefa", realm = "Argent Dawn", guid = GUID, class = "Warrior", classToken = "WARRIOR", level = 60 }
            if up then addon:OnCaptureNameplate("NAME_PLATE_UNIT_ADDED", "nameplate3")
            else addon:OnCapturePlateGone("NAME_PLATE_UNIT_REMOVED", "nameplate3") end
        end
        local function mouse()
            M.__units.mouseover = M.__units.nameplate3
            addon:OnCaptureMouseover()
            return hover(tip)
        end
        plate(true)
        at = 20 * MIN
        -- red under: one sighting as the nameplate appears, so twenty minutes side by side are a gap
        assertEqual(mouse(), "")
        at = 40 * MIN
        plate(false)
        at = 42 * MIN
        plate(true)
        assertEqual(mouse(), "", "out of view for two minutes")
        at = 60 * MIN
        plate(false)
        at = 80 * MIN
        assertTrue(mouse():find("Last seen|Durotar, 20 min ago", 1, true) ~= nil, hover(tip))
    end)
    NS.Capture.now, M.__context.zone = realNow, zone
    if not ok then error(err, 0) end
end))

test("unittip_forgotten: forgetting someone forgets the encounter too", fresh(function(tip)
    sighting(T0 - DAY, "Westfall")
    assertTrue(point(tip, 0) ~= "")
    Store.Forget(KEY)
    assertEqual(point(tip, 1), "")
    Store.SetRating(KEY, 3)
    -- red under: "Last seen Westfall" about a person the player had deleted
    assertEqual(hover(tip), " \nBetter Who|*****")
end))

test("unittip_name_taken: another character of the name never wears the earlier one's words", fresh(function(tip)
    local NEW = { guid = "Player-1-0B", class = "PRIEST" }
    local old = { name = "Sefa", realm = "Argent Dawn", guid = GUID }
    sighting(T0 - 90 * DAY, "Westfall")
    Store.SetRating(KEY, 1)
    Store.SetNote(KEY, "Left mid-boss")
    Store.AddTag(KEY, "Rude", "bad")
    Store.OpenGroup(old, T0 - 90 * DAY, { zone = "Westfall" })
    Store.CloseGroup(KEY, T0 - 89 * DAY)
    -- red under: one star and the note under a stranger, once the pointer has recorded them
    assertEqual(point(tip, 0, NEW), "")
    for i = 1, 5 do assertEqual(point(tip, i, NEW), "", "however often they are recorded") end
    assertEqual(point(tip, 2 * DAY + 5, NEW), " \nBetter Who\n \nSocial\nLast seen|Durotar, 2 d ago · 2×", "their own past alone")
    local p = Store.Person(KEY)
    assertEqual(p.rating, 1, "nothing is deleted")
    assertEqual(p.note, "Left mid-boss")
    assertEqual(p.tags[1].text, "Rude")
    assertEqual(#p.groups, 1)
    reload()
    assertEqual(hover(tip, NEW):find("Left", 1, true), nil, "nor after a /reload")
    -- a group with the new one is theirs
    local new = { name = "Sefa", realm = "Argent Dawn", guid = NEW.guid }
    Store.OpenGroup(new, T0 + 2 * DAY, { zone = "Durotar" })
    Store.AddRoleTag(KEY, "TANK")
    assertTrue(hover(tip, NEW):find("Grouped 1×", 1, true) ~= nil, hover(tip, NEW))
    assertEqual(hover(tip, NEW):find("Rude", 1, true), nil)
    -- clearing the earlier one's note says nothing about this one
    Store.SetNote(KEY, nil)
    Store.SetRating(KEY, 0)
    assertEqual(hover(tip, NEW):find("Rude", 1, true), nil)
    Store.SetRating(KEY, 5)
    assertTrue(hover(tip, NEW):find("Better Who|*****", 1, true) ~= nil)
    assertTrue(hover(tip, NEW):find("Rude", 1, true) ~= nil, "rated under that name again")
end))

test("unittip_name_back: a note or a tag speaks for the new one, the earlier one coming back is known at once", fresh(function(tip)
    local NEW = { guid = "Player-1-0B" }
    -- not in the loop's own line: lizard misses a function there
    local ways = { function() Store.SetNote(KEY, "Fine") end, function() Store.AddTag(KEY, "Fine", "good") end }
    for _, say in ipairs(ways) do
        Store.Attach({})
        UnitTip.ApplySettings()
        sighting(T0 - DAY, "Westfall")
        Store.SetRating(KEY, 1)
        assertEqual(point(tip, 0, NEW), "")
        say()
        assertTrue(hover(tip, NEW):find("Fine", 1, true) ~= nil)
    end
    Store.Attach({})
    UnitTip.ApplySettings()
    sighting(T0 - DAY, "Westfall")
    Store.SetRating(KEY, 1)
    assertEqual(point(tip, 0, NEW), "")
    assertEqual(point(tip, 1, { guid = "Player-1-0C" }), "", "a third one")
    Store.Purge()
    assertEqual(point(tip, 2, NEW), "", "Purge keeps the words, and whose they are")
    assertTrue(point(tip, 3) ~= "", "the one they were said of")
    -- a GUID never known is taken for the same person
    Store.Attach({})
    UnitTip.ApplySettings()
    sighting(T0 - DAY, "Westfall", { guid = false, source = "who" })
    Store.SetRating(KEY, 4)
    assertTrue(point(tip, 0) ~= "")
end))

test("unittip_switches: each line has its switch, and with nothing left there is no header", fresh(function(tip, cfg)
    sighting(T0 - 2 * DAY, "Durotar")
    Store.SetRating(KEY, 5)
    Store.SetNote(KEY, "Good")
    cfg.rating, cfg.when = false, { note = "never" }
    UnitTip.ApplySettings()
    assertEqual(hover(tip), " \nBetter Who\n \nSocial\nLast seen|Durotar, 2 d ago · 1×")
    cfg.when = { note = "never", seen = "never" }
    UnitTip.ApplySettings()
    -- red under: a lone header under every known player
    assertEqual(hover(tip), "")
    cfg.rating = true
    UnitTip.ApplySettings()
    assertEqual(hover(tip), " \nBetter Who|*****")
    cfg.enabled = false
    assertEqual(hover(tip), "")
end))

-- What one line says for Sefa (WHO inspected), the others off: "left|right" a row, "" with nothing to show.
local function only(tip, cfg, id, when)
    cfg.rating, cfg.when = false, {}
    for _, line in ipairs(NS.TipLines.CATALOG) do cfg.when[line.id] = line.id == id and (when or "always") or "never" end
    UnitTip.ApplySettings()
    return (hover(tip):gsub("^ \nBetter Who\n \n", ""))
end

local function stats(values, t, rev)
    Store.SetStatistics(WARRIOR, { t = t or T0, rev = rev or NS.STATISTICS_REV, values = values })
end

test("unittip_nothing: every line of someone only just seen has nothing to show", fresh(function(tip, cfg)
    sighting(T0, "Durotar")
    for _, line in ipairs(NS.TipLines.CATALOG) do
        -- red under: a label with an empty value beside it, or a block of no lines
        assertEqual(only(tip, cfg, line.id), "", line.id)
        assertEqual(only(tip, cfg, line.id, "shift"), "", line.id .. " behind Shift")
    end
    Store.SetInspect(WARRIOR, { t = T0, items = { [1] = "|Hitem:1:7:::|h" } })
    for _, line in ipairs(NS.TipLines.CATALOG) do
        assertEqual(only(tip, cfg, line.id), line.id == "inspected" and "General\nInspected|now" or "", line.id .. " after a bare inspect")
    end
end))

test("unittip_class: icon, class color and build on the left, the item level in its rank color on the right", fresh(function(tip, cfg)
    local tex, colors = M.C_Texture, M.RAID_CLASS_COLORS
    M.RAID_CLASS_COLORS = { WARRIOR = { r = 0.78, g = 0.61, b = 0.43 } }
    M.C_Texture = { GetAtlasInfo = function() return {} end }
    local ok, err = pcall(function()
        local r, g, b = NS.Compat.ClassColor("WARRIOR")
        local added
        tip.AddDoubleLine = function(_, left, right, ...) added = { left, right, ... } tip:AddLine(left) end
        for i = 1, 30 do
            Store.SetInspect({ name = "Extra" .. i, realm = "Argent Dawn", guid = "Player-9-" .. i, level = 60 }, { t = T0, ilvl = i, items = {} })
        end
        local who = { level = 60 }
        for k, v in pairs(WARRIOR) do who[k] = v end
        Store.SetInspect(who, { t = T0, ilvl = 61, items = {} })
        only(tip, cfg, "class")
        assertEqual(added[1], "|A:classicon-warrior:14:14|a WARRIOR")
        assertEqual(added[3] .. added[4] .. added[5], r .. g .. b, "the class's own color")
        local wr, wg, wb = NS.SkinColor(NS.PersonFacts.RankToken("white"))
        assertEqual(added[6] .. added[7] .. added[8], wr .. wg .. wb, "white until everyone is counted")
        for _ = 1, 50 do M.__fireTimers() end
        hover(tip)
        local rr, rg, rb = NS.SkinColor(NS.PersonFacts.RankToken("red"))
        -- red under: the kept lines left as they were when the counts came
        assertEqual(added[6] .. added[7] .. added[8], rr .. rg .. rb)
    end)
    M.C_Texture, M.RAID_CLASS_COLORS = tex, colors
    if not ok then error(err, 0) end
end))

test("unittip_class: talents read a day or more before the gear say when, and a build alone stands", fresh(function(tip, cfg)
    local trees = { { name = "Arms", points = 5 }, { name = "Fury", points = 5 }, { name = "Protection", points = 41 } }
    Store.SetInspect(WARRIOR, { t = T0 - 3 * DAY, ilvl = 50, items = {}, trees = trees })
    local build = T.forever and "WARRIOR (5/5/41)" or NS.Talents.For(KEY).headline
    assertEqual(only(tip, cfg, "class"), "General\n" .. build .. "|Item level 50")
    Store.SetInspect(WARRIOR, { t = T0, ilvl = 61, items = {} })
    -- red under: an old build beside a new item level with nothing said
    assertEqual(only(tip, cfg, "class"), "General\n" .. build .. " · 3 d ago|Item level 61")
    Store.Person(KEY).inspect.ilvl = nil
    assertEqual(only(tip, cfg, "class"), "General\n" .. build .. " · 3 d ago")
end))

test("unittip_bosses: the raids of every size in one line, and one a size for who wants them", fresh(function(tip, cfg)
    Store.SetInspect(WARRIOR, { t = T0, ilvl = 61, items = {} })
    local real = M.GetAchievementInfo
    local byID = NS.Compat.StatisticName
    NS.Compat.StatisticName = function(id) return ("Boss %d kills (Place %d)"):format(id, id) end
    local ok, err = pcall(function()
        if T.forever then
            stats({ [1092] = 56, [1093] = 1, [1098] = 1204 })
            -- red under: kills alone, or "1 bosses"
            assertEqual(only(tip, cfg, "dungeons"), "PvE\nDungeon bosses|57 · 2 bosses")
            assertEqual(only(tip, cfg, "raids"), "PvE\nRaid bosses|1,204 · 1 boss")
            assertEqual(only(tip, cfg, "raid10"), "PvE\n10-player|0")
            assertEqual(only(tip, cfg, "raid40"), "PvE\n40-player|1,204 · 1 boss")
            assertEqual(only(tip, cfg, "otherbosses"), "")
            stats({ [63581] = 2, [63580] = 3, [1098] = 1204 })
            -- red under: the largest raids alone
            assertEqual(only(tip, cfg, "raids"), "PvE\nRaid bosses|1,209 · 3 bosses")
            assertEqual(only(tip, cfg, "dungeons"), "PvE\nDungeon bosses|57 · 2 bosses", "none of them there")
            for _, id in ipairs({ "raid10", "raid20", "raid40" }) do assertEqual(NS.TipLines.Line(id).when, "never") end
        else
            stats({ [41293] = 56, [41294] = 1, [61276] = 4 })
            assertEqual(only(tip, cfg, "dungeons"), "PvE\nDungeon bosses|57 · 2 bosses")
            assertEqual(only(tip, cfg, "raids"), "PvE\nRaid bosses|4 · 1 boss")
        end
    end)
    NS.Compat.StatisticName, M.GetAchievementInfo = byID, real
    if not ok then error(err, 0) end
end))

test("unittip_lines: each of the other lines, as the mockup has them", fresh(function(tip, cfg)
    sighting(T0 - 12 * DAY, "Westfall", { level = 57, guild = "Sample Marauders" })
    sighting(T0 - 10 * DAY, "Westfall", { level = 60, guild = "Sample Vanguard" })
    for i = 1, 11 do
        Store.Record({ name = "Extra" .. i, realm = "Argent Dawn", guid = "Player-9-" .. i, guild = "Sample Vanguard", zone = "Durotar",
            source = "target", t = T0 })
    end
    Store.OpenGroup(WARRIOR, T0 - DAY, { zone = "Durotar" })
    Store.CloseGroup(KEY, T0 - DAY + HOUR)
    Store.AddContact(WARRIOR, { t = T0, kind = "whisper" })
    Store.SetInspect(WARRIOR, { t = T0 - 4 * HOUR, ilvl = 61, items = {}, slots = { [1] = "empty" }, pvp = { honor = 4, kills = 1872 } })
    stats({ [98] = 937, [1197] = 22249, [328] = 17100000, [319] = 4, [320] = 5, [840] = 21, [839] = 54, [1542] = 300, [1535] = 225, [1524] = 150, [1519] = 75 })
    local own = M.GetAverageItemLevel
    M.GetAverageItemLevel = function() return 60, 57 end
    NS.PersonFacts.Ready()
    for _ = 1, 50 do M.__fireTimers() end
    local rank = NS.CardData.Standing(Store.Person(KEY))[1]
    local want = {
        levels = "Social\nSince you met|+3 levels in 2 d", guildmet = "Social\nFrom their guild|you have met 12",
        against = "General\nAgainst yours|+4",
        leftguild = "General\nLeft Sample Marauders|10 d ago", history = "Social\nYou and them|12 d · grouped 1× · whispered",
        inspected = "General\nInspected|4 h ago",
        gaps = "General\nGear gaps|1 empty", quests = "General\nQuests completed|937", kills = "General\nTotal kills|22,249",
        gold = "General\nTotal gold acquired|1,710g", duels = "PvP\nDuels won / fought|4 / 9",
        battlegrounds = "PvP\nBattlegrounds|21 / 54 · 39%",
        professions = "General\nPrimary professions|* 300  * 225",
        secondary = "General\nSecondary professions|* 150  * 75",
        pvp = ("PvP\n%s|%s\nLifetime kills|1,872"):format(rank.label, rank.text),
    }
    for id, text in pairs(want) do assertEqual(only(tip, cfg, id), text, id) end
    M.GetAverageItemLevel = function() return 60, 61 end
    assertEqual(only(tip, cfg, "against"), "General\nAgainst yours|the same")
    M.GetAverageItemLevel = own
end))

test("unittip_icons: a profession's icon is cropped by the library's own markup, and is its name without the library", fresh(function(tip, cfg)
    sighting(T0, "Westfall")
    Store.SetInspect(WARRIOR, { t = T0, ilvl = 61, items = {} })
    stats({ [1542] = 300 })
    local cell
    local function raw()
        only(tip, cfg, "professions")
        for _, l in ipairs(tip.lines) do if l[1]:find("Primary professions", 1, true) then cell = l[2] end end
        return cell
    end
    -- red under: a crop written by hand, 5..59 of 64
    assertTrue(raw():find(":0:0:100:100:8:92:8:92|t 300", 1, true) ~= nil, cell)
    local icon = NS.IconText
    NS.IconText = function() return "" end   -- what the wrapper answers with no library (test_ui's ui_icontext)
    UnitTip.ApplySettings()
    local ok, err = pcall(raw)
    NS.IconText = icon
    assertTrue(ok, tostring(err))
    assertTrue(cell:find("|T", 1, true) == nil and cell:find("%a+ 300") ~= nil, cell)
end))

test("unittip_guildmet: nothing about a guild they are the only one you met of", fresh(function(tip, cfg)
    sighting(T0, "Westfall", { guild = "Sample Loners" })
    NS.PersonFacts.Ready()
    for _ = 1, 50 do M.__fireTimers() end
    assertEqual(NS.PersonFacts.GuildMet(KEY).n, 1, "they are counted")
    -- red under: "you have met 1", which is them
    assertEqual(only(tip, cfg, "guildmet"), "")
end))

test("unittip_here: the bosses of the place you are in, made again when you enter another", fresh(function(tip, cfg)
    local ctx, was = M.__context, {}
    for k, v in pairs(ctx) do was[k] = v end
    Store.SetInspect(WARRIOR, { t = T0, ilvl = 61, items = {} })
    stats({ [1096] = 3, [41293] = 2 })
    assertEqual(only(tip, cfg, "here"), "")
    ctx.inInstance, ctx.instanceType, ctx.instanceName = true, "party", "Blackrock Spire"
    ctx.instanceMapID = T.forever and 229 or 2805
    NS.addon:OnFactsPlace()
    local text = hover(tip)
    for k in pairs(ctx) do ctx[k] = nil end
    for k, v in pairs(was) do ctx[k] = v end
    -- red under: the lines kept from outside the dungeon
    assertEqual(text, " \nBetter Who\n \nPvE\nBlackrock Spire|" .. (T.forever and "1 of 2 bosses" or "1 of 1 boss"))
end))

test("unittip_order: the player's own order inside each section, the sections always General, PvE, PvP, Social", fresh(function(tip, cfg)
    sighting(T0 - 2 * DAY, "Durotar")
    Store.SetInspect(WARRIOR, { t = T0, items = { [1] = "|Hitem:1:7:::|h" }, pvp = { kills = 12 } })
    stats({ [839] = 4, [840] = 2 })
    cfg.when = { inspected = "never", class = "never" }
    UnitTip.ApplySettings()
    assertEqual(hover(tip), " \nBetter Who\n \nPvP\nLifetime kills|12\nBattlegrounds|2 / 4 · 50%\nSocial\nLast seen|Durotar, 2 d ago · 1×")
    cfg.order = { "battlegrounds", "seen", "pvp" }
    UnitTip.ApplySettings()
    -- red under: the PvP heading twice, or a stored order that puts Social between two PvP lines
    assertEqual(hover(tip), " \nBetter Who\n \nPvP\nBattlegrounds|2 / 4 · 50%\nLifetime kills|12\nSocial\nLast seen|Durotar, 2 d ago · 1×")
end))

test("unittip_shift: lines that wait for Shift are counted, and a press shows them", fresh(function(tip, cfg)
    local down, asked, realCombat = false, 0, M.InCombatLockdown
    M.IsShiftKeyDown = function() return down end
    tip.RefreshData = function() asked = asked + 1 end
    pointedAt(tip)
    local function press(key) NS.addon:OnTipModifier("MODIFIER_STATE_CHANGED", key, 1) end
    sighting(T0 - 3 * DAY, "Durotar", { level = 58 })
    press("LSHIFT")
    assertEqual(asked, 0, "nothing waits for it")
    sighting(T0 - 2 * DAY, "Durotar", { level = 60 })
    Store.SetInspect(WARRIOR, { t = T0, items = { [1] = "|Hitem:1:7:::|h" } })
    local plain = " \nBetter Who\n \nSocial\nLast seen|Durotar, 2 d ago · 2×"
    -- red under: a count of the lines set to Shift, not of those with something to show (3)
    assertEqual(hover(tip), plain .. "\n \nHold Shift for 2 more")
    press("LSHIFT")
    assertEqual(asked, 1)
    press("LCTRL")
    assertEqual(asked, 1)
    down = true
    assertEqual(hover(tip), " \nBetter Who\n \nGeneral\nInspected|now\nSocial\nLast seen|Durotar, 2 d ago · 2×\nSince you met|+2 levels in 1 d")
    -- red under: the game's tooltip filled again from addon code in a fight, where a hidden value can empty it
    M.InCombatLockdown = function() return true end
    press("LSHIFT")
    assertEqual(asked, 1, "in a fight the next fill has the lines")
    M.InCombatLockdown = realCombat
    -- red under: a tooltip about no player filled again for the player under the mouse
    local unit = tip.GetUnit
    tip.GetUnit = function() return nil end
    press("LSHIFT")
    assertEqual(asked, 1)
    tip.GetUnit = unit
    -- a key of its own: Shift alone shows nothing, both show all
    local ctrl = false
    local real = M.IsControlKeyDown
    M.IsControlKeyDown = function() return ctrl end
    cfg.modifier = "ctrl"
    assertEqual(hover(tip), "")
    press("LSHIFT")
    assertEqual(asked, 1, "Shift changes nothing while the block's own key is up")
    ctrl = true
    press("LSHIFT")
    assertEqual(asked, 2)
    assertTrue(hover(tip):find("Inspected", 1, true) ~= nil)
    M.IsControlKeyDown = real
    -- the same key for both: all of it at once
    cfg.modifier = "shift"
    assertTrue(hover(tip):find("Inspected", 1, true) ~= nil)
    down = false
    -- red under: a hint about Shift where nothing shows without it
    assertEqual(hover(tip), "")
end))

test("unittip_late_section: a late line of another section brings its heading, one of the same section does not", fresh(function(tip, cfg)
    cfg.when = { class = "never", inspected = "never", professions = "never" }
    UnitTip.ApplySettings()
    pointedAt(tip)
    sighting(T0, "Durotar")
    Store.SetInspect(WARRIOR, { t = T0, items = { [1] = "|Hitem:1:7:::|h" }, pvp = { kills = 12 } })
    assertEqual(linesOf(tip), "Sefa\n \nBetter Who\n \nPvP\nLifetime kills|12")
    stats({ [839] = 4, [840] = 2 })
    -- red under: "PvP" twice in a row
    assertEqual(linesOf(tip), "Sefa\n \nBetter Who\n \nPvP\nLifetime kills|12\nBattlegrounds|2 / 4 · 50%")
    Store.SetNote(KEY, "Fine")
    assertEqual(linesOf(tip):sub(-21), "50%\nSocial\n“Fine”")
end))

test("unittip_late_gap: a line that comes under the stars alone brings the header's gap with it", fresh(function(tip)
    sighting(T0, "Durotar")
    Store.SetRating(KEY, 4)
    pointedAt(tip)
    assertEqual(linesOf(tip), "Sefa\n \nBetter Who|*****")
    Store.SetNote(KEY, "Fine")
    -- red under: the first section flush under the title, where a fresh fill has the gap
    assertEqual(linesOf(tip), "Sefa\n \nBetter Who|*****\n \nSocial\n“Fine”")
end))

test("unittip_header: the one header of our tooltip blocks opens it, the stars at its right, nothing made for it", fresh(function(tip, cfg)
    sighting(T0 - 2 * DAY, "Durotar")
    Store.SetRating(KEY, 4)
    local lib = M.LibStub("LibKa0s-TooltipBlock-1.0")
    local meta = getmetatable(lib.NewBlock({ name = "probe" })).__index
    local real, calls, opened = meta.Header, 0, nil
    meta.Header = function(b, at, title, right, opts)
        local first, line = real(b, at, title, right, opts)
        calls, opened = calls + 1, { title = title, right = right, opts = opts, first = first, line = line }
        return first, line
    end
    local ok, err = pcall(function()
        local text = hover(tip)
        -- red under: a spacer, a title and a rule drawn by this file, in a size and a color of its own
        assertEqual(calls, 1)
        assertEqual(opened.title, NS.Constants.BRAND_SHORT)
        assertTrue(type(opened.right) == "string" and opened.right ~= "", "the stars")
        assertEqual(opened.opts, nil, "the library's own line, size and colors")
        assertEqual(opened.line, opened.first + 1, "the title under its line")
        assertEqual(text, " \nBetter Who|*****\n \nSocial\nLast seen|Durotar, 2 d ago · 1×")
        cfg.when = { seen = "never" }
        UnitTip.ApplySettings()
        -- red under: no block for someone with stars alone, or a header over nothing without them
        assertEqual(hover(tip), " \nBetter Who|*****")
        -- red under: a gap hanging under the stars with nothing after it
        assertEqual(opened.opts and opened.opts.gap, false, "no gap under a title that stands alone")
        cfg.rating = false
        UnitTip.ApplySettings()
        assertEqual(hover(tip), "")
        cfg.when = {}
        UnitTip.ApplySettings()
        hover(tip)
        assertEqual(opened.right, nil, "no empty right side")
    end)
    meta.Header = real
    if not ok then error(err, 0) end
end))

test("tiplines: every line has a section, and the catalog lists them General, PvE, PvP, Social", function()
    local TL, seen = NS.TipLines, {}
    for _, line in ipairs(TL.CATALOG) do
        -- red under: a line with no section, which stands under whatever came before it
        assertTrue(TL.SECTION[line.section or ""] ~= nil, line.id)
        if seen[#seen] ~= line.section then seen[#seen + 1] = line.section end
    end
    assertEqual(table.concat(seen, ","), "general,pve,pvp,social")
end)

test("unittip_labels: a label is the client's true gray, its value the skin's", fresh(function(tip, cfg)
    sighting(T0 - 2 * DAY, "Durotar")
    local added, real = {}, NS.Compat.QualityColor
    NS.Compat.QualityColor = function(q) if q == 0 then return 0x9d / 255, 0x9d / 255, 0x9d / 255 end return real(q) end
    tip.AddDoubleLine = function(_, left, right, ...) added[left] = { right, ... } tip:AddLine(left) end
    cfg.rating = false
    UnitTip.ApplySettings()
    hover(tip)
    NS.Compat.QualityColor = real
    local got = added["Last seen"]
    -- red under: the skin's muted color, a warm tan, or its lighter gray
    for i = 2, 4 do assertEqual(math.floor(got[i] * 255 + 0.5), 0x9d, "channel " .. i) end
end))

test("tiplines: the stored order and choices, laid over the catalog", fresh(function(_, cfg)
    local TL = NS.TipLines
    local n = #TL.CATALOG
    assertEqual(#TL.Order(cfg), n)
    assertEqual(TL.Order(cfg)[1], "class")
    cfg.order = { "note", "gone", "class", "note" }
    local order = TL.Order(cfg)
    -- red under: an unknown id, one twice, or a new line at the end of everything
    assertEqual(table.concat(order, ",", 1, 4), "class,gaps,professions,secondary")
    assertEqual(#order, n)
    assertEqual(table.concat(order, ",", n - 6), "note,history,levels,guildmet,seen,groups,tags", "after the one it follows in the catalog")
    cfg.order, cfg.when = "?", { class = "sideways" }
    assertEqual(TL.Order(cfg)[1], "class", "a damaged setting is the default")
    assertEqual(TL.When("class", cfg), "always")
    assertEqual(TL.When("inspected", cfg), "shift")
    assertEqual(TL.When("professions", cfg) .. TL.When("secondary", cfg), "alwaysalways")
    assertEqual(TL.When("gold", cfg), "never")
end))

test("tiplines: a drag and a choice are one write each, and a line this client lacks keeps its neighbor", fresh(function(_, cfg)
    local TL, writes, real = NS.TipLines, 0, NS.SetByPath
    NS.SetByPath = function(...) writes = writes + 1 return real(...) end
    local ok, err = pcall(function()
        local shown = TL.Shown()
        local function at(id) for i, x in ipairs(TL.Shown()) do if x == id then return i end end end
        assertEqual(at("raiderio") ~= nil, not T.forever)
        assertTrue(TL.Move(at("class"), at("professions")))
        assertEqual(table.concat(TL.Order(), ",", 1, 3), "gaps,professions,class")
        assertTrue(TL.Move(at("here"), at("otherbosses")))
        assertEqual(writes, 2)
        -- red under: a line dragged out of its section, which the sections' order would put back
        assertFalse(TL.Move(at("pvp"), 1))
        assertEqual(writes, 2)
        local order = TL.Order()
        for i, id in ipairs(order) do
            -- red under: WoW Forever's list written without Raider.IO, whose place on Retail is lost
            if id == "raiderio" then assertEqual(order[i - 1], "otherbosses") end
        end
        assertFalse(TL.Move(1, 1))
        assertFalse(TL.Move(1, #shown + 1))
        assertTrue(TL.SetWhen("gold", "shift"))
        assertEqual(cfg.when.gold, "shift")
        TL.SetWhen("gold", "never")
        assertEqual(cfg.when.gold, nil, "the default is not stored")
        assertFalse(TL.SetWhen("gold", "sometimes"))
        assertFalse(TL.SetWhen("nothing", "never"))
    end)
    NS.SetByPath = real
    if not ok then error(err, 0) end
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
    local real, reads = Store.Encounter, 0   -- asked each time the lines are made
    Store.Encounter = function(...) reads = reads + 1 return real(...) end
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
    Store.Encounter = real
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
    pointedAt(tip)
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

-- The simulator's scenario `name`, which ends on a sample tooltip with the block, gone with the session.
local sample   -- the tooltip of its own, made once a session
local function endsOnTooltip(name)
    Store.Attach(nil)
    local realCreate, last = M.CreateFrame, nil
    local ok, err = pcall(function()
        M.CreateFrame = function(kind, ...)
            local f = realCreate(kind, ...)
            if kind == "GameTooltip" then sample = f end
            return f
        end
        assertTrue(NS.Sim:Start({ scenario = name }))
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
end

test("unittip_sim: the group scenario ends on the tooltip of someone grouped with", function() endsOnTooltip("group") end)

-- red under: a player met just now shown as having no lines
test("unittip_sim: the town's crowd ends on the tooltip of someone met and inspected just now", function() endsOnTooltip("world") end)
