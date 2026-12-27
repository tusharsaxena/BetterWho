-- tests/run.lua — Ka0s Better Who's headless runner: the load list, the lifecycle kick and the
-- suite list, on the vendored kit (tests/_kit/). Run from the repo root, once per client profile
-- (clients-§6): `lua tests/run.lua` (Retail) and `KA0S_KIT_CLIENT=forever lua tests/run.lua`.

local Kit        = dofile("tests/_kit/framework.lua")
local Loader     = dofile("tests/_kit/loader.lua")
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
    NS = NS, mocks = mocks, Loader = Loader,
    kit = Kit,
    loadedAddonFiles = ADDON_FILES,
    loadedLibFiles   = LIB_FILES,
    -- the fresh-instance factories
    newAddon = newAddon, bootAddon = bootAddon, enableAddon = enableAddon,
    -- the client profile this run loads (clients-§6): both run, one per invocation.
    forever = os.getenv("KA0S_KIT_CLIENT") == "forever",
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
    rows  = {},
}

-- The skin-switch test (skinning-§1): every surface this addon paints.
Kit.skinSwitch = {
    owner = "BetterWho",
    skin  = function() return mocks.LibStub("LibKa0s-Skin-1.0") end,
    surfaces = {
        { name = "the Better Who window", build = function()
            NS.Window.Show()
            return NS.Window.Frame()
        end, reset = function() NS.Window.Hide() end },
        { name = "the Better Who window in test mode", build = function()
            if not NS.IsTestMode() then NS.ToggleTestMode() end
            return NS.Window.Frame()
        end, reset = function()
            if NS.IsTestMode() then NS.ToggleTestMode() end
            NS.Window.Hide()
        end },
        { name = "the debug console", expect = "texture", build = function()
            NS.DebugLog:Show()
            return NS.DebugLog._frameForTest
        end, reset = function() NS.DebugLog:Hide() end },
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
        "test_statistics",
        "test_talents",
        "test_who",
        "test_whohook",
        "test_hooks",
        "test_slash",
        "test_ui",
        "test_window",
        "test_mainwindow",
        "test_searchbuilder",
        "test_searchstart",
        "test_searchtab",
        "test_card",
        "test_popup",
        "test_modal",
        "test_unittip",
        "test_partysummary",
        "test_endtoend",
        "test_lettermenu",
        "test_filterbar",
        "test_history",
        "test_insights",
        "test_guilds",
        "test_saved",
        "test_tips",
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
