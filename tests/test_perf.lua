-- tests/test_perf.lua — every declared perf bucket is reached by a real bracket (performance).
local T = _G.BW_TEST
local NS = T.NS
local test, assertTrue, assertEqual = T.test, T.assertTrue, T.assertEqual

test("perf: the perf window's title is the short brand", function()
    -- red under: a perf window titled "Ka0s Better Who"
    assertEqual(NS.Perf.title, "Better Who")
end)

test("perf: windowRender is noted while a capture is on, and nothing is noted while off", function()
    -- red under: a Render with no bracket, or a bracket that notes with capture off
    local P = NS.Perf
    local realNote, seen = P.Note, {}
    P.Note = function(key) seen[key] = (seen[key] or 0) + 1 end
    P.on = false
    NS.Window.Show()
    NS.Window.Render()
    local off = seen.windowRender
    P.on = true
    NS.Window.Render()
    P.on = false
    P.Note = realNote
    NS.Window.Hide()
    assertTrue(off == nil, "a bracket noted with capture off")
    assertTrue((seen.windowRender or 0) >= 1, "windowRender was never reached")
end)
