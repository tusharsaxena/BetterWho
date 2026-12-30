-- tests/run.lua — Ka0s Better Who's headless runner: the load list, the lifecycle kick and the
-- suite list, on the vendored kit (tests/_kit/). Run from the repo root, under the Forever profile
-- only (clients-§6): `KA0S_KIT_CLIENT=forever lua tests/run.lua`.

local Kit        = dofile("tests/_kit/framework.lua")
local Loader     = dofile("tests/_kit/loader.lua")
dofile("tests/client_pin.lua")(Loader)   -- Forever-only: every run is the Forever profile (clients-§9)
local buildMocks = dofile("tests/wow_mock.lua")

local mocks = buildMocks()
local NS = {}
Loader.addonName = "BetterWho"

-- The vendored library, read out of LibKa0s.xml in XML order (the TOC reaches it through that .xml
-- file, which tocFiles cannot see); a short hand list would test stubs and stay green.
local LIB_FILES = Loader.libKa0sFiles()
-- The addon's own files come from the TOC, so the runner cannot drift from what the client loads.
local ADDON_FILES = Loader.tocFiles("BetterWho.toc")

Loader.loadAll(LIB_FILES, NS, mocks)
Loader.loadAll(ADDON_FILES, NS, mocks)

-- Mirror the in-game lifecycle: OnInitialize builds the store, applies the skin, registers the
-- slash commands and the settings category.
NS.addon:OnInitialize()
-- The first-run skin picker previews through test mode; the suites that want it open it themselves.
NS.db.profile.skin.pickerSeen = true
NS.HideSkinPicker()
-- The suites' clock stands still and their /who server answers at once, so the gap between two sends is off in the
-- shared instance. The cases about it put it on (test_who, test_searchtab, test_sim).
NS.WhoRunner.GAP = 0
-- The suites count the people they put in: the player's own character joins none of their histories. Its own suite
-- (test_self) puts the reads back.
local askSelf = NS.Self.Ask
NS.Self.Ask = function() end

-- The live halves the surface-parity cases compare each degradation stub against.
Kit.setSurfaceSource{
    ["LibKa0s-Options-1.0"]   = NS.Helpers,
    ["LibKa0s-DebugLog-1.0"]  = NS.DebugLog,
    ["LibKa0s-Slash-1.0"]     = NS.Slash,
    ["LibKa0s-Launcher-1.0"]  = NS.Launcher,
    ["LibKa0s-Lifecycle-1.0"] = NS.Lifecycle,
    ["LibKa0s-Bus-1.0"]       = mocks.LibStub("LibKa0s-Bus-1.0", true),
    ["LibKa0s-Schema-1.0"]    = mocks.LibStub("LibKa0s-Schema-1.0", true),
}

-- ---------------------------------------------------------------------------------------------
-- FRESH INSTANCES: a case that needs its own addon (combat on from the start, a stubbed slash table
-- at login) builds one in its own mock, so no state leaks into the shared instance. Each factory
-- answers (NS, mock, mock) and takes `opts.mock`, a function run on the new mock before any file loads.
-- ---------------------------------------------------------------------------------------------
local function newAddon(opts)
    opts = opts or {}
    local m, iNS = buildMocks(), {}
    if opts.mock then opts.mock(m) end
    -- The kit's AceDB fake resolves a SavedVariables NAME against the real _G.
    _G.BetterWhoDB, _G.BetterWhoPerfDB = nil, nil
    Loader.loadAll(LIB_FILES, iNS, m)
    Loader.loadAll(ADDON_FILES, iNS, m)
    if not opts.self then iNS.Self.Ask = function() end end
    return iNS, m, m
end

-- ... plus OnInitialize (ADDON_LOADED), then the one login event LibKa0s-Skin-1.0's EllesmereUI
-- retry frame hears on its own, so it is not left standing in a registration survey.
local function bootAddon(opts)
    local iNS, env, m = newAddon(opts)
    iNS.addon:OnInitialize()
    local skin = m.LibStub("LibKa0s-Skin-1.0", true)
    local retry = skin and skin.__euiEventFrame
    if retry then retry:__fire("OnEvent", "PLAYER_LOGIN") end
    return iNS, env, m
