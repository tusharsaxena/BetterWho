local addonName, NS = ...
-- settings/General.lua — the landing page spec and the General page: Master controls, the Window tab
-- (the fade, options-ui-§24), the Skin tab and the Keybindings tab (options-ui-§13/§15/§20, skinning-§3).
--
-- LOAD-BEARING: registers FIRST among the pages, because page order is registration order.
local H = NS.Helpers
local L = NS.L
local C = NS.Constants
local P = NS.defaults.profile

-- The landing page (options-ui-§5): logo, tagline and the slash list, drawn by the library.
NS.LANDING = {
    logo     = C.LOGO_PATH,
    notes    = function() return NS.Meta("Notes") or "" end,
    sections = { {
        heading = L["Slash Commands"],
        rows    = function() return NS.Slash:LandingRows() end,
    } },
}

-- The global reset's confirmation (options-ui-§12). The popup sits at DIALOG, above the page's
-- combat cover, so the press and the accept each ask the library's refusal (options-ui-§2,
-- O.RefuseInCombat from LibKa0s Options 41): true in combat, having printed its notice once.
local function refusedInCombat()
    return type(H.RefuseInCombat) == "function" and H.RefuseInCombat("reset", "all") == true
end
StaticPopupDialogs.BETTERWHO_RESET_ALL = {
    text         = L["Reset this profile to the addon's defaults? Everything you have configured in it is discarded \226\128\148 your other profiles are not affected."],
    button1      = YES,
    button2      = NO,
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept     = function()
        if refusedInCombat() then return end
        NS.Helpers.RestoreAllDefaults()
        NS.Print(L["All settings reset to defaults."])
    end,
}
local function confirmResetAll()
    if refusedInCombat() then return end
    StaticPopup_Show("BETTERWHO_RESET_ALL")
end
NS.ConfirmResetAll = confirmResetAll   -- the Reset all settings button's press (tests/test_schema.lua)

--- The Reset position button's press: the window, the full card and the party summary, each by the file that owns its place.
function NS.ResetPosition()
    NS.Window.ResetPosition()
    NS.Popup.ResetPosition()
    NS.PartySummary.ResetPosition()
end

-- ---------------------------------------------------------------------------------------------
-- Master controls: one declaration, composed by the library (options-ui-§15). No General
-- visibility row: the window is opened by the player, never shown by a combat state. The Sim mode
-- row sits beside Test mode, on the launcher's own pair (core/SimSetup.lua; anti-pattern #112).
-- ---------------------------------------------------------------------------------------------
local DEBUG_CONSOLE_PATH = "state.debugConsole"
local TEST_MODE_PATH     = "state.testMode"

local masterRows, masterTail = H.MasterControls({
    prefix           = "",
    page             = "general",
    addonName        = C.BRAND,
    debugConsolePath = DEBUG_CONSOLE_PATH,
    minimapPath      = C.MINIMAP_PATH,
    testModePath     = TEST_MODE_PATH,
    omit             = { visibility = true },
    defaults         = { enabled = P.enabled, scale = P.scale, alpha = P.alpha, locked = P.locked },
    notes            = {
        scale   = L["Covers the Better Who window, the full card, the party summary and its small notice, and the windows opened from a card."],
        alpha   = L["Covers the Better Who window, the full card, the party summary and its small notice, and the windows opened from a card."],
        locked  = L["Locks the Better Who window in place and hides its resize grip."],
        resetPosition = L["The full card and the party summary go back to the center of the screen too, and the summary's small notice to the top."],
        simMode = L["The same as /bwho sim: ticked while the sim panel is open or a simulation runs. Ticking opens the panel, where you start a scenario; unticking stops a running one and closes the panel. Combat ends a simulation, and test mode must be off to start one."],
    },
    -- The Sim mode checkbox (compose minor 19): the SAME pair the launcher descriptor takes, so it
    -- runs the `sim` verb's own acts (core/SimSetup.lua).
    isSimMode        = NS.IsSimMode,
    toggleSim        = NS.ToggleSim,
    onResetPosition  = NS.ResetPosition,
    onResetAll       = confirmResetAll,
})

--- Scale, opacity and lock on every window of the addon that is open, and on the party summary's notice, each by the file
--- that owns it. `switched`: another profile's settings, not a change of this one's.
--- @param switched boolean|nil
function NS.ApplyDisplay(switched)
    NS.Window.ApplySettings()
    NS.Popup.ApplySettings()
    NS.PartySummary.ApplySettings(switched)
    NS.Modal.ApplySettings()
end

-- The reactions, also reached by a write-through on a hollow load (settings/Schema.lua announce).
NS.MasterReactions = {
    enabled = function() NS.SyncEnabledHold() end,
    scale   = function() NS.ApplyDisplay() end,
    alpha   = function() NS.ApplyDisplay() end,
    locked  = function() NS.Window.ApplySettings() end,
}

local function minimapStore()
    local g = NS.db and NS.db.global
    return type(g) == "table" and g.minimap or nil
end

local consoleCheckbox = NS.DebugLog:ConsoleCheckbox()
local rowStorage = {
    -- The label says shown, LibDBIcon's key says hidden: inverted here, once (launcher-§3).
    [C.MINIMAP_PATH] = {
        get = function() local t = minimapStore() return not (t and t.hide) end,
        set = function(v)
            local t = minimapStore()
            if t then t.hide = not v end
            NS.Launcher:SetShown(v and true or false)
        end,
    },
    [DEBUG_CONSOLE_PATH] = consoleCheckbox,
    [TEST_MODE_PATH] = {
        get = function() return NS.IsTestMode() end,
        set = function(v) if (v and true or false) ~= NS.IsTestMode() then NS.ToggleTestMode() end end,
    },
}

