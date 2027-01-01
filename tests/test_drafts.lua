-- tests/test_drafts.lua: what is typed about a person and not saved yet (modules/Drafts.lua), through the save boxes
-- of the window card, the full card and the party summary: when it is stored, what the box shows, and whose it is.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Hands = dofile("tests/save_box.lua")

local Store, PS = NS.Store, NS.PartySummary
local NOW = os.time({ year = 2026, month = 12, day = 26, hour = 17 })
local START = NOW - 72 * 60

local function K(name) return Store.Key(name, "Argent Dawn") end

local function person(name)
    Store.Record({ name = name, realm = "Argent Dawn", level = 58, class = "WARRIOR", zone = "Orgrimmar",
        source = "group", t = START })
    return K(name)
end

local function run(...)
    local members = {}
    for i, name in ipairs({ ... }) do members[i] = { key = person(name), joined = START } end
    return { start = START, stop = NOW, kind = "dungeon", place = "Blackmaw Hold", members = members }
end

local function fresh(fn)
    return function()
        local before = Store.Attach({})
        if not PS.Frame() then
            PS.Open(run("Anna"))
            PS.Hide()
        end
        -- the mock answers no height by itself, and the rows are as many as fit
        PS.Frame().listHost.SetHeight = function(self, h) self:__setGeom(754, h) end
        Store.Attach({})
        local ok, err = pcall(fn)
        PS.Hide()
        NS.Popup.Hide()
        NS.MainWindow.ClearCard()
        NS.Window.Hide()
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function row(i) return PS.Frame().list:RowFor(i) end
local function rowOf(name)
    for i, key in ipairs(PS.Keys()) do if key == K(name) then return row(i) end end
end
local function note(name) return Store.Person(K(name)).note end
local function popupNote() return NS.Popup.Frame().note.box end
local function cardNote() return NS.Window.Frame().cardHost.card.sections.note.box end

-- The three places a note is typed in: how each shows Anna, and somebody else, and closes.
local PLACES = {
    summary = {
        open = function() PS.Open(run("Anna", "Bram")) return rowOf("Anna").note.box end,
        other = function() PS.Open(run("Bram")) return row(1).note.box end,
        close = PS.Hide,
    },
    popup = {
        open = function() NS.Popup.Show(person("Anna")) return popupNote() end,
        other = function() NS.Popup.Show(person("Bram")) return popupNote() end,
        close = function() NS.Popup.Hide() end,
    },
    card = {
        open = function() NS.MainWindow.ShowCard(person("Anna")) return cardNote() end,
        other = function() NS.MainWindow.ShowCard(person("Bram")) return cardNote() end,
        close = function() NS.MainWindow.ClearCard() end,
    },
}

for _, name in ipairs({ "summary", "popup", "card" }) do
    local place = PLACES[name]
    test("draft_note_" .. name .. ": stored by Enter and Save alone, kept by person, taken back by Escape", fresh(function()
        local box = place.open()
        assertEqual(Hands.state(box), "empty")
        Hands.type(box, "Talks too much")
        assertEqual(Hands.state(box), "unsaved")
        Hands.leave(box)
        Store.SetRating(K("Anna"), 3)   -- a repaint
        -- red under: a note stored as the box loses the keys
        assertEqual(note("Anna"), nil)
        assertEqual(Hands.state(box), "unsaved")
        assertEqual(box:GetText(), "Talks too much")
        place.close()
        assertEqual(note("Anna"), nil, "nor by closing")

        box = place.other()
        -- red under: a draft that shows on the next person
        assertEqual(box:GetText(), "")
        assertEqual(Hands.state(box), "empty")

        box = place.open()
        assertEqual(box:GetText(), "Talks too much", "there again")
        assertEqual(Hands.state(box), "unsaved")
        box:SetFocus()
        Hands.enter(box)
        assertEqual(note("Anna"), "Talks too much")
        assertEqual(Hands.state(box), "justSaved")
        assertFalse(box:HasFocus())
        M.__fireTimers()
        assertEqual(Hands.state(box), "saved")
        assertEqual(note("Bram"), nil)

        Hands.type(box, "Talks")
        Hands.escape(box)
        assertEqual(box:GetText(), "Talks too much")
        assertEqual(Hands.state(box), "saved")
        assertFalse(box:HasFocus())

        Hands.type(box, "")
        assertEqual(Hands.state(box), "unsaved", "emptying it is a change")
        Hands.save(box)
        assertEqual(note("Anna"), nil, "saved as empty")
    end))