end

-- ... plus OnEnable (PLAYER_LOGIN). The first-run skin picker is marked seen first (its preview is
-- test mode, which a case would otherwise find on).
local function enableAddon(opts)
    local iNS, env, m = bootAddon(opts)
    iNS.db.profile.skin.pickerSeen = true
    iNS.addon:OnEnable()
    return iNS, env, m
end

_G.BW_TEST = Kit.expose{
    NS = NS, mocks = mocks, Loader = Loader, askSelf = askSelf,
    kit = Kit,
    loadedAddonFiles = ADDON_FILES,
    loadedLibFiles   = LIB_FILES,
    -- the fresh-instance factories
    newAddon = newAddon, bootAddon = bootAddon, enableAddon = enableAddon,
    -- the client profile, WoW Forever's in every run (tests/client_pin.lua)
    forever = true,
    root = ".",
    secret = Kit.secret, isSecret = Kit.isSecret,
}

-- The diagnostics contract's facts (tests/_kit/test_diagnostics_contract.lua).
Kit.diagnostics = {
    brand       = NS.Constants.BRAND,
    dispatch    = function(line) NS.Slash:OnSlash(line) end,
    console     = function() return NS.DebugLog end,
    setDebug    = function(on) NS.State.debug = on and true or false end,
    setDisabled = function(off) NS.SetByPath("enabled", not off) end,
    reset       = function() NS.DebugLog:Clear() end,
}

-- The typed-value gate (skinning-§1): the meaning colors (skinning-§9) and the game's own art,
-- each with why it stays a value.
Kit.skinValues = {
    calls = { Colored = { 2, 3, 4 }, Escape = { 2, 3, 4 }, tone = { 2, 3, 4 } },
    rows  = {
        { file = "modules/CardView.lua", substring = "TempPortraitAlphaMask", category = "white base for tinting",
            why = "a white disc for the dot of an item without an enchant, colored by two skin tokens where it is drawn" },
        { file = "modules/ModelView.lua", substring = "common-button-square-gray", cause = "A7",
            why = "the picture's buttons wear the game's own art, as its character window does (owner, 2026-12-27; docs/ARCHITECTURE.md)" },
    },
}

-- A sample person every window over the cards has something to say about, in test mode's world.
local function samplePerson()
    if not NS.IsTestMode() then NS.ToggleTestMode() end
    for key in pairs(NS.TestData.Root().people) do
        if NS.CardData.Statistics(key) and NS.Talents.For(key) and #NS.CardData.Seen(key) > 0
            and #NS.CardData.Interactions(key).rows > 0 then return key end
    end
    error("no sample person has statistics, talents, sightings and interactions")
end

-- A window over the sample world, shown by `open(key)`; `win.Frame` answers its frame.
local function windowSurface(name, win, open)
    return { name = name, build = function()
        assert(open(samplePerson()), name .. " did not open")
        return win.Frame()
    end }
end

-- The kit calls this after every surface (a surface has no reset of its own): everything shut, test mode off.
local function shutAll()
    NS.Modal.Close()
    NS.SearchBuilder.Close()
    NS.Popup.Hide()
    NS.PartySummary.Hide()
    if NS.ExportWindow(true) then NS.ExportWindow(true):Hide() end
    if NS.PartySummary.Notice() then NS.PartySummary.Notice():Clear() end
    NS.db.profile.party.show = NS.defaults.profile.party.show
    if NS.IsTestMode() then NS.ToggleTestMode() end
    NS.Window.Hide()
    NS.DebugLog:Hide()
end

