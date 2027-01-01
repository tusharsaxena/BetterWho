-- tests/test_mainwindow.lua — modules/MainWindow.lua and modules/SplitPane.lua (BW-WIN): the tab strip
-- (Who · Saved · Guilds · Search · Insights), the two panes (the tab's list on the left, the card
-- host on the right), the remembered tab, and the three openers MainWindow.Open, ShowCard and Toggle.
local T = _G.BW_TEST
local NS = T.NS
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local function fresh()
    if NS.IsTestMode() then NS.ToggleTestMode() end
    NS.Window.Hide()
    NS.MainWindow.ClearCard()
end

test("mainwindow_tabs_order: the strip is Who, Guilds, Search, Insights, left to right", function()
    fresh()
    assertEqual(table.concat(NS.MainWindow.TABS, ","), "search,guilds,history,insights")
    NS.MainWindow.Open()
    local f = NS.Window.Frame()
    assertTrue(f.tabStrip ~= nil, "the window has a tab strip")
    for _, key in ipairs(NS.MainWindow.TABS) do
        assertTrue(f.tabs[key] ~= nil, "a tab for " .. key)
        assertEqual(f.tabs[key].label:GetText(), NS.MainWindow.Label(key))
    end
    assertEqual(NS.MainWindow.Label("search"), "Who")
    assertEqual(NS.MainWindow.Label("history"), "Search", "the saved key stays, the name does not")
    assertEqual(NS.MainWindow.Label("insights"), "Insights")
    NS.Window.Hide()
end)

test("mainwindow_two_panes: the body splits into the list host on the left and the card host on the right", function()
    fresh()
    NS.MainWindow.Open()
    local f = NS.Window.Frame()
    assertTrue(f.split ~= nil and f.split.left ~= nil and f.split.right ~= nil, "two panes")
    assertTrue(f.cardHost ~= nil, "the card host")
    assertTrue(f.panes.search ~= nil and f.panes.insights ~= nil, "one list pane per tab")
    NS.Window.Hide()
end)

test("mainwindow_open_tab_remembered: Open(tab) selects the tab, stores it and the next open keeps it", function()
    fresh()
    NS.MainWindow.Open("history")
    assertEqual(NS.MainWindow.ActiveTab(), "history")
    assertEqual(NS.db.profile.window.tab, "history", "the tab is remembered in the profile")
    local f = NS.Window.Frame()
    assertTrue(f.panes.history:IsShown(), "its pane shows")
    assertFalse(f.panes.search:IsShown(), "the others hide")
    NS.Window.Hide()
    NS.MainWindow.Open()
    assertEqual(NS.MainWindow.ActiveTab(), "history", "a plain open keeps the remembered tab")
    -- an unknown tab is ignored, never stored
    NS.MainWindow.Open("nope")
    assertEqual(NS.MainWindow.ActiveTab(), "history")
    NS.MainWindow.Open("search")
    NS.Window.Hide()
end)

test("mainwindow_tab_click: clicking a tab selects it", function()
    fresh()
    NS.MainWindow.Open("search")
    local f = NS.Window.Frame()
    f.tabs.guilds:GetScript("OnClick")(f.tabs.guilds, "LeftButton")
    assertEqual(NS.MainWindow.ActiveTab(), "guilds")
    NS.MainWindow.Open("search")
    NS.Window.Hide()
end)

test("mainwindow_lazy_build: a registered tab body is built once, on its first show, and refreshed on each paint", function()
    fresh()
    local built, refreshed = 0, 0
    local real = NS.MainWindow.TabSpec("guilds")
    NS.MainWindow.UnregisterTab("guilds")
    NS.MainWindow.RegisterTab("guilds", {
        build = function(host) built = built + 1; host.mine = true end,
        refresh = function() refreshed = refreshed + 1 end,
    })
    NS.MainWindow.Open("search")
    assertEqual(built, 0, "not built while another tab shows")
    NS.MainWindow.Open("guilds")
    NS.Window.Render()
    assertEqual(built, 1, "built once")
    assertTrue(refreshed >= 2, "refreshed on each paint")
    local f = NS.Window.Frame()
    assertTrue(f.panes.guilds.mine, "built into its own pane")
    assertFalse(f.panes.guilds.placeholder:IsShown(), "a tab with a body hides its placeholder")
    NS.MainWindow.UnregisterTab("guilds")
    NS.Window.Render()
    assertTrue(f.panes.guilds.placeholder:IsShown(), "a tab without one keeps it")
    NS.MainWindow.RegisterTab("guilds", real)   -- the real Guilds tab back
    NS.MainWindow.Open("search")
    NS.Window.Hide()
end)

