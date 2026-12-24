-- tests/test_popup.lua — modules/Popup.lua (BW-POPUP, spec §5's popup card; owner-approved
-- inputs/mockups/card.html): the verdict strip, the item level with its age, first seen, the note and
-- Open in Better Who; a stranger's popup (RF1); the repaint on NS.MSG.PERSON_UPDATED; the stand-down.
local T = _G.BW_TEST
local NS = T.NS
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, CD, Popup = NS.Store, NS.CardData, NS.Popup
local DAY = 86400
-- The identity line as the client names the class (NS.Compat.ClassName; the mock may lack the names).
local function orcWarrior() return "Level 60 Orc " .. (NS.Compat.ClassName("WARRIOR") or "WARRIOR") end
local NOW = os.time({ year = 2026, month = 12, day = 24, hour = 12 })

-- One /who sighting of Dae'gun at `t` (default: four months before NOW); answers the key.
local function seeDaegun(t)
    Store.Record({ name = "Dae'gun", realm = "Argent Dawn", level = 60, guild = "Night Watch", race = "Orc",
        class = "WARRIOR", zone = "Orgrimmar", source = "who", t = t or NOW - 120 * DAY })
    return Store.Key("Dae'gun", "Argent Dawn")
end

-- Each case: a fresh store, a fixed clock, the popup and the window shut, everything put back after.
local function fresh(fn)
    return function()
        local before = Store.Attach({})
        local realNow, realGroupsNow = CD.now, NS.Groups.now
        CD.now = function() return NOW end
        NS.Groups.now = function() return NOW end
        local ok, err = pcall(fn)
        Popup.Hide()
        NS.Window.Hide()
        NS.MainWindow.ClearCard()
        CD.now, NS.Groups.now = realNow, realGroupsNow
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

test("popup_unknown_player: a player never seen, with no /who result, still gets a popup that says so (RF1)", fresh(function()
    local key = Store.Key("Nobody", "Argent Dawn")
    local m = Popup.Model(key)
    assertFalse(m.known, "not in the store")
    assertEqual(m.verdict.name, "Nobody", "the name from the key")
    assertEqual(m.verdict.line, "No /who result; never seen")
    assertEqual(m.ilvl, nil, "no item level")
    assertEqual(m.first, nil, "no first seen")
    assertEqual(m.note, nil, "no note")

    assertTrue(Popup.Show(key), "the popup opens")
    assertTrue(Popup.IsShown())
    assertEqual(Popup.Key(), key)
    local f = Popup.Frame()
    assertEqual(f.name:GetText(), "Nobody")
    assertEqual(f.line:GetText(), "No /who result; never seen")
    assertFalse(f.rows[1].k:IsShown(), "no item level line")
    assertFalse(f.noteText:IsShown(), "no note line")
    assertTrue(f.open:IsShown(), "Open in Better Who is offered anyway")

    -- a bare name (no realm) and the hooks' own route open it too, never the main window in its place
    Popup.Hide()
    assertTrue(Popup.Show("Nobody"), "a key with no realm")
    assertTrue(NS.Hooks.Open(Store.Key("Stranger", "Argent Dawn")), "the hooks' opener")
    assertEqual(Popup.Key(), Store.Key("Stranger", "Argent Dawn"), "the hooks reach the popup")
    assertFalse(NS.Window.IsShown(), "and not the main window")
    assertFalse(Popup.Show(nil), "no key, no popup")
end))

test("popup_model: the verdict strip, the item level with its age, first seen and the note", fresh(function()
    local key = seeDaegun()
    Store.SetInspect({ name = "Dae'gun", realm = "Argent Dawn" }, { t = NOW - 2 * DAY, ilvl = 61.4, items = {} })
    Store.SetNote(key, "Good kicks, but bailed at Rend")
    local m = Popup.Model(key)
    assertTrue(m.known)
    assertEqual(m.verdict.name, "Dae'gun")
    assertEqual(m.verdict.line, orcWarrior())
    assertEqual(m.ilvl, "61 · 2 d ago")
    assertEqual(m.first, "4 months ago")
    assertEqual(m.note, "Good kicks, but bailed at Rend")

    assertTrue(Popup.Show(key))
    local f = Popup.Frame()
    assertEqual(f.rows[1].v:GetText(), "61 · 2 d ago")
    assertEqual(f.rows[2].v:GetText(), "4 months ago")
    assertEqual(f.noteText:GetText(), "Good kicks, but bailed at Rend")
    assertTrue(f.noteText:IsShown())
end))

test("popup_updates_on_message: the shown popup repaints on its person's PERSON_UPDATED only", fresh(function()
    local key = Store.Key("Dae'gun", "Argent Dawn")
    assertTrue(Popup.Show(key))
    local f = Popup.Frame()
    assertEqual(f.line:GetText(), "No /who result; never seen", "opened before the /who reply")

    local before = Popup.__paints
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, Store.Key("Other", "Argent Dawn"))
    assertEqual(Popup.__paints, before, "another person's change leaves it alone")

    seeDaegun(NOW - 60)   -- the /who reply lands: Store.Record sends PERSON_UPDATED for the key
    assertTrue(Popup.__paints > before, "its own person's change repaints it")
    assertEqual(f.line:GetText(), orcWarrior(), "the strip now reads the sighting")

    before = Popup.__paints
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, nil)
    assertEqual(Popup.__paints, before + 1, "a many-people change (prune, purge) repaints it")

    Popup.Hide()
    before = Popup.__paints
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, key)
    assertEqual(Popup.__paints, before, "a closed popup is not painted")
end))

test("popup_scaled_at_cursor: the popup's offsets count in its own scale, so it opens at the cursor", fresh(function()
    local key = Store.Key("Nobody", "Argent Dawn")
    assertTrue(Popup.Show(key))
    Popup.Hide()
    local f = Popup.Frame()
    local realCursor, P = NS.Compat.CursorPosition, NS.Constants.POPUP
    NS.Compat.CursorPosition = function() return 900, 400 end
    local point
    local rawScale, rawPoint = rawget(f, "GetScale"), rawget(f, "SetPoint")
    rawset(f, "GetScale", function() return 2 end)
    rawset(f, "SetPoint", function(_, ...) point = { ... } end)
    local ok, err = pcall(function()
        assertTrue(Popup.Show(key))
        assertEqual(point[4], (900 + P.CURSOR_X) / 2, "x in the frame's own units")
        assertEqual(point[5], (400 + P.CURSOR_Y) / 2, "y in the frame's own units")
    end)
    rawset(f, "GetScale", rawScale)
    rawset(f, "SetPoint", rawPoint)
    NS.Compat.CursorPosition = realCursor
    if not ok then error(err, 0) end
end))

test("popup_open_in_main: Open in Better Who shows the full card in the main window and closes the popup", fresh(function()
    local key = seeDaegun()
    assertTrue(Popup.Show(key))
    local open = Popup.Frame().open
    open:GetScript("OnClick")(open, "LeftButton")
    assertTrue(NS.Window.IsShown(), "the main window opened")
    assertEqual(NS.MainWindow.CardKey(), key, "on the person's card")
    assertFalse(Popup.IsShown(), "the popup closed")
end))

test("popup_reused: one popup frame, the next Show takes it over", fresh(function()
    local a, b = seeDaegun(), Store.Key("Nobody", "Argent Dawn")
    Popup.Show(a)
    local f = Popup.Frame()
    Popup.Show(b)
    assertTrue(Popup.Frame() == f, "the same frame")
    assertEqual(f.name:GetText(), "Nobody", "painted for the second person")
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