end

test("draft_note_shared: a note begun in one place shows in every other, and is one note", fresh(function()
    PS.Open(run("Anna", "Bram"))
    NS.MainWindow.ShowCard(K("Anna"))
    NS.Popup.Show(K("Anna"))
    local boxes = { row(1).note.box, cardNote(), popupNote() }
    Hands.type(boxes[1], "Pulls well")
    for i, box in ipairs(boxes) do
        -- red under: a second copy that saves the older words over the newer ones
        assertEqual(box:GetText(), "Pulls well", i)
        assertEqual(Hands.state(box), "unsaved", i)
    end
    assertEqual(row(2).note.box:GetText(), "")
    Hands.type(boxes[3], "Pulls very well")
    Hands.enter(boxes[3])
    assertEqual(note("Anna"), "Pulls very well")
    for i, box in ipairs(boxes) do
        assertEqual(box:GetText(), "Pulls very well", i)
        assertTrue(Hands.state(box) ~= "unsaved", i)
    end
    Hands.type(boxes[2], "x")
    Hands.escape(boxes[2])
    assertEqual(boxes[1]:GetText(), "Pulls very well")
    assertEqual(Hands.state(boxes[1]), "saved")
end))

test("draft_note_refused: a note over a history that went is refused and stays unsaved", fresh(function()
    NS.Popup.Show(person("Anna"))
    local box = popupNote()
    Hands.type(box, "for the first history")
    local first = Store.Attach({})   -- with no repaint yet
    Hands.enter(box)
    -- red under: words that make a person in a history they are not from
    assertEqual(Store.Person(K("Anna")), nil)
    assertEqual(Hands.state(box), "unsaved")
    Store.Attach(first)
    Hands.enter(box)
    assertEqual(note("Anna"), "for the first history")
end))

test("draft_note_resort: the words stay with their person when the list is opened in another order", fresh(function()
    local both = run("Anna", "Bram")
    PS.Open(both)
    Hands.type(row(1).note.box, "for Anna")
    Store.SetRating(K("Anna"), 4)
    PS.Hide()
    PS.Open(both)
    assertEqual(PS.Keys()[1], K("Bram"), "Bram is first now")
    assertEqual(row(1).note.box:GetText(), "")
    assertEqual(row(2).note.box:GetText(), "for Anna")
    Hands.save(row(2).note.box)
    assertEqual(note("Anna"), "for Anna")
    assertEqual(note("Bram"), nil)
end))

test("draft_note_unreadable: a name that cannot be read keeps nothing and stores nothing", fresh(function()
    assertEqual(NS.Drafts.Slot(T.secret("Anna")), nil)
    assertEqual(NS.Drafts.Slot(nil), nil)
end))

-- ── the line that adds a tag ────────────────────────────────────────────────────────────────

local function click(b) b:__fire("OnClick", "LeftButton") end
local function tagWords(name)
    local out = {}
    for i, tag in ipairs(Store.Person(K(name)).tags or {}) do out[i] = tag.text .. "/" .. tag.tone end
    return table.concat(out, ",")
end
local function card() return NS.Window.Frame().cardHost.card end

-- The two places a tag is typed in: the line there, the "+ tag" button, the chips, how it closes and opens.
local TAGS = {
    summary = {
        open = function()
            PS.Open(run("Anna", "Bram"))
            local r = rowOf("Anna")
            return r.tagLine, r.addTag, r.tags
        end,
        close = PS.Hide,
    },
    card = {
        open = function()
            NS.MainWindow.ShowCard(person("Anna"))
            return card().tagLine, card().addTag, card().tags
        end,
        close = function() NS.MainWindow.ClearCard() end,
    },
}