test("mainwindow_showcard: ShowCard opens the window and hands the key to the card host", function()
    fresh()
    local shownKey
    NS.MainWindow.RegisterCard({ build = function() end, show = function(_, key) shownKey = key end })
    assertTrue(NS.MainWindow.ShowCard("Zul-stormrage"), "shown")
    assertTrue(NS.Window.IsShown(), "the window opened")
    assertEqual(NS.MainWindow.CardKey(), "Zul-stormrage")
    assertEqual(shownKey, "Zul-stormrage", "the card painted the key")
    assertFalse(NS.Window.Frame().cardHost.placeholder:IsShown(), "the empty card line hides")
    assertFalse(NS.MainWindow.ShowCard(nil), "no key, no card")
    NS.MainWindow.RegisterCard({ build = NS.Card.Build, show = NS.Card.Show, hide = NS.Card.Hide })   -- the real card back
    NS.Window.Hide()
end)

test("mainwindow_card_placeholder: with no card picked the right pane says how to pick one", function()
    fresh()
    local before = NS.Store.Attach({})   -- a history with no saved search
    NS.MainWindow.Open()
    local ph = NS.Window.Frame().cardHost.placeholder
    assertTrue(ph:IsShown(), "the empty card line shows")
    local says = ph:GetText()
    NS.Window.Hide()
    NS.Store.Attach(before)
    assertEqual(says, "Pick a player to see their card.")
end)

-- A stand-in body for `key` for the length of `fn`, the real one put back after.
local function withTab(key, spec, fn)
    local real, reg = NS.MainWindow.TabSpec(key), NS.MainWindow.RegisterTab
    NS.MainWindow.UnregisterTab(key)
    reg(key, spec)
    local ok, err = pcall(fn)
    NS.MainWindow.UnregisterTab(key)
    local f = NS.Window.Frame()
    if f and f.details[key] then
        f.details[key]:Hide()
        f.details[key] = nil   -- the stand-in's detail host, so the real one is built again
    end
    reg(key, real)
    NS.MainWindow.Open("search")
    NS.Window.Hide()
    if not ok then error(err, 0) end
end

test("mainwindow_tab_clears_card: picking a tab, another or the same, drops the card for the pick text", function()
    fresh()
    NS.MainWindow.Open("search")
    local f = NS.Window.Frame()
    for _, to in ipairs({ "history", "history" }) do
        NS.MainWindow.ShowCard("Zul-stormrage")
        assertFalse(f.cardHost.placeholder:IsShown(), "the card shows")
        f.tabs[to]:__fire("OnClick", "LeftButton")
        assertEqual(NS.MainWindow.CardKey(), nil, "no card kept")
        assertTrue(f.cardHost:IsShown() and f.cardHost.placeholder:IsShown(), "the pick text shows")
    end
    NS.MainWindow.Open("search")
    NS.Window.Hide()
end)

test("mainwindow_pick: the empty right pane shows the tab's own pick text, centered", function()
    fresh()
    withTab("guilds", { pick = "Pick a thing" }, function()
        NS.MainWindow.Open("guilds")
        local ph = NS.Window.Frame().cardHost.placeholder
        assertEqual(ph:GetText(), "Pick a thing")
        assertEqual(ph:GetJustifyH(), "CENTER")
        NS.MainWindow.Open("history")
        assertEqual(ph:GetText(), "Pick a player to see their card.", "a tab without one has the player's")
    end)
end)

