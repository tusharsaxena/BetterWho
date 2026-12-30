-- tests/test_api.lua — modules/API.lua: the public surface other addons call (public-api; the contract is
-- docs/ARCHITECTURE.md, Public API). Each case boots its own addon and calls it the way another addon does,
-- through the global, with the real full card behind it.
local T = _G.BW_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local NAME = "Zul Ironsky"   -- a WoW Forever name as a chat event's sender gives it

local function boot(opts)
    local iNS, m = T.enableAddon(opts)
    return iNS, m, m._G.BetterWho.API.v1
end

test("api_published: the global holds the versioned API and nothing else", function()
    local iNS, m = boot()
    local g, n = m._G.BetterWho, 0
    for k in pairs(g) do
        assertEqual(k, "API")
        n = n + 1
    end
    assertEqual(n, 1)
    -- red under: NS or NS.API itself published (v1 would sit at BetterWho.v1)
    assertTrue(g.API == iNS.API)
    assertEqual(g.v1, nil)
end)

test("api_open_card: another addon opens a player's full card by the chat sender's name", function()
    local iNS, _, api = boot()
    local key = iNS.Store.Key(NAME)
    assertTrue(api.OpenCard(NAME) == true, "a player never seen has a card too")
    assertTrue(iNS.Popup.IsShown())
    assertEqual(iNS.Popup.Key(), key)
    assertFalse(iNS.Window.IsShown(), "the full card, not the main window")
    -- the case and the spaces do not make another person
    -- red under: the name handed to the popup as its key
    assertTrue(api.OpenCard("  zul  ironsky "))
    assertEqual(iNS.Popup.Key(), key)
    assertTrue(api.OpenCard("Kimu"), "another person in the open card")
    assertEqual(iNS.Popup.Key(), iNS.Store.Key("Kimu"))
    -- a real player: the pretend history goes first
    -- red under: Popup.Show called without Hooks.Open's ending of test mode and a simulation
    iNS.ToggleTestMode()
    assertTrue(api.OpenCard(NAME))
    assertFalse(iNS.IsTestMode(), "test mode ended")
    assertTrue(iNS.Sim:Start({ scenario = "who" }), "a simulation runs")
    assertTrue(api.OpenCard(NAME))
    assertFalse(iNS.Sim:IsActive() == true, "the simulation ended")
    assertEqual(iNS.Popup.Key(), key)
end)

test("api_refuses_while_disabled: false while disabled or stood down, with nothing shown or printed", function()
    local iNS, m, api = boot()
    for _, hold in ipairs({ iNS.HOLD_DISABLED, iNS.HOLD_PERF }) do
        iNS.Lifecycle:Hold(hold)
        m.__resetPrinted()
        assertTrue(api.OpenCard(NAME) == false, hold .. ": false, not nil")
        assertFalse(iNS.Popup.IsShown(), hold .. ": no card")
        -- red under: Popup.Show's own refusal line printed for another addon's call
        assertEqual(#m.__printed(), 0, hold .. ": nothing printed")
        iNS.Lifecycle:Release(hold)
        assertTrue(api.OpenCard(NAME), hold .. ": back with the addon")
        iNS.Popup.Hide()
    end
    -- called while the addons still load: the settings are not there yet
    local _, early = T.newAddon()
    assertTrue(early._G.BetterWho.API.v1.OpenCard(NAME) == false, "before the settings load")
end)

test("api_bad_name_false: a name that names no player answers false and opens nothing", function()
    local iNS, _, api = boot()
    -- the last is a Battle.net friend's chat name, a token and not a character's
    for _, bad in ipairs({ "", "   ", 42, {}, true, T.secret(NAME), "|Kq12|k" }) do
        assertTrue(api.OpenCard(bad) == false, "refused")
        assertFalse(iNS.Popup.IsShown(), "no card")
    end
    assertTrue(api.OpenCard() == false, "no name")
    assertFalse(iNS.Popup.IsShown())
end)