for _, name in ipairs({ "summary", "card" }) do
    local place = TAGS[name]
    test("draft_tag_" .. name .. ": added by Enter and Save alone, kept with its tone, taken back by Escape", fresh(function()
        local line, plus = place.open()
        assertFalse(line:IsShown())
        click(plus)
        assertTrue(line:IsShown() and line.box:HasFocus())
        assertEqual(Hands.state(line.box), "empty")
        Hands.enter(line.box)
        assertEqual(tagWords("Anna"), "", "nothing to add")
        Hands.type(line.box, "Knows the pulls")
        click(line.toneButton)
        assertEqual(Hands.state(line.box), "unsaved")
        Hands.leave(line.box)
        Store.SetRating(K("Anna"), 3)
        place.close()
        -- red under: a half-typed tag added as the place goes
        assertEqual(tagWords("Anna"), "")

        line, plus = place.open()
        assertTrue(line:IsShown(), "open again with its words")
        assertEqual(line.box:GetText(), "Knows the pulls")
        assertEqual(line.tone, "caution")
        assertEqual(Hands.state(line.box), "unsaved")
        Hands.save(line.box)
        assertEqual(tagWords("Anna"), "Knows the pulls/caution")
        assertFalse(line:IsShown())
        assertEqual(line.box:GetText(), "")

        click(plus)
        assertEqual(line.tone, "good", "each tag starts with Good")
        Hands.type(line.box, "never mind")
        Hands.escape(line.box)
        assertFalse(line:IsShown())
        assertFalse(line.box:HasFocus())
        assertEqual(tagWords("Anna"), "Knows the pulls/caution")
        click(plus)
        place.close()
        line = place.open()
        assertFalse(line:IsShown(), "a line with no words is shut")
    end))

    test("draft_tag_new_" .. name .. ": a tag just added is green for two seconds, that one alone", fresh(function()
        person("Anna")
        Store.AddTag(K("Anna"), "healer", "good")
        local line, plus, tags = place.open()
        click(plus)
        Hands.type(line.box, "Bad pulls")
        Hands.enter(line.box)
        local first, second = tags.chips[1], tags.chips[2]
        assertEqual(second.text:GetText(), "Bad pulls")
        -- red under: no sign of which tag was added
        assertTrue(rawget(second, "flash") ~= nil and second.flash:IsShown())
        assertTrue(rawget(first, "flash") == nil or not first.flash:IsShown())
        Store.SetRating(K("Anna"), 2)
        assertTrue(second.flash:IsShown(), "a repaint leaves it")
        M.__fireTimers()
        assertFalse(second.flash:IsShown())
    end))
end

test("draft_tag_cut: a new tag past the end of the row turns the chip that counts the rest green", fresh(function()
    person("Anna")
    for i = 1, 30 do Store.AddTag(K("Anna"), "tag " .. i, "good") end
    PS.Open(run("Anna"))
    click(row(1).addTag)
    Hands.type(row(1).tagLine.box, "the last")
    Hands.enter(row(1).tagLine.box)
    local last
    for _, c in ipairs(row(1).tags.chips) do if c:IsShown() then last = c end end
    assertEqual(last.text:GetText():sub(1, 1), "+")
    assertTrue(rawget(last, "flash") ~= nil and last.flash:IsShown())
end))

test("draft_tag_refused: a tag over a history that went is refused, its words and tone still there", fresh(function()
    NS.MainWindow.ShowCard(person("Anna"))
    local line = card().tagLine
    click(card().addTag)
    Hands.type(line.box, "first history")
    click(line.toneButton)
    local first = Store.Attach({})
    Hands.enter(line.box)
    assertEqual(Store.Person(K("Anna")), nil)
    assertEqual(Hands.state(line.box), "unsaved")
    Store.Attach(first)
    -- the store refuses: the words stay
    local real = Store.AddTag
    Store.AddTag = function() return false end
    local ok, err = pcall(Hands.enter, line.box)
    Store.AddTag = real
    assertTrue(ok, err)
    assertEqual(Hands.state(line.box), "unsaved")
    NS.Window.Render()
    assertTrue(line:IsShown())
    assertEqual(line.tone, "caution")
    Hands.enter(line.box)
    assertEqual(tagWords("Anna"), "first history/caution")
end))