for _, row in ipairs(masterRows) do
    row.onChange = NS.MasterReactions[row.path]
    local storage = rowStorage[row.path]
    if storage then row.get, row.set = storage.get, storage.set end
end
NS.RegisterSchemaRows(masterRows)

-- ---------------------------------------------------------------------------------------------
-- The Window tab (options-ui-§24: after Master controls, before Skin and Keybindings): the library's
-- fade rows over `general.*` (defaults/Profile.lua), the sliders disabled while the fade is off, and Tool
-- window scale (LibKa0s#167), whose own onChange resizes the library's open windows. Declared here, so the tab sits where its group is declared.
-- The scale row's tooltip names what TOOL_SCALE lists (LibKa0s#179): the library windows this addon opens and no
-- others, so an icon browser added here one day joins the list. masterScale because Master controls hold a
-- Master scale row.
-- ---------------------------------------------------------------------------------------------
local TOOL_SCALE = {
    windows = { "debugConsole", "copy", "export", "simulator", "performance", "skinPicker" },
    masterScale = true,
}
NS.RegisterSchemaRows(H.FadeRows({ base = "general", toolScale = TOOL_SCALE }))

-- ---------------------------------------------------------------------------------------------
-- The skin choice: stored rows the Skin tab writes through NS.WriteSkinChoice (skipRender: the
-- tab draws them).
-- ---------------------------------------------------------------------------------------------
local SKIN = "Appearance"
local SD = P.skin
NS.RegisterSchemaRows({
    { path = "skin.source", page = "general", group = SKIN, skipRender = true,
      type = "string", widget = "Dropdown", values = NS.SKIN_SOURCE_OPTIONS, default = SD.source,
      label = L["Skin source"],
      desc = L["Where this addon's look comes from: the Ka0s skin chosen below, or EllesmereUI."],
      onChange = function(v) NS.ApplySkinChoice(v, nil) end },
    { path = "skin.skin", page = "general", group = SKIN, skipRender = true,
      type = "string", widget = "Dropdown", values = NS.SKIN_OPTIONS, default = SD.skin,
      label = L["Skin"],
      desc = L["The Ka0s skin this addon wears. Changes the window, the tool windows and the settings pages right away."],
      onChange = function(v) NS.ApplySkinChoice(nil, v) end },
    { path = "skin.ignorePanel", page = "general", group = SKIN, skipRender = true,
      type = "bool", default = SD.ignorePanel, label = L["Ignore settings panel"],
      desc = L["Keep this addon's settings panel in the game's own look. Its other surfaces still wear the skin."],
      onChange = function(v) NS.ApplySkinIgnore(v, nil) end },
    { path = "skin.ignoreFonts", page = "general", group = SKIN, skipRender = true,
      type = "bool", default = SD.ignoreFonts, label = L["Ignore fonts"],
      desc = L["Keep every font in this addon as the game draws it. The skin still colors the text."],
      onChange = function(v) NS.ApplySkinIgnore(nil, v) end },
    { path = "skin.font", page = "general", group = SKIN, skipRender = true,
      type = "string", default = SD.font, label = L["Font"],
      desc = L["The font this addon's text uses, over the skin's own. Empty keeps the skin's."],
      onChange = function(v) NS.ApplySkinOverride(v, nil) end },
    { path = "skin.texture", page = "general", group = SKIN, skipRender = true,
      type = "string", default = SD.texture, label = L["Texture"],
      desc = L["The texture this addon's bars use, over the skin's own. Empty keeps the skin's."],
      onChange = function(v) NS.ApplySkinOverride(nil, v) end },
    { path = "skin.outline", page = "general", group = SKIN, skipRender = true,
      type = "string", widget = "Dropdown", values = NS.SKIN_OUTLINE_OPTIONS, default = SD.outline,
      label = L["Font outline"],
      desc = L["Where the skin outlines this addon's text: all of it, its HUD text only, or nowhere."],
      onChange = function(v) NS.ApplySkinOutline(v) end },
    { path = "skin.pickerSeen", page = "general", group = SKIN, skipRender = true,
      type = "bool", default = SD.pickerSeen, label = L["Skin picker seen"],
      desc = L["Whether the first-run skin picker was closed on this profile."] },
})

local TABS = { tabs = {
    H.AppearanceTab({ owner = addonName, get = NS.SkinChoice, set = NS.WriteSkinChoice }),
    H.KeybindingsTab({ bindings = NS.BINDINGS }),
} }

local function build(mainCategory)
    local ctx = H.CreatePanel("BetterWhoGeneralPanel", "General", {
        pageKey         = "general",
        defaultsButton  = true,
        defaultsTooltip = H.ResetAllTooltip(H.KEYBINDS_UNCHANGED),
    })
    ctx.panel.defaultsOnClick = confirmResetAll
    H.SetRenderer(ctx, function(c)
        H.ClearScroll(c)
        H.RenderTabbedSchema(c, "general", { [H.MASTER_GROUP] = masterTail }, nil, TABS)
    end)
    return Settings.RegisterCanvasLayoutSubcategory(mainCategory, ctx.panel, "General")
end

NS.RegisterOptionsPage("general", "General", build)
