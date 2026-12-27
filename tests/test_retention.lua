-- tests/test_retention.lua: the question a shorter retention asks (BETTERWHO_SHORTEN, settings/PageRows.lua), and the
-- one a rule of Never delete asks when it keeps fewer (BETTERWHO_KEEP_LESS).
-- Until it is answered nothing may be deleted by the new limit, and every way out but Yes puts the last
-- confirmed value back: No, another question, combat, a logout or /reload, the addon turned off.

local T = _G.BW_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Q = "BETTERWHO_SHORTEN"
local SIGHTINGS, PEOPLE, CAP = "global.retention.sightingsDays", "global.retention.peopleDays", "global.retention.perPerson"
local DAY = 86400

-- A fresh addon with one player last seen 100 days ago, kept by the default 365 days.
local function start()
    local NS, m = T.enableAddon()
    NS.Store.Record({ name = "Zul", level = 10, zone = "Duskwood", source = "who", t = os.time() - 100 * DAY })
    local key = NS.Store.Key("Zul")
    assertTrue(NS.Store.Person(key) ~= nil, "precondition: the player is stored")
    local w = { NS = NS, m = m, key = key }
    function w.set(path, value) assertTrue(NS.SetByPath(path, value), path .. " written") end
    function w.answer(yes) m.__answerPopup(Q, yes) end
    function w.prune()
        for _ = 1, 100 do if NS.Store.Prune(os.time(), 1000) then return end end
        error("the prune never finished")
    end
    function w.limits(sightings, people, cap, why)
        assertEqual(("%s|%s|%s"):format(tostring(NS.GetSetting(SIGHTINGS)), tostring(NS.GetSetting(PEOPLE)),
            tostring(NS.GetSetting(CAP))), ("%d|%d|%d"):format(sightings, people, cap), why)
    end
    -- The real history, whatever is laid over it: a fresh profile opens the skin picker over the sample world.
    function w.known(why) assertTrue(NS.db.global.people[key] ~= nil, why) end
    return w
end

test("retention_two_limits: a second question declines the first, and answers only for itself", function()
    -- red under: one pending record for every question (the first's OnHide taking the second's)
    for _, yes in ipairs({ true, false }) do
        local w = start()
        w.set(PEOPLE, 30)
        w.set(CAP, 10)
        w.limits(30, 365, 10, "the first is put back as the second asks")
        w.answer(yes)
        w.limits(30, 365, yes and 10 or 50, yes and "Yes" or "No")
        w.prune()
        w.known("the player nobody agreed to lose is still there")
    end
end)

test("retention_same_limit_twice: Yes keeps the newest value, No the one confirmed before either", function()
    -- red under: one pending record (Yes puts the old value back); an `old` read from the unconfirmed value
    for _, yes in ipairs({ true, false }) do
        local w = start()
        w.set(PEOPLE, 60)
        w.set(PEOPLE, 30)
        w.answer(yes)
        w.limits(30, yes and 30 or 365, 50, yes and "Yes" or "No")
        w.prune()
        assertEqual(w.NS.Store.Person(w.key) ~= nil, not yes, "deleted by Yes alone")
    end
end)

test("retention_raised_again: a question no longer true is taken down", function()
    -- red under: the branch that asks nothing leaving the question open (its No wrote 365 over 400)
    local w = start()
    w.set(PEOPLE, 30)
    w.set(PEOPLE, 400)
    assertEqual(w.m.__popup(Q), nil, "nothing left to ask")
    w.limits(30, 400, 50)
end)

test("retention_defaults_open: the Data page's Defaults settles an open question", function()
    -- red under: the bulk write leaving the question open, so a later No writes over the default
    local w = start()
    w.set(SIGHTINGS, 7)
    w.NS.Helpers.RestoreDefaults("data")
    assertEqual(w.m.__popup(Q), nil, "the question went")
    w.limits(30, 365, 50)
end)

test("retention_defaults_measure: Defaults is measured against the confirmed limits, not the asked one", function()
    -- red under: DefaultsShortens reading the stored value (20 is under the default 50, so it asked nothing)
    local w = start()
    w.set(CAP, 500)
    w.set(CAP, 20)
    assertTrue(w.NS.PageRows.DefaultsShortens(), "from 500, the default 50 is shorter")
    w.answer(false)
    w.limits(30, 365, 500)
end)

