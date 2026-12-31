-- tests/test_popup.lua — modules/Popup.lua (BW-POPUP, spec §5's full card and the UX redesign): the
-- header, figures, gear, whereabouts, note and buttons it shares with the window card; a stranger's short
-- form (RF1); its place, dropped once and kept; the note typed into it; the inspect it asks for; the
-- repaint on NS.MSG.PERSON_UPDATED; the stand-down.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, CD, Popup = NS.Store, NS.CardData, NS.Popup
local DAY = 86400
-- The identity line as the client names the class (NS.Compat.ClassName; the mock may lack the names).
local function orcWarrior() return "Level 60 Orc " .. (NS.Compat.ClassName("WARRIOR") or "WARRIOR") end
local NOW = os.time({ year = 2026, month = 12, day = 24, hour = 12 })
local STRANGER = "No /who result; never seen"

-- One /who sighting of Dae'gun at `t` (default: four months before NOW); answers the key.
local function seeDaegun(t)
    Store.Record({ name = "Dae'gun", realm = "Argent Dawn", level = 60, guild = "Night Watch", race = "Orc",
        class = "WARRIOR", zone = "Orgrimmar", source = "who", t = t or NOW - 120 * DAY })
    return Store.Key("Dae'gun", "Argent Dawn")
end

-- Each case: a fresh store, a fixed clock, no saved place, the popup and the window shut, everything put
-- back after.
local function fresh(fn)
    return function()
        local before = Store.Attach({})
        local realNow, realGroupsNow, clock = CD.now, NS.Groups.now, M.time
        M.time = function(t) if t then return os.time(t) end return NOW end
        CD.now = function() return NOW end
        NS.Groups.now = function() return NOW end
        NS.db.profile.popup = nil
        local ok, err = pcall(fn)
        Popup.Hide()
        NS.Window.Hide()
        NS.MainWindow.ClearCard()
        NS.db.profile.popup = nil
        CD.now, NS.Groups.now, M.time = realNow, realGroupsNow, clock
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

-- Run `fn` with `over`'s methods laid on `obj`, put back after.
local function with(obj, over, fn)
    local was = {}
    for k, v in pairs(over) do was[k] = rawget(obj, k) or false; rawset(obj, k, v) end
    local ok, err = pcall(fn)
    for k, v in pairs(was) do rawset(obj, k, v or nil) end
    if not ok then error(err, 0) end
end

-- The point the popup is set at while `fn` runs (the last SetPoint).
local function placedBy(fn)
    local point
    with(Popup.Frame(), { SetPoint = function(_, ...) point = { ... } end }, fn)
    return point
end

local function click(b) b:GetScript("OnClick")(b, "LeftButton") end

test("popup_unknown_player: a player never seen, with no /who result, still gets a popup that says so (RF1)", fresh(function()
    local key = Store.Key("Nobody", "Argent Dawn")
    local m = Popup.Model(key)
    assertFalse(m.known, "not in the store")
    assertEqual(m.verdict.name, "Nobody", "the name from the key")
    assertEqual(m.verdict.line, STRANGER)

    assertTrue(Popup.Show(key), "the popup opens")
    assertTrue(Popup.IsShown())
    assertEqual(Popup.Key(), key)
    local f = Popup.Frame()
    assertEqual(f.header.name:GetText(), "Nobody")
    assertEqual(f.header.line:GetText(), STRANGER)
    assertEqual(f.header.initial:GetText(), "?", "no class to mark")
    assertFalse(f.tags:IsShown() or f.stats:IsShown())
    for _, id in ipairs({ "gear", "talents", "statistics", "pvp", "whereabouts", "raiderio", "interactions" }) do
        assertFalse(f.sections[id]:IsShown(), "no " .. id)
    end
    assertTrue(f.note:IsShown(), "a note can be written")
    local b = f.actions.buttons
    assertTrue(b.open:IsShown() and b.whisper:IsShown() and b.more:IsShown())
    assertFalse(b.invite:IsShown(), "no Invite in the short form")

    -- a note alone does not make them someone seen
    Store.SetNote(key, "asked for a port")
    assertEqual(f.header.line:GetText(), STRANGER)

    -- a bare name (no realm) and the hooks' own route open it too, never the main window in its place
    Popup.Hide()
    assertTrue(Popup.Show("Nobody"), "a key with no realm")
    assertTrue(NS.Hooks.Open(Store.Key("Stranger", "Argent Dawn")), "the hooks' opener")
    assertEqual(Popup.Key(), Store.Key("Stranger", "Argent Dawn"), "the hooks reach the popup")
    assertFalse(NS.Window.IsShown(), "and not the main window")
    assertFalse(Popup.Show(nil), "no key, no popup")
end))

test("popup_full_facts: a known player's popup shows the figures, the gear, the whereabouts and the note", fresh(function()
    local key = seeDaegun()
    Store.SetInspect({ name = "Dae'gun", realm = "Argent Dawn" }, { t = NOW - 2 * DAY, ilvl = 61.4,
        items = { [16] = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r" } })
    Store.SetNote(key, "Good kicks, but bailed at Rend")
    assertTrue(Popup.Show(key))
    local f = Popup.Frame()
    assertEqual(f.header.line:GetText(), orcWarrior())
    assertEqual(f.stats.cells.ilvl.value:GetText(), "61")
    assertEqual(f.stats.cells.known.value:GetText(), "4 months")
    assertEqual(f.sections.gear.aside:GetText(), "inspected 2 d ago")
    assertTrue(f.sections.whereabouts:IsShown())
    assertEqual(f.note.box:GetText(), "Good kicks, but bailed at Rend")
    for _, id in ipairs({ "open", "whisper", "invite", "rescan", "more" }) do
        local b = f.actions.buttons[id]
        assertTrue(b:IsShown() and NS.Tip.Read(b) ~= nil, id .. " with a tooltip")
    end
    assertTrue(NS.Tip.Read(f.note.box) ~= nil)
end))

test("popup_height: the popup's height follows its content", fresh(function()
    local h
    Popup.Show(Store.Key("Nobody", "Argent Dawn"))
    with(Popup.Frame(), { SetHeight = function(_, v) h = v end }, function()
        Popup.Show(Store.Key("Nobody", "Argent Dawn"))
        local short = h
        Popup.Show(seeDaegun())
        assertTrue(h > short + 40, "a known player's popup is taller")
        Popup.Show(Store.Key("Nobody", "Argent Dawn"))
        assertEqual(h, short, "and shrinks back")
    end)
end))

test("popup_updates_on_message: the shown popup repaints on its person's PERSON_UPDATED only", fresh(function()
    local key = Store.Key("Dae'gun", "Argent Dawn")
    assertTrue(Popup.Show(key))
    local f = Popup.Frame()
    assertEqual(f.header.line:GetText(), STRANGER, "opened before the /who reply")

    local before = Popup.__paints
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, Store.Key("Other", "Argent Dawn"))
    assertEqual(Popup.__paints, before, "another person's change leaves it alone")

    seeDaegun(NOW - 60)   -- the /who reply lands: Store.Record sends PERSON_UPDATED for the key
    assertTrue(Popup.__paints > before, "its own person's change repaints it")
    assertEqual(f.header.line:GetText(), orcWarrior(), "the header now reads the sighting")

    before = Popup.__paints
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, nil)
    assertEqual(Popup.__paints, before + 1, "a many-people change (prune, purge) repaints it")

    Popup.Hide()
    before = Popup.__paints
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, key)
    assertEqual(Popup.__paints, before, "a closed popup is not painted")
end))

test("popup_note: the note is typed in the popup, saved by Enter alone, and never painted over", fresh(function()
    local key = seeDaegun()
    Popup.Show(key)
    local box = Popup.Frame().note.box
    box:SetFocus()
    box:SetText("half a thou")
    seeDaegun(NOW)   -- a repaint while the note is typed
    -- red under: a repaint that sets the stored note into a focused box
    assertEqual(box:GetText(), "half a thou")
    box:SetText("half a thought")
    box:GetScript("OnEnterPressed")(box)
    assertEqual(Store.Person(key).note, "half a thought", "Enter saves")
    assertFalse(box:HasFocus())
    box:SetFocus()
    box:SetText("no")
    box:GetScript("OnEscapePressed")(box)
    assertEqual(box:GetText(), "half a thought", "Escape puts it back")
    -- a draft belongs to the person it was typed for, through a second look and a close, and is never saved by them
    box:SetFocus()
    box:SetText("kept")
    local other = Store.Key("Nobody", "Argent Dawn")
    Popup.Show(other)
    assertEqual(Store.Person(key).note, "half a thought")
    assertEqual(box:GetText(), "")
    assertEqual(Store.Person(other), nil)
    box:SetFocus()
    box:SetText("typed, then closed")
    Popup.Hide()
    -- red under: a close that stores what was not finished
    assertEqual(Store.Person(other), nil)
    -- the interface hidden and shown again (Alt-Z) hides the popup under it with no new opening
    Popup.Show(key)
    assertEqual(box:GetText(), "kept")
    Popup.Frame():__fire("OnHide")
    box:SetFocus()
    box:SetText("after Alt-Z")
    box:GetScript("OnEnterPressed")(box)
    -- red under: a hide that takes the note from its person
    assertEqual(Store.Person(key).note, "after Alt-Z")
end))

test("popup_forget: Forget with a draft in the popup's note never brings the person back", fresh(function()
    local key = seeDaegun()
    Popup.Show(key)
    local box = Popup.Frame().note.box
    box:SetFocus()
    box:SetText("ninja")
    NS.Card.ConfirmForget(key)
    Popup.Hide()
    assertEqual(Store.Person(key), nil)
end))

-- Drop the open popup with its top left corner at `x`, `y`.
local function dropAt(x, y)
    local f = Popup.Frame()
    with(f, { GetLeft = function() return x end, GetTop = function() return y end }, function()
        f.titleBar:__fire("OnDragStart")
        f.titleBar:__fire("OnDragStop")
    end)
end

test("popup_place: every card opens at the screen's center, wherever the last one was dragged", fresh(function()
    local key = seeDaegun()
    Popup.Show(key)
    Popup.Hide()
    local function centered(at, why)
        assertEqual(at and at[1], "TOP", why)
        assertTrue(at[2] == M.UIParent)
        assertEqual(at[3], "CENTER")
        assertEqual(at[4], 0)
        assertTrue(at[5] > 0, "half its height above the center")
    end
    centered(placedBy(function() Popup.Show(key) end), "the first")
    dropAt(300, 700)
    -- red under: a place kept for the next session
    assertEqual(NS.db.profile.popup, nil, "nothing is stored")
    assertEqual(placedBy(function() Popup.Show(key) end), nil, "the same person again: it stays where it stands")
    -- red under: the next person's card where the last was dropped
    centered(placedBy(function() Popup.Show(Store.Key("Nobody", "Argent Dawn")) end), "another person in the open card")
    dropAt(300, 700)
    Popup.Hide()
    centered(placedBy(function() Popup.Show(key) end), "closed and opened again")
end))

test("popup_front: a card is brought in front of the windows of its layer each time it is asked for", fresh(function()
    local key = seeDaegun()
    Popup.Show(key)
    local f, raised = Popup.Frame(), 0
    assertEqual(f:GetFrameStrata(), "HIGH")
    with(f, { Raise = function() raised = raised + 1 end }, function()
        Popup.Show(key)
        -- red under: an open card left under the window that covers it
        assertEqual(raised, 1, "already open")
        Popup.Hide()
        Popup.Show(key)
        assertEqual(raised, 2, "opened again")
    end)
end))

test("popup_inspects: opening it asks for an inspect of a unit the client can inspect, once per opening", fresh(function()
    local key = seeDaegun()
    local asked = 0
    local real = NS.Inspect.Request
    NS.Inspect.Request = function(unit, manual)
        assertEqual(unit, "target")
        assertEqual(manual, true)
        asked = asked + 1
        return "queued"
    end
    local ok, err = pcall(function()
        Popup.Show(key)
        assertEqual(asked, 0, "nowhere near")
        Popup.Hide()
        M.__units.target = { name = "Dae'gun", realm = "Argent Dawn", guid = "Player-1-0A", class = "Warrior",
            classToken = "WARRIOR", race = "Orc" }
        Popup.Show(key)
        assertEqual(asked, 1)
        -- red under: an ask at every paint
        NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, key)
        Popup.Show(key)
        assertEqual(asked, 1, "once per opening")
        Popup.Show(Store.Key("Nobody", "Argent Dawn"))
        Popup.Show(key)
        assertEqual(asked, 2, "another person is another look")
        Popup.Hide()
        M.__units.target.canInspect = false
        Popup.Show(key)
        assertEqual(asked, 2)
    end)
    NS.Inspect.Request = real
    M.__units.target = nil
    if not ok then error(err, 0) end
end))

