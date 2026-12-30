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
end)
