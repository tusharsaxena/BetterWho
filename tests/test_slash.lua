-- tests/test_slash.lua — NS.COMMANDS and the dispatcher (slash-commands).
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local loadDegraded = dofile("tests/degraded_env.lua")

local function names()
    local out = {}
    for i, e in ipairs(NS.COMMANDS) do out[i] = e[1] end
    return out
end

local function indexOf(verb)
    for i, e in ipairs(NS.COMMANDS) do if e[1] == verb then return i end end
end

test("slash: every entry is a positional triple", function()
    for _, e in ipairs(NS.COMMANDS) do
        assertTrue(type(e[1]) == "string" and type(e[2]) == "string" and type(e[3]) == "function",
            "malformed entry " .. tostring(e[1]))
    end
end)

test("slash: the reserved verbs are all present, `skin` directly after `config`", function()
    for _, verb in ipairs({ "help", "config", "skin", "get", "set", "list", "reset", "resetall",
        "version", "debug", "perf", "diagnostics", "enable", "disable" }) do
        assertTrue(indexOf(verb) ~= nil, "missing reserved verb " .. verb .. ": " .. table.concat(names(), ","))
    end
    assertEqual(indexOf("skin"), indexOf("config") + 1, "skin follows config (skinning-§3)")
    assertTrue(indexOf("diag") == nil and indexOf("dump") == nil, "no diagnostics alias (debug-logging-§14)")
end)

test("slash: /bwho lock and /bwho unlock write `locked` through the seam and echo it", function()
    M.__resetPrinted()
    NS.Slash:OnSlash("lock")
    assertTrue(NS.GetSetting("locked") == true, "lock")
    local out = table.concat(M.__printed(), "\n")
    assertTrue(out:find("locked", 1, true) ~= nil, "echo: " .. out)
    NS.Slash:OnSlash("unlock")
    assertTrue(NS.GetSetting("locked") == false, "unlock")
end)

test("slash: /bwho test flips test mode, and again turns it off", function()
    NS.Slash:OnSlash("test")
    assertTrue(NS.IsTestMode(), "on")
    NS.Slash:OnSlash("test")
    assertTrue(not NS.IsTestMode(), "off")
end)

test("slash: the stub's one library string is pinned to the live major", function()
    local NS2 = loadDegraded()
    T.assertLibraryConstant(NS2.Slash.__disabledLineFormat, "LibKa0s-Slash-1.0", "DISABLED_LINE_FORMAT")
end)

test("slash: the stub's capture line comes out of the locale table", function()
    local NS2 = loadDegraded()
    NS2.L["Not available during a performance capture."] = "Pas maintenant."
    -- red under: the English text typed into the stub's PerfHeldLine (settings/Slash.lua)
    assertEqual(NS2.Slash:PerfHeldLine(), "Pas maintenant.")
end)

test("slash: on a library-absent load, /bwho enable still lands through writeThrough", function()
    local NS2 = loadDegraded()
    NS2.addon:OnInitialize()
    NS2.Slash:OnSlash("disable")
    assertTrue(NS2.db.profile.enabled == false, "disable wrote through the hollow seam")
    NS2.Slash:OnSlash("enable")
    assertTrue(NS2.db.profile.enabled == true, "enable wrote through the hollow seam")
end)

-- THE /bw CLAIM (the owner's ruling of 2026-12-24: /bw, /bwho and /betterwho). /bwho and /betterwho
-- are registered on every install; /bw only when nothing else holds it at login (settings/Slash.lua's
-- ClaimBW, run from OnEnable). Each case boots its own addon, with or without another addon's /bw in
-- the client's slash tables before PLAYER_LOGIN.
local function withSlashTables(extra)
    return function(m)
        m.SlashCmdList = {}
        m.hash_SlashCmdList = {}
        if extra then extra(m) end
    end
end

test("slash_bw_claim_free: with /bw free, /bw, /bwho and /betterwho all reach the dispatcher", function()
    local iNS, m = T.enableAddon{ mock = withSlashTables() }
    local AceConsole = m.LibStub("AceConsole-3.0")
    -- red under: an OnEnable that never runs ClaimBW, or a ClaimBW that refuses a free /bw
    assertEqual(m.SlashCmdList.ACECONSOLE_BW ~= nil, true, "/bw registered")
    assertEqual(m.SLASH_ACECONSOLE_BW1, "/bw")
    assertTrue(m.SlashCmdList.ACECONSOLE_BWHO ~= nil, "/bwho registered")
    assertTrue(m.SlashCmdList.ACECONSOLE_BETTERWHO ~= nil, "/betterwho registered")
    assertTrue(iNS.IsSlashClaimed("/bw"), "the check sees this addon's own /bw once claimed")
    -- the claim makes /bw the primary the help header names
    m.__resetPrinted()
    AceConsole:__slash("bw", "help")
    local out = table.concat(m.__printed(), "\n")
    assertTrue(out:find("/bw", 1, true) ~= nil, "/bw help printed the index: " .. out)
    assertTrue(iNS.ClaimBW(), "a second claim answers true and registers nothing twice")
end)

test("slash_bw_claim_taken: with BigWigs holding /bw, /bw is left alone and /bwho is registered", function()
    local bigwigs = function() end
    local iNS, m = T.enableAddon{ mock = withSlashTables(function(mm)
        mm.SlashCmdList.BIGWIGS = bigwigs
        mm.SLASH_BIGWIGS1 = "/bw"
        mm.SLASH_BIGWIGS2 = "/bigwigs"
    end) }
    -- red under: a ClaimBW that registers /bw over another addon's
    assertEqual(m.SlashCmdList.ACECONSOLE_BW, nil, "/bw not registered by Better Who")
    assertEqual(m.SlashCmdList.BIGWIGS, bigwigs, "BigWigs keeps its handler")
    assertEqual(m.SLASH_BIGWIGS1, "/bw", "BigWigs keeps its alias")
    assertTrue(m.SlashCmdList.ACECONSOLE_BWHO ~= nil, "/bwho registered")
    assertEqual(m.SLASH_ACECONSOLE_BWHO1, "/bwho")
    assertTrue(m.SlashCmdList.ACECONSOLE_BETTERWHO ~= nil, "/betterwho registered")
    assertTrue(not iNS.ClaimBW(), "the claim answers false while /bw is taken")
end)

test("slash: the /bw check reads the client's hash cache and any alias case", function()
    local iNS = T.enableAddon{ mock = withSlashTables(function(mm)
        mm.hash_SlashCmdList["/BW"] = function() end
    end) }
    assertTrue(iNS.IsSlashClaimed("/bw"), "a hash-cache entry claims /bw")
    local iNS2, m2 = T.enableAddon{ mock = withSlashTables(function(mm)
        mm.SlashCmdList.OTHER = function() end
        mm.SLASH_OTHER1 = "/BW"
    end) }
    assertTrue(iNS2.IsSlashClaimed("/bw"), "an upper-case alias claims /bw")
    assertEqual(m2.SlashCmdList.ACECONSOLE_BW, nil, "and Better Who left it alone")
end)
