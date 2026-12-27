-- tests/degraded_env.lua — a REAL library-absent load: the addon's TOC files with every
-- libs/LibKa0s file left out, so each setup file takes its degradation stub (testing-§8).
return function()
    local Loader     = dofile("tests/_kit/loader.lua")
    local buildMocks = dofile("tests/wow_mock.lua")
    Loader.addonName = "BetterWho"
    local mocks2, NS2 = buildMocks(), {}
    -- The kit's AceDB fake resolves a SavedVariables NAME against the real _G, so the last fresh
    -- instance's saved tables (tests/_kit/loader.lua) would otherwise be adopted by this load.
    _G.BetterWhoDB, _G.BetterWhoPerfDB = nil, nil
    -- The stubs' chat lines go to the recorder, not the terminal running the suite.
    mocks2.__quiet = {}
    mocks2.print = function(...) mocks2.__quiet[#mocks2.__quiet + 1] = table.concat({ ... }, " ") end
    Loader.loadAll(Loader.tocFiles("BetterWho.toc"), NS2, mocks2)
    return NS2, mocks2
end