test("draft_tag_shared: a tag begun in the summary is there on the card, and is one tag", fresh(function()
    PS.Open(run("Anna"))
    click(row(1).addTag)
    Hands.type(row(1).tagLine.box, "one tag")
    NS.MainWindow.ShowCard(K("Anna"))
    assertTrue(card().tagLine:IsShown())
    assertEqual(card().tagBox:GetText(), "one tag")
    Hands.save(card().tagBox)
    assertEqual(tagWords("Anna"), "one tag/good")
    assertFalse(row(1).tagLine:IsShown())
    assertEqual(row(1).tagLine.box:GetText(), "")
end))

test("draft_tag_shared_line: the line opens and shuts in both places at once", fresh(function()
    PS.Open(run("Anna"))
    NS.MainWindow.ShowCard(K("Anna"))
    local here, there = row(1).tagLine, card().tagLine
    click(card().addTag)
    -- red under: a place that hears of the line at its next repaint alone
    assertTrue(here:IsShown(), "opened in both")
    assertTrue(there.box:HasFocus())
    Hands.type(here.box, "slow")
    Hands.escape(here.box)
    assertFalse(there:IsShown(), "shut in both")
end))

test("draft_tag_shared_tone: a tone picked in one place is the tag's in the other", fresh(function()
    PS.Open(run("Anna"))
    click(row(1).addTag)
    Hands.type(row(1).tagLine.box, "slow")
    NS.MainWindow.ShowCard(K("Anna"))
    click(row(1).tagLine.toneButton)
    -- red under: a tag stored with the tone the other place showed first
    Hands.save(card().tagBox)
    assertEqual(tagWords("Anna"), "slow/caution")
end))

test("draft_tag_shared_leave: one place that goes leaves an empty line open in the other", fresh(function()
    PS.Open(run("Anna"))
    NS.MainWindow.ShowCard(K("Anna"))
    click(card().addTag)
    PS.Hide()
    Store.SetRating(K("Anna"), 3)
    -- red under: the line the player just opened on the card gone with the summary
    assertTrue(card().tagLine:IsShown())
    NS.MainWindow.ClearCard()
    NS.MainWindow.ShowCard(K("Anna"))
    assertFalse(card().tagLine:IsShown(), "shut once the last one goes")
end))

test("draft_tag_new_twin: of two tags with the same words only the new one is green", fresh(function()
    NS.MainWindow.ShowCard(person("Anna"))
    Store.AddTag(K("Anna"), "healer", "good")
    local function green(i)
        for _, c in ipairs(card().tags.chips) do
            if c:IsShown() and c.tag.index == i then return rawget(c, "flash") ~= nil and c.flash:IsShown() end
        end
    end
    local real = Store.AddTag
    Store.AddTag = function() return false end
    click(card().addTag)
    Hands.type(card().tagBox, "healer")
    local ok, err = pcall(Hands.enter, card().tagBox)
    Store.AddTag = real
    assertTrue(ok, err)
    NS.Window.Render()
    -- red under: a refused tag that turns the old one green, as if it had been added
    assertFalse(green(1), "refused")
    Hands.enter(card().tagBox)
    assertFalse(green(1), "the old one")
    assertTrue(green(2), "the new one")
end))

test("draft_tag_forget: Forget drops the words, and they never bring the person back", fresh(function()
    NS.MainWindow.ShowCard(person("Anna"))
    click(card().addTag)
    Hands.type(card().tagBox, "gone")
    NS.Card.ConfirmForget(K("Anna"))
    assertEqual(Store.Person(K("Anna")), nil)
    NS.MainWindow.ShowCard(person("Anna"))
    assertFalse(card().tagLine:IsShown())
    assertEqual(card().tagBox:GetText(), "")
end))

-- ── the party summary's footer ──────────────────────────────────────────────────────────────