test("retention_combat: a Yes in combat is refused and puts the old value back", function()
    -- red under: an OnAccept that never asks refusedInCombat
    local w = start()
    w.set(PEOPLE, 30)
    local real = w.m.InCombatLockdown
    w.m.InCombatLockdown = function() return true end
    w.answer(true)
    w.m.InCombatLockdown = real
    w.limits(30, 365, 50)
    w.prune()
    w.known("nothing deleted")
end)

test("retention_open_question: no prune and no new sighting uses a limit still being asked about", function()
    -- red under: NS.Store's limits read straight from the settings while the question is up
    local w = start()
    local NS, now = w.NS, os.time()
    local busy = NS.Store.Key("Pom")
    for i = 12, 1, -1 do
        NS.Store.Record({ name = "Pom", level = 10, zone = "Duskwood", source = "who", t = now - i * 7200 })
    end
    local function count()
        local n = 0
        for _ in NS.Store.Sightings(busy) do n = n + 1 end
        return n
    end
    assertEqual(count(), 12, "precondition")
    w.set(PEOPLE, 30)
    w.prune()
    w.known("the prune kept to the confirmed 365 days")
    w.set(CAP, 5)
    NS.Store.Record({ name = "Pom", level = 10, zone = "Duskwood", source = "who", t = now })
    w.prune()
    assertEqual(count(), 13, "neither the record nor the prune cut to 5")
    w.answer(true)
    w.prune()
    assertEqual(count(), 5, "Yes lets it")
end)

test("retention_logout: a logout or /reload with the question up counts as No, disabled or not", function()
    -- red under: no OnDatabaseShutdown callback (core/BetterWho.lua): the asked value is saved, and the next
    -- login's prune uses it
    for _, off in ipairs({ false, true }) do
        local w = start()
        if off then w.set("enabled", false) end
        w.set(PEOPLE, 30)
        assertTrue(w.m.__popup(Q) ~= nil, "precondition: the question is up")
        w.m.__logout()
        w.limits(30, 365, 50, off and "disabled" or "enabled")
    end
end)

test("retention_disable: turning the addon off takes the question down as a No", function()
    -- red under: no NS.STAND_DOWN step in settings/PageRows.lua
    local w = start()
    w.set(PEOPLE, 30)
    w.set("enabled", false)
    assertEqual(w.m.__popup(Q), nil, "no question left on screen")
    w.limits(30, 365, 50)
end)

test("retention_reread: a profile switch, Reset all settings or another setting's change confirms nothing", function()
    -- red under: PR.ApplyCache taking the asked value as confirmed
    local acts = {
        switch = function(NS) NS.db:SetProfile("Other") end,
        reset  = function(NS) NS.Helpers.RestoreAllDefaults() end,
        row    = function(NS) NS.SetByPath("capture.world", false) end,
    }
    for name, act in pairs(acts) do
        local w = start()
        w.set(PEOPLE, 30)
        act(w.NS)
        w.prune()
        w.known(name .. ": the prune kept to the confirmed limit")
        w.answer(false)
        w.limits(30, 365, 50, name)
        w.m.__popups = {}
        w.set(PEOPLE, 60)
        assertEqual(w.m.__popups[1], Q, name .. ": the next shorter value still asks")
        w.answer(false)
    end
end)

test("retention_no_dialog: a client with no dialog to spare keeps the confirmed value", function()
    -- red under: StaticPopup_Show's nil answer ignored
    local w = start()
    w.m.__popupsFull = true
    w.set(PEOPLE, 30)
    w.limits(30, 365, 50)
end)

test("retention_no_redraws: No has an open page read the value back", function()
    -- red under: no RefreshScalars after the write (the slider kept showing the refused value)
    local w = start()
    w.set(PEOPLE, 30)
    local real, seen = w.NS.Helpers.RefreshScalars, nil
    w.NS.Helpers.RefreshScalars = function() seen = w.NS.GetSetting(PEOPLE) end
    w.answer(false)
    w.NS.Helpers.RefreshScalars = real
    assertEqual(seen, 365)
end)

-- ── a rule that keeps fewer (Never delete) ───────────────────────────────────────────────────

local KQ = "BETTERWHO_KEEP_LESS"
local GROUPED, MIN, OFTEN = "global.retention.keep.grouped", "global.retention.keep.groupedMin", "global.retention.keep.often"

