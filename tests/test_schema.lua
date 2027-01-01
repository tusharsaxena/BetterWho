-- tests/test_schema.lua — the schema, the single write seam and the minimap row's inversion.
local T = _G.BW_TEST
local NS = T.NS
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

test("schema: every row resolves against the defaults tree", function()
    assertEqual(NS.ValidateSchema(), 0)
end)

test("schema: every row carries a group, a label and a desc (options-ui-§13)", function()
    for _, row in ipairs(NS.Schema) do if row.type ~= "note" then
        assertTrue(type(row.group) == "string", tostring(row.path) .. " has no group")
        assertTrue(type(row.label) == "string", tostring(row.path) .. " has no label")
        -- a function tooltip (LibKa0s v1.129.0, Options 40) counts when it answers a non-empty string
        local tip = row.tooltip
        if type(tip) == "function" then tip = tip(row) end
        assertTrue(type(row.desc) == "string" or (type(tip) == "string" and tip ~= ""), tostring(row.path) .. " has no desc")
    end end
end)

test("schema: the Master controls come first, General visibility omitted, Test mode present", function()
    local paths = {}
    for i, row in ipairs(NS.Schema) do if row.path then paths[row.path] = i end end
    assertEqual(paths.enabled, 1, "Enable Better Who opens the General page")
    assertTrue(paths.visibility == nil, "no General visibility row: the window is opened by the player")
    assertTrue(paths["state.testMode"] ~= nil, "Test mode row")
    assertTrue(paths["state.sim"] ~= nil, "Sim mode row, beside Test mode (compose minor 19)")
    assertTrue(paths[NS.Constants.MINIMAP_PATH] ~= nil, "Minimap button row")
end)