test("mainwindow_detail_clear: leaving a tab drops what was selected in it, re-picking it does not", function()
    fresh()
    local cleared = 0
    withTab("guilds", { detail = { clear = function() cleared = cleared + 1 end } }, function()
        NS.MainWindow.Open("guilds")
        NS.MainWindow.Open("guilds")
        assertEqual(cleared, 0, "the same tab keeps its selection")
        NS.MainWindow.Open("history")
        assertEqual(cleared, 1, "leaving it clears")
    end)
end)

test("mainwindow_detail_has: a detail with nothing to show leaves the right pane to the pick text", function()
    fresh()
    local has, painted = false, 0
    withTab("guilds", { pick = function() return has and "one" or "none" end, detail = {
        build = function() end, refresh = function() painted = painted + 1 end, has = function() return has end } },
    function()
        NS.MainWindow.Open("guilds")
        local card = NS.Window.Frame().cardHost
        assertEqual(painted, 0, "nothing to draw")
        assertTrue(card:IsShown() and card.placeholder:IsShown(), "the pick text shows")
        assertEqual(card.placeholder:GetText(), "none", "a pick may be a function")
        has = true
        NS.Window.Render()
        assertTrue(painted > 0, "the detail draws once it has something")
        assertFalse(card:IsShown(), "in the pick text's place")
        assertTrue(NS.Window.Frame().details.guilds:IsShown())
    end)
end)

test("mainwindow_wide: a wide tab has no right pane, and a card asked for from it opens on the Search tab", function()
    fresh()
    withTab("insights", { wide = true }, function()
        NS.MainWindow.Open("insights")
        local sp = NS.Window.Frame().split
        assertFalse(sp.right:IsShown(), "no right pane")
        assertFalse(sp.rule:IsShown(), "no rule")
        NS.MainWindow.Open("search")
        assertTrue(sp.right:IsShown() and sp.rule:IsShown(), "both back on another tab")
        NS.MainWindow.Open("insights")
        NS.MainWindow.ShowCard("Zul-stormrage")
        assertEqual(NS.MainWindow.ActiveTab(), "history")
        assertEqual(NS.MainWindow.CardKey(), "Zul-stormrage")
        assertTrue(sp.right:IsShown() and NS.Window.Frame().cardHost:IsShown(), "the card is on show")
        NS.MainWindow.ClearCard()
    end)
end)

test("splitpane_wide: the left pane spans the host while wide and stops at the right pane otherwise", function()
    local sp = NS.SplitPane.New(T.mocks.CreateFrame("Frame", nil, T.mocks.UIParent))
    local to
    sp.left.SetPoint = function(_, point, rel) if point == "BOTTOMRIGHT" then to = rel end end
    sp:SetWide(true)
    assertTrue(to == sp, "to the host's edge")
    sp:SetWide(false)
    assertTrue(to == sp.right, "to the right pane")
end)

test("mainwindow_tab_strip: no line under the tabs, and each tab says what it is for", function()
    fresh()
    NS.MainWindow.Open()
    local f = NS.Window.Frame()
    assertEqual(f.tabStrip.rule, nil, "no rule")
    for _, key in ipairs(NS.MainWindow.TABS) do
        local text, title = NS.Tip.Read(f.tabs[key])
        assertTrue(text ~= nil, key .. " has a tooltip")
        assertEqual(title, NS.MainWindow.Label(key))
    end
    assertEqual((NS.Tip.Read(f.tabs.history)),
        "Everyone you have seen, once each, at their newest sighting: filter, group and export.")
    NS.Window.Hide()
end)

test("mainwindow_card_follows_person_updated: the shown card repaints on its person's message only", function()
    fresh()
    local paints = 0
    NS.MainWindow.RegisterCard({ build = function() end, show = function() paints = paints + 1 end })
    NS.MainWindow.ShowCard("Zul-stormrage")
    local before = paints
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, "Other-stormrage")
    assertEqual(paints, before, "another person's change leaves the card alone")
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, "Zul-stormrage")
    assertEqual(paints, before + 1, "its own person's change repaints it")
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, nil)
    assertEqual(paints, before + 2, "a many-people change (prune, purge) repaints it")
    NS.MainWindow.RegisterCard({ build = NS.Card.Build, show = NS.Card.Show, hide = NS.Card.Hide })   -- the real card back
    NS.Window.Hide()
