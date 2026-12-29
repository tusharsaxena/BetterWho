-- tests/test_keybinds.lua — the key bindings: Show window (launcher-§6) and Look up your target.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("keybinds: Bindings.xml is two CLICK lines in this addon's category, no header, no default", function()
    local list = T.assertBindingsXml("Bindings.xml", {
        category = "BINDING_HEADER_BETTERWHO",
        commands = NS.BINDINGS,
        brand    = NS.Constants.BRAND,
        env      = M,
    })
    assertEqual(#list, 2)
    assertEqual(NS.BINDINGS[1].command, "CLICK BetterWhoToggleWindow:LeftButton", "Show window is first")
    assertEqual(_G["BINDING_NAME_CLICK BetterWhoToggleWindow:LeftButton"], "Toggle Better Who window")
    assertEqual(NS.BINDINGS[2].command, "CLICK BetterWhoLookUpTarget:LeftButton")
    assertEqual(_G["BINDING_NAME_CLICK BetterWhoLookUpTarget:LeftButton"], "Look up your target")
    assertTrue(#NS.BINDINGS[2].tooltip > 0)
end)

test("keybinds: the bound button is plain and runs the window's one toggle handler", function()
    NS.Window.Hide()
    local button = NS.Window.__toggleButton
    assertTrue(button ~= nil, "the binding button exists by its permanent name")
    assertEqual(button.__name, "BetterWhoToggleWindow", "the permanent name")
    assertEqual(button.__template, nil, "a plain button, no secure template")
    button:GetScript("OnClick")(button, "LeftButton")
    assertTrue(NS.Window.IsShown(), "one press shows the window")
    button:GetScript("OnClick")(button, "LeftButton")
    assertTrue(not NS.Window.IsShown(), "a second press hides it")
end)

test("keybinds: a press while stood down refuses on the toggle verb's line", function()
    NS.Window.Hide()
    NS.SetByPath("enabled", false)
    M.__resetPrinted()
    local button = NS.Window.__toggleButton
    button:GetScript("OnClick")(button, "LeftButton")
    local printed = M.__printed()
    NS.SetByPath("enabled", true)
    assertTrue(not NS.Window.IsShown(), "the press showed the window while stood down")
    assertEqual(#printed, 1, "the press refuses on one line")
    assertTrue(printed[1]:find(NS.Slash:DisabledLine(), 1, true) ~= nil, printed[1])
end)

test("keybinds: the General page ends with the Keybindings tab over NS.BINDINGS (options-ui-§20)", function()
    local rows = NS.Helpers.KeybindRows and NS.Helpers.KeybindRows({ bindings = NS.BINDINGS })
    assertTrue(rows ~= nil, "the library draws the tab's rows from NS.BINDINGS")
end)

test("keybinds: Look up your target opens the target's card and inspects them, as the unit menu's entry does", function()
    local button = NS.Window.__lookUpButton
    assertEqual(button.__name, "BetterWhoLookUpTarget", "the permanent name")
    assertEqual(button.__template, nil, "a plain button, no secure template")
    local before = NS.Store.Attach({})
    local cap, combat, zone, request = NS.db.profile.capture, M.InCombatLockdown, M.__context.zone, NS.Inspect.Request
    local cities, asked = cap.cities, {}
    NS.Inspect.Request = function(unit, manual) asked[#asked + 1] = unit .. ":" .. tostring(manual) return "queued" end
    cap.cities, M.__context.zone = "lookups", "Orgrimmar"
    M.InCombatLockdown = function() return true end
    M.__units.target = { name = "Kim", guid = "Player-1-0K", level = 60, class = "Warrior", classToken = "WARRIOR",
        race = "Orc", sex = 2 }
    local ok, err = pcall(function()
        button:GetScript("OnClick")(button, "LeftButton")
        local key = NS.Store.Key("Kim")
        assertTrue(NS.Popup.IsShown(), "in combat as well")
        assertEqual(NS.Popup.Key(), key)
        assertEqual(asked[#asked], "target:true", "an inspect by hand")
        -- red under: a lookup held to In capital cities
        assertTrue(NS.Store.Person(key) ~= nil and NS.Store.Person(key).lastSeen ~= nil, "and recorded")
        NS.Popup.Hide()
        -- your own character: its card, read by its own calls and not by an inspect
        local rescan, read = NS.Self.Rescan, 0
        NS.Self.Rescan = function() read = read + 1 return true end
        asked = {}
        M.__units.target = { name = "Me", guid = M.__playerGUID }
        M.__resetPrinted()
        button:GetScript("OnClick")(button, "LeftButton")
        NS.Self.Rescan = rescan
        -- red under: "Target another player first." on yourself
        assertEqual(NS.Popup.Key(), NS.Self.Key())
        assertTrue(NS.Popup.IsShown())
        assertTrue(read > 0, "read again")
        assertEqual(#asked, 0)
        assertEqual(#M.__printed(), 0)
        NS.Popup.Hide()
        -- nobody, a creature: one line and no card
        asked = {}
        for _, unit in ipairs({ false, { name = "Hogger", guid = "Creature-0-1", player = false } }) do
            M.__units.target = unit or nil
            M.__resetPrinted()
            button:GetScript("OnClick")(button, "LeftButton")
            assertEqual(#M.__printed(), 1)
            assertTrue(M.__printed()[1]:find("Target another player first.", 1, true) ~= nil, M.__printed()[1])
            assertTrue(not NS.Popup.IsShown())
        end
        assertEqual(#asked, 0)
    end)
    M.__units.target, M.InCombatLockdown, M.__context.zone, cap.cities, NS.Inspect.Request = nil, combat, zone, cities, request
    NS.Popup.Hide()
    NS.Store.Attach(before)
    if not ok then error(err, 0) end
end)