test("draft_footer: it counts the people with something not saved, in view or not", fresh(function()
    local all = {}
    for i = 1, 9 do all[i] = "P" .. i end
    PS.Open(run(unpack(all)))
    local f = PS.Frame()
    local foot = f.footer.left
    local plain = "4 of 9 shown, scroll for more"
    local color = { foot:GetTextColor() }
    assertEqual(foot:GetText(), plain)
    assertEqual(NS.Tip.Read(f.done), "Everything is already saved")
    Hands.type(rowOf("P1").note.box, "one")
    -- red under: a footer painted with the list alone
    assertEqual(foot:GetText(), "1 not saved yet")
    local warn, now = { NS.SkinColor("sem.warn") }, { foot:GetTextColor() }
    assertEqual(now[1] .. " " .. now[2], warn[1] .. " " .. warn[2])
    assertEqual(NS.Tip.Read(f.done), "Closing keeps the unsaved text for next time, still unsaved")
    click(rowOf("P1").addTag)
    Hands.type(rowOf("P1").tagLine.box, "and a tag")
    assertEqual(foot:GetText(), "1 not saved yet", "one person")
    Hands.type(rowOf("P2").note.box, "two")
    assertEqual(foot:GetText(), "2 not saved yet")
    f.list:SetOffset(5)
    Store.SetRating(K("P9"), 2)
    assertEqual(foot:GetText(), "2 not saved yet", "scrolled away")
    f.list:SetOffset(0)
    Hands.save(rowOf("P2").note.box)
    assertEqual(foot:GetText(), "1 not saved yet")
    Hands.escape(rowOf("P1").note.box)
    assertEqual(foot:GetText(), "1 not saved yet", "the tag is left")
    PS.Hide()
    PS.Open(run("P1", "P2"))
    assertEqual(foot:GetText(), "1 not saved yet", "through a Close")
    Hands.enter(rowOf("P1").tagLine.box)
    assertEqual(foot:GetText(), "Reopen the last one with /bwho party")
    assertEqual(foot:GetTextColor(), color[1])
end))

test("draft_footer_elsewhere: a note typed on the full card counts, and a refused save still does", fresh(function()
    PS.Open(run("Anna", "Bram"))
    local foot = PS.Frame().footer.left
    NS.Popup.Show(K("Anna"))
    Hands.type(popupNote(), "from the card")
    assertEqual(foot:GetText(), "1 not saved yet")
    local real = Store.SetNote
    Store.SetNote = function() return false end
    local ok, err = pcall(Hands.enter, popupNote())
    Store.SetNote = real
    assertTrue(ok, err)
    assertEqual(foot:GetText(), "1 not saved yet")
    Hands.enter(popupNote())
    assertEqual(foot:GetText(), "Reopen the last one with /bwho party")
end))

test("draft_bare: with no library a note is still stored by Enter alone and kept by person", function()
    local NS2 = dofile("tests/degraded_env.lua")()
    NS2.addon:OnInitialize()
    NS2.addon:OnEnable()
    local a, b = NS2.Store.Key("Anna", "Argent Dawn"), NS2.Store.Key("Bram", "Argent Dawn")
    NS2.Popup.Show(a)
    local box = NS2.Popup.Frame().note.box
    local function typeIn(text)
        box:SetText(text)
        box:__fire("OnTextChanged", true)
    end
    typeIn("half")
    NS2.Popup.Hide()
    assertEqual(NS2.Store.Person(a), nil)
    NS2.Popup.Show(b)
    assertEqual(box:GetText(), "")
    NS2.Popup.Show(a)
    assertEqual(box:GetText(), "half")
    box:__fire("OnEnterPressed")
    assertEqual(NS2.Store.Person(a).note, "half")
    typeIn("other")
    box:__fire("OnEscapePressed")
    assertEqual(box:GetText(), "half")

    NS2.MainWindow.ShowCard(a)
    local card2 = NS2.Window.Frame().cardHost.card
    card2.addTag:__fire("OnClick", "LeftButton")
    box = card2.tagBox
    typeIn("slow")
    NS2.Store.AddTag = function() return false end
    box:__fire("OnEnterPressed")
    NS2.Window.Render()
    -- red under: a refused tag whose words go at the next repaint
    assertEqual(box:GetText(), "slow")
end)