-- RV-BW (LibKa0s#167, v1.148.0): FadeRows' opt-in fourth row, sizing the library's own windows.
test("window tab: Tool window scale is the fourth row, 0.5 to 2, default 1", function()
    -- red under: FadeRows without `toolScale`, or a profile default without the key
    local rows = {}
    for _, row in ipairs(NS.Schema) do if row.group == "Window" then rows[#rows + 1] = row end end
    assertEqual(#rows, 4)
    local row = rows[4]
    assertEqual(row.path, "general.toolScale")
    assertEqual(row.type, "number")
    assertEqual(row.label, "Tool window scale")
    assertTrue(row.min == 0.5 and row.max == 2 and row.step == 0.05 and row.default == 1)
    assertTrue(row.disabledIf == nil, "the fade switch does not dim it")
    assertEqual(NS.db.profile.general.toolScale, 1, "the profile default")
    NS.SetByPath("general.toolScale", 1.5)
    assertEqual(NS.Widgets.ToolScale("BetterWho"), 1.5, "the fade source answers it")
    NS.SetByPath("general.toolScale", 1)
end)

-- R2-BW (LibKa0s#179, v1.149.0): the tooltip is composed from the windows settings/General.lua names. Better
-- Who opens six of the library's seven, and its Master controls hold a Master scale row.
test("window tab: Tool window scale's tooltip names this addon's own tool windows and Master scale", function()
    -- red under: `toolScale = true` (no window named), a window this addon cannot open named, one it
    -- opens left out, or masterScale left out
    local byPath = {}
    for _, row in ipairs(NS.Schema) do if row.path then byPath[row.path] = row end end
    local tip = byPath["general.toolScale"].desc
    for word, here in pairs({ ["debug console"] = true, copy = true, export = true, simulator = true,
        performance = true, ["skin picker"] = true, icon = false }) do
        assertEqual(tip:find(word, 1, true) ~= nil, here, word .. ": " .. tip)
    end
    assertEqual(byPath.scale.label, "Master scale", "the row the last sentence speaks of")
    assertEqual(tip, "Scales this addon's debug console, copy, export, simulator, performance and skin picker " ..
        "windows. Separate from Master scale.")
end)

test("window tab: a new Tool window scale reaches the open debug console at once", function()
    -- red under: a host onChange in place of the library's
    NS.DebugLog:Show()
    local f = NS.DebugLog._frameForTest
    assertTrue(f ~= nil and f:IsShown(), "the console is open")
    local set, get, got = rawget(f, "SetScale"), rawget(f, "GetScale"), {}
    f.SetScale = function(_, s) got[#got + 1] = s end
    f.GetScale = function() return got[#got] or 1 end
    NS.SetByPath("general.toolScale", 1.5)
    NS.SetByPath("general.toolScale", 1)
    f.SetScale, f.GetScale = set, get
    NS.DebugLog:Hide()
    assertEqual(table.concat(got, ","), "1.5,1", "resized while open, and back")
end)

test("schema: a write through the seam lands in the profile and reaches its reaction", function()
    NS.SetByPath("scale", 1.5)
    assertEqual(NS.db.profile.scale, 1.5)
    assertEqual(NS.GetSetting("scale"), 1.5)
    NS.SetByPath("scale", 1)
end)

test("schema: the minimap row says SHOWN while LibDBIcon's stored key says hidden (launcher-§3)", function()
    NS.SetByPath(NS.Constants.MINIMAP_PATH, false)
    assertTrue(NS.db.global.minimap.hide == true, "hide stored")
    assertFalse(NS.GetSetting(NS.Constants.MINIMAP_PATH))
    assertTrue(NS.db.global.minimap.shown == nil, "no `shown` twin is stored")
    NS.SetByPath(NS.Constants.MINIMAP_PATH, true)
    assertFalse(NS.db.global.minimap.hide)
end)

test("schema: the reset-all veto keeps the minimap row and every profile row out of the walk", function()
    NS.SetByPath(NS.Constants.MINIMAP_PATH, false)
    NS.SetByPath("locked", true)
    NS.Helpers.RestoreAllDefaults()
    -- The reset re-arms the first-run picker, whose preview is test mode: close it quietly.
    NS.db.profile.skin.pickerSeen = true
    NS.HideSkinPicker()
    if NS.IsTestMode() then NS.ToggleTestMode() end
    assertTrue(NS.db.global.minimap.hide == true, "the minimap row survived Reset all settings")
    assertFalse(NS.GetSetting("locked"), "the profile reset restored `locked`")
    NS.SetByPath(NS.Constants.MINIMAP_PATH, true)
end)

-- options-ui-§2 (LibKa0s v1.130.0, Options 41): the Reset all settings confirmation is a StaticPopup
-- at DIALOG, above the page's combat cover, so its press and its OnAccept each ask the library's
-- O.RefuseInCombat; a refused act writes nothing, and the library prints its gray notice once.
test("schema: Reset all settings refuses in combat on the press and on the accept, through the library", function()
    local iNS, m = T.enableAddon()
    local popup = m.StaticPopupDialogs.BETTERWHO_RESET_ALL
    iNS.SetByPath("scale", 1.5)
    local realCombat = m.InCombatLockdown
    m.InCombatLockdown = function() return true end
    m.__resetPrinted()
    m.__popups = {}
    iNS.ConfirmResetAll()
    -- red under: a press that shows the confirmation in combat
    assertEqual(#m.__popups, 0, "no confirmation in combat")
    popup.OnAccept()
    -- red under: an accept that resets the profile mid-combat, past the library's lock
    assertEqual(iNS.GetSetting("scale"), 1.5, "the accept wrote nothing")
    local notice, notices = m.LibStub("LibKa0s-Options-1.0").STRINGS.COMBAT_LOCKED_NOTICE, 0
    for _, line in ipairs(m.__printed()) do
        if line:find(notice, 1, true) then notices = notices + 1 end
        assertTrue(not line:find(iNS.L["All settings reset to defaults."], 1, true), "no reset line")
    end
    assertEqual(notices, 1, "the library's notice (through the addon's printer), once for both refusals")
    -- out of combat the same press and accept run
    m.InCombatLockdown = realCombat
    iNS.ConfirmResetAll()
    assertEqual(m.__popups[1], "BETTERWHO_RESET_ALL", "the confirmation shows")
    popup.OnAccept()
    assertEqual(iNS.GetSetting("scale"), iNS.defaults.profile.scale, "the accept reset the profile")
end)