-- The skin-switch test (skinning-§1, §9): every window this addon owns, over the sample world so each is full.
-- red under: a window that keeps its colors when the skin changes (no NS.Skin or NS.SkinPaint behind what it draws)
Kit.skinSwitch = {
    owner = "BetterWho",
    skin  = function() return mocks.LibStub("LibKa0s-Skin-1.0") end,
    reset = shutAll,
    surfaces = {
        { name = "the Better Who window", build = function()
            NS.Window.Show()
            return NS.Window.Frame()
        end },
        { name = "the Better Who window in test mode", build = function()
            if not NS.IsTestMode() then NS.ToggleTestMode() end
            return NS.Window.Frame()
        end },
        windowSurface("the Better Who window with a person's card", NS.Window, NS.MainWindow.ShowCard),
        windowSurface("the full card", NS.Popup, NS.Popup.Show),
        windowSurface("the interactions window", NS.Interactions, NS.Interactions.Open),
        windowSurface("the whereabouts window", NS.Whereabouts, NS.Whereabouts.Open),
        windowSurface("the gear window", NS.GearWindow, NS.GearWindow.Open),
        windowSurface("the talents window", NS.TalentWindow, NS.TalentWindow.Open),
        windowSurface("the statistics window", NS.StatsWindow, NS.StatsWindow.Open),
        windowSurface("the search builder", NS.SearchBuilder, function()
            return NS.SearchBuilder.Open({ spec = "10-20" })
        end),
        windowSurface("the party summary", NS.PartySummary, function()
            return NS.PartySummary.Open(NS.TestData.PartyRun())
        end),
        { name = "the party summary's notice", build = function()
            samplePerson()
            NS.db.profile.party.show = "notice"
            assert(NS.PartySummary.Ask(NS.TestData.PartyRun()), "the notice shows")
            return NS.PartySummary.Notice():Frame()
        end },
        windowSurface("the export window", { Frame = function() return NS.ExportWindow():GetFrame() end },
            function() return NS.HistoryTab.Export() end),
        { name = "the debug console", expect = "texture", build = function()
            NS.DebugLog:Show()
            return NS.DebugLog._frameForTest
        end },
    },
}

Kit.run{
    dir = "tests/",
    suites = {
        "test_loadorder",
        "test_schema",
        "test_settings",
        "test_retention",
        "test_locale",
        "test_database",
        "test_bus",
        "test_shared",
        "test_store",
        "test_store_roster",
        "test_capture",
        "test_storekeep",
        "test_storebudget",
        "test_storeclean",
        "test_storesides",
        "test_groups",
        "test_contacts",
        "test_ratings",
        "test_partyrun",
        "test_inspect",
        "test_inspect_nearby",
        "test_inspect_when",
        "test_inspect_stats",
        "test_self",
        "test_statistics",
        "test_talents",
        "test_who",
        "test_searchwords",
        "test_guildroster",
        "test_whohook",
        "test_hooks",
        "test_api",
        "test_slash",
        "test_ui",
        "test_window",
        "test_mainwindow",
        "test_searchbuilder",
        "test_searchstart",
        "test_searchtab",
        "test_card",
        "test_popup",
        "test_fullcard",
        "test_scanstate",
        "test_scanbar",
        "test_modal",
        "test_personfacts",
        "test_cardfacts",
        "test_gearwindow",
        "test_everytip",
        "test_talentlink",
        "test_unittip",
        "test_partysummary",
        "test_drafts",
        "test_endtoend",
        "test_lettermenu",
        "test_filterbar",
        "test_history",
        "test_insights",
        "test_guilds",
        "test_reads",
        "test_saved",
        "test_tips",
        "test_tips_data",
        "test_compat",
        "test_compat_inspect",
        "test_sim",
        "test_testdata",
        "test_launcher",
        "test_keybinds",
        "test_skinsetup",
        "test_perf",
        "test_surface_parity",
        "test_vendor_sync",
        "test_debugtrace",
        -- slash-commands-§7: drives OnEnable and full disable/enable cycles on the shared
        -- environment, so it runs after every suite that reads a registration set.
        "test_disabled",
        "test_diagnostics",
        "test_docs",
        { name = "test_diagnostics_contract", dir = "tests/_kit/" },
        { name = "test_eol", dir = "tests/_kit/" },
        { name = "test_prose", dir = "tests/_kit/" },
        { name = "test_layout_cap", dir = "tests/_kit/" },
        { name = "test_lizard_sighted", dir = "tests/_kit/" },
        { name = "test_skin_values", dir = "tests/_kit/" },
        { name = "test_skin_switch", dir = "tests/_kit/" },
        { name = "test_client_globals", dir = "tests/_kit/" },
        { name = "test_toc_paths", dir = "tests/_kit/" },
        { name = "test_foreverdb_loads", dir = "tests/_kit/" },
    },
}