test("popup_open_in_main: Open in History shows the player in the main window and closes the card", fresh(function()
    local key = seeDaegun()
    assertTrue(Popup.Show(key))
    local open = Popup.Frame().actions.buttons.open
    assertEqual(open.text:GetText(), "Open in History")
    click(open)
    assertTrue(NS.Window.IsShown(), "the main window opened")
    assertEqual(NS.MainWindow.CardKey(), key, "on the person's card")
    assertFalse(Popup.IsShown(), "the popup closed")
end))

test("popup_more: More opens the window card's menu, and a stranger's has only what can be done to a name", fresh(function()
    local real, labels = NS.ContextMenu, nil
    NS.ContextMenu = function(_, rows)
        labels = {}
        for _, r in ipairs(rows) do labels[#labels + 1] = r.label end
    end
    local ok, err = pcall(function()
        Popup.Show(seeDaegun())
        local more = Popup.Frame().actions.buttons.more
        click(more)
        assertEqual(table.concat(labels, ","), "Ignore,Inspect,Copy name,Copy talent loadout,Always keep,Forget player")
        Popup.Show(Store.Key("Nobody", "Argent Dawn"))
        click(more)
        assertEqual(table.concat(labels, ","), "Ignore,Copy name")
        assertEqual(NS.Tip.Read(more), "Ignore, copy name")
    end)
    NS.ContextMenu = real
    if not ok then error(err, 0) end
end))

test("popup_kept: a lock by the stars says every reason, and Always keep in the menu puts it on and off", fresh(function()
    local realMenu, rows = NS.ContextMenu, nil
    NS.ContextMenu = function(_, r) rows = r end
    local function keepRow()
        click(Popup.Frame().actions.buttons.more)
        for _, r in ipairs(rows) do if r.label and r.label:find("^Always keep") then return r end end
    end
    local ok, err = pcall(function()
        local key = seeDaegun()
        Popup.Show(key)
        local lock = Popup.Frame().header.lock
        assertFalse(lock:IsShown(), "nothing keeps them")
        assertEqual(keepRow().label, "Always keep")
        keepRow().onClick()
        -- red under: a mark that repaints nothing
        assertTrue(lock:IsShown())
        assertEqual(NS.Tip.Read(lock), "Kept: marked Always keep")
        -- red under: the menu's own tick, which moves the words of this row alone to the right
        assertFalse(keepRow().selected == true)
        assertTrue(keepRow().label:find("^Always keep .*|T.*confirm") ~= nil, keepRow().label)
        for _, r in ipairs(rows) do assertTrue(r.divider or type(r.tooltip) == "string", tostring(r.label) .. " says what it does") end
        Store.SetRating(key, 5)
        local both = NS.Tip.Read(lock)
        assertTrue(both:find("rated", 1, true) ~= nil and both:find("marked Always keep", 1, true) ~= nil, both)
        keepRow().onClick()
        assertEqual(NS.Tip.Read(lock), "Kept: rated")
        Store.SetRating(key, nil)
        -- red under: a lock never taken off
        assertFalse(lock:IsShown())
        -- a rule changed on the settings page reaches the card on show
        Store.Person(key).seen = 30
        NS.SetByPath("global.retention.keep.often", true)
        local on = lock:IsShown()
        NS.SetByPath("global.retention.keep.often", false)
        assertTrue(on)
        assertFalse(lock:IsShown())
        Popup.Show(Store.Key("Nobody", "Argent Dawn"))
        assertFalse(lock:IsShown(), "a stranger")
    end)
    NS.ContextMenu = realMenu
    NS.SetByPath("global.retention.keep.often", false)
    if not ok then error(err, 0) end
end))

test("popup_reused: one popup frame, the next Show takes it over", fresh(function()
    local a, b = seeDaegun(), Store.Key("Nobody", "Argent Dawn")
    Popup.Show(a)
    local f = Popup.Frame()
    Popup.Show(b)
    assertTrue(Popup.Frame() == f, "the same frame")
    assertEqual(f.header.name:GetText(), "Nobody", "painted for the second person")
end))

test("popup_stood_down: Show refuses while the addon is stood down, and the stand-down closes it", fresh(function()
    local key = seeDaegun()
    assertTrue(Popup.Show(key))
    NS.SetByPath("enabled", false)
    local closed = not Popup.IsShown()
    local shown = Popup.Show(key)
    NS.SetByPath("enabled", true)
    assertTrue(closed, "the stand-down closed it")
    assertFalse(shown, "Show refused")
end))

test("popup_reset_position: Master controls' Reset position puts an open popup back at the screen's center", fresh(function()
    local key = seeDaegun()
    Popup.Show(key)
    dropAt(300, 700)
    local at = placedBy(NS.ResetPosition)
    assertEqual(at and at[3], "CENTER", "an open popup moves at once")
    assertTrue(at[5] > 0, "half its height above the center")
end))

test("popup_live_display: Master scale and opacity reach an open popup at once, which stays where it was dropped", fresh(function()
    local key = seeDaegun()
    Popup.Show(key)
    local f = Popup.Frame()
    dropAt(300, 700)
    local undo = dofile("tests/live_frame.lua")(f)
    local ok, err = pcall(function()
        NS.SetByPath("scale", 0.5)
        local at = { f:GetPoint(1) }
        -- red under: a popup that keeps its old size until it is opened again
        assertEqual(f:GetScale(), 0.5)
        -- red under: the same offsets in another scale, which moves it across the screen
        assertEqual(at[1] .. " " .. at[4] .. " " .. at[5], "TOPLEFT 600 1400")
        NS.SetByPath("alpha", 0.6)
        assertEqual(f:GetAlpha(), 0.6)
        NS.SetByPath("scale", 1)
        assertEqual(f:GetScale(), 1)
    end)
    NS.SetByPath("scale", 1)
    NS.SetByPath("alpha", 1)
    undo()
    if not ok then error(err, 0) end
end))

test("popup_open_full: Open in History shows the card over a folded window and an open search builder", fresh(function()
    local key = seeDaegun()
    local function open()
        Popup.Show(key)
        click(Popup.Frame().actions.buttons.open)
        assertFalse(Popup.IsShown())
        assertEqual(NS.MainWindow.CardKey(), key)
        assertTrue(NS.Window.Frame().split:IsShown() and NS.Window.Frame().cardHost:IsShown(), "the card shows")
    end
    NS.MainWindow.Open("search")
    NS.Window.ToggleFold()
    open()
    NS.MainWindow.ClearCard()
    NS.SearchBuilder.Open()
    assertTrue(NS.SearchBuilder.IsShown())
    open()
    assertFalse(NS.SearchBuilder.IsShown(), "no shade over it")
end))

test("popup_same_sections: both cards show the same sections, in the same order down each column", fresh(function()
    local key = seeDaegun()
    Store.SetInspect({ name = "Dae'gun", realm = "Argent Dawn" }, { t = NOW, ilvl = 61, pvp = { kills = 12 },
        items = { [16] = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r" },
        trees = { { name = "Arms", points = 31 }, { name = "Fury", points = 20 }, { name = "Protection", points = 0 } } })
    NS.MainWindow.ShowCard(key)
    Popup.Show(key)
    -- the ids on show, in the order of their tops at a repaint
    local function order(card)
        local out = {}
        for _, sec in pairs(card.sections) do
            rawset(sec, "SetPoint", function(self, _, _, _, _, y) self.top = y end)
        end
        NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, key)
        for id, sec in pairs(card.sections) do
            rawset(sec, "SetPoint", nil)
            if sec:IsShown() then out[#out + 1] = { id = id, y = sec.top } end
        end
        table.sort(out, function(a, b) return a.y > b.y or a.y == b.y and a.id < b.id end)
        for i, e in ipairs(out) do out[i] = e.id end
        return table.concat(out, ",")
    end
    local f = Popup.Frame()
    assertEqual(order(NS.Window.Frame().cardHost.card), "gear,talents,professions,statistics,pve,pvp,whereabouts,interactions,note,actions")
    -- two abreast: the ones that start together in either order, by name here
    -- red under: the full card without the blocks nothing is known for
    assertEqual(order(f), "gear,professions,talents,pve,statistics,pvp,whereabouts,interactions,note,actions")
    assertEqual(f.header.line:GetText():find("(31/20/0)", 1, true) ~= nil, T.forever == true)
    assertEqual(f.sections.talents.rows[1].name:GetText(), "Arms")
end))

test("popup_scrolls: a popup taller than the screen stops at it and scrolls, from the top for another person", fresh(function()
    local key = seeDaegun()
    Store.SetInspect({ name = "Dae'gun", realm = "Argent Dawn" }, { t = NOW, ilvl = 61,
        items = { [16] = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r" } })
    Popup.Show(key)
    local f, h, wheel = Popup.Frame(), nil, nil
    local s = f.scroller
    local function wheelBy(d) s.scroll:__fire("OnMouseWheel", d) end
    with(f, { SetHeight = function(_, v) h = v end, GetScale = function() return 1 end }, function()
        with(s.scroll, { EnableMouseWheel = function(_, on) wheel = on end }, function()
            Popup.Show(key)
            local whole = h
            assertFalse(wheel, "nothing to scroll: the wheel is the world's")
            with(M.UIParent, { GetHeight = function() return 400 end, GetWidth = function() return 800 end }, function()
                Popup.Show(key)
                assertTrue(whole > 400 and h <= 400, "held to the screen: " .. h)
                assertTrue(wheel and s.thumb:IsShown())
                for _ = 1, 50 do wheelBy(-1) end
                assertEqual(s.scroll:GetVerticalScroll(), whole - h, "to the end and no further")
                NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, key)
                assertEqual(s.scroll:GetVerticalScroll(), whole - h, "a repaint keeps the place")
                Popup.Show(Store.Key("Nobody", "Argent Dawn"))
                assertEqual(s.scroll:GetVerticalScroll(), 0)
            end)
        end)
    end)
end))

test("popup_header_stays: on a screen too small for the full card its band stands and the rest scrolls", fresh(function()
    local key = seeDaegun()
    Store.SetInspect({ name = "Dae'gun", realm = "Argent Dawn" }, { t = NOW, ilvl = 61,
        items = { [16] = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r" } })
    Popup.Show(key)
    local f = Popup.Frame()
    local s, body, band = f.scroller, nil, nil
    -- red under: the header drawn in the scrolled content
    assertTrue(f.header.host ~= s.content and f.tags.host == s.content)
    with(f.body, { SetHeight = function(_, v) body = v end }, function()
        with(f.header, { SetHeight = function(_, v) band = v end }, function()
            Popup.Show(key)
            assertEqual(body, band + s.contentH, "one that fits is as high as before")
            assertEqual(s.view, s.contentH)
            rawset(f, "GetScale", function() return 1 end)
            with(M.UIParent, { GetHeight = function() return 400 end, GetWidth = function() return 800 end }, function()
                Popup.Show(key)
                -- red under: the view counted with the band, so the last lines never scroll in
                assertEqual(s.view, body - band)
                assertTrue(s.view < s.contentH)
                f.header:__fire("OnMouseWheel", -1)
                assertTrue(s.scroll:GetVerticalScroll() > 0, "the wheel works over the band too")
            end)
            rawset(f, "GetScale", nil)
        end)
    end)
end))

test("popup_stars: the popup's header rates too, a stranger and all, and both cards follow", fresh(function()
    local key = seeDaegun()
    NS.MainWindow.ShowCard(key)
    Popup.Show(key)
    local f = Popup.Frame()
    f.header.stars.stars[5]:__fire("OnClick", "LeftButton")
    assertEqual(Store.Rating(key), 5)
    assertEqual(f.header.stars.value, 5)
    -- red under: one card repainted and not the other
    assertEqual(NS.Window.Frame().cardHost.card.header.stars.value, 5)
    local new = Store.Key("Nobody", "Argent Dawn")
    Popup.Show(new)
    assertEqual(f.header.stars.value, 0)
    f.header.stars.stars[2]:__fire("OnClick", "LeftButton")
    assertEqual(Store.Rating(new), 2)
    assertEqual(f.header.line:GetText(), STRANGER)
end))

test("popup_guild: the guild's name in a card's header opens the window on that guild", fresh(function()
    local key = seeDaegun()
    Popup.Show(key)
    local link = Popup.Frame().header.guildLink
    assertTrue(link:IsShown())
    assertTrue(NS.Tip.Read(link):find("Click to open the guild on the Guilds tab", 1, true) ~= nil)
    local picked, select = nil, NS.GuildsTab.Select
    NS.GuildsTab.Select = function(guild) picked = guild; return select(guild) end
    click(link)
    -- red under: the tab opened with no guild picked, or behind the card
    assertTrue(NS.Window.IsShown())
    assertEqual(NS.MainWindow.ActiveTab(), "guilds")
    assertEqual(picked, "Night Watch")
    assertFalse(Popup.IsShown())
    -- from the window's own card and the gear window, by the same header
    NS.GuildsTab.ClearSelection()
    NS.MainWindow.ShowCard(key, "history")
    picked = nil
    assertTrue(NS.GuildsTab.Open("Night Watch"))
    NS.GuildsTab.Select = select
    assertEqual(NS.MainWindow.CardKey(), nil, "the guild's detail, not the card")
    assertEqual(picked, "Night Watch")
    -- no guild, no link
    Store.Record({ name = "Loner", realm = "Argent Dawn", level = 60, guild = "", class = "MAGE", source = "who", t = NOW })
    Popup.Show(Store.Key("Loner", "Argent Dawn"))
    assertFalse(link:IsShown())
end))
