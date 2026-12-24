-- tests/test_compat.lua — core/Compat.lua: the client questions and name readers routed to
-- LibKa0s-Compat-1.0, and the world reads the simulator answers (compat, clients-§3).
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("compat: the client key matches the kit profile this run loads", function()
    -- red under: a stub that reads the wrong WOW_PROJECT_* constant
    assertEqual(NS.Compat.ClientKey(), T.forever and "forever" or "retail")
    assertEqual(NS.Compat.IsForever(), T.forever)
    assertEqual(NS.Compat.IsRetail(), not T.forever)
end)

test("compat: every world read answers a plain value, and the API's absence answers no", function()
    local realCombat, realInst, realGroup = M.InCombatLockdown, M.IsInInstance, M.IsInGroup
    M.InCombatLockdown = function() return true end
    M.IsInInstance = function() return true, "raid" end
    M.IsInGroup = function() return true end
    local inside, kind = NS.Compat.IsInInstance()
    assertEqual(NS.Compat.InCombatLockdown(), true)
    assertEqual(inside, true)
    assertEqual(kind, "raid")
    assertEqual(NS.Compat.IsInGroup(), true)
    M.InCombatLockdown, M.IsInInstance, M.IsInGroup = nil, nil, nil
    inside, kind = NS.Compat.IsInInstance()
    -- red under: a read that calls an absent global
    assertEqual(NS.Compat.InCombatLockdown(), false)
    assertEqual(inside, false)
    assertEqual(kind, "none")
    assertEqual(NS.Compat.IsInGroup(), false)
    M.InCombatLockdown, M.IsInInstance, M.IsInGroup = realCombat, realInst, realGroup
end)

test("compat: a secret unit name is never answered", function()
    local real = M.UnitName
    M.UnitName = function() return T.secret("Somebody"), nil end
    local name = NS.Compat.UnitCharacterName("target")
    M.UnitName = real
    -- red under: a reader that hands a secret on
    assertEqual(name, nil)
end)

test("compat: the simulator wraps every member that is not a fact of the install (Sim-1.0 H2)", function()
    local seam = NS.SimSeam
    local wrapped = {}
    for _, k in ipairs(seam:Keys()) do wrapped[k] = true end
    for _, k in ipairs({ "InCombatLockdown", "IsInInstance", "IsInGroup" }) do
        assertTrue(wrapped[k], k .. " is wrapped by the seam")
    end
    for _, k in ipairs({ "IsForever", "ClientKey", "UnitCharacterName" }) do
        assertTrue(not wrapped[k], k .. " is pure and never wrapped")
    end
end)
