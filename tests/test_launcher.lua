-- tests/test_launcher.lua — one LDB object, registered on enable, its menu onto the verbs' handlers.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("launcher: the object is the brand, the 128 px logo, registered once OnEnable runs", function()
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    assertTrue(NS.Launcher:IsRegistered(), "registered")
    local obj = NS.Launcher:Object()
    assertEqual(obj.label, "Ka0s Better Who")
    assertEqual(obj.icon, NS.Constants.LOGO_ICON_PATH)
    assertEqual(obj.type, "launcher")
end)

test("launcher: left-click opens the settings panel through the same opener as /bwho config", function()
    local real, opened = NS.OpenOptionsPanel, 0
    NS.OpenOptionsPanel = function() opened = opened + 1 end
    NS.Launcher:Object().OnClick(nil, "LeftButton")
    NS.OpenOptionsPanel = real
    assertEqual(opened, 1)
end)

--- A headless MenuUtil whose rows keep their callbacks: CreateContextMenu runs the generator.
local function openMenu()
    local root = { rows = {} }
    local function row(kind, label, a, b)
        local e = { kind = kind, label = label, enabled = true }
        if kind == "checkbox" then e.isSelected, e.onSelect = a, b else e.onSelect = a end
        function e.SetEnabled(_, on) e.enabled = on and true or false end
        root.rows[#root.rows + 1] = e
        return e
    end
    function root.CreateTitle(_, label) return row("title", label) end
    function root.CreateCheckbox(_, label, isSelected, onSelect) return row("checkbox", label, isSelected, onSelect) end
    function root.CreateButton(_, label, onClick) return row("button", label, onClick) end
    local realMU = M.MenuUtil
    M.MenuUtil = { CreateContextMenu = function(owner, gen) gen(owner, root) end }
    NS.Launcher:Object().OnClick(nil, "RightButton")
    M.MenuUtil = realMU
    return root.rows
end

local function entry(rows, label)
    for _, r in ipairs(rows) do if r.label == label then return r end end
end

test("launcher: the menu is Enabled, Locked, Test mode, Sim mode, Show window in that order (launcher-§2)", function()
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    local out = {}
    for _, r in ipairs(openMenu()) do if r.kind == "checkbox" then out[#out + 1] = r.label end end
    assertEqual(table.concat(out, "|"), "Enabled|Locked|Test mode|Sim mode|Show window")
end)

test("launcher: each entry runs the verb's own handler and reads its state", function()
    NS.db.profile.skin.pickerSeen = true
    NS.addon:OnEnable()
    NS.Window.Hide()
    local show = entry(openMenu(), "Show window")
    assertTrue(not show.isSelected(), "unticked while the window is closed")
    show.onSelect()
    assertTrue(NS.Window.IsShown(), "Show window opens the window")
    entry(openMenu(), "Show window").onSelect()
    assertTrue(not NS.Window.IsShown(), "a second click closes it")
    entry(openMenu(), "Locked").onSelect()
    assertTrue(NS.GetSetting("locked") == true, "Locked writes the lock")
    entry(openMenu(), "Locked").onSelect()
    assertTrue(NS.GetSetting("locked") == false, "and unlocks")
    entry(openMenu(), "Test mode").onSelect()
    assertTrue(NS.IsTestMode(), "Test mode turns test mode on")
    entry(openMenu(), "Test mode").onSelect()
    assertTrue(not NS.IsTestMode(), "and off")
end)