-- `start`, with Keep people for at its 30 days and Zul, 100 days gone, kept by one group with the player alone.
local function startKept()
    local w = start()
    w.NS.db.global.people[w.key].groups = { { start = os.time() - 100 * DAY, stop = os.time() - 100 * DAY + 60 } }
    w.set(PEOPLE, 30)
    w.answer(true)
    w.prune()
    w.known("precondition: the group keeps them")
    w.m.__popups = {}
    function w.answerKept(yes) w.m.__answerPopup(KQ, yes) end
    return w
end

test("keep_less_asks: turning off the rule that keeps someone asks, No keeps it, Yes lets them go", function()
    for _, yes in ipairs({ false, true }) do
        local w = startKept()
        w.set(GROUPED, false)
        assertEqual(w.m.__popups[1], KQ)
        local d = w.m.__popup(KQ)
        assertEqual(d.text_arg1 .. "|" .. d.text_arg2, "Turn off Grouped with you?|1")
        w.prune()
        -- red under: the rules read straight from the settings while the question is up
        w.known("nobody goes while it asks")
        w.answerKept(yes)
        assertEqual(w.NS.GetSetting(GROUPED), not yes)
        w.prune()
        assertEqual(w.NS.db.global.people[w.key] ~= nil, not yes)
    end
end)

