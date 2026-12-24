-- tests/test_sim.lua — the in-game simulator's host (preview-mode, *The in-game simulator*):
-- the Sim mode pair, the refusals and the sample people. The scenarios are BW-TESTSIM's.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

test("sim: the instance is the library's, its verb /bwho sim", function()
    assertTrue(type(NS.Sim) == "table" and type(NS.Sim.RunVerb) == "function", "NS.Sim is built")
    assertFalse(NS.Sim:IsActive(), "nothing runs at load")
end)

test("sim: Sim mode reads the panel and ToggleSim opens and closes it", function()
    assertFalse(NS.IsSimMode(), "off at load")
    NS.ToggleSim()
    assertTrue(NS.IsSimMode(), "the toggle opened the sim panel")
    NS.ToggleSim()
    assertFalse(NS.IsSimMode(), "a second toggle closed it")
end)

test("sim: each refusal answers its own line, and none answers nil", function()
    local H = NS.SimHost
    assertEqual(H.Refusal(), nil, "nothing refuses out of combat, solo and outside")
    NS.ToggleTestMode()
    assertTrue(tostring(H.Refusal()):find("test mode", 1, true) ~= nil, "test mode refuses")
    NS.ToggleTestMode()
    NS.Window.Hide()
    local realGroup = M.IsInGroup
    M.IsInGroup = function() return true end
    assertTrue(tostring(H.Refusal()):find("in a group", 1, true) ~= nil, "a group refuses")
    M.IsInGroup = realGroup
    local realInst = M.IsInInstance
    M.IsInInstance = function() return true, "party" end
    assertTrue(tostring(H.Refusal()):find("in an instance", 1, true) ~= nil, "an instance refuses")
    M.IsInInstance = realInst
end)

test("sim: the sample people are the library's, per client", function()
    local people = NS.SampleCharacters()
    assertTrue(#people >= 1, "the library hands sample characters")
    for _, p in ipairs(people) do
        local name = type(p) == "table" and (p.name or p[1]) or p
        assertTrue(tostring(name):find("^Sample") or tostring(name):find("^Mock"), "a made-up name: " .. tostring(name))
    end
    assertEqual(NS.SAMPLE_CLIENT, T.forever and "forever" or "retail")
end)

test("sim: the stand-down stops a session and closes the panel", function()
    NS.ToggleSim()
    NS.SimStandDown()
    assertFalse(NS.IsSimMode(), "the stand-down closed the panel")
end)
