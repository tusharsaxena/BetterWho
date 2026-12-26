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

test("ui_button_tone: Continue's green and Stop's red fill only while they can be pressed, on every skin", function()
    local source, skin = NS.SkinChoice()
    local ok, err = pcall(function()
        for tone, name in pairs({ good = "sem.good", bad = "sem.bad" }) do
            NS.ApplySkinChoice("ka0s", "ka0s")
            local clicks = 0
            local b = NS.UI.Button(M.UIParent, 80, "Go", function() clicks = clicks + 1 end, { tone = tone, tip = "Go on" })
            local plain = NS.UI.Button(M.UIParent, 80, "Go", function() end)
            assertEqual(b.text:GetText(), "Go")
            assertEqual(fillOf(b), token(name), tone .. " fills with its color")
            assertEqual(rgb(b.text:GetTextColor()), token("win.bg"), "under a dark label")
            b:SetEnabled(false)
            b:__fire("OnDisable")
            assertEqual(fillOf(b), fillOf(plain), tone .. " disabled is a plain button")
            assertEqual(rgb(b.text:GetTextColor()), token("text.disabled"))
            NS.ApplySkinChoice("ka0s", "obsidian")
            assertEqual(fillOf(b), fillOf(plain), "and stays one over a skin switch")
            b:SetEnabled(true)
            b:__fire("OnEnable")
            assertEqual(fillOf(b), token(name), "enabled again, in the new skin's color")
            NS.ApplySkinChoice("ka0s", "azeroth")
            assertEqual(fillOf(b), token(name), "an enabled one follows a skin switch")
            b:__fire("OnClick", "LeftButton")
            assertEqual(clicks, 1)
            assertEqual((NS.Tip.Read(b)), "Go on", "its tooltip")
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
    NS2.UI.Checkbox(M2.UIParent, "Remind me", function() end):SetChecked(true)
    assertEqual(NS2.UI.PickText(M2.UIParent, "Pick"):GetText(), "Pick")
end)
