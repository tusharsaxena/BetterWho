-- tests/test_tips.lua — every control says what it does (the UX redesign: "Every control has a tooltip").
-- An addon of its own is built in a recording client, the window put through every view it has (each tab,
-- each detail, the recruiting view, both cards, the popup for someone known and for a stranger, the search
-- builder in each of its forms, both mode strips), and the frame tree walked after each: any control on show
-- that a player can click, type in, tick or drag must show a tooltip with words in it when it is HOVERED.
-- The hover is real (the control's own OnEnter against a recording GameTooltip), so NS.Tip, the library's
-- marks and a row's own hover all count, and one that only looks wired does not.
local T = _G.BW_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

-- What may go without one, each with why. A row matches by `is`.
local EXEMPT = {
    { name = "a window's title bar", why = "dragged as every window's is; a tooltip would follow the pointer over the whole bar",
      is = function(f, w) return f == w.window.titleBar or w.popup and f == w.popup.titleBar
          or w.modal and f == w.modal.titleBar or w.summary and f == w.summary.titleBar end },
    { name = "the party notice's edge", why = "LibKa0s-Toast's own frame: the button over it carries the tooltip, and a right-click closes it",
      is = function(f, w) return w.notice ~= nil and f == w.notice end },
    { name = "a list's scroll bar", why = "LibKa0s-Widgets' own slider; it looks and drags like every scroll bar in the game",
      is = function(f) return f.__frameType == "Slider" end },
    { name = "a group's head in the search results", why = "a line of text in a pooled row: a click on it does nothing",
      is = function(f, w) return f.pane == w.window.panes.search and f.item ~= nil and f.item.kind == "group" end },
    { name = "a suggestion under a box", why = "LibKa0s-Widgets' own row, the name it would fill in; the box's tooltip says names are suggested",
      is = function(f)
          local box = rawget(f.__parent, "__parent")
          return type(box) == "table" and rawget(box, "bwSuggest") ~= nil and f ~= box.clear
      end },
}

local KINDS = { Button = true, CheckButton = true, EditBox = true, Slider = true }
local HANDLERS = { "OnClick", "OnDoubleClick", "OnMouseDown", "OnMouseUp", "OnDragStart" }

-- The recording client: each frame keeps whether it takes the mouse and whether it answers a hover while
-- disabled, and is given a size, so the lists draw rows. Laid over the mock before any file loads.
local function recording(frames)
    return function(m)
        local create = m.CreateFrame
        m.CreateFrame = function(...)
            local f = create(...)
            frames[#frames + 1] = f
            rawset(f, "EnableMouse", function(self, on) self.__mouse = on == true end)
            rawset(f, "SetMotionScriptsWhileDisabled", function(self, on) self.__motion = on == true end)
            f:__setGeom(900, 400)
            return f
        end
    end
end

local function recordingTip()
    local tip = { lines = {}, shown = false }
    function tip:SetOwner(o) self.owner, self.lines, self.shown = o, {}, false end
    function tip:GetOwner() return self.owner end
    function tip:IsOwned(o) return self.owner == o end
    function tip:SetText(s) self.lines = { s } end
    function tip:AddLine(s) self.lines[#self.lines + 1] = s end
    function tip:SetHyperlink(s) self.lines = { s } end
    function tip:Show() self.shown = true end
    function tip:Hide() self.shown = false end
    function tip:IsShown() return self.shown end
    return setmetatable(tip, { __index = function() return function() end end })
end

-- Whether a player can act on `f`.
local function isControl(f)
    if rawget(f, "__mouse") == false then return false end
    if KINDS[f.__frameType] then return true end
    for _, h in ipairs(HANDLERS) do if f:GetScript(h) then return true end end
    return false
end

-- What a hover over `f` shows, or nil: a disabled button takes a hover only when it was told to.
local function hoverWords(m, f)
    if not f:IsEnabled() and not rawget(f, "__motion") then return nil end
    local tip = recordingTip()
    m.GameTooltip = tip
    f:__fire("OnEnter")
    local words = tip.shown and tip.owner == f and table.concat(tip.lines, " ") or ""
    f:__fire("OnLeave")
    return words:find("%S") and words or nil
end

-- The name `parent` files `f` under, or nil: never one of the mock's own fields, nor a place in a list.
local function filedUnder(parent, f)
    for key, v in pairs(type(parent) == "table" and parent or {}) do
        if v == f and type(key) == "string" and key:sub(1, 2) ~= "__" then return key end
    end
end

-- The words on `f`, quoted, or "" for none.
local function labelOf(f)
    local label = type(f.text) == "table" and f.text.GetText and f.text:GetText()
    return type(label) == "string" and label ~= "" and (" \"" .. label .. "\"") or ""
end

-- `f` as a reader finds it in the code: the names its holders file it under, outermost first.
local function nameOf(f)
    local names, at = {}, f
    while at and rawget(at, "__frameType") and #names < 4 do
        local parent = rawget(at, "__parent")
        table.insert(names, 1, rawget(at, "__name") or filedUnder(parent, at) or at.__frameType)
        at = parent
    end
    return table.concat(names, ".") .. labelOf(f)
end

test("tips: a bare control is named by where the code keeps it", function()
    local top = { __frameType = "Frame", __name = "Top" }
    local row = { __frameType = "Frame", __parent = top }
    local mark = { __frameType = "Button", __parent = row, text = { GetText = function() return "Go" end } }
    local box = { __frameType = "EditBox", __parent = row }
    top.__last, top[1], row.mark = row, row, mark
    -- red under: the mock's own fields, or a list's place, taken for a name
    assertEqual(nameOf(mark), 'Top.Frame.mark "Go"')
    top.row = row
    assertEqual(nameOf(box), "Top.row.EditBox")
    mark.text = { GetText = function() return "" end }
    assertEqual(nameOf(mark), "Top.row.mark")
end)

-- Whether the line `l` is a label and a few letters more: "Source: /who".
local function factLike(l)
    local label, value = l:match("^([^.,]-): (.+)$")
    return label ~= nil and #label <= 20 and #value <= 24 and not value:find("%.$")
end

-- One addon in its recording client, with test mode's people. `w.look(view, root)` walks what shows under
-- `root`, adding each bare control to `w.bare`; `w.count` is how many controls were hovered.
local function world()
    local frames = {}
    local NS, m = T.enableAddon({ mock = recording(frames) })
    local w = { NS = NS, m = m, bare = {}, count = 0, used = {}, loose = {}, facts = 0 }
    -- every tooltip shown: a plain line with a break in it, or one that is a label and a few letters, is a fact with no bullet
    local lib = m.LibStub("LibKa0s-Tooltip-1.0")
    local show = lib.ShowLines
    lib.ShowLines = function(el, title, lines, ...)
        for _, l in ipairs(lines or {}) do
            if type(l) == "table" then
                w.facts = w.facts + 1
            elseif l:find("\n", 1, true) or factLike(l) then
                w.loose[#w.loose + 1] = nameOf(el) .. ": " .. l
            end
        end
        return show(el, title, lines, ...)
    end
    function w.kids()
        local by = {}
        for _, f in ipairs(frames) do
            local p = rawget(f, "__parent")
            if type(p) == "table" then
                by[p] = by[p] or {}
                by[p][#by[p] + 1] = f
            end
        end
        return by
    end
    function w.check(view, f)
        for i, e in ipairs(EXEMPT) do
            if e.is(f, w) then w.used[i] = true return end
        end
        w.count = w.count + 1
        if not hoverWords(m, f) then w.bare[#w.bare + 1] = view .. ": " .. nameOf(f) end
    end
    function w.look(view, root)
        w.window, w.popup = NS.Window.Frame(), NS.Popup.Frame()
        local by = w.kids()
        local function walk(f)
            if not f:IsShown() then return end
            if isControl(f) then w.check(view, f) elseif f:GetScript("OnEnter") then hoverWords(m, f) end
            -- a box's clear mark shows only over text
            if rawget(f, "clear") and not f.clear:IsShown() then w.check(view, f.clear) end
            for _, k in ipairs(by[f] or {}) do walk(k) end
        end
        walk(root or w.window)
    end
    return w
end

-- A person of test mode's: one with a tag, gear and groups.
local function someone(NS)
    for key, p in pairs(NS.TestData.Root().people) do
        if p.tags and p.inspect and p.groups then return key end
    end
end

-- A /who server in `m` whose every reply is a full page of fifty, so a search splits and waits for Continue.
local function fullServer(m)
    m.C_FriendList = {
        SendWho = function() end, SetWhoToUi = function() end,
        GetNumWhoResults = function() return 50, 80 end,
        GetWhoInfo = function(i) return { fullName = "Sample" .. string.char(64 + i % 26 + 1), fullGuildName = "", level = 10,
            raceStr = "Orc", classStr = "Warrior", filename = "WARRIOR", area = "Durotar" } end,
    }
end

local VIEWS = {}   -- run in order on one world: { name, fn(w) }
local function view(name, fn) VIEWS[#VIEWS + 1] = { name, fn } end

view("the search tab's start page, empty", function(w)
    w.NS.MainWindow.Open("search")
    w.look("start page")
end)
view("a search that waits for Continue, then one with its reply outstanding", function(w)
    local NS = w.NS
    fullServer(w.m)
    NS.SearchTab.Submit("1-80")
    w.look("search under way")
    NS.addon.OnWhoListUpdate(NS.addon, "WHO_LIST_UPDATE")
    NS.Window.Render()
    assertTrue(NS.WhoRunner.State().ready, "the search waits for Continue")
    w.look("search waiting")
    NS.WhoRunner.Stop()
    NS.WhoRunner.Clear()
end)
view("test mode: the results, grouped and not", function(w)
    local NS = w.NS
    NS.ToggleTestMode()
    NS.MainWindow.Open("search")
    w.look("results")
    NS.SearchTab.SetGroupBy("class")
    w.look("results grouped")
    NS.SearchTab.SetGroupBy("none")
end)
view("the window card, its tag line, and a stranger's", function(w)
    local NS = w.NS
    local key = someone(NS)
    NS.MainWindow.ShowCard(key)
    w.look("card")
    local card = NS.Window.Frame().cardHost.card
    card.addTag:__fire("OnClick", "LeftButton")
    w.look("card, adding a tag")
    NS.MainWindow.ShowCard("Nobody-nowhere")
    w.look("stranger's card")
    NS.MainWindow.ClearCard()
end)
view("the start page with saved searches, and a saved search's detail", function(w)
    local NS = w.NS
    NS.SearchTab.ToStart()
    w.look("start page, saved")
    for _, e in ipairs(NS.Saved.List()) do
        NS.SavedDetail.Select(e.id)
        w.look("saved detail")
    end
    NS.SavedDetail.Clear()
end)
view("the search builder: blank, filled, naming, editing one search and several", function(w)
    local NS, B = w.NS, w.NS.SearchBuilder
    B.Open()
    w.look("builder, blank")
    B.Close()
    B.Open({ spec = "c-Mage 40-45" })
    w.look("builder, filled")
    B.Save()
    w.look("builder, naming")
    B.Close()
    B.Open({ spec = "" })
    local box = B.Frame().boxes.guild
    box:SetText("Sam")
    box:__fire("OnTextChanged", true)
    w.m.__fireTimers()
    assertTrue(box.bwSuggest:IsShown(), "guilds are suggested")
    w.look("builder, suggesting")
    B.Close()
    local one = NS.Saved.Create("One", "c-Mage")
    local two = NS.Saved.Create("Two", { "c-Mage", "c-Priest" })
    for _, e in ipairs({ one, two }) do
        B.Open({ savedId = e.id })
        w.look("builder, editing")
        B.Close()
    end
end)
view("guilds: the list, a guild's detail and the recruiting view", function(w)
    local NS = w.NS
    NS.MainWindow.Open("guilds")
    w.look("guilds")
    NS.GuildsTab.Select(NS.TestData.GUILDS[1])
    w.look("guild detail")
    NS.GuildsTab.Select("")
    w.look("recruiting")
end)
view("history, flat and grouped", function(w)
    local NS = w.NS
    NS.MainWindow.Open("history")
    w.look("history")
    NS.HistoryTab.Set("groupBy", "guild")
    w.look("history grouped")
end)
view("insights", function(w)
    w.NS.MainWindow.Open("insights")
    w.look("insights")
end)
view("the popup: someone known, and a stranger", function(w)
    local NS = w.NS
    NS.Popup.Show(someone(NS))
    w.look("popup", NS.Popup.Frame())
    NS.Popup.Show("Nobody-nowhere")
    w.look("stranger's popup", NS.Popup.Frame())
    NS.Popup.Hide()
end)
view("the party summary: its rows, a tag being added, and its notice", function(w)
    local NS = w.NS
    NS.PartySummary.Reopen()
    local f = NS.PartySummary.Frame()
    w.summary = f
    w.look("party summary", f)
    f.list.rows[1].addTag:__fire("OnClick", "LeftButton")
    w.look("party summary, adding a tag", f)
    local run = NS.TestData.PartyRun()
    NS.db.profile.party.show = "notice"
    NS.PartySummary.Hide()   -- one at a time
    NS.PartySummary.Ask(run)
    w.notice = NS.PartySummary.Notice():Frame()
    w.look("party notice", w.notice)
    NS.PartySummary.Notice():Clear()
    NS.db.profile.party.show = "window"
    NS.PartySummary.Hide()
end)
view("the windows over the cards: interactions, gear, talents and statistics", function(w)
    local NS = w.NS
    local key = someone(NS)
    w.modal = nil
    local talents, stats = NS.Talents, NS.Statistics
    NS.Talents = { For = function()
        return { headline = "Warrior 1/0/0", t = 1, trees = { { name = "Arms", points = 1,
            nodes = { { col = 1, row = 1, rank = 1, max = 5, spell = 12282, icon = 1 } } } } } end }
    NS.Statistics = { Sheet = function() return { duels = { { label = "Duels", text = "1 won", won = "1 won", tip = { NS.Tip.Fact("Won", "1") } } } } end,
        For = function() return { t = 1, sheet = true, character = { { label = "Deaths", text = "1" } },
        bosses = { { name = "Sample boss", place = "Sample hall", n = 2 } } } end }
    for _, name in ipairs({ "Interactions", "GearWindow", "TalentWindow", "StatsWindow" }) do
        assertTrue(NS[name].Open(key), name .. " opens")
        w.modal = NS[name].Frame()
        w.look(name, w.modal)
        NS[name].Close()
    end
    NS.Talents, NS.Statistics = talents, stats
end)
view("folded to the title bar, then sim mode's strip", function(w)
    local NS = w.NS
    NS.Window.ToggleFold()
    w.look("folded")
    NS.Window.ToggleFold()
    NS.ToggleTestMode()
    NS.Window.Hide()
    NS.Sim:RunVerb("start who")
    NS.Window.Show()
    assertTrue(NS.Sim:IsActive(), "a simulated session runs")
    w.look("sim mode")
    NS.Sim:RunVerb("stop")
end)

local walked   -- the one walk, shared by the cases below
local function walk()
    if walked then return walked end
    local w = world()
    for _, v in ipairs(VIEWS) do
        local ok, err = pcall(v[2], w)
        if not ok then error(v[1] .. ": " .. tostring(err), 0) end
    end
    walked = w
    return w
end

test("tips_every_control: in every view, whatever a player can click, type in, tick or drag has a tooltip", function()
    local w = walk()
    local seen, out = {}, {}
    for _, line in ipairs(w.bare) do
        if not seen[line] then seen[line], out[#out + 1] = true, line end
    end
    assertEqual(table.concat(out, "\n"), "", "controls with no tooltip")
    assertTrue(w.count > 300, "the walk reached the controls: " .. w.count)
end)

test("tips_facts: in every view, no tooltip has a fact without its bullet, or facts run together in one line", function()
    local w = walk()
    local seen, out = {}, {}
    for _, line in ipairs(w.loose) do
        if not seen[line] then seen[line], out[#out + 1] = true, line end
    end
    -- red under: any tooltip put together from "%s: %s" and line breaks
    assertEqual(table.concat(out, "\n"), "", "facts with no bullet")
    assertTrue(w.facts > 300, "the walk met the made lines: " .. w.facts)
end)

test("tips_exemptions: every exemption is still met by something on show", function()
    local w = walk()
    for i, e in ipairs(EXEMPT) do assertTrue(w.used[i], e.name .. " is exempt (" .. e.why .. ") and nothing is one") end
end)

test("tips_disabled_say_why: a disabled button says what it is waiting for", function()
    local w = world()
    local NS = w.NS
    NS.MainWindow.Open("search")
    local save = NS.Window.Frame().panes.search.saveButton
    assertFalse(save:IsEnabled(), "nothing to save on an empty start page")
    assertEqual((NS.Tip.Read(save)), "Nothing to save yet. Type a search or run one first.")
    NS.Window.Frame().panes.search.box:SetText("Orc")
    NS.Window.Render()
    assertEqual((NS.Tip.Read(save)), "Keep this search to run again.")
    NS.SearchBuilder.Open({ spec = "" })
    local f = NS.SearchBuilder.Frame()
    for _, key in ipairs({ "searchButton", "saveButton" }) do
        assertFalse(f[key]:IsEnabled(), key .. " is off")
        assertEqual((NS.Tip.Read(f[key])), "Fill in at least one field first.", key)
    end
    f.boxes.name:SetText("Orc")
    NS.SearchBuilder.MyLevel()
    assertEqual((NS.Tip.Read(f.searchButton)), "Closes this window and searches. Enter does the same.")
    assertEqual((NS.Tip.Read(f.saveButton)), "Names this search and keeps it.")
end)

test("tips_grip_and_strips: the corner says resize, and each strip what its right-click does", function()
    local w = world()
    local NS = w.NS
    NS.Window.Show()
    local f = NS.Window.Frame()
    assertEqual((NS.Tip.Read(f.resizeGrip)), "Drag to resize the window.")
    assertEqual((NS.Tip.Read(f.strip)), "Right-click to end test mode.")
    assertEqual((NS.Tip.Read(f.simStrip)), "Right-click to end the simulation, play its next step or start it over.")
    NS.Popup.Show(NS.Store.Key("Pom", "Argent Dawn"))
    assertEqual((NS.Tip.Read(NS.Popup.Frame().strip)), "Right-click to end test mode.")
end)

test("tips_menu_rows: a grayed-out menu row says why", function()
    local w = world()
    local NS = w.NS
    NS.ToggleTestMode()
    NS.MainWindow.Open("search")
    local rows
    NS.ContextMenu = function(_, r) rows = r end
    local function tipOf(label)
        for _, r in ipairs(rows) do if r.label == label then return r.disabled and r.tooltip or nil end end
    end
    NS.Window.Frame().panes.search.filterButton:__fire("OnClick", "LeftButton")
    assertEqual(tipOf("Clear filters"), "No filter is on.")
    local bare
    for key, p in pairs(NS.TestData.Root().people) do if not p.inspect then bare = key end end
    NS.Popup.Show(bare)
    NS.Popup.Frame().actions.buttons.more:__fire("OnClick", "LeftButton")
    assertEqual(tipOf("Inspect"), "Target them up close to inspect them.")
    assertEqual(tipOf("Copy talent loadout"), T.forever and "WoW Forever has no place to import a talent loadout."
        or "No talent loadout known. Inspecting them may read it.")
end)

test("tips_can_fail: a bare button, box, clickable frame or silenced tooltip is caught by name", function()
    local w = world()
    w.NS.MainWindow.Open("history")
    local pane = w.NS.Window.Frame().panes.history
    w.look("before")
    assertEqual(table.concat(w.bare, "\n"), "", "clean before")
    pane.bareButton = w.m.CreateFrame("Button", nil, pane)
    pane.bareBox = w.m.CreateFrame("EditBox", nil, pane)
    pane.bareFrame = w.m.CreateFrame("Frame", nil, pane)
    pane.bareFrame:SetScript("OnMouseUp", function() end)
    pane.art = w.m.CreateFrame("Frame", nil, pane)               -- no control: never named
    pane.tick = w.m.CreateFrame("CheckButton", nil, pane)
    pane.tick:EnableMouse(false)                                 -- its row takes the click
    pane.hoverOnly = w.m.CreateFrame("Button", nil, pane)        -- a hover that shows nothing
    pane.hoverOnly:SetScript("OnEnter", function() end)
    pane.off = w.m.CreateFrame("Button", nil, pane)              -- a disabled button deaf to the hover
    pane.off:SetScript("OnEnter", function(self) w.m.GameTooltip:SetOwner(self) w.m.GameTooltip:SetText("x") w.m.GameTooltip:Show() end)
    pane.off:SetEnabled(false)
    w.NS.Tip.Attach(pane.exportButton, function() return nil end)
    w.look("history")
    local found = table.concat(w.bare, "\n")
    for _, key in ipairs({ "bareButton", "bareBox", "bareFrame", "hoverOnly", "off", "Export" }) do
        assertTrue(found:find(key, 1, true) ~= nil, key .. " is named in:\n" .. found)
    end
    assertEqual(#w.bare, 6, found)
end)

test("tips_column_heads: every tab's column heads open their tooltip beside the window, as its rows do", function()
    local w = world()
    local NS, m = w.NS, w.m
    NS.ToggleTestMode()
    local panes, heads = {}, {}
    for _, tab in ipairs({ "search", "guilds", "history" }) do
        NS.MainWindow.Open(tab)
        panes[tab] = NS.Window.Frame().panes[tab]
    end
    NS.MainWindow.Open("guilds")
    NS.GuildsTab.Select("")
    local lib = m.LibStub("LibKa0s-Tooltip-1.0")
    local real, kinds, now = lib.ShowLines, {}, nil
    lib.ShowLines = function(_, _, _, kind) kinds[#kinds + 1] = now .. " " .. (kind or "body") end
    -- a head: a control one level under a frame the skin paints as a sort header, found by its label and arrow
    local by = w.kids()
    local function hoverHeads(f, name)
        for _, k in ipairs(by[f] or {}) do
            if rawget(k, "label") and rawget(k, "arrow") and NS.Tip.Read(k) then
                heads[name], now = (heads[name] or 0) + 1, name
                k:__fire("OnEnter")
            end
            hoverHeads(k, name)
        end
    end
    for tab, pane in pairs(panes) do hoverHeads(pane, tab) end
    hoverHeads(NS.Window.Frame().details.guilds, "guilds detail")
    lib.ShowLines = real
    for _, name in ipairs({ "search", "guilds", "history", "guilds detail" }) do
        assertTrue((heads[name] or 0) >= 4, name .. ": heads found: " .. tostring(heads[name]))
    end
    for _, k in ipairs(kinds) do assertTrue(k:find(" body$") ~= nil, k) end
end)

-- ── one style (BetterWho feedback 5): a fact, a point, a line, a hint ───────────────────────

local tipLines = dofile("tests/tip_lines.lua")
local function drawn(f) return tipLines(T.mocks, f) end
local function code(token) return tipLines.code(T.NS, token) end

local function tipped(text, title)
    local f = T.mocks.CreateFrame("Frame", nil, T.mocks.UIParent)
    T.NS.Tip.Attach(f, text, title)
    return f
end

test("tips_style: a fact is a bullet with a gold label, a point is under it, a hint is last, apart and muted", function()
    local Tip = T.NS.Tip
    local f = tipped(function() return Tip.List(Tip.Fact("Race", "Gnome"), Tip.Fact("Guild", ""), Tip.Fact("Source", "Nameplate", "sem.info"),
        Tip.Line("Leveled up", "sem.good"), Tip.Head("Most killed"), Tip.Point("Arugal: 3"), Tip.Hint("Click it.")) end, "Someone")
    local lines, title = drawn(f)
    assertEqual(title, "Someone")
    -- red under: a list handed to the library as it stands, or a fact with no value drawn as an empty one
    assertEqual(#lines, 7, "six lines and the gap over the hint")
    assertEqual(lines[1][1], code("gtip.title") .. "• Race:|r Gnome")
    assertEqual(lines[1].token, "gtip.body", "the value in the body color")
    assertEqual(lines[2].token, "sem.info", "or in one of its own")
    assertEqual(lines[3][1], "• Leveled up")
    assertEqual(lines[3].token, "sem.good")
    assertEqual(lines[4][1], code("gtip.title") .. "Most killed|r")
    assertEqual(lines[5][1], "    • Arugal: 3")
    assertEqual(lines[6], " ")
    assertEqual(lines[7][1], "Click it.")
    assertEqual(lines[7].token, "gtip.muted")
    assertEqual((Tip.Read(f)), "Race: Gnome\nSource: Nameplate\nLeveled up\nMost killed\nArugal: 3\nClick it.", "plain for a reader")
    for _, l in ipairs(lines) do T.kit.assertGlyphSafe(type(l) == "table" and l[1] or l, "a tooltip's line") end
end)

test("tips_style: a row has a name with a place in another color, and its figure in gold on the right", function()
    local Tip = T.NS.Tip
    local f = tipped({ Tip.Row("Arugal", "38", "Shadowfang Keep"), Tip.Row("Entered", "5") }, "Kills")
    local lines = drawn(f)
    -- red under: the place in the name's color, one line of text with no right side
    assertEqual(lines[1][1], "Arugal" .. Tip.Tint(" · Shadowfang Keep", "sem.info"))
    assertEqual(lines[1][2] .. "/" .. lines[1].token .. "/" .. lines[1].rightToken, "38/gtip.value/gtip.title")
    assertEqual(lines[2][1], "Entered")
    assertEqual((Tip.Read(f)), "Arugal · Shadowfang Keep: 38\nEntered: 5")
end)

test("tips_style: a sentence alone stays a sentence, and an empty list shows nothing", function()
    local Tip = T.NS.Tip
    assertEqual(drawn(tipped("What it does."))[1], "What it does.")
    -- red under: a gap over the only line, or that line muted
    local lines = drawn(tipped({ Tip.Hint("Click to see who.") }, "Title"))
    assertEqual(#lines, 1)
    assertEqual(lines[1], "Click to see who.")
    assertEqual(drawn(tipped(Tip.List(Tip.Fact("Zone", nil)), "Title")), nil)
    assertEqual(Tip.Read(tipped({})), nil)
    -- a list can bring its own title
    local _, title = drawn(tipped({ title = "Warsong Gulch", Tip.Fact("Won", "3") }))
    assertEqual(title, "Warsong Gulch")
end)

test("tips_style: a long value goes on under its own words, not under the bullet", function()
    local Tip = T.NS.Tip
    local names = {}
    for i = 1, 12 do names[i] = "|cff00ff00First Sample" .. i .. "|r" end
    local line = drawn(tipped({ Tip.Fact("Names", table.concat(names, ", ")) }))[1]
    -- red under: the client's own wrap, which starts every further line at the left edge
    assertEqual(line.wrap, false)
    local rows = 0
    for row in (line[1] .. "\n"):gmatch("(.-)\n") do
        rows = rows + 1
        if rows > 1 then assertEqual(row:sub(1, 4), "   |", "in line with the words: " .. row) end
        assertEqual(select(2, row:gsub("|c", "")), select(2, row:gsub("|r", "")), "no color runs over the break")
    end
    assertTrue(rows > 1 and rows < 8, rows .. " rows")
    -- a word with nowhere to break is left to the client
    assertEqual(drawn(tipped({ Tip.Fact("Text", ("x"):rep(90)) }))[1].wrap, true)
end)

test("tips_style: the colors are the skin's at the hover, and a name's its class's", function()
    local NS, Tip = T.NS, T.NS.Tip
    local f = tipped({ Tip.Fact("Race", "Gnome") })
    local real, first = NS.SkinColor, drawn(f)[1][1]
    NS.SkinColor = function() return 0, 0, 1 end
    local after = drawn(f)[1][1]
    NS.SkinColor = function() return nil end
    local none = drawn(f)[1][1]
    NS.SkinColor = real
    -- red under: colors read once, when the tooltip was attached
    assertTrue(first ~= after)
    assertEqual(after, "|cff0000ff• Race:|r Gnome")
    assertEqual(none, "• Race: Gnome", "a skin that leaves the color alone")
    local r, g, b = NS.Compat.ClassColor("MAGE")
    assertEqual(Tip.Person("Pom", "MAGE"), r and NS.FilterBar.Tint("Pom", r, g, b) or "Pom")
    assertEqual(Tip.Person("Pom", nil), "Pom")
end)
