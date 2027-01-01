-- tests/test_partysummary.lua: modules/PartySummary.lua, the party summary (BetterWho#6): who is listed and in
-- what order, the stars, tags and notes given on its rows, the scrolled list, the notice, `/bwho party`, its
-- place, test mode and the stand-down.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Hands = dofile("tests/save_box.lua")

local Store, PS = NS.Store, NS.PartySummary
local NOW = os.time({ year = 2026, month = 12, day = 26, hour = 17 })
local START = NOW - 72 * 60

local function K(name) return Store.Key(name, "Argent Dawn") end

-- One person grouped with `times` times, the last time in this run. Answers the key.
local function person(name, times, class)
    times = times or 1
    local who = { name = name, realm = "Argent Dawn", level = 58, class = class or "WARRIOR", guild = "Night Watch" }
    Store.Record({ name = name, realm = who.realm, level = 58, class = who.class, guild = who.guild,
        zone = "Orgrimmar", source = "group", t = START })
    for i = 1, times do
        Store.OpenGroup(who, START - (times - i) * 86400, { zone = "Orgrimmar" })
        Store.CloseGroup(K(name), NOW)
    end
    return K(name)
end

local function run(...)
    local members = {}
    for i, name in ipairs({ ... }) do members[i] = { key = K(name), joined = START } end
    return { start = START, stop = NOW, kind = "dungeon", place = "Blackmaw Hold", members = members }
end

-- The window built, its list as tall as the window sets it (the mock answers no height by itself).
local function ready()
    if PS.Frame() then return end
    person("Anna")
    PS.Open(run("Anna"))
    PS.Hide()
    PS.Frame().listHost.SetHeight = function(self, h) self:__setGeom(754, h) end
end

local function fresh(fn)
    return function()
        local before = Store.Attach({})
        local cfg = NS.db.profile.party
        local party = {}
        for k, v in pairs(cfg) do party[k] = v end
        NS.db.profile.party = party
        ready()
        Store.Attach({})
        local ok, err = pcall(fn, party)
        PS.Hide()
        if PS.Notice() then PS.Notice():Clear() end
        NS.Popup.Hide()
        NS.db.profile.party = cfg
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function row(i) return PS.Frame().list:RowFor(i) end
local function names()
    local out = {}
    for i, key in ipairs(PS.Keys()) do out[i] = Store.Person(key).name end
    return table.concat(out, ",")
end
local typeIn = Hands.type
local function click(b) b:__fire("OnClick", "LeftButton") end
local function printed(fn)
    local real, out = NS.Print, {}
    NS.Print = function(line) out[#out + 1] = line end
    local ok, err = pcall(fn)
    NS.Print = real
    if not ok then error(err, 0) end
    return out
end

test("summary_rows: the header's figures, and one row a member, unrated first and then by name", fresh(function()
    person("Odo", 2, "PRIEST")
    person("Bram", 1)
    Store.SetRating(person("Anna", 3), 4)
    assertTrue(PS.Open(run("Odo", "Anna", "Bram")))
    assertTrue(PS.IsShown())
    local f = PS.Frame()
    local got = {}
    for i, c in ipairs(f.figures) do got[i] = c.value:GetText() end
    assertEqual(table.concat(got, "|"), "Blackmaw Hold|26 Dec 15:48|1 h 12 min|3|")
    assertEqual(f.figures[1].under:GetText(), "Dungeon")
    assertFalse(f.figures[5].under:IsShown())
    assertEqual(f.footer.left:GetText(), "Reopen the last one with /bwho party")
    -- red under: the group's own order, or the rated between the others
    assertEqual(names(), "Bram,Odo,Anna")
    assertEqual(row(1).name.text:GetText(), "Bram")
    assertEqual(row(1).who:GetText(), "58 " .. (NS.Compat.ClassName("WARRIOR") or "") .. " · <Night Watch>")
    assertEqual(row(1).past:GetText(), "first group")
    assertEqual(row(2).past:GetText(), "2nd group")
    assertEqual(row(3).past:GetText(), "rated before")
    assertEqual(row(3).stars.value, 4)
end))

test("summary_ordinals: the count of groups reads as English does", fresh(function()
    local want = { [3] = "3rd group", [4] = "4th group", [11] = "11th group", [12] = "12th group", [21] = "21st group" }
    local real = NS.Groups.Count
    person("Bram")
    for n, words in pairs(want) do
        NS.Groups.Count = function() return n end
        PS.Hide()
        local ok = pcall(PS.Open, run("Bram"))
        NS.Groups.Count = real
        assertTrue(ok)
        assertEqual(row(1).past:GetText(), words)
    end
end))

test("summary_stars: a star rates at once and the row stays where it is", fresh(function()
    person("Anna")
    person("Bram")
    PS.Open(run("Anna", "Bram"))
    click(row(1).stars.stars[5])
    assertEqual(Store.Rating(K("Anna")), 5)
    assertEqual(row(1).stars.value, 5)
    -- red under: the order read again at a repaint
    assertEqual(names(), "Anna,Bram")
    assertEqual(row(1).past:GetText(), "first group")
    click(row(1).stars.stars[5])
    assertEqual(Store.Rating(K("Anna")), nil, "the same star clears it")
    -- rated elsewhere, the open window follows
    Store.SetRating(K("Bram"), 2)
    assertEqual(row(2).stars.value, 2)
end))

test("summary_tags: a tag is added on the row and removed by its chip, a role's tag says where it is from", fresh(function()
    person("Anna")
    person("Bram")
    Store.AddRoleTag(K("Anna"), "TANK")
    PS.Open(run("Anna", "Bram"))
    local r = row(1)
    assertEqual(r.tags.chips[1].text:GetText(), "Tank")
    assertEqual(NS.Tip.Read(r.tags.chips[1]), "Added from the role they had.\nClick to remove it, and it stays off.")
    -- red under: "58 Warrior · <Night Watch>" once more, and a name in the title's gold
    local who, title = NS.Tip.Read(r.name)
    assertEqual(who, "Level: 58\nClass: " .. NS.Compat.ClassName("WARRIOR") .. "\nGuild: Night Watch\nZone: Orgrimmar\nClick to open their card.")
    assertEqual(title, NS.Tip.Person(r.name.text:GetText(), "WARRIOR"))
    click(r.addTag)
    assertTrue(r.tagLine:IsShown())
    assertFalse(r.tags:IsShown(), "in the chips' place")
    assertFalse(row(2).tagLine:IsShown(), "on that row alone")
    typeIn(r.tagLine.box, "good pulls")
    r.tagLine.box:__fire("OnEnterPressed")
    assertFalse(r.tagLine:IsShown())
    assertEqual(Store.Person(K("Anna")).tags[2].text, "good pulls")
    assertEqual(Store.Person(K("Bram")).tags, nil)
    assertEqual(r.tags.chips[2].text:GetText(), "good pulls")
    click(r.tags.chips[1])
    assertEqual(#Store.Person(K("Anna")).tags, 1)
    click(r.addTag)
    typeIn(r.tagLine.box, "never mind")
    r.tagLine.box:__fire("OnEscapePressed")
    assertFalse(r.tagLine:IsShown())
    assertEqual(#Store.Person(K("Anna")).tags, 1)
end))

test("summary_tags_cut: more tags than the line holds end in a chip that counts the rest", fresh(function()
    person("Anna")
    for i = 1, 30 do Store.AddTag(K("Anna"), "tag " .. i, "good") end
    PS.Open(run("Anna"))
    local shown, last = 0, nil
    for _, c in ipairs(row(1).tags.chips) do
        if c:IsShown() then shown, last = shown + 1, c end
    end
    -- red under: chips over the note
    assertTrue(shown < 30, "cut: " .. shown)
    assertEqual(last.text:GetText(), "+" .. (30 - shown + 1))
    assertTrue(NS.Tip.Read(last):find("tag 30", 1, true) ~= nil)
    click(last)
    assertEqual(#Store.Person(K("Anna")).tags, 30, "it removes nothing")
end))

test("summary_note: Enter saves it, leaving the box and closing the window do not, and the words wait", fresh(function()
    person("Anna")
    person("Bram")
    PS.Open(run("Anna", "Bram"))
    typeIn(row(1).note.box, "on Enter")
    row(1).note.box:__fire("OnEnterPressed")
    assertEqual(Store.Person(K("Anna")).note, "on Enter")
    typeIn(row(1).note.box, "on leaving")
    row(1).note.box:__fire("OnEditFocusLost")
    assertEqual(Store.Person(K("Anna")).note, "on Enter")
    typeIn(row(2).note.box, "on closing")
    Store.SetRating(K("Bram"), 3)
    assertEqual(row(2).note.box:GetText(), "on closing", "a repaint leaves the words being typed")
    click(PS.Frame().done)
    assertFalse(PS.IsShown())
    -- red under: a Close that stores a note the player had not finished
    assertEqual(Store.Person(K("Bram")).note, nil)
    PS.Open(run("Anna", "Bram"))
    -- rated now, so first of the two at the next look: each has their own words
    assertEqual(names(), "Anna,Bram")
    assertEqual(row(1).note.box:GetText(), "on leaving")
    assertEqual(row(2).note.box:GetText(), "on closing")
end))

-- Forty people, "P01" to "P40".
local function forty()
    local list = {}
    for i = 1, 40 do list[i] = ("P%02d"):format(i) person(list[i]) end
    return run(unpack(list))
end

test("summary_forty: a raid opens in four rows, scrolls, and no draft crosses to the next person", fresh(function()
    local r = forty()
    assertTrue(PS.Open(r))
    local f = PS.Frame()
    -- red under: a frame a person
    assertTrue(f.list:Stats().built <= 5, f.list:Stats().built .. " rows built")
    assertEqual(f.footer.left:GetText(), "4 of 40 shown, scroll for more")
    assertEqual(f.figures[5].value:GetText(), "40")
    assertTrue(f.list.bar:IsShown())
    Store.SetRating(K("P07"), 1)
    assertEqual(f.figures[5].value:GetText(), "39")

    typeIn(row(1).note.box, "for the first")
    click(row(2).addTag)
    typeIn(row(2).tagLine.box, "half a tag")
    f.list:SetOffset(4)
    assertEqual(row(5).name.text:GetText(), "P05")
    -- red under: a recycled row that writes one person's words to another
    assertEqual(row(5).note.box:GetText(), "")
    assertFalse(row(6).tagLine:IsShown())
    assertEqual(Store.Person(K("P01")).note, nil)
    assertEqual(Store.Person(K("P05")).note, nil)
    f.list:SetOffset(0)
    assertEqual(row(1).note.box:GetText(), "for the first")
    assertTrue(row(2).tagLine:IsShown())
    assertEqual(row(2).tagLine.box:GetText(), "half a tag", "the tag being typed waits for them")

    -- a small group after it takes the bar and the room away again
    PS.Open(run("P01", "P02"))
    assertFalse(f.list.bar:IsShown())
    assertEqual(#PS.Keys(), 2)
end))

test("summary_forgotten: someone forgotten drops out, the last one closes the window", fresh(function()
    person("Anna")
    person("Bram")
    person("Odo")
    PS.Open(run("Anna", "Bram", "Odo"))
    typeIn(row(2).note.box, "a draft")
    NS.Card.ConfirmForget(K("Bram"))
    -- red under: a draft that makes the forgotten one known again
    assertEqual(Store.Person(K("Bram")), nil)
    assertEqual(names(), "Anna,Odo")
    assertEqual(PS.Frame().figures[4].value:GetText(), "2")
    Store.Forget(K("Anna"))
    Store.Forget(K("Odo"))
    assertFalse(PS.IsShown())
    assertFalse(PS.Open(run("Anna")), "nobody left to show")
end))

test("summary_card: a name opens the full card, above the summary", fresh(function()
    person("Anna")
    PS.Open(run("Anna"))
    click(row(1).name)
    assertEqual(NS.Popup.Key(), K("Anna"))
    assertTrue(NS.Popup.IsShown())
    assertTrue(PS.IsShown())
    assertEqual(PS.Frame():GetFrameStrata(), "MEDIUM")
    assertEqual(NS.Popup.Frame():GetFrameStrata(), "HIGH")
end))

test("summary_ask: the window by default, or a notice whose click opens it", fresh(function(cfg)
    person("Anna")
    Store.SetRating(person("Bram"), 3)
    PS.Ask(run("Anna", "Bram"))
    assertTrue(PS.IsShown())
    PS.Hide()
    cfg.show = "notice"
    local r = run("Anna", "Bram")
    PS.Ask(r)
    assertFalse(PS.IsShown())
    local toast = PS.Notice()
    local b = toast:Frame().bwOpen
    assertEqual(b.line:GetText(), "Blackmaw Hold · 2 players, 1 not rated yet")
    assertEqual(#toast:Visible(), 1)
    click(b)
    assertTrue(PS.IsShown())
    assertEqual(#toast:Visible(), 0)
    PS.Hide()
    PS.Ask(run("Anna"))
    PS.Ask(run("Bram"))
    assertEqual(#toast:Visible(), 1, "one at a time")
    assertEqual(b.line:GetText(), "Blackmaw Hold · 1 player, 1 not rated yet")
    toast:Clear()
    M.__fireTimers()
    -- red under: the first of two notices taken away at once, or the second one lost
    assertEqual(#toast:Visible(), 1)
    assertEqual(b.line:GetText(), "Blackmaw Hold · 1 player")
    for _, step in ipairs(NS.STAND_DOWN) do step() end
    assertEqual(#toast:Visible(), 0)
end))

test("summary_verb: /bwho party opens the last one again, or says there is none", fresh(function()
    local real, last = NS.PartyRun.Last, nil
    NS.PartyRun.Last = function() return last end
    local ok, err = pcall(function()
        local said = printed(function() NS.Slash:OnSlash("party") end)
        assertEqual(#said, 1)
        assertTrue(said[1]:find("No party summary yet", 1, true) ~= nil)
        person("Anna")
        last = run("Anna")
        assertEqual(#printed(function() NS.Slash:OnSlash("party") end), 0)
        assertEqual(names(), "Anna")
        Store.SetRating(K("Anna"), 5)
        NS.Slash:OnSlash("party")
        assertEqual(row(1).past:GetText(), "first group", "an open one is only brought forward")
        PS.Hide()
        NS.Slash:OnSlash("party")
        assertEqual(row(1).past:GetText(), "rated before")
    end)
    NS.PartyRun.Last = real
    if not ok then error(err, 0) end
end))

test("summary_test_mode: test mode shows a sample group, and what is given there goes with it", fresh(function()
    person("Anna")
    PS.Open(run("Anna"))
    NS.ToggleTestMode()
    local ok, err = pcall(function()
        assertFalse(PS.IsShown(), "a real group is not listed over the sample")
        NS.Slash:OnSlash("party")
        assertEqual(#PS.Keys(), 9)
        assertTrue(PS.Frame().strip:IsShown())
        local key = PS.Keys()[1]
        click(row(1).stars.stars[3])
        assertEqual(NS.TestData.Root().people[key].rating, 3)
        typeIn(row(1).note.box, "a sample draft")
        NS.ToggleTestMode()
        assertFalse(PS.IsShown())
        -- red under: a sample person made real by a draft
        assertEqual(Store.Person(key), nil)
    end)
    if NS.IsTestMode() then NS.ToggleTestMode() end
    NS.Window.Hide()
    if not ok then error(err, 0) end
end))

test("summary_place: the center until it is dragged, then the drop, until Reset position", fresh(function(cfg)
    person("Anna")
    PS.Open(run("Anna"))
    local f, point = PS.Frame(), nil
    f.GetLeft, f.GetTop = function() return 40 end, function() return 700 end
    f.titleBar:GetScript("OnDragStop")(f.titleBar)
    f.GetLeft, f.GetTop = nil, nil
    assertEqual(table.concat(cfg.point, " "), "TOPLEFT BOTTOMLEFT 40 700")
    f.SetPoint = function(_, ...) point = { ... } end
    local ok, err = pcall(function()
        PS.Hide()
        PS.Open(run("Anna"))
        assertEqual(point[1] .. point[4], "TOPLEFT40")
        NS.ResetPosition()
        assertEqual(cfg.point, nil)
        assertEqual(point[1] .. point[3], "TOPCENTER")
    end)
    f.SetPoint = nil
    if not ok then error(err, 0) end
end))

test("summary_live_display: Master scale and opacity reach an open summary and the notice at once", fresh(function(cfg)
    person("Anna")
    PS.Open(run("Anna"))
    local f = PS.Frame()
    cfg.point = { "TOPLEFT", "BOTTOMLEFT", 40, 700 }
    local undo, undoNote = dofile("tests/live_frame.lua")(f), nil
    local ok, err = pcall(function()
        NS.SetByPath("scale", 0.5)
        NS.SetByPath("alpha", 0.6)
        -- red under: a window that keeps its old look until it is opened again
        assertEqual(f:GetScale() .. " " .. f:GetAlpha(), "0.5 0.6")
        -- red under: a dropped window that moves as it shrinks
        assertEqual(cfg.point[3] .. " " .. cfg.point[4], "80 1400")
        -- red under: another profile's stored place counted anew as this one's is
        NS.db.profile.scale = 1
        NS.ApplyDisplay(true)
        assertEqual(f:GetScale() .. " " .. cfg.point[3], "1 80")
        PS.Hide()
        cfg.show = "notice"
        PS.Ask(run("Anna"))
        local note = PS.Notice():Frame()
        undoNote = dofile("tests/live_frame.lua")(note)
        PS.Notice():Clear()
        PS.Ask(run("Anna"))
        -- red under: a notice that ignores Master opacity
        assertEqual(note:GetAlpha(), 0.6)
        NS.SetByPath("scale", 0.75)
        NS.SetByPath("alpha", 0.8)
        assertEqual(note:GetScale() .. " " .. note:GetAlpha(), "0.75 0.8")
    end)
    NS.SetByPath("scale", 1)
    NS.SetByPath("alpha", 1)
    undo()
    if undoNote then undoNote() end
    if not ok then error(err, 0) end
end))

test("summary_notice_place: the notice comes under the top of the screen until it is dragged, then where it was dropped", fresh(function(cfg)
    person("Anna")
    cfg.show = "notice"
    PS.Ask(run("Anna"))
    local toast = PS.Notice()
    local f = toast:Frame()
    local b = f.bwOpen
    local undo = dofile("tests/live_frame.lua")(f)
    toast:Clear()
    PS.Ask(run("Anna"))
    local function at()
        local point, _, onPoint, x, y = f:GetPoint(1)
        return table.concat({ point, onPoint, x, y }, " ")
    end
    local ok, err = pcall(function()
        -- red under: a default place other than the one it always had (options-ui-§26)
        assertEqual(at(), "TOP TOP 0 -160")
        assertEqual(cfg.noticePoint, nil)
        b:__fire("OnMouseDown", "LeftButton")
        b:__fire("OnDragStart", "LeftButton")
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", M.UIParent, "TOPLEFT", 30, -40)   -- as the client leaves a dragged one
        b:__fire("OnDragStop")
        click(b)
        -- red under: a drag that opens the summary as it ends
        assertFalse(PS.IsShown())
        -- red under: a button that keeps the drag from the toast under it
        assertEqual(table.concat(cfg.noticePoint, " "), "TOPLEFT TOPLEFT 30 -40")
        toast:Clear()
        PS.Ask(run("Anna"))
        assertEqual(at(), "TOPLEFT TOPLEFT 30 -40")
        NS.ResetPosition()
        -- red under: Reset position that leaves the notice behind
        assertEqual(cfg.noticePoint, nil)
        assertEqual(at(), "TOP TOP 0 -160")
        b:__fire("OnMouseDown", "LeftButton")
        click(b)
        assertTrue(PS.IsShown(), "a plain click still opens it")
    end)
    undo()
    if not ok then error(err, 0) end
end))

test("summary_escape: Escape closes it, and a window over the cards takes its place there", fresh(function()
    person("Anna")
    PS.Open(run("Anna"))
    local function listed(name)
        for _, n in ipairs(M.UISpecialFrames or _G.UISpecialFrames) do if n == name then return true end end
        return false
    end
    assertTrue(listed("BetterWhoPartySummary"))
    NS.Popup.Show(K("Anna"))
    assertTrue(NS.Interactions.Open(K("Anna")))
    assertFalse(listed("BetterWhoPartySummary"), "the upper window goes first")
    NS.Interactions.Close()
    assertTrue(listed("BetterWhoPartySummary"))
end))

test("summary_stand_down: the addon off closes it and refuses another", fresh(function()
    person("Anna")
    PS.Open(run("Anna"))
    typeIn(row(1).note.box, "kept")
    for _, step in ipairs(NS.STAND_DOWN) do step() end
    assertFalse(PS.IsShown())
    assertEqual(Store.Person(K("Anna")).note, nil)
    local real = NS.StoodDownRefusal
    NS.StoodDownRefusal = function() return "off" end
    local said = printed(function() assertFalse(PS.Open(run("Anna"))) end)
    NS.StoodDownRefusal = real
    assertEqual(#said, 1)
end))

-- "+ tag" pressed on row `i` and `text` typed there.
local function typeTag(i, text)
    click(row(i).addTag)
    typeIn(row(i).tagLine.box, text)
end
local function tagWords(name)
    local out = {}
    for i, tag in ipairs(Store.Person(K(name)).tags or {}) do out[i] = tag.text .. "/" .. tag.tone end
    return table.concat(out, ",")
end

test("summary_scroll_one: a tag being typed survives a scroll by one row, down and up", fresh(function()
    PS.Open(forty())
    local list = PS.Frame().list
    local function wheel(d) list.frame:GetScript("OnMouseWheel")(list.frame, d) end
    typeTag(2, "half a tag")
    click(row(2).tagLine.toneButton)
    local tone = row(2).tagLine.tone
    wheel(-1)
    -- red under: the row above binds the person before the row that holds the words gives them back
    assertEqual(row(2).tagLine.box:GetText(), "half a tag")
    assertEqual(row(2).tagLine.tone, tone)
    wheel(-1)
    wheel(-1)
    wheel(1)
    wheel(1)
    assertEqual(row(2).tagLine.box:GetText(), "half a tag")
    typeIn(row(2).tagLine.box, "half a tag more")
    wheel(1)
    assertEqual(row(2).tagLine.box:GetText(), "half a tag more")
    wheel(-1)
    assertEqual(row(2).tagLine.box:GetText(), "half a tag more")
end))

test("summary_forgotten_above: a tag being typed survives when someone listed above is forgotten", fresh(function()
    person("Anna")
    person("Bram")
    person("Odo")
    PS.Open(run("Anna", "Bram", "Odo"))
    typeTag(3, "for odo")
    NS.Card.ConfirmForget(K("Bram"))
    assertEqual(names(), "Anna,Odo")
    -- red under: the rows shift up and the last one gives the words back too late
    assertEqual(row(2).tagLine.box:GetText(), "for odo")
    typeIn(row(2).tagLine.box, "for odo, changed")
    NS.Card.ConfirmForget(K("Anna"))
    -- red under: the hidden row that held them before writes its old words over the new ones
    assertEqual(row(1).tagLine.box:GetText(), "for odo, changed")
end))

test("summary_tag_close: Close, Escape and another summary add no half-typed tag, which waits for its person", fresh(function()
    person("Anna")
    person("Bram")
    local a, b = run("Anna"), run("Bram")
    PS.Open(a)
    typeTag(1, "on close")
    click(PS.Frame().done)
    -- red under: a Close that adds what the player was still typing
    assertEqual(tagWords("Anna"), "")
    PS.Open(a)
    assertTrue(row(1).tagLine:IsShown())
    assertEqual(row(1).tagLine.box:GetText(), "on close")
    assertEqual(Hands.state(row(1).tagLine.box), "unsaved")
    typeIn(row(1).tagLine.box, "on Escape")
    PS.Frame():Hide()   -- what the client does to a UISpecialFrames name
    PS.Frame():__fire("OnHide")
    assertEqual(tagWords("Anna"), "")
    PS.Open(a)
    typeIn(row(1).tagLine.box, "another")
    PS.Open(b)
    assertEqual(tagWords("Anna"), "")
    assertFalse(row(1).tagLine:IsShown(), "and not on Bram")
    typeTag(1, "   ")
    PS.Hide()
    PS.Open(b)
    assertFalse(row(1).tagLine:IsShown(), "blank words are no tag")
    typeTag(1, "gone")
    NS.Card.ConfirmForget(K("Bram"))
    -- red under: a tag that makes the forgotten one known again
    assertEqual(Store.Person(K("Bram")), nil)
end))

test("summary_tag_scrolled: a tag typed on a row scrolled away waits through a Close too", fresh(function()
    PS.Open(forty())
    typeTag(1, "far up")
    PS.Frame().list:SetOffset(20)
    PS.Hide()
    assertEqual(tagWords("P01"), "")
    PS.Open(run("P01"))
    assertEqual(row(1).tagLine.box:GetText(), "far up")
    Hands.save(row(1).tagLine.box)
    assertEqual(tagWords("P01"), "far up/good")
end))

test("summary_tag_world: a tag typed as test mode starts waits for the real person", fresh(function()
    person("Anna")
    PS.Open(run("Anna"))
    typeTag(1, "kept")
    NS.ToggleTestMode()
    NS.ToggleTestMode()
    NS.Window.Hide()
    PS.Open(run("Anna"))
    -- red under: words that go with the sample's
    assertEqual(row(1).tagLine.box:GetText(), "kept")
    Hands.enter(row(1).tagLine.box)
    assertEqual(tagWords("Anna"), "kept/good")
end))

test("summary_ask_waits: an automatic summary waits until the open one is closed", fresh(function()
    person("Anna")
    person("Bram")
    person("Odo")
    local a, b, c = run("Anna"), run("Bram"), run("Odo")
    PS.Open(a)
    typeTag(1, "slow typist")
    PS.Ask(b)
    -- red under: the window changing under the fingers
    assertEqual(names(), "Anna")
    M.__fireTimers()
    assertEqual(names(), "Anna")
    PS.Ask(c)
    row(1).tagLine.box:ClearFocus()
    M.__fireTimers()
    -- red under: one opened and not closed yet taken away, the first of two that end together among them
    assertEqual(names(), "Anna")
    local realCombat = M.InCombatLockdown
    M.InCombatLockdown = function() return true end
    PS.Hide()
    M.__fireTimers()
    M.InCombatLockdown = realCombat
    assertFalse(PS.IsShown(), "never in combat")
    M.__fireTimers()
    assertEqual(names(), "Odo", "the newest alone")
    assertEqual(tagWords("Anna"), "")
    typeIn(row(1).note.box, "a note")
    PS.Ask(b)
    assertEqual(names(), "Odo")
    PS.Hide()
    M.__fireTimers()
    assertTrue(PS.IsShown(), "closing the window lets it in")
    assertEqual(names(), "Bram")
    assertEqual(Store.Person(K("Odo")).note, nil)
    typeIn(row(1).note.box, "x")
    PS.Ask(a)
    PS.Open(a)
    PS.Hide()
    M.__fireTimers()
    assertFalse(PS.IsShown(), "one opened by hand does not come back")
    PS.Open(b)
    typeIn(row(1).note.box, "y")
    PS.Ask(a)
    for _, step in ipairs(NS.STAND_DOWN) do step() end
    M.__fireTimers()
    assertFalse(PS.IsShown(), "nothing waits through a stand-down")
end))

test("summary_ask_waits_world: one that waits is kept through test mode and dropped with nobody left", fresh(function()
    person("Anna")
    person("Bram")
    PS.Open(run("Anna"))
    typeIn(row(1).note.box, "typing")
    PS.Ask(run("Bram"))
    NS.ToggleTestMode()
    M.__fireTimers()
    local during = PS.IsShown()
    NS.ToggleTestMode()
    NS.Window.Hide()
    M.__fireTimers()
    -- red under: a summary dropped because the sample history does not know its people
    assertFalse(during)
    assertTrue(PS.IsShown())
    assertEqual(names(), "Bram")
    typeIn(row(1).note.box, "typing")
    PS.Ask(run("Anna"))
    Store.Forget(K("Anna"))
    PS.Hide()
    M.__fireTimers()
    person("Anna")
    M.__fireTimers()
    assertFalse(PS.IsShown())
end))

test("summary_logout: nothing typed is stored by a logout or a /reload", fresh(function()
    person("Anna")
    PS.Open(run("Anna"))
    typeTag(1, "typed at logout")
    row(1).tagLine.box:ClearFocus()
    typeIn(row(1).note.box, "noted at logout")
    local _, by = NS.FeatureEvents()
    for _, method in ipairs(by.PLAYER_LOGOUT) do NS.addon[method](NS.addon, "PLAYER_LOGOUT") end
    assertEqual(tagWords("Anna"), "")
    assertEqual(Store.Person(K("Anna")).note, nil)
end))

test("summary_modal_stays: the first automatic summary leaves a window over the cards open", function()
    local iNS, m = T.enableAddon()
    local key = iNS.Store.Key("Anna", "Argent Dawn")
    iNS.Store.Record({ name = "Anna", realm = "Argent Dawn", zone = "Orgrimmar", source = "group", t = START })
    iNS.Store.OpenGroup({ name = "Anna", realm = "Argent Dawn" }, START, { zone = "Orgrimmar" })
    iNS.Store.CloseGroup(key, NOW)
    assertTrue(iNS.Interactions.Open(key))
    assertEqual(iNS.PartySummary.Frame(), nil, "the summary was never built")
    iNS.PartySummary.Ask({ start = START, stop = NOW, kind = "world", members = { { key = key, joined = START } } })
    assertTrue(iNS.PartySummary.IsShown())
    -- red under: the window the player reads closed for the summary's place at Escape
    assertTrue(iNS.Interactions.IsShown())
    local function listed(name)
        for _, n in ipairs(m.UISpecialFrames) do if n == name then return true end end
        return false
    end
    assertFalse(listed("BetterWhoPartySummary"), "Escape closes the upper window first")
    iNS.Interactions.Close()
    assertTrue(listed("BetterWhoPartySummary"))
end)

test("summary_notice_world: the notice goes when test mode or a simulation starts or stops", fresh(function(cfg)
    cfg.show = "notice"
    person("Anna")
    local function shown() return #PS.Notice():Visible() end
    PS.Ask(run("Anna"))
    assertEqual(shown(), 1)
    Store.SetNote(K("Anna"), "still here")
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, nil)
    assertEqual(shown(), 1, "a prune leaves it")
    NS.ToggleTestMode()
    -- red under: a notice over the sample world whose click opens nothing
    assertEqual(shown(), 0)
    PS.Ask(NS.TestData.PartyRun())
    assertEqual(shown(), 1)
    NS.ToggleTestMode()
    NS.Window.Hide()
    assertEqual(shown(), 0)
    PS.Ask(run("Anna"))
    NS.Sim:Start({ scenario = "who" })
    local during = shown()
    PS.Ask(run("Anna"))
    NS.Sim:Stop()
    NS.Sim:HidePanel()
    NS.Window.Hide()
    assertEqual(during, 0)
    assertEqual(shown(), 0)
end))