end)

test("mainwindow_toggle: Toggle opens a closed window and closes an open one", function()
    fresh()
    assertTrue(NS.MainWindow.Toggle(), "opened")
    assertTrue(NS.Window.IsShown())
    assertFalse(NS.MainWindow.Toggle(), "closed")
    assertFalse(NS.Window.IsShown())
end)

test("mainwindow_stood_down: Open and ShowCard refuse while the addon is stood down", function()
    fresh()
    NS.SetByPath("enabled", false)
    local opened = NS.MainWindow.Open("search")
    local carded = NS.MainWindow.ShowCard("Zul-stormrage")
    NS.SetByPath("enabled", true)
    assertFalse(opened, "Open refused")
    assertFalse(carded, "ShowCard refused")
    assertFalse(NS.Window.IsShown())
end)

test("mainwindow_fold: the fold hides the tabs and the panes and the expand brings them back", function()
    fresh()
    NS.MainWindow.Open()
    local f = NS.Window.Frame()
    NS.Window.ToggleFold()
    local stripHidden, splitHidden = not f.tabStrip:IsShown(), not f.split:IsShown()
    NS.Window.ToggleFold()
    assertTrue(stripHidden, "the tab strip folds away")
    assertTrue(splitHidden, "the panes fold away")
    assertTrue(f.tabStrip:IsShown() and f.split:IsShown(), "both come back")
    NS.Window.Hide()
end)

test("mainwindow_fold_opens: a card, and a search's tab, open a folded window; a plain open leaves it folded", function()
    fresh()
    NS.MainWindow.Open("search")
    NS.Window.ToggleFold()
    NS.MainWindow.Open()
    assertTrue(NS.Window.IsFolded(), "no tab asked for")
    assertTrue(NS.MainWindow.ShowCard("Zed-realm"))
    local f = NS.Window.Frame()
    assertFalse(NS.Window.IsFolded(), "the card opens it")
    assertTrue(f.split:IsShown() and f.cardHost:IsShown())
    NS.Window.ToggleFold()
    NS.Window.Hide()
    assertTrue(NS.MainWindow.Open("search"))
    assertFalse(NS.Window.IsFolded(), "so does a tab, from a shut window")
    assertTrue(f.split:IsShown())
    NS.Window.Hide()
end)

test("splitpane_widths: the card keeps its width, the list takes the rest, and a narrow window shrinks the card first", function()
    local SP, K = NS.SplitPane, NS.Constants.WINDOW
    local l, r = SP.Widths(900)
    assertEqual(r, K.CARD_W, "the card's width")
    assertEqual(l, 900 - K.CARD_W - K.PANE_GAP, "the list takes the rest")
    l, r = SP.Widths(K.LIST_MIN + K.PANE_GAP + K.CARD_MIN - 10)
    assertEqual(r, K.CARD_MIN, "never under the card's least width")
    assertTrue(l >= 0, "never negative")
    l, r = SP.Widths(K.LIST_MIN + K.PANE_GAP + K.CARD_W - 20)
    assertEqual(l, K.LIST_MIN, "the list holds its least width while the card shrinks")
    assertEqual(r, K.CARD_W - 20)
    l, r = SP.Widths(nil)
    assertEqual(r, K.CARD_MIN, "an unmeasured width answers the least card")
    assertEqual(l, 0)
end)

test("mainwindow: the typed /who's window opens on the Who tab", function()
    fresh()
    NS.MainWindow.Open("history")
    NS.Window.Hide()
    local real = NS.WhoRunner.Start
    NS.WhoRunner.Start = function() return true end
    NS.db.profile.hooks.who = true
    NS.WhoHook.OnSlashWho("runt")
    NS.WhoRunner.Start = real
    assertTrue(NS.Window.IsShown(), "the window opened")
    assertEqual(NS.MainWindow.ActiveTab(), "search", "on the Who tab")
    NS.Window.Hide()
end)