test("keep_less_minimum: raising how many it takes asks the same way, lowering it does not", function()
    local w = startKept()
    w.set(MIN, 2)
    -- red under: a higher minimum taken for a longer limit
    assertEqual(w.m.__popup(KQ).text_arg1, "Change Groups it takes to 2?")
    w.answerKept(false)
    assertEqual(w.NS.GetSetting(MIN), 1)
    w.NS.db.global.people[w.key].groups[2] = { start = os.time() - 100 * DAY, stop = os.time() - 100 * DAY + 60 }
    w.m.__popups = {}
    w.set(MIN, 2)
    assertEqual(#w.m.__popups, 0, "two groups still keep them")
    w.set(MIN, 1)
    w.set(OFTEN, true)
    assertEqual(#w.m.__popups, 0, "keeping more asks nothing")
end)

test("keep_less_nobody: with nobody to lose it asks nothing and counts at once", function()
    local w = startKept()
    w.NS.Store.SetNote(w.key, "Good tank")
    w.NS.db.global.people[w.key].note = "Good tank"
    w.set(GROUPED, false)
    assertEqual(#w.m.__popups, 0)
    assertEqual(w.NS.GetSetting(GROUPED), false)
    -- red under: the old value held for good once no question came
    assertFalse(w.NS.StoreKeep.ByRule({ groups = { {}, {} } }, w.NS.StoreKeep.Rules()))
end)

test("keep_less_ways_out: another question, a logout and the addon turned off all count as No", function()
    local acts = {
        other   = function(w) w.set(CAP, 10) end,
        logout  = function(w) w.m.__logout() end,
        disable = function(w) w.set("enabled", false) end,
    }
    for name, act in pairs(acts) do
        local w = startKept()
        w.set(GROUPED, false)
        assertTrue(w.m.__popup(KQ) ~= nil, name .. ": precondition")
        act(w)
        assertEqual(w.NS.GetSetting(GROUPED), true, name)
        if name ~= "logout" then assertEqual(w.m.__popup(KQ), nil, name .. ": no question left") end
    end
end)

-- `n` more players 100 days gone, each with a group and, with `talked`, a whisper; and everyone there is.
local function crowd(w, n, talked)
    local at = os.time() - 100 * DAY
    for i = 1, n do
        local name = "Extra" .. i
        w.NS.Store.Record({ name = name, level = 10, zone = "Duskwood", source = "who", t = at })
        local p = w.NS.db.global.people[w.NS.Store.Key(name)]
        p.groups, p.contacts = { { start = at, stop = at + 60 } }, talked and { { t = at } } or nil
    end
end

local function everyone(w)
    local n = 0
    for _ in pairs(w.NS.db.global.people) do n = n + 1 end
    return n
end

local function untilAsked(w, dialog)
    for _ = 1, 60 do
        if w.m.__popup(dialog) then return w.m.__popup(dialog) end
        w.m.__fireTimers()
    end
    error("nothing was asked")
end

local CONTACT = "global.retention.keep.contact"

test("keep_less_two_rules: a question is counted again once another rule goes, and Yes deletes what it says", function()
    for _, yes in ipairs({ false, true }) do
        local w = startKept()
        w.set(PEOPLE, 365)
        crowd(w, 7, true)
        w.set(PEOPLE, 30)
        w.answer(true)
        w.set(GROUPED, false)
        assertEqual(w.m.__popup(KQ).text_arg2, "1", "the whispers keep the other seven")
        w.set(CONTACT, false)   -- the groups keep them, as long as nobody answers the first
        assertEqual(w.NS.GetSetting(CONTACT), false)
        w.m.__fireTimers()
        -- red under: the first question left up with its old number (Yes on "1" deleted eight)
        assertEqual(untilAsked(w, KQ).text_arg2, "8")
        w.prune()
        assertEqual(everyone(w), 8, "nobody goes while it asks")
        w.answerKept(yes)
        assertEqual(w.NS.GetSetting(GROUPED), not yes)
        w.prune()
        assertEqual(everyone(w), yes and 0 or 8)
    end
end)

test("keep_less_while_counting: rules turned off, or days accepted, before a count ends start it again", function()
    local acts = {
        -- red under: each count finding nobody, for it takes the other rule as still on
        rules = function(w) w.set(GROUPED, false) w.set(CONTACT, false) end,
        -- red under: a count that goes by the days there were when it began
        days  = function(w)
            w.set(CONTACT, false)
            for _ = 1, 60 do w.m.__fireTimers() end
            w.set(PEOPLE, 30)
            w.set(GROUPED, false)
            w.answer(true)
        end,
    }
    for name, act in pairs(acts) do
        local w = startKept()
        w.set(PEOPLE, 365)
        local n = w.NS.Store.CHUNK_PEOPLE * 2
        crowd(w, n, name == "rules")
        if name == "rules" then w.set(PEOPLE, 30) w.answer(true) end
        w.m.__popups = {}
        act(w)
        local d = untilAsked(w, KQ)
        assertEqual((d.text_arg2:gsub(",", "")), tostring(n + 1), name)
        w.prune()
        assertEqual(everyone(w), n + 1, name .. ": nobody goes unasked")
        w.answerKept(true)
        w.prune()
        assertEqual(everyone(w), 0, name)
    end
end)

test("keep_less_declined: the question a newer one puts away starts no count, and the newer one is answered", function()
    local w = startKept()
    w.set(PEOPLE, 365)
    w.NS.Store.Record({ name = "Tam", level = 10, zone = "Duskwood", source = "who", t = os.time() - 100 * DAY })
    local tam = w.NS.Store.Key("Tam")
    w.NS.db.global.people[tam].contacts = { { t = os.time() - 100 * DAY } }
    w.set(PEOPLE, 30)
    w.answer(true)
    w.set(GROUPED, false)
    w.set(CONTACT, false)
    for _ = 1, 5 do w.m.__fireTimers() end
    assertEqual(w.m.__popup(KQ).text_arg1, "Turn off In contact with you?")
    assertEqual(w.NS.GetSetting(GROUPED), true, "put back")
    w.answerKept(true)
    w.prune()
    assertEqual(w.NS.db.global.people[tam], nil)
    w.known("the group still keeps this one")
end)

test("keep_less_damaged: a stored rule of the wrong type is measured as its default, and asks", function()
    for path, bad in pairs({ [MIN] = "1", [GROUPED] = "yes" }) do
        local w = startKept()
        w.NS.db.global.retention.keep[path:match("[^%.]+$")] = bad
        w.NS.PageRows.ApplyCache()
        w.set(path, path == MIN and 3 or false)
        -- red under: text taken for a value nothing is less than, and Zul deleted unasked
        assertTrue(w.m.__popup(KQ) ~= nil, path)
        w.answerKept(false)
        w.prune()
        w.known(path)
    end
end)

test("keep_less_clean_up: the capital clean-up's question goes when a rule changes under it", function()
    local w = start()
    w.set(OFTEN, true)
    w.m.StaticPopup_Show("BETTERWHO_CLEAN_PLATES", "3", "2")
    w.set(OFTEN, false)
    for _ = 1, 5 do w.m.__fireTimers() end
    -- red under: a Yes that removes more players than the two it named
    assertEqual(w.m.__popup("BETTERWHO_CLEAN_PLATES"), nil)
end)

test("keep_less_defaults: Defaults asks when the defaults keep fewer, and not otherwise", function()
    local w = start()
    assertEqual(w.NS.PageRows.DefaultsShortens(), false)
    w.set(OFTEN, true)
    -- red under: Defaults measured by the day limits alone
    assertEqual(w.NS.PageRows.DefaultsShortens(), true)
end)
