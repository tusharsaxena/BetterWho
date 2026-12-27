-- tests/test_diagnostics.lua — this addon's sections of the diagnostics report (debug-logging-§14).
-- The dispatcher contract is the kit's test_diagnostics_contract.
local T = _G.BW_TEST
local NS = T.NS
local test, assertTrue, assertEqual = T.test, T.assertTrue, T.assertEqual

-- Each report line is { tag, text }.
local function flat(report)
    local out = {}
    for i, line in ipairs(report.lines) do out[i] = tostring(line[1]) .. " " .. tostring(line[2]) end
    return table.concat(out, "\n")
end

test("diagnostics: the console's title is the short brand, the report's markers the full one", function()
    -- red under: a console titled "Ka0s Better Who", or markers that lost the Ka0s brand
    NS.DebugLog:Show()
    local f = NS.DebugLog._frameForTest
    NS.DebugLog:Hide()
    assertTrue(f ~= nil, "the console frame was built")
    assertEqual(f.titleText:sub(1, #"Better Who"), "Better Who")
    assertTrue(not f.titleText:find("Ka0s", 1, true), "the console title has no Ka0s: " .. f.titleText)
    local first = NS.DebugLog:BuildDiagnostics().lines[1]
    assertTrue(tostring(first[2]):find("Ka0s Better Who", 1, true) ~= nil,
        "the opening marker carries the full brand: " .. tostring(first[2]))
end)

test("diagnostics: the report carries this addon's sections and raises in none", function()
    local text = flat(NS.DebugLog:BuildDiagnostics())
    for _, needle in ipairs({ "schema stored=", "profile=", "enabled=", "window shown=", "capture seen=", "groups open=", "inspect requested=", "nearby inspects sent=", "statistics asked=", "boss kills in the last statistics=", "talents ranks=", "unit tooltip hook=", "skin engine=",
                              "rejected events" }) do
        assertTrue(text:find(needle, 1, true) ~= nil, "missing '" .. needle .. "' in:\n" .. text)
    end
    assertTrue(not text:find("raised", 1, true), "a section raised:\n" .. text)
end)

test("diagnostics: stood down, the state section says so and reads nothing else", function()
    NS.SetByPath("enabled", false)
    local text = flat(NS.DebugLog:BuildDiagnostics())
    NS.SetByPath("enabled", true)
    assertTrue(text:find("stood down: runtime state released", 1, true) ~= nil, text)
    assertTrue(text:find("window shown=", 1, true) == nil, "the state section read the window while stood down")
end)

test("diagnostics: the integrations section names the client, the /bw claim, the sim, the launcher and the hooks", function()
    local text = flat(NS.DebugLog:BuildDiagnostics())
    for _, needle in ipairs({ "client=", "slash: /bw=", "sim: active=", "launcher: registered=",
        "hooks: itemRef=" }) do
        assertTrue(text:find(needle, 1, true) ~= nil, "missing '" .. needle .. "' in:\n" .. text)
    end
end)

test("diagnostics: the history's build at load has its line, its time and memory (performance-§14)", function()
    local iNS, m = T.bootAddon()
    local function line() return flat(iNS.DebugLog:BuildDiagnostics()):match("history load: [^\n]*") end
    -- red under: a report without the line, or an OnInitialize that never warms the store
    assertTrue((line() or ""):find("^history load: moment=loading screen; %d+%.%d ms %+%d+%.%d MB %(Store.Warm, 0 people%)$") ~= nil,
        "the login's own build: " .. tostring(line()))
    local people = {}
    for i = 1, 3 do people["p" .. i] = {} end
    iNS.Store.Attach({ people = people })
    local at = 100
    m.debugprofilestop = function() at = at + 7.5 return at end
    iNS.Store.Warm()
    assertTrue((line() or ""):find("; 7.5 ms +", 1, true) ~= nil and line():find("(Store.Warm, 3 people)", 1, true) ~= nil,
        "the time is the build's: " .. tostring(line()))
    -- red under: a Warm that finds the roster made and writes its own nothing over the build's figures
    at = 100
    m.debugprofilestop = function() at = at + 1 return at end
    iNS.Store.Warm()
    assertTrue(line():find("; 7.5 ms +", 1, true) ~= nil, "a build is timed once: " .. tostring(line()))
end)
