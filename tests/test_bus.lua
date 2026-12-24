-- tests/test_bus.lua — the message catalog (architecture-§4).
local T = _G.BW_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("bus: the message is declared once, PascalCase on the wire", function()
    assertEqual(NS.MSG.TEST_MODE_CHANGED, "Ka0s_BetterWho_TestModeChanged")
end)

test("bus: the catalog is strict, so a misspelled constant raises instead of going silent", function()
    local ok = pcall(function() return NS.MSG.TEST_MODE_CHANGD end)
    assertTrue(not ok, "NS.MSG.TEST_MODE_CHANGD answered instead of raising")
end)

test("bus: a subscriber on its own target receives a published message", function()
    local target = NS.NewBusTarget()
    local got
    target:RegisterMessage(NS.MSG.TEST_MODE_CHANGED, function(_, on) got = on end)
    NS.bus:SendMessage(NS.MSG.TEST_MODE_CHANGED, true)
    assertEqual(got, true)
    target:UnregisterAllMessages()
end)
