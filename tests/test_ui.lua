-- tests/test_ui.lua — core/Tip.lua (NS.Tip, every control's tooltip) and core/UI.lua (NS.UI: the
-- button and its tones, the checkbox row, the empty pane's line), with the library and without it.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local loadDegraded = dofile("tests/degraded_env.lua")

-- Run `fn(tip)` with a recording GameTooltip in mock `m`: its lines, its owner, whether it shows.
local function withTip(m, fn)
    local real = m.GameTooltip
    local tip = { lines = {}, shown = false }
    function tip:SetOwner(o, anchor) self.owner, self.anchor, self.lines, self.point = o, anchor, {}, nil end
    function tip:GetOwner() return self.owner end
    function tip:IsOwned(o) return self.owner == o end
    function tip:SetText(s) self.lines = { s } end
    function tip:AddLine(s) self.lines[#self.lines + 1] = s end
    function tip:Show() self.shown = true end
    function tip:Hide() self.shown = false end
    function tip:IsShown() return self.shown end
    function tip:ClearAllPoints() self.point = nil end
    function tip:SetPoint(...) self.point = { ... } end
    m.GameTooltip = tip
    local ok, err = pcall(fn, tip)
    m.GameTooltip = real
    if not ok then error(err, 0) end
end

local function hoverCase(ns, m)
    withTip(m, function(tip)
        local b = m.CreateFrame("Button", nil, m.UIParent)
        local own, word = 0, "Runs the search"
        b:SetScript("OnEnter", function() own = own + 1 end)
        ns.Tip.Attach(b, function() return word end, "Search")
        b:__fire("OnEnter")
        assertEqual(own, 1, "the control's own hover script still runs")
        assertTrue(tip.shown, "shown")
        assertEqual(table.concat(tip.lines, "|"), "Search|Runs the search")
        b:__fire("OnLeave")
        assertFalse(tip.shown, "a leave hides it")
        word = nil
        b:__fire("OnEnter")
        assertFalse(tip.shown, "a function that answers nil shows none")
        -- a second call changes the words and hooks nothing more
        ns.Tip.Attach(b, "Stops it")
        b:__fire("OnEnter")
        assertEqual(own, 3)
        assertEqual(table.concat(tip.lines, "|"), "Stops it", "a string, with no title")
        -- another control owns the tooltip by now: this one's leave keeps it
        tip.owner = {}
        b:__fire("OnLeave")
        assertTrue(tip.shown, "a leave never hides another control's tooltip")
    end)
end

test("tip_hover: Attach shows the title and the text on hover, reads a function each time, and hides its own", function()
    hoverCase(NS, M)
end)

test("tip_placement: a chrome control's tooltip is asked above it, a body one's beside the window", function()
    local lib = M.LibStub("LibKa0s-Tooltip-1.0")
    local real, kinds = lib.ShowLines, {}
    lib.ShowLines = function(_, _, _, kind) kinds[#kinds + 1] = kind or "body" end
    for _, place in ipairs({ "chrome", false }) do
        local b = M.CreateFrame("Button", nil, M.UIParent)
        NS.Tip.Attach(b, "x", nil, place or nil)
        b:__fire("OnEnter")
    end
    lib.ShowLines = real
    assertEqual(table.concat(kinds, ","), "chrome,body")
end)

-- The look a button wears now: its fill and its label's color, as strings.
local function rgb(r, g, b) return ("%.2f %.2f %.2f"):format(r or -1, g or -1, b or -1) end
local function fillOf(b) return rgb(b:GetBackdropColor()) end
local function token(name) return rgb(NS.Skin.Color(name)) end

-- WCAG contrast of two { r, g, b }.
local function contrast(a, b)
    local function lum(c)
        local function f(x) return x <= 0.03928 and x / 12.92 or ((x + 0.055) / 1.055) ^ 2.4 end
        return 0.2126 * f(c[1]) + 0.7152 * f(c[2]) + 0.0722 * f(c[3])
    end
    local x, y = lum(a), lum(b)
    if x < y then x, y = y, x end
    return (x + 0.05) / (y + 0.05)
end

test("ui_button_tone: Continue and Stop are a see-through wash with a colored edge and a readable label, on every skin", function()
    local source, skin = NS.SkinChoice()
    local ok, err = pcall(function()
        for tone, name in pairs({ good = "sem.good", bad = "sem.bad" }) do
            local clicks = 0
            local b = NS.UI.Button(M.UIParent, 80, "Go", function() clicks = clicks + 1 end, { tone = tone, tip = "Go on" })
            local plain = NS.UI.Button(M.UIParent, 80, "Go", function() end)
            local painted
            b.wash.SetColorTexture = function(_, r, g, bl, a) painted = { r, g, bl, a } end
            assertEqual(b.text:GetText(), "Go")
            for _, opt in ipairs(NS.SKIN_OPTIONS) do
                local on = tone .. " on " .. opt.value
                NS.ApplySkinChoice("ka0s", opt.value)
                local c = { NS.Skin.Color(name) }
                -- red under: the whole button filled with the color
                for _, look in ipairs({ { "OnEnter", NS.UI.TONE_HOVER }, { "OnLeave", NS.UI.TONE_REST } }) do
                    b:__fire(look[1])
                    assertTrue(b.wash:IsShown() and painted[4] == look[2] and look[2] < 0.5, on .. " " .. look[1])
                    assertEqual(rgb(painted[1], painted[2], painted[3]), token(name), on)
                    local ground = { NS.Skin.Color("win.bg") }
                    local under = {}
                    for i = 1, 3 do under[i] = c[i] * look[2] + ground[i] * (1 - look[2]) end
                    local got = contrast({ b.text:GetTextColor() }, under)
                    assertTrue(got >= 4.5, ("%s %s: a label at %.1f to 1"):format(on, look[1], got))
                end
                assertEqual(fillOf(b), token("win.bg"), on .. ": over the window's ground")
                b:SetEnabled(false)
                b:__fire("OnDisable")
                assertFalse(b.wash:IsShown(), on .. " disabled has no wash")
                assertEqual(fillOf(b), fillOf(plain), on .. " disabled is a plain button")
                assertEqual(rgb(b.text:GetTextColor()), token("text.disabled"))
                b:SetEnabled(true)
                b:__fire("OnEnable")
                assertTrue(b.wash:IsShown(), "enabled again")
            end
            assertTrue(NS.UI.TONE_HOVER > NS.UI.TONE_REST, "a hover is stronger")
            b:__fire("OnClick", "LeftButton")
            assertEqual(clicks, 1)
            assertEqual((NS.Tip.Read(b)), "Go on", "its tooltip")
        end
    end)
    NS.ApplySkinChoice(source, skin)
    if not ok then error(err, 0) end
end)

test("ui_button_icon: an icon button shows its icon, smaller than the button", function()
    local b = NS.UI.Button(M.UIParent, 18, "", function() end, { height = 18, icon = "close", tip = "Removes it" })
    assertEqual(b.icon:GetTexture(), NS.Icon("close"))
    assertTrue(NS.Icon("close") ~= nil)
end)

test("ui_button_mark: an arrow beside a button's words is a catalog icon in the label's own color, on every skin", function()
    local source, skin = NS.SkinChoice()
    local ok, err = pcall(function()
        for name, side in pairs({ ["chevron-left"] = "LEFT", ["chevron-right"] = "RIGHT" }) do
            for _, primary in ipairs({ false, true }) do
                local b = NS.UI.Button(M.UIParent, 80, "Guilds", function() end, { mark = name, markSide = side, primary = primary })
                assertTrue(NS.Icon(name) ~= nil, name)
                assertEqual(b.mark:GetTexture(), NS.Icon(name))
                assertEqual((b.mark:GetPoint(1)), side)
                assertEqual(b.text:GetText(), "Guilds")
                local function same(what)
                    assertEqual(rgb(b.mark:GetVertexColor()), rgb(b.text:GetTextColor()), what)
                end
                for _, opt in ipairs(NS.SKIN_OPTIONS) do
                    NS.ApplySkinChoice("ka0s", opt.value)
                    -- red under: a mark in the color of the skin before, or that stays as the label lights up
                    same(opt.value)
                    b:__fire("OnEnter")
                    same(opt.value .. " hovered")
                    b:__fire("OnLeave")
                    same(opt.value .. " left")
                    b:SetEnabled(false)
                    b:__fire("OnDisable")
                    same(opt.value .. " disabled")
                    b:SetEnabled(true)
                    b:__fire("OnEnable")
                    same(opt.value .. " enabled")
                end
                NS.UI.SetPrimary(b, not primary)
                same("turned")
            end
        end
    end)
    NS.ApplySkinChoice(source, skin)
    if not ok then error(err, 0) end
end)

test("ui_button_primary: the next step wears the skin's own primary button", function()
    local b = NS.UI.Button(M.UIParent, 80, "Search", function() end, { primary = true })
    assertEqual(fillOf(b), token("btnPrimary.bg"))
end)

test("ui_checkbox: a box and a label with no backdrop, painted by SetChecked and clicked anywhere", function()
    local clicks = 0
    local c = NS.UI.Checkbox(M.UIParent, "Remind me", function() clicks = clicks + 1 end, { width = 200, tip = "At login" })
    local states = {}
    c.box.SetChecked = function(_, on) states[#states + 1] = tostring(on) end
    c:SetChecked(true)
    c:SetChecked(nil)
    c:__fire("OnClick", "LeftButton")
    assertEqual(c:GetBackdrop(), nil, "no backdrop round the row")
    assertEqual(table.concat(states, ","), "true,false")
    assertEqual(clicks, 1)
    assertEqual(c.text:GetText(), "Remind me")
    assertEqual((NS.Tip.Read(c)), "At login")
end)

test("ui_list_row: the picked row has a black ground and an accent outline, and a pooled row loses them", function()
    local row = M.CreateFrame("Frame", nil, M.UIParent)
    NS.UI.ListRow(row, { stripe = true })
    assertEqual(row.pickMark, nil, "nothing is built for a row never picked")
    NS.UI.ListRow(row, { stripe = true, selected = true })
    -- red under: the skin's own faint selection wash
    assertTrue(row.pickMark:IsShown() and row.pickGround:IsShown())
    assertEqual(#row.pickMark.edges, 4)
    NS.UI.ListRow(row, { stripe = true, hover = true })
    assertEqual(row.pickMark:IsShown(), false)
    assertEqual(row.pickGround:IsShown(), false)
end)

test("ui_list_row_pixel: the picked row's four edges are one screen pixel at any scale, and follow a new scale", function()
    local row = M.CreateFrame("Frame", nil, M.UIParent)
    local scale, real = 0.71, M.PixelUtil
    row.GetEffectiveScale = function() return scale end
    M.PixelUtil = { GetPixelToUIUnitFactor = function() return 768 / 1440 end }
    local ok, err = pcall(function()
        for _, s in ipairs({ 0.71, 1, 1.3 }) do
            scale = s
            NS.UI.ListRow(row, { selected = true })
            local e, px = row.pickMark.edges, 768 / 1440 / s
            -- red under: a left bar 4 units wide, the others one UI unit
            assertEqual(e[1]:GetWidth(), px, "left at " .. s)
            assertEqual(e[2]:GetWidth(), px, "right at " .. s)
            assertEqual(e[3]:GetHeight(), px, "top at " .. s)
            assertEqual(e[4]:GetHeight(), px, "bottom at " .. s)
        end
    end)
    M.PixelUtil = real
    if not ok then error(err, 0) end
end)

test("ui_rule_scale: a new window scale sizes every section line again, with no repaint of its own", function()
    local host, real = M.CreateFrame("Frame", nil, M.UIParent), M.PixelUtil
    local rule = NS.UI.Rule(host)
    host.GetEffectiveScale = function() return 0.8 end
    M.PixelUtil = { GetPixelToUIUnitFactor = function() return 768 / 1440 end }
    NS.Window.Show()
    local ok, err = pcall(NS.Window.ApplySettings)
    M.PixelUtil = real
    NS.Window.Hide()
    if not ok then error(err, 0) end
    -- red under: a line sized once, 1 pixel or 2 after the scale slider moved
    assertEqual(rule:GetHeight(), 768 / 1440 / 0.8)
end)

test("ui_picktext: an empty pane's line is centered and muted", function()
    local fs = NS.UI.PickText(M.CreateFrame("Frame", nil, M.UIParent), "Pick a guild")
    assertEqual(fs:GetText(), "Pick a guild")
    assertEqual(fs:GetJustifyH(), "CENTER")
    assertEqual(rgb(fs:GetTextColor()), token("text.muted"))
end)

test("ui_degraded: with no library the tooltip, the button, the checkbox and the line still work", function()
    local NS2, M2 = loadDegraded()
    hoverCase(NS2, M2)
    local b = NS2.UI.Button(M2.UIParent, 80, "Stop", function() end, { tone = "bad", tip = "Stops" })
    b:SetEnabled(false)
    b:__fire("OnDisable")
    assertEqual(b.text:GetText(), "Stop")
    NS2.UI.Button(M2.UIParent, 18, "", function() end, { icon = "close" })
    b = NS2.UI.Button(M2.UIParent, 80, "Guilds", function() end, { mark = "chevron-left" })
    assertEqual(b.text:GetText(), "Guilds", "the label alone")
    assertEqual(b.mark, nil)
    NS2.UI.Checkbox(M2.UIParent, "Remind me", function() end):SetChecked(true)
    assertEqual(NS2.UI.PickText(M2.UIParent, "Pick"):GetText(), "Pick")
end)

test("ui_icontext: game art in a line of text takes the library's crop, and is no text without the library", function()
    assertEqual(NS.IconText(136241, 14), "|T136241:14:14:0:0:100:100:8:92:8:92|t")
    assertEqual(NS.IconText(nil, 14), "")
    assertEqual(loadDegraded().IconText(136241, 14), "")
end)

test("tip_style_degraded: without the library the client's own tooltip has the same lines", function()
    local NS2, m = loadDegraded()
    withTip(m, function(tip)
        local f = m.CreateFrame("Frame", nil, m.UIParent)
        NS2.Tip.Attach(f, { NS2.Tip.Fact("Race", "Gnome"), NS2.Tip.Hint("Click it.") }, "Someone")
        f:__fire("OnEnter")
        -- red under: a list handed to SetText
        assertEqual(#tip.lines, 4)
        assertEqual(tip.lines[1], "Someone")
        assertTrue(tip.lines[2]:find("• Race:", 1, true) ~= nil and tip.lines[2]:find("Gnome", 1, true) ~= nil, tip.lines[2])
        assertEqual(tip.lines[4], "Click it.")
    end)
end)
