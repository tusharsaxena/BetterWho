-- tests/test_card.lua — modules/CardData.lua, modules/CardView.lua and modules/Card.lua (BW-CARD, spec
-- §5 and the UX redesign): the header, the four figures, the gear grid and its slot states; the full
-- card's sections in order, each hidden without data; the tags (Grouped N×, M+ score, New to you, the
-- player's own); Raider.IO only when the addon is loaded on Retail; the note, the tags and the actions
-- (Whisper, Invite, Add friend, and More's Ignore, Inspect, Forget player and Copy name).
local T = _G.BW_TEST
local tipLines = dofile("tests/tip_lines.lua")
local plain = T.NS.Tip.Plain
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, CD = NS.Store, NS.CardData
local DAY = 86400
-- Noon, so "today" and "yesterday" are a whole half-day either side of midnight.
local NOW = os.time({ year = 2026, month = 12, day = 24, hour = 12 })
local SWORD = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r"

local function ids(model)
    local out = {}
    for _, s in ipairs(model.sections) do out[#out + 1] = s.id end
    return table.concat(out, ",")
end

local function tagKinds(model)
    local out = {}
    for _, t in ipairs(model.verdict.tags) do out[#out + 1] = t.kind end
    return table.concat(out, ",")
end

local function tagOf(model, kind)
    for _, t in ipairs(model.verdict.tags) do
        if t.kind == kind then return t end
    end
    return nil
end

-- One /who sighting of Dae'gun at `t` (default: a week before NOW); answers the key.
local function seeDaegun(t, over)
    local s = { name = "Dae'gun", realm = "Argent Dawn", level = 60, guild = "Night Watch", race = "Orc",
        class = "WARRIOR", zone = "Orgrimmar", source = "who", t = t or NOW - 7 * DAY }
    for k, v in pairs(over or {}) do s[k] = v end
    Store.Record(s)
    return Store.Key("Dae'gun", "Argent Dawn")
end

-- Each case: a fresh store, a fixed clock, no Raider.IO, the window shut, everything put back after.
local function fresh(fn)
    return function()
        local before = Store.Attach({})
        local realNow, realGroupsNow = CD.now, NS.Groups.now
        CD.now = function() return NOW end
        NS.Groups.now = function() return NOW end
        local realRIO = M.RaiderIO
        M.RaiderIO = nil
        local ok, err = pcall(fn)
        NS.Window.Hide()
        NS.MainWindow.ClearCard()
        M.RaiderIO = realRIO
        CD.now, NS.Groups.now = realNow, realGroupsNow
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

-- A Raider.IO stand-in: GetProfile answers `profile` for every name.
local function raiderIO(profile)
    M.RaiderIO = { GetProfile = function() return profile end }
end

local RIO_PROFILE = {
    mythicKeystoneProfile = {
        hasRenderableData = true, currentScore = 2640, mainCurrentScore = 2900,
        mplusCurrent = { score = 2640, roles = { { "healer", "full" } } },
        sortedDungeons = { { dungeon = { name = "Ara-Kara, City of Echoes", shortName = "ARAK" }, level = 14,
            chests = 1 } },
    },
    raidProfile = {
        sortedProgress = { { progress = { difficulty = 2, progress = 8,
            raid = { name = "Liberation of Undermine", shortName = "LOU", bossCount = 8 } } } },
    },
}

-- The window card's note box.
local function noteBox() return NS.Window.Frame().cardHost.card.sections.note.box end

-- A section of a model by its id, or nil.
local function section(model, id)
    for _, s in ipairs(model.sections) do
        if s.id == id then return s end
    end
    return nil
end

-- The header's line for Dae'gun with an inspect: WoW Forever's has the points of each tree.
local function identity(points)
    return "Level 60 Orc " .. NS.Compat.ClassName("WARRIOR") .. (T.forever and " (" .. points .. ")" or "")
end

local PLAYER = { name = "Dae'gun", realm = "Argent Dawn" }

-- An inspect whose slots are all empty but `items` (links) and `pending` (slot numbers).
local function inspect(items, pending, over)
    local slots = {}
    for _, slot in ipairs(NS.Inspect.GEAR_SLOTS) do slots[slot] = "empty" end
    for slot in pairs(items) do slots[slot] = "item" end
    for _, slot in ipairs(pending or {}) do slots[slot] = "pending" end
    local d = { t = NOW - 120, ilvl = 61.4, items = items, slots = slots }
    for k, v in pairs(over or {}) do d[k] = v end
    Store.SetInspect(PLAYER, d)
end

-- ── the cases ───────────────────────────────────────────────────────────────────────────────────

test("card_hides_empty_sections: a section with no data is left out, the rest keep the spec's order", fresh(function()
    local key = seeDaegun()
    assertEqual(ids(CD.Build(key)), "verdict,whereabouts,interactions,note,actions", "a /who sighting alone: Whereabouts, no Gear")

    Store.SetInspect({ name = "Dae'gun", realm = "Argent Dawn" }, { t = NOW - 2 * DAY, ilvl = 61, items = { [16] = SWORD } })
    Store.OpenGroup({ name = "Dae'gun", realm = "Argent Dawn" }, NOW - 3 * DAY, { zone = "Blackrock Spire" })
    Store.CloseGroup(key, NOW - 3 * DAY + 3600)
    assertEqual(ids(CD.Build(key)), "verdict,gear,whereabouts,interactions,note,actions", "Gear in its place")

    -- someone never seen: the header, the note and the actions, nothing else, and the header says so
    local never = Store.Key("Nobody", "Argent Dawn")
    local m = CD.Build(never)
    assertEqual(ids(m), "verdict,note,actions")
    assertFalse(m.known, "not in the store")
    assertEqual(m.verdict.name, "Nobody", "the name from the key")
    assertEqual(m.verdict.line, "Never seen")

    -- the frames follow the model: the hidden sections' frames are hidden
    assertTrue(NS.MainWindow.ShowCard(key), "the card opens")
    local host = NS.Window.Frame().cardHost
    assertTrue(host.card ~= nil, "the card is built into the host")
    assertTrue(host.card.sections.gear:IsShown(), "Gear shows")
    assertFalse(host.card.sections.raiderio:IsShown(), "Raider.IO hides with no Raider.IO")
    assertEqual(host.card.header.name:GetText(), "Dae'gun", "the header's name")
    NS.MainWindow.ShowCard(never)
    assertFalse(host.card.sections.gear:IsShown(), "a never-seen player's card hides Gear")
    assertFalse(host.card.sections.whereabouts:IsShown(), "and Whereabouts")
    assertTrue(host.card.sections.note:IsShown(), "the note stays, to write one")
end))

test("card_raiderio_absent_hidden: Raider.IO shows only when the addon is loaded, on Retail", fresh(function()
    local key = seeDaegun()
    local m = CD.Build(key)
    assertEqual(ids(m), "verdict,whereabouts,interactions,note,actions", "no Raider.IO loaded: no section")
    assertTrue(tagOf(m, "mplus") == nil, "and no M+ tag")

    raiderIO(RIO_PROFILE)
    m = CD.Build(key)
    if T.forever then
        assertEqual(ids(m), "verdict,whereabouts,interactions,note,actions", "WoW Forever never reads Raider.IO")
        assertTrue(tagOf(m, "mplus") == nil)
        return
    end
    assertEqual(ids(m), "verdict,whereabouts,raiderio,interactions,note,actions", "Raider.IO under Whereabouts")
    local rio = m.sections[3]
    assertEqual(rio.score, 2640)
    assertEqual(rio.role, "Healer")
    assertEqual(rio.best, "+14 Ara-Kara, City of Echoes (timed)")
    assertEqual(rio.raid, "8/8 H Liberation of Undermine")
    assertEqual(rio.main, 2900, "the main's score when Raider.IO knows a higher one")
    assertEqual(tagOf(m, "mplus").text, "M+ 2640")

    -- a profile with nothing to render hides the section again
    raiderIO({ mythicKeystoneProfile = { hasRenderableData = false, currentScore = 0 } })
    assertEqual(ids(CD.Build(key)), "verdict,whereabouts,interactions,note,actions", "an empty profile: no section")
    -- a raise inside Raider.IO is a missing source, never an error
    M.RaiderIO = { GetProfile = function() error("boom") end }
    assertEqual(ids(CD.Build(key)), "verdict,whereabouts,interactions,note,actions", "a raise: no section")
end))

test("card_new_to_you_tag: New to you marks a person with no history before today", fresh(function()
    local key = seeDaegun(NOW - 3600)
    assertTrue(tagOf(CD.Build(key), "new") ~= nil, "first seen an hour ago")
    assertEqual(tagOf(CD.Build(key), "new").text, "New to you")

    local old = Store.Key("Zul", "Argent Dawn")
    Store.Record({ name = "Zul", realm = "Argent Dawn", zone = "Durotar", source = "who", t = NOW - DAY - 3600 })
    assertTrue(tagOf(CD.Build(old), "new") == nil, "first seen yesterday: known")

    Store.SetNote(key, "Good kicks")
    assertTrue(tagOf(CD.Build(key), "new") == nil, "a note is history")
    Store.SetNote(key, nil)
    Store.AddTag(key, "healer", "good")
    assertTrue(tagOf(CD.Build(key), "new") == nil, "so is a tag")
    Store.RemoveTag(key, 1)
    assertTrue(tagOf(CD.Build(key), "new") ~= nil)
    Store.SetRating(key, 1)
    -- red under: a rating not read as the player's own words
    assertTrue(tagOf(CD.Build(key), "new") == nil, "and a rating")

    -- a never-seen player is not "new to you" either: there is nobody to be new
    assertTrue(tagOf(CD.Build(Store.Key("Nobody", "Argent Dawn")), "new") == nil)
end))

test("card_grouped_tag: Grouped N×, its tooltip with when and where last, from Better Who's own group record", fresh(function()
    local key = seeDaegun()
    assertTrue(tagOf(CD.Build(key), "grouped") == nil, "never grouped: no tag")
    local who = { name = "Dae'gun", realm = "Argent Dawn" }
    Store.OpenGroup(who, NOW - 20 * DAY, { zone = "Stratholme" })
    Store.CloseGroup(key, NOW - 20 * DAY + 1800)
    Store.OpenGroup(who, NOW - 9 * DAY - 3600, { zone = "Scholomance" })
    Store.CloseGroup(key, NOW - 9 * DAY)
    local m = CD.Build(key)
    assertEqual(tagOf(m, "grouped").text, "Grouped 2×")
    assertEqual(plain(tagOf(m, "grouped").tip), "Grouped with you: 2 times\nLast time: 9 d ago, Scholomance")
    assertEqual(tagKinds(m), "grouped", "the only tag")

    -- an open group is "now"
    Store.OpenGroup(who, NOW - 600, { zone = "Blackrock Spire" })
    assertEqual(plain(tagOf(CD.Build(key), "grouped").tip), "Grouped with you: 3 times\nLast time: now, Blackrock Spire")

    -- the player's own tags follow the system ones, each with its tone
    Store.AddTag(key, "left-mid-run", "caution")
    m = CD.Build(key)
    assertEqual(tagKinds(m), "grouped,own")
    assertEqual(m.verdict.tags[2].tone, "caution")
    assertEqual(m.verdict.tags[2].text, "left-mid-run")
end))

test("card_interactions_and_whereabouts: the interactions list groups and contacts, newest first; Whereabouts reads the history", fresh(function()
    local key = seeDaegun(NOW - 40 * DAY, { level = 41, guild = "" })
    seeDaegun(NOW - 2 * DAY, { level = 60, guild = "RUNT", zone = "Blackrock Spire", subzone = "The Rookery" })
    local who = { name = "Dae'gun", realm = "Argent Dawn" }
    Store.OpenGroup(who, NOW - 2 * DAY, { zone = "Burning Steppes", instance = "Scholomance" })
    Store.CloseGroup(key, NOW - 2 * DAY + 3600)
    Store.AddContact(who, { t = NOW - DAY, kind = "whisper", out = true })
    local m = CD.Build(key)
    local with, where
    for _, s in ipairs(m.sections) do
        if s.id == "interactions" then with = s elseif s.id == "whereabouts" then where = s end
    end
    assertEqual(#with.rows, 2, "the group and the whisper after it")
    assertEqual(with.rows[1].line, "Whisper: 1 sent")
    assertEqual(with.rows[1].place, nil, "a place that was not known")
    assertEqual(with.rows[2].line, "Scholomance · 1 h")
    assertEqual(where.last, "Blackrock Spire · The Rookery")
    assertEqual(where.zones, "Blackrock Spire, Orgrimmar")
    assertEqual(where.pace, "41 to 60 in 38 d")
    assertEqual(where.guilds, "RUNT")
    assertEqual(plain(where.guildsTip), "RUNT: since 2 d ago")
    seeDaegun(NOW - DAY, { guild = "Hush", zone = "Blackrock Spire" })
    for _, s in ipairs(CD.Build(key).sections) do
        if s.id == "whereabouts" then assertEqual(s.guilds .. "|" .. tostring(s.left):match("^left RUNT"), "Hush|left RUNT") end
    end
end))

test("card_note_and_tags: the note saves on Enter, a tag adds with its tone and a click removes it", fresh(function()
    local key = seeDaegun()
    NS.MainWindow.ShowCard(key)
    local note = noteBox()
    note:SetText("Great healer, chill")
    note:GetScript("OnEnterPressed")(note)
    assertEqual(Store.Person(key).note, "Great healer, chill", "the note is stored")

    NS.Card.AddTag(key, "healer", "good")
    assertEqual(Store.Person(key).tags[1].text, "healer")
    assertEqual(Store.Person(key).tags[1].tone, "good")
    assertFalse(NS.Card.AddTag(key, "   ", "good"), "a blank tag is refused")
    assertFalse(NS.Card.AddTag(key, "x", "purple"), "an unknown tone is refused")
    Store.RemoveTag(key, 1)
    assertEqual(#Store.Person(key).tags, 0)
end))

test("card_actions: Whisper, Invite and Add friend use the chat name; Forget asks first", fresh(function()
    local key = seeDaegun()
    local calls = {}
    local real = {}
    for _, fn in ipairs({ "SendTell", "InviteByName", "AddFriend", "AddIgnore" }) do
        real[fn] = NS.Compat[fn]
        NS.Compat[fn] = function(name) calls[#calls + 1] = fn .. ":" .. tostring(name) return true end
    end
    local ok, err = pcall(function()
        local chat = NS.Compat.RegionalNames() and "Dae'gun" or "Dae'gun-ArgentDawn"
        assertEqual(CD.ChatName(key), chat, "the name a chat command takes")
        NS.Card.Run("whisper", key)
        NS.Card.Run("invite", key)
        NS.Card.Run("friend", key)
        NS.Card.Run("ignore", key)
        assertEqual(table.concat(calls, ","), ("SendTell:%s,InviteByName:%s,AddFriend:%s,AddIgnore:%s")
            :format(chat, chat, chat, chat))
        local before = #M.__popups
        NS.Card.Run("forget", key)
        assertEqual(M.__popups[#M.__popups], "BETTERWHO_FORGET", "Forget player asks first")
        assertTrue(#M.__popups == before + 1)
        assertTrue(Store.Person(key) ~= nil, "nothing forgotten before the confirm")
        NS.Card.ConfirmForget(key)
        assertTrue(Store.Person(key) == nil, "forgotten after it")
    end)
    for fn, f in pairs(real) do NS.Compat[fn] = f end
    if not ok then error(err, 0) end
end))

test("card_chat_name_keeps_the_key_realm: a never-seen or note-only cross-realm person keeps the realm", fresh(function()
    if NS.Compat.RegionalNames() then
        assertEqual(CD.ChatName(Store.Key("Healz")), "Healz", "regional names: the whole name")
        return
    end
    local key = Store.Key("Healz-Stormrage")
    assertEqual(CD.ChatName(key), "Healz-Stormrage", "never seen: the realm comes from the key")
    Store.SetNote(key, "fast healer")
    assertEqual(CD.ChatName(key), "Healz-Stormrage", "a note-only record keeps the key's realm")
    assertEqual(CD.ChatName(Store.Key("Healz")), "Healz", "the player's own realm stays a bare name")
end))

-- WoW's ClearFocus and a hidden parent fire the box's OnEditFocusLost; the mock's do not, so this
-- stand-in does, the way the client would.
local function realFocus(box)
    rawset(box, "ClearFocus", function(self)
        local had = self.__focus
        self.__focus = false
        if had then self:__fire("OnEditFocusLost") end
        return self
    end)
end

test("card_note_draft_follows_its_person: a focused draft stays with its own person, unsaved, never the next", fresh(function()
    local a = seeDaegun()
    local b = Store.Key("Healz-Stormrage")
    NS.MainWindow.ShowCard(a)
    local note = noteBox()
    realFocus(note)
    note:SetFocus()
    note:SetText("ninja looter")
    NS.MainWindow.ShowCard(b)
    assertFalse(note:HasFocus(), "switching people drops the note's focus")
    assertEqual(note:GetText(), "", "B's card shows B's (empty) note, not A's draft")
    assertTrue(Store.Person(b) == nil, "nothing written to B")
    assertEqual(Store.Person(a).note, nil, "A's draft is not saved")
    note:__fire("OnEnterPressed")
    assertTrue(Store.Person(b) == nil, "Enter on B's empty note writes nothing")
    NS.MainWindow.ShowCard(a)
    assertEqual(note:GetText(), "ninja looter", "A's draft is A's")
end))

test("card_forget_with_a_focused_note: Forget never brings the person back through the note", fresh(function()
    local a = seeDaegun()
    NS.MainWindow.ShowCard(a)
    local card = NS.Window.Frame().cardHost.card
    local note = noteBox()
    realFocus(note)
    note:SetFocus()
    note:SetText("ninja looter")
    -- in the client, hiding the scroll frame takes the focus from the box inside it
    local hide = card.scroll.Hide
    rawset(card.scroll, "Hide", function(self, ...)
        note:ClearFocus()
        return hide(self, ...)
    end)
    NS.Card.ConfirmForget(a)
    rawset(card.scroll, "Hide", hide)
    assertTrue(Store.Person(a) == nil, "still forgotten")
end))

test("card_inspect_needs_a_unit: Inspect is offered only when the person is a unit the client can inspect", fresh(function()
    local key = seeDaegun()
    assertTrue(NS.Card.UnitFor(key) == nil, "nowhere near")
    M.__units.target = { name = "Dae'gun", realm = "Argent Dawn", guid = "Player-1-0A", class = "Warrior",
        classToken = "WARRIOR", race = "Orc" }
    local ok, err = pcall(function()
        assertEqual(NS.Card.UnitFor(key), "target", "the target is them")
        local asked
        local real = NS.Inspect.Request
        NS.Inspect.Request = function(unit, manual) asked = unit .. ":" .. tostring(manual) return "queued" end
        NS.Card.Run("inspect", key)
        NS.Inspect.Request = real
        assertEqual(asked, "target:true", "a manual inspect of that unit")
    end)
    M.__units.target = nil
    if not ok then error(err, 0) end
end))

test("card_rescan: Rescan inspects the person by hand, and says why when it cannot or must wait", fresh(function()
    local key = seeDaegun()
    NS.MainWindow.ShowCard(key)
    local b = NS.Window.Frame().cardHost.card.sections.actions.buttons.rescan
    local C, said, asked = NS.Compat, {}, nil
    local real = { C.CanInspect, C.InInspectRange, C.InCombatLockdown, NS.Inspect.Request, NS.Print }
    local near, fight, answer = true, false, "queued"
    C.CanInspect = function() return true end
    C.InInspectRange = function() return near end
    C.InCombatLockdown = function() return fight end
    NS.Inspect.Request = function(unit, manual) asked = unit .. ":" .. tostring(manual) return answer end
    NS.Print = function(line) said[#said + 1] = line end
    local function click()
        asked, said = nil, {}
        b:__fire("OnClick", "LeftButton")
        return asked, said[1]
    end
    local ok, err = pcall(function()
        -- red under: no Rescan button
        local a, line = click()
        assertEqual(a, nil, "not in sight: nothing asked")
        assertEqual(line, "Target Dae'gun up close to rescan them.")
        M.__units.target = { name = "Dae'gun", realm = "Argent Dawn", guid = "Player-1-0A", class = "Warrior",
            classToken = "WARRIOR", race = "Orc" }
        near = false
        a, line = click()
        assertEqual(a, nil, "too far away: the inspect would be dropped")
        assertEqual(line, "Target Dae'gun up close to rescan them.")
        near = true
        a, line = click()
        assertEqual(a, "target:true", "by hand, so however new the last one is")
        assertEqual(line, "Rescanning Dae'gun.")
        fight = true
        a, line = click()
        assertEqual(a, "target:true")
        assertEqual(line, "Dae'gun is rescanned when the fight ends, if still close by.")
        fight, answer = false, "otherside"
        line = select(2, click())
        assertEqual(line, "Dae'gun cannot be rescanned.", "refused")
    end)
    C.CanInspect, C.InInspectRange, C.InCombatLockdown, NS.Inspect.Request, NS.Print = unpack(real)
    M.__units.target = nil
    if not ok then error(err, 0) end
end))

test("card_actions_wrap: buttons with no room left go on a second line, and the row grows by it", fresh(function()
    local key = seeDaegun()
    NS.MainWindow.ShowCard(key)
    local part = NS.Window.Frame().cardHost.card.sections.actions
    local WIDTH, at = { whisper = 62, invite = 52, friend = 74, rescan = 58, more = 44 }, {}
    for _, id in ipairs(part.ids) do
        part.buttons[id].SetPoint = function(_, _, _, _, x, y) at[id] = { x, y } end
    end
    local function lay(width)
        local h, tops = NS.Card.PaintActions(part, nil, width), {}
        for _, id in ipairs(part.ids) do
            assertTrue(at[id][1] + WIDTH[id] <= width, id .. " inside " .. width)
            tops[at[id][2]] = true
        end
        local n = 0
        for _ in pairs(tops) do n = n + 1 end
        return h, n
    end
    local wide, one = lay(NS.Constants.WINDOW.CARD_W)
    -- red under: every button on one line however narrow the pane
    local narrow, two = lay(NS.Constants.WINDOW.CARD_MIN)
    assertEqual(one, 1)
    assertEqual(two, 2)
    assertTrue(narrow > wide)
end))

test("card_age_text: ages read now, minutes, hours, days, months", function()
    assertEqual(CD.Age(NOW, NOW), "now")
    assertEqual(CD.Age(NOW - 30, NOW), "now")
    assertEqual(CD.Age(NOW - 300, NOW), "5 min ago")
    assertEqual(CD.Age(NOW - 3 * 3600, NOW), "3 h ago")
    assertEqual(CD.Age(NOW - 9 * DAY, NOW), "9 d ago")
    assertEqual(CD.Age(NOW - 70 * DAY, NOW), "2 months ago")
    assertEqual(CD.Age(nil, NOW), nil)
end)

-- ── the UX redesign's card (C1) ─────────────────────────────────────────────────────────────────

test("card_stats: seen, last seen, known for and item level, an unknown figure left out", fresh(function()
    local key = seeDaegun(NOW - 14 * DAY, { level = 52 })
    seeDaegun(NOW - 120, { level = 60, zone = "Redridge Mountains", subzone = "Lakeshire" })
    local s = CD.Build(key).stats
    assertEqual(s.seen.text, "2×")
    assertEqual(s.last.text, "2 min")
    assertEqual(plain(s.last.tip), "Last in: Redridge Mountains, Lakeshire")
    assertEqual(s.known.text, "14 d")
    assertEqual(plain(s.known.tip), "First seen: " .. os.date("%d %b %Y", NOW - 14 * DAY) .. "\nLevel then: 52")
    assertEqual(s.ilvl, nil, "never inspected")

    NS.MainWindow.ShowCard(key)
    local cells = NS.Window.Frame().cardHost.card.stats.cells
    assertTrue(cells.seen:IsShown() and cells.last:IsShown() and cells.known:IsShown())
    assertFalse(cells.ilvl:IsShown(), "left out")
    inspect({ [16] = SWORD })
    assertEqual(CD.Build(key).stats.ilvl.text, "61")
    assertTrue(cells.ilvl:IsShown(), "the inspect brings it")
    assertTrue(cells.seen:IsShown())
    for _, cell in pairs(cells) do assertTrue(NS.Tip.Read(cell) ~= nil, "each says what it is") end

    -- a person met by an inspect alone has only what the inspect says
    local met = Store.SetInspect({ name = "Zul", realm = "Argent Dawn" }, { t = NOW, ilvl = 50 })
    s = CD.Build(met).stats
    assertTrue(s.seen == nil and s.last == nil and s.known == nil)
    assertEqual(s.ilvl.text, "50")
    assertEqual(next(CD.Build(Store.Key("Nobody", "Argent Dawn")).stats), nil, "a stranger has none")
end))

test("card_known_for: a first date that came from a contact says met, and no level of a later day", fresh(function()
    local key = Store.AddContact(PLAYER, { t = NOW - 20 * DAY, kind = "whisper" })
    seeDaegun(NOW - 60, { level = 60 })
    local known, met = CD.Build(key).stats.known, "First met: " .. os.date("%d %b %Y", NOW - 20 * DAY)
    assertEqual(known.text, "20 d")
    -- red under: "First seen" 20 days ago at the level of today's sighting
    assertEqual(plain(known.tip), met)
    -- seen before the first contact: the sighting's date and level
    local other = { name = "Zul", realm = "Argent Dawn" }
    key = Store.Key("Zul", "Argent Dawn")
    Store.Record({ name = "Zul", realm = "Argent Dawn", level = 41, zone = "Durotar", source = "who", t = NOW - 9 * DAY })
    Store.AddContact(other, { t = NOW - DAY, kind = "whisper" })
    assertEqual(plain(CD.Build(key).stats.known.tip), "First seen: " .. os.date("%d %b %Y", NOW - 9 * DAY) .. "\nLevel then: 41")
    -- a first sighting that did not know the level
    key = Store.Key("Ombra", "Argent Dawn")
    Store.Record({ name = "Ombra", realm = "Argent Dawn", zone = "Durotar", source = "who", t = NOW - 5 * DAY })
    Store.Record({ name = "Ombra", realm = "Argent Dawn", level = 30, zone = "Durotar", source = "who", t = NOW - DAY })
    assertEqual(plain(CD.Build(key).stats.known.tip), "First seen: " .. os.date("%d %b %Y", NOW - 5 * DAY))
end))

test("card_gear_slots: every gear slot is drawn with its state, and the heading counts while some are pending", fresh(function()
    local key = seeDaegun()
    inspect({ [16] = SWORD }, { 1, 5 })
    local total = #NS.Inspect.GEAR_SLOTS
    local g = section(CD.Build(key), "gear")
    assertEqual(#g.slots, total)
    assertEqual(g.loaded, total - 2)
    assertEqual(g.slots[1].state, "pending")
    assertEqual(g.slots[2].state, "empty")

    NS.MainWindow.ShowCard(key)
    local sec = NS.Window.Frame().cardHost.card.sections.gear
    -- the empty ones are news before the count, which the heading's tooltip has
    assertTrue(NS.Tip.Read(sec.gapTip):find(("Slots read: %d of %d"):format(total - 2, total), 1, true) ~= nil)
    local shown = 0
    for _, b in ipairs(sec.cells) do if b:IsShown() then shown = shown + 1 end end
    -- red under: a grid of the worn items alone
    assertEqual(shown, total)
    assertTrue(sec.cells[1].mark:IsShown(), "a mark on the slot still loading")
    assertEqual(NS.Tip.Read(sec.cells[1]), "Head: not loaded yet\nInspect again in a moment to read it.")
    assertFalse(sec.cells[2].mark:IsShown())
    assertEqual(NS.Tip.Read(sec.cells[2]), "Neck: empty")
    local blade
    for i, slot in ipairs(NS.Inspect.GEAR_SLOTS) do if slot == 16 then blade = sec.cells[i] end end
    assertEqual(blade.link, SWORD)
    assertEqual(NS.Tip.Read(blade), nil, "a worn item shows the item's own tooltip")
    local real, asked = M.GameTooltip.SetHyperlink, nil
    M.GameTooltip.SetHyperlink = function(_, link) asked = link end
    blade:__fire("OnEnter")
    M.GameTooltip.SetHyperlink = real
    assertEqual(asked, SWORD)

    inspect({ [16] = SWORD })
    assertEqual(NS.Tip.Read(sec.gapTip):find("Slots read", 1, true), nil, "nothing pending: no count")
end))

test("card_gear_old_inspect: an inspect stored before the slot states draws its items and calls nothing empty", fresh(function()
    local key = seeDaegun()
    Store.SetInspect(PLAYER, { t = NOW - 120, ilvl = 61, items = { [16] = SWORD } })
    local g = section(CD.Build(key), "gear")
    assertEqual(#g.slots, #NS.Inspect.GEAR_SLOTS)
    assertEqual(g.pending, 0)
    -- red under: a missing state read as an empty slot
    assertEqual(g.slots[1].state, "unknown")
    NS.MainWindow.ShowCard(key)
    local sec = NS.Window.Frame().cardHost.card.sections.gear
    assertEqual(sec.aside:GetText(), "inspected 2 min ago")
    assertEqual(NS.Tip.Read(sec.cells[1]), "Head: not read by the last inspect")
end))

test("card_header: the class mark, and no specialization in brackets when it is the class's name", fresh(function()
    local key = seeDaegun()
    local class = NS.Compat.ClassName("WARRIOR")
    inspect({ [16] = SWORD }, nil, { spec = 71 })
    local real = NS.Compat.SpecName
    local ok, err = pcall(function()
        NS.Compat.SpecName = function() return "Arms" end
        assertEqual(CD.Build(key).verdict.line, "Level 60 Orc " .. class .. " (Arms)")
        NS.Compat.SpecName = function() return class end
        -- red under: "Warrior (Warrior)" on WoW Forever, whose specialization is class-wide
        assertEqual(CD.Build(key).verdict.line, "Level 60 Orc " .. class)
    end)
    NS.Compat.SpecName = real
    if not ok then error(err, 0) end
    NS.MainWindow.ShowCard(key)
    local h = NS.Window.Frame().cardHost.card.header
    assertEqual(h.initial:GetText(), class:sub(1, 1), "no class art: the initial")
    assertEqual(h.guild:GetText(), "<Night Watch>")
    local realTex = rawget(M, "C_Texture")
    M.C_Texture = { GetAtlasInfo = function(a) return a == "classicon-warrior" and {} or nil end }
    NS.Window.Render()
    M.C_Texture = realTex
    assertEqual(h.icon:GetAtlas(), "classicon-warrior", "the client's class icon when it has one")
    assertFalse(h.initial:IsShown())
end))

test("card_tags_row: a click on the player's own tag removes it, on the others nothing", fresh(function()
    local key = seeDaegun(NOW - 60)
    Store.AddTag(key, "good healer", "good")
    Store.OpenGroup(PLAYER, NOW - 600, { zone = "Stratholme" })
    NS.MainWindow.ShowCard(key)
    local chips = NS.Window.Frame().cardHost.card.tags.chips
    assertEqual(chips[1].text:GetText(), "Grouped 1×")
    assertEqual(NS.Tip.Read(chips[1]), "Grouped with you: once\nLast time: now, Stratholme")
    assertEqual(NS.Tip.Read(chips[2]), "A tag you added.\nClick to remove it.")
    -- red under: what a click does in the same breath as what it is
    assertEqual(tipLines.at(tipLines(M, chips[2]), "Click to remove").token, "gtip.muted")
    chips[1]:__fire("OnClick", "LeftButton")
    assertEqual(#Store.Person(key).tags, 1)
    chips[2]:__fire("OnClick", "LeftButton")
    assertEqual(#Store.Person(key).tags, 0)
    assertFalse(chips[2]:IsShown(), "the row follows")
end))

test("card_controls_tip: every control of the window card has a tooltip, and Whisper is its primary button", fresh(function()
    local key = seeDaegun()
    NS.MainWindow.ShowCard(key)
    local card = NS.Window.Frame().cardHost.card
    local b = card.sections.actions.buttons
    for _, id in ipairs({ "whisper", "invite", "friend", "rescan", "more" }) do
        assertTrue(b[id] ~= nil and NS.Tip.Read(b[id]) ~= nil, id)
    end
    assertEqual(b.open, nil, "already open")
    assertEqual(NS.Tip.Read(b.whisper), "Open the chat box with a whisper to Dae'gun")
    local function fill(x) return ("%.2f %.2f %.2f"):format(x:GetBackdropColor()) end
    assertTrue(fill(b.whisper) ~= fill(b.invite), "Whisper stands out")
    assertTrue(NS.Tip.Read(card.addTag) ~= nil and NS.Tip.Read(card.toneButton) ~= nil)
    assertTrue(NS.Tip.Read(card.tagBox) ~= nil and NS.Tip.Read(noteBox()) ~= nil)
end))

test("card_goes: a detail or a wide tab in its place keeps the note draft, unsaved, and shuts an empty tag line", fresh(function()
    local key = seeDaegun()
    local id = NS.Saved.Create("RUNT online", 'g-"RUNT"').id
    NS.MainWindow.Open("search")
    for text, leave in pairs({
        ["over a detail"] = function() NS.SavedDetail.Select(id) end,
        ["on a wide tab"] = function() NS.MainWindow.SelectTab("insights") end,
    }) do
        NS.MainWindow.SelectTab("search")
        NS.MainWindow.ShowCard(key)
        local card = NS.Window.Frame().cardHost.card
        card.addTag:GetScript("OnClick")(card.addTag, "LeftButton")
        assertTrue(card.tagLine:IsShown(), text)
        local box = card.sections.note.box
        box:SetFocus()
        box:SetText(text)
        leave()
        assertFalse(box:HasFocus(), text)
        assertEqual(Store.Person(key).note, nil)
        NS.MainWindow.ShowCard(key)
        assertFalse(card.tagLine:IsShown(), text .. ": the tag line starts shut")
        assertEqual(card.tagBox:GetText(), "")
        assertEqual(box:GetText(), text)
    end
    NS.SavedDetail.Clear()
    NS.MainWindow.SelectTab("search")
end))

test("card_gear_icon_crop: an item's icon is drawn past its bevel, a glyph whole", fresh(function()
    local key = seeDaegun()
    inspect({ [16] = SWORD })
    local real = NS.Compat.ItemIcon
    local ok, err = pcall(function()
        local blade
        local function coords()
            NS.MainWindow.ClearCard()
            NS.MainWindow.ShowCard(key)
            local sec = NS.Window.Frame().cardHost.card.sections.gear
            for i, slot in ipairs(NS.Inspect.GEAR_SLOTS) do if slot == 16 then blade = sec.cells[i] end end
            local c = { blade.icon:GetTexCoord() }
            return ("%.2f"):format(c[1])
        end
        NS.Compat.ItemIcon = function() return 135349 end
        assertEqual(coords(), "0.08")
        NS.Compat.ItemIcon = function() return nil end
        assertEqual(coords(), "0.00", "the pooled icon draws the glyph whole again")
    end)
    NS.Compat.ItemIcon = real
    if not ok then error(err, 0) end
end))

test("card_forget_test_mode: the Forget question goes when test mode comes or goes, and its Yes never reaches the other world", fresh(function()
    local key = seeDaegun()
    local yes = M.StaticPopupDialogs.BETTERWHO_FORGET.OnAccept
    M.__popupsHidden = {}
    NS.Card.Run("forget", key)
    NS.ToggleTestMode()
    local hidden = M.__popupsHidden[1]
    local ok, err = pcall(function()
        NS.Store.SetNote(key, "the sample world's")
        yes(nil, key)
        assertTrue(Store.Person(key) ~= nil, "a Yes asked over the real history")
        NS.Card.Run("forget", key)
    end)
    NS.ToggleTestMode()
    if not ok then error(err, 0) end
    assertEqual(hidden, "BETTERWHO_FORGET", "taken down as test mode starts")
    assertEqual(M.__popupsHidden[2], "BETTERWHO_FORGET", "and as it ends")
    yes(nil, key)
    assertTrue(Store.Person(key) ~= nil, "a Yes asked over the sample world")
    -- everyone changed over the same history: the question stays
    NS.Card.Run("forget", key)
    NS.bus:SendMessage(NS.MSG.PERSON_UPDATED, nil)
    assertEqual(#M.__popupsHidden, 2)
    yes(nil, key)
    assertEqual(Store.Person(key), nil, "asked and answered in the same history")
end))

-- ── more from every sighting and inspect: the title, the rank, the talents, the PvP lines, the rating ──

-- The person `key` with `over`'s fields laid on them, as the capture engine stores them.
local function know(key, over)
    local p = Store.Person(key)
    for k, v in pairs(over) do p[k] = v end
    return p
end

local THREE = { { name = "Arms", icon = 132355, points = 31 }, { name = "Fury", icon = 132347, points = 20 },
    { name = "Protection", icon = 132341, points = 0 } }

local function cardSection(id) return NS.Window.Frame().cardHost.card.sections[id] end

-- `fs` measures `per` a byte while `fn` runs.
local function measured(per, fs, fn)
    rawset(fs, "GetUnboundedStringWidth", function(self) return #(self:GetText() or "") * per end)
    local ok, err = pcall(fn)
    rawset(fs, "GetUnboundedStringWidth", nil)
    if not ok then error(err, 0) end
end

test("card_title: the name wears its title where it fits, the plain name where not, and the tooltip has all of it", fresh(function()
    local key = seeDaegun()
    know(key, { title = "Private %s", guildRank = "Officer" })
    NS.MainWindow.ShowCard(key)
    local h = NS.Window.Frame().cardHost.card.header
    assertEqual(h.name:GetText(), "Private Dae'gun")
    assertEqual(h.guild:GetText(), "<Night Watch> · Officer")
    measured(40, h.name, function()
        NS.Window.Render()
        assertEqual(h.name:GetText(), "Dae'gun", "too long for the header")
        local text, title = NS.Tip.Read(h)
        assertTrue(title:find("Private Dae'gun", 1, true) ~= nil, title)
        assertTrue(text:find("Guild: Night Watch\nRank: Officer", 1, true) ~= nil, text)
        assertTrue(text:find("Level: 60\nRace: Orc\nClass: " .. NS.Compat.ClassName("WARRIOR"), 1, true) ~= nil, text)
        -- red under: the name in the plain title color
        local lines, drawnTitle = tipLines(M, h)
        assertTrue(drawnTitle:find(NS.Tip.Person("Private Dae'gun", "WARRIOR"), 1, true) ~= nil, drawnTitle)
        local color = NS.Tip.Class("WARRIOR")
        assertEqual((tipLines.at(lines, "Class:").color or {})[1], color and color[1])
        assertTrue(h.name:GetWidth() <= NS.Constants.WINDOW.CARD_W, "and a name longer than the card is cut")
    end)
    NS.Window.Render()
    assertEqual(h.name:GetText(), "Private Dae'gun", "back where there is room")
    assertEqual(h.name:GetWidth(), 0, "its own width again")

    -- red under: a card with a reader of its own, which shows the stored %% as it stands
    know(key, { title = "%s, 100%% Mad" })
    assertEqual(CD.Build(key).verdict.titled, "Dae'gun, 100% Mad")
    know(key, { title = "%s%%", name = "D%1" })
    assertEqual(CD.Build(key).verdict.titled, "D%1%")
    for _, none in ipairs({ false, "no place for a name", "%s", "%s, 100% Mad" }) do
        know(key, { title = none, name = "Dae'gun" })
        assertEqual(CD.Build(key).verdict.titled, nil, tostring(none))
    end
    know(key, { guild = "" })
    assertEqual(CD.Build(key).verdict.guildRank, nil, "no guild, no rank")
end))

test("card_faction: the header's tooltip names the faction only when it is not the player's own", fresh(function()
    local key = seeDaegun()
    know(key, { faction = "Horde" })
    NS.MainWindow.ShowCard(key)
    local h = NS.Window.Frame().cardHost.card.header
    local real = M.UnitFactionGroup
    local ok, err = pcall(function()
        for own, shown in pairs({ Alliance = true, Horde = false }) do
            M.UnitFactionGroup = function() return own, own end
            NS.Window.Render()
            assertEqual((NS.Tip.Read(h)):find("Horde", 1, true) ~= nil, shown, own)
        end
        M.UnitFactionGroup = function() return nil end
        NS.Window.Render()
        assertEqual((NS.Tip.Read(h)):find("Horde", 1, true), nil, "the player's own not known")
    end)
    M.UnitFactionGroup = real
    if not ok then error(err, 0) end
end))

test("card_talents: the split over a row a tree, each with its points and its share of them", fresh(function()
    local key = seeDaegun()
    assertEqual(section(CD.Build(key), "talents"), nil, "no inspect")
    inspect({ [16] = SWORD })
    assertEqual(section(CD.Build(key), "talents"), nil, "an inspect with no trees")
    Store.Person(key).inspect.trees = THREE
    local s = section(CD.Build(key), "talents")
    -- red under: the split on a line of its own over the trees, and none in the header
    assertEqual(CD.Build(key).verdict.line, identity("31/20/0"))
    assertEqual(ids(CD.Build(key)), "verdict,gear,talents,whereabouts,interactions,note,actions")

    NS.MainWindow.ShowCard(key)
    local sec = cardSection("talents")
    assertTrue(sec:IsShown())
    assertFalse(sec.head:IsShown())
    local r = sec.rows
    assertEqual(#s.trees, 3)
    assertEqual(r[1].name:GetText() .. r[1].points:GetText(), "Arms31")
    assertEqual(NS.Tip.Read(r[2]), "Fury: 20 of 51 points")
    assertTrue(r[1].fill:GetWidth() > r[2].fill:GetWidth(), "a bar for its share")
    assertTrue(r[2].fill:IsShown())
    assertFalse(r[3].fill:IsShown(), "none for a tree with nothing in it")
    assertTrue(r[1].icon:IsShown())
    assertFalse(sec.copy:IsShown(), "no loadout string to copy")

    -- red under: the class's tree told by its row, when it had no name to make a row with
    Store.Person(key).inspect.trees = { { points = 31 }, THREE[2], THREE[3] }
    assertEqual(CD.Build(key).verdict.line, identity("31/20/0"))

    -- fewer trees, one with no icon, no points at all: the rows follow and nothing divides by zero
    Store.Person(key).inspect.trees = { { name = "Holy", points = 0 }, { name = "?", points = "x" } }
    NS.Window.Render()
    assertTrue(r[1]:IsShown())
    assertFalse(r[2]:IsShown())
    assertFalse(r[1].icon:IsShown())
    assertFalse(r[1].fill:IsShown())
    Store.Person(key).inspect.trees = {}
    NS.Window.Render()
    assertEqual(sec.none:GetText(), "Not scanned yet", "no trees, nothing read")
end))

test("card_talents_copy: an inspect with only the loadout string still offers its copy where the game can import one", fresh(function()
    local key = seeDaegun()
    inspect({ [16] = SWORD }, nil, { talents = "CEkAAAA" })
    NS.MainWindow.ShowCard(key)
    local sec = cardSection("talents")
    if T.forever then
        -- red under: the string WoW Forever's inspect answers taken for one to import
        assertEqual(sec.none:GetText(), "Not scanned yet")
        assertFalse(NS.Card.Run("talents", key))
        inspect({ [16] = SWORD }, nil, { talents = "CEkAAAA", trees = THREE })
        NS.Window.Render()
        assertTrue(sec:IsShown())
        assertFalse(sec.copy:IsShown())
        return
    end
    assertTrue(sec:IsShown() and sec.copy:IsShown())
    assertTrue(sec.head:IsShown(), "the line the button stands on")
    assertTrue(NS.Tip.Read(sec.copy) ~= nil)
    for _, r in ipairs(sec.rows) do assertFalse(r:IsShown()) end
    local real, ran = NS.Card.Run, nil
    NS.Card.Run = function(action, who) ran = action .. ":" .. who return true end
    sec.copy:__fire("OnClick", "LeftButton")
    NS.Card.Run = real
    assertEqual(ran, "talents:" .. key)
end))

test("card_pvp: the honor or the rank, the kills and the ratings there are", fresh(function()
    local key = seeDaegun()
    inspect({ [16] = SWORD })
    local p = Store.Person(key)
    p.faction = "Horde"
    for _, none in ipairs({ {}, { ratings = {} } }) do
        p.inspect.pvp = none
        assertEqual(section(CD.Build(key), "pvp"), nil, "nothing known: no section")
    end
    p.inspect.pvp = { honor = T.forever and 5 or 45, kills = 1234, ratings = { v2 = 1810, blitz = 2050 } }
    M.PVP_RANK_9_0 = "Sergeant"
    local ok, err = pcall(function()
        NS.MainWindow.ShowCard(key)
        local sec, out = cardSection("pvp"), {}
        assertTrue(sec:IsShown())
        for _, row in ipairs(sec.pairs) do
            if row:IsShown() then out[#out + 1] = row.k:GetText() .. "=" .. row.v:GetText() end
        end
        assertEqual(table.concat(out, ","), T.forever and "Rank=5 · Sergeant,Lifetime kills=1,234"
            or "Honor level=45,Lifetime kills=1,234,2v2=1810,Blitz=2050")
    end)
    M.PVP_RANK_9_0 = nil
    if not ok then error(err, 0) end
end))

test("card_older_figures: talents and PvP figures kept from an older inspect say when they were read", fresh(function()
    local key = seeDaegun()
    inspect({ [16] = SWORD }, nil, { t = NOW - 190 * DAY, trees = THREE, pvp = { honor = 5, kills = 9 } })
    NS.MainWindow.ShowCard(key)
    for _, id in ipairs({ "talents", "pvp" }) do
        assertEqual(section(CD.Build(key), id).age, nil, id .. " as old as the gear")
        assertEqual(cardSection(id).aside:GetText() or "", "")
    end
    inspect({ [16] = SWORD }, nil, { t = NOW - 60 })
    NS.Window.Render()
    for _, id in ipairs({ "talents", "pvp" }) do
        -- red under: figures shown under the newer gear's time
        assertEqual(section(CD.Build(key), id).age, "6 months ago", id)
        assertEqual(cardSection(id).aside:GetText(), "inspected 6 months ago", id)
    end
    assertTrue(plain(section(CD.Build(key), "talents").tip):find("\nInspected: 6 months ago", 1, true) ~= nil)
    -- red under: a time restarted by the next read without them
    inspect({ [16] = SWORD }, nil, { t = NOW - 30 })
    assertEqual(section(CD.Build(key), "pvp").age, "6 months ago")
    inspect({ [16] = SWORD }, nil, { t = NOW, trees = THREE, pvp = { kills = 10 } })
    NS.Window.Render()
    for _, id in ipairs({ "talents", "pvp" }) do
        assertEqual(cardSection(id).aside:GetText(), "", id .. " read again")
    end
end))

test("card_mplus_rating: the client's own rating makes the M+ tag when Raider.IO has no score", fresh(function()
    local key = seeDaegun()
    know(key, { mplus = { score = 1875.4, t = NOW - 3 * DAY } })
    local tag = tagOf(CD.Build(key), "mplus")
    assertEqual(tag.text, "M+ 1875")
    assertEqual(plain(tag.tip), "Mythic+ rating: 1875\nSource: The game\nRead: 3 d ago")
    know(key, { mplus = { score = 0, t = NOW } })
    assertEqual(tagOf(CD.Build(key), "mplus"), nil)
    if T.forever then return end
    know(key, { mplus = { score = 1875, t = NOW } })
    raiderIO(RIO_PROFILE)
    tag = tagOf(CD.Build(key), "mplus")
    assertEqual(tag.text, "M+ 2640", "Raider.IO's first")
    assertEqual(plain(tag.tip), "Mythic+ score: 2640\nSource: Raider.IO")
end))

test("card_least_width: at the card's least width the talent rows, the header and the copy button stay inside", fresh(function()
    local key = seeDaegun()
    inspect({ [16] = SWORD }, nil, { talents = "CEkAAAA" })
    know(key, { title = "%s of the Shattered Sun" })
    Store.Person(key).inspect.trees = THREE
    NS.MainWindow.ShowCard(key)
    local card, w = NS.Window.Frame().cardHost.card, NS.Constants.WINDOW.CARD_MIN
    local sec, m = card.sections.talents, CD.Build(key)
    local head
    rawset(sec.head, "SetWidth", function(_, v) head = v end)
    NS.CardView.PaintTalents(sec, section(m, "talents"), w)
    rawset(sec.head, "SetWidth", nil)
    local inner = w - 2 * NS.CardView.PAD
    -- WoW Forever has no copy button
    assertTrue(head > 120 and (T.forever and head == inner or head < inner - 40), "the words beside it leave the copy button room")
    for _, r in ipairs(sec.rows) do
        assertTrue(r.name:GetWidth() > 120 and r.name:GetWidth() + r.points:GetWidth() < inner - 16,
            "the name leaves the icon and the points room")
        assertTrue(r.track:GetWidth() <= inner - 16 and r.fill:GetWidth() <= r.track:GetWidth())
    end
    measured(8, card.header.name, function()
        NS.CardView.PaintHeader(card.header, m.verdict, w)
        assertEqual(card.header.name:GetText(), "Dae'gun")
        NS.CardView.PaintHeader(card.header, m.verdict, 900)
        assertEqual(card.header.name:GetText(), "Dae'gun of the Shattered Sun")
    end)
end))

-- ── the sections both cards share (modules/CardSections.lua) ────────────────────────────────

-- NS.Statistics and NS.Talents answering `stats` and `talents` while `fn` runs.
local function reading(stats, talents, fn)
    local s, t = NS.Statistics, NS.Talents
    NS.Statistics = { For = function() return stats end, Sheet = function() end, Number = s.Number, Rank = s.Rank, Config = s.Config }
    NS.Talents = talents and { For = function() return talents end } or t
    local ok, err = pcall(fn)
    NS.Statistics, NS.Talents = s, t
    if not ok then error(err, 0) end
end

-- `s` without the color markup.
local function plainText(s) return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

local function kv(sec)
    local out = {}
    for _, row in ipairs(sec.pairs or sec.kv or {}) do
        if row:IsShown() then out[#out + 1] = row.k:GetText() .. "=" .. row.v:GetText() end
    end
    return table.concat(out, ",")
end

-- The professions' names on show, without their ranks.
local function skills(sec)
    local out = {}
    for _, r in ipairs(sec.rows) do
        if r:IsShown() then out[#out + 1] = r.name:GetText():match("^%a+") end
    end
    return table.concat(out, ", ")
end

test("card_interactions: three at most, the counts and See all; none says so with no button", fresh(function()
    local key = seeDaegun()
    NS.MainWindow.ShowCard(key)
    local sec = cardSection("interactions")
    assertTrue(sec:IsShown() and sec.none:IsShown(), "someone seen and nothing more")
    assertEqual(sec.none:GetText(), "No groups or contact with this player yet")
    assertFalse(sec.link:IsShown(), "nothing to see all of")
    assertEqual(kv(sec), "")
    for i = 1, 3 do
        Store.OpenGroup(PLAYER, NOW - (10 - i) * DAY, { zone = "Zone " .. i })
        Store.CloseGroup(key, NOW - (10 - i) * DAY + 5400)
    end
    NS.Window.Render()
    assertFalse(sec.none:IsShown())
    assertTrue(sec.link:IsShown())
    assertEqual(sec.aside:GetText(), "3 groups")
    Store.AddContact(PLAYER, { t = NOW - DAY, kind = "invite", zone = "Blackrock Spire", sub = "The Rookery" })
    Store.AddContact(PLAYER, { t = NOW - 60, kind = "duel", out = true })
    -- red under: a card that does not follow a contact
    assertEqual(sec.aside:GetText(), "3 groups · 2 contacts")
    -- red under: the oldest first
    assertEqual(kv(sec), "24 Dec=You asked them to a duel,23 Dec=They invited you,17 Dec=Zone 3 · 1 h")
    local all = CD.Interactions(key)
    assertEqual(#all.rows, 5)
    assertEqual(all.rows[2].place, "Blackrock Spire · The Rookery")
    assertEqual(all.rows[3].text, "Zone 3 · 1 h 30 min", "the window's to the minute")
    -- a stranger with a note alone has no such section
    local never = Store.Key("Nobody", "Argent Dawn")
    Store.SetNote(never, "asked for a port")
    assertEqual(section(CD.Build(never), "interactions"), nil)
end))

test("card_links: Whereabouts' See all needs a sighting, and no link has a line under it", fresh(function()
    local key = seeDaegun()
    NS.MainWindow.ShowCard(key)
    local sec = cardSection("whereabouts")
    assertTrue(sec.link:IsShown())
    assertEqual(sec.link.text:GetText(), "See all")
    for id, part in pairs(NS.Window.Frame().cardHost.card.sections) do
        if part.link then assertEqual(rawget(part.link, "line"), nil, id) end
    end
    -- the places are gone, the guild is still known
    assertTrue(Store.DeleteSighting(key, NOW - 7 * DAY))
    assertTrue(sec:IsShown())
    assertFalse(sec.link:IsShown())
end))

test("card_statistics: the summary lines between Talents and PvP, and nothing read hides the section", fresh(function()
    local key = seeDaegun()
    inspect({ [16] = SWORD }, nil, { trees = THREE, pvp = { kills = 3 } })
    local lists = { character = {}, combat = {}, pvp = {}, instances = {}, primary = {}, secondary = {}, bosses = {}, summary = {} }
    reading(lists, nil, function() assertEqual(section(CD.Build(key), "statistics"), nil, "empty lists") end)
    lists.t, lists.summary = NOW - 40 * DAY, { { label = "Deaths", text = "12" }, { label = "Boss kills", text = "9", tip = "all" } }
    reading(lists, nil, function()
        assertEqual(ids(CD.Build(key)), "verdict,gear,talents,statistics,pvp,whereabouts,interactions,note,actions")
        NS.MainWindow.ShowCard(key)
        local sec = cardSection("statistics")
        assertTrue(sec:IsShown() and sec.link:IsShown())
        assertEqual(sec.pairs[1].k:GetText() .. sec.pairs[1].v:GetText(), "Deaths12")
        assertEqual(NS.Tip.Read(sec.pairs[2]), "all")
        assertEqual(sec.aside:GetText(), "inspected 40 d ago", "older than the gear")
        lists.summary = { lists.summary[1] }
        NS.Window.Render()
        assertFalse(sec.pairs[2]:IsShown(), "a line gone is hidden")
    end)
end))

test("card_pve: its own section between Statistics and PvP on both cards, gone with no figure", fresh(function()
    local key = seeDaegun()
    inspect({ [16] = SWORD }, nil, { pvp = { kills = 3 } })
    local lists = { t = NOW - 40 * DAY, summary = { { label = "Deaths", text = "12" } }, bosses = {}, pve = {} }
    reading(lists, nil, function()
        -- red under: a heading with nothing under it, for a player the game has no such figure of
        assertEqual(section(CD.Build(key), "pve"), nil)
        lists.pve = { { label = "5-player boss kills", text = "38", tail = " · 3 bosses", tip = "Most killed:\nA: 5" },
            { label = "20-player raid boss kills", text = "0" } }
        assertEqual(ids(CD.Build(key)), "verdict,gear,statistics,pve,pvp,whereabouts,interactions,note,actions")
        NS.MainWindow.ShowCard(key)
        NS.Popup.Show(key)
        for name, sec in pairs({ card = cardSection("pve"), popup = NS.Popup.Frame().sections.pve }) do
            assertTrue(sec:IsShown(), name)
            -- red under: a second See all to the same window
            assertEqual(sec.link, nil, name)
            -- red under: a row's tail not drawn
            assertEqual(plainText(kv(sec)), "5-player boss kills=38 · 3 bosses,20-player raid boss kills=0", name)
            assertEqual(NS.Tip.Read(sec.pairs[1]), "Most killed:\nA: 5", name)
            assertEqual(sec.aside:GetText(), "inspected 40 d ago", name)
        end
        -- nothing for the summary: Statistics stays, the only way to the window
        lists.summary, lists.instances = {}, { { label = "5-player dungeons entered", text = "4" } }
        NS.Window.Render()
        local sec = cardSection("statistics")
        assertTrue(sec:IsShown() and sec.link:IsShown())
        assertEqual(sec.none:GetText(), "See all has every figure read")
        sec.link:__fire("OnClick", "LeftButton")
        assertTrue(NS.StatsWindow.IsShown() and NS.StatsWindow.Key() == key)
        NS.StatsWindow.Close()
        NS.Popup.Hide()
    end)
end))

test("card_professions: a row each over Statistics on both cards, the primary ones first, gone with none", fresh(function()
    local key = seeDaegun()
    inspect({ [16] = SWORD })
    local lists = { t = NOW - 40 * DAY, summary = { { label = "Total kills", text = "12" } }, pve = {}, secondary = {},
        primary = { { label = "Mining", text = "300", n = 300, icon = 1, tip = "Highest" },
            { label = "Blacksmithing", text = "285", n = 285, icon = 2, tip = "Highest" } } }
    reading(lists, nil, function()
        assertEqual(ids(CD.Build(key)), "verdict,gear,professions,statistics,whereabouts,interactions,note,actions")
        NS.MainWindow.ShowCard(key)
        NS.Popup.Show(key)
        for name, sec in pairs({ card = cardSection("professions"), popup = NS.Popup.Frame().sections.professions }) do
            assertTrue(sec:IsShown(), name)
            assertEqual(sec.title:GetText(), "Professions")
            assertEqual(skills(sec), "Mining, Blacksmithing", name)
            -- red under: a hover without the old professions' caveat
            assertTrue(NS.Tip.Read(sec.rows[1]):find("Highest", 1, true) ~= nil, name)
            assertEqual(sec.aside:GetText(), "inspected 40 d ago", name)
        end
        lists.primary, lists.secondary = {}, { { label = "Fishing", text = "225", n = 225 },
            { label = "Cooking", text = "150", n = 150 } }
        NS.Window.Render()
        assertEqual(skills(cardSection("professions")), "Fishing, Cooking")
        lists.primary = { { label = "Mining", text = "300", n = 300, icon = 1 } }
        NS.Window.Render()
        assertEqual(skills(cardSection("professions")), "Mining, Fishing, Cooking")
        lists.primary, lists.secondary = {}, {}
        assertEqual(section(CD.Build(key), "professions"), nil)
        NS.Popup.Hide()
    end)
end))

test("card_pvp_statistics: battlegrounds in PvP, and the honorable kills once, the inspect's first", fresh(function()
    local key = seeDaegun()
    inspect({ [16] = SWORD })
    local lists = { t = NOW - 40 * DAY, summary = {}, pve = {}, honorable = { label = "Honorable kills", text = "289", n = 289 },
        battlegrounds = { label = "Battlegrounds won / played", text = "41 / 77 · 53%", tip = "36 lost" } }
    lists.pvp = { lists.honorable, lists.battlegrounds }
    reading(lists, nil, function()
        NS.MainWindow.ShowCard(key)
        local sec = cardSection("pvp")
        -- red under: no section for someone whose inspect brought no PvP figure
        assertEqual(kv(sec), "Lifetime kills=289,Battlegrounds won / played=41 / 77 · 53%")
        assertEqual(NS.Tip.Read(sec.pairs[2]), "36 lost")
        assertEqual(sec.aside:GetText(), "inspected 40 d ago")
        inspect({ [16] = SWORD }, nil, { pvp = { kills = 300, honor = T.forever and 0 or 12 } })
        NS.Window.Render()
        -- red under: both sources' kills
        assertTrue(kv(sec):find("Lifetime kills=300,Battlegrounds won / played=41 / 77 · 53%%$") ~= nil, kv(sec))
        inspect({ [16] = SWORD }, nil, { pvp = { kills = 100, honor = 1 } })
        NS.Window.Render()
        -- red under: an older inspect's lower count over the one read since (the count only grows)
        assertTrue(kv(sec):find("Lifetime kills=289", 1, true) ~= nil, kv(sec))
        inspect({ [16] = SWORD }, nil, { pvp = { kills = 0, honor = 1 } })
        NS.Window.Render()
        assertTrue(kv(sec):find("Lifetime kills=289", 1, true) ~= nil, "a 0 gives way to the figure there is")
        lists.honorable, lists.battlegrounds = nil, nil
        NS.Window.Render()
        assertTrue(kv(sec):find("Lifetime kills=0", 1, true) ~= nil and not sec.pairs[3]:IsShown())
        assertEqual(sec.aside:GetText(), "", "the statistics' age is not the inspect's")
    end)
end))

test("card_talents_reader: NS.Talents' split and trees come first, and give See talents", fresh(function()
    local key = seeDaegun()
    inspect({ [16] = SWORD }, nil, { trees = THREE })
    NS.MainWindow.ShowCard(key)
    reading(nil, { headline = "Hunter 31/0/20", split = "31/0/20", t = NOW, trees = { { name = "Beast Mastery", points = 31, nodes = {} } } }, function()
        NS.Window.Render()
        local sec = cardSection("talents")
        assertEqual(CD.Build(key).verdict.line, "Level 60 Orc " .. NS.Compat.ClassName("WARRIOR") .. " (31/0/20)")
        assertEqual(sec.rows[1].name:GetText(), "Beast Mastery")
        assertFalse(sec.rows[2]:IsShown())
        assertTrue(sec.link:IsShown())
    end)
end))

test("card_header_top: the class mark's top is level with the top of the name's capitals", fresh(function()
    local key = seeDaegun()
    NS.MainWindow.ShowCard(key)
    local h, m = NS.Window.Frame().cardHost.card.header, CD.Build(key)
    local create = M.CreateFrame
    M.CreateFrame = function(...)   -- the header is placed once, as it is built
        local f = create(...)
        rawset(f, "SetPoint", function(self, _, _, _, _, y) self.top = y end)
        return f
    end
    local ok, built = pcall(NS.CardView.BuildHeader, h)
    M.CreateFrame = create
    assertTrue(ok, built)
    local mark = built.mark.top
    local function nameTop(size)
        local name
        rawset(h.name, "GetFont", function() return "face", size end)
        rawset(h.name, "SetPoint", function(_, _, _, _, _, y) name = y end)
        NS.CardView.PaintHeader(h, m.verdict, 380)
        rawset(h.name, "GetFont", nil)
        rawset(h.name, "SetPoint", nil)
        return name
    end
    for _, size in ipairs({ 14, 16, 24 }) do
        local name = nameTop(size)
        -- red under: the lines centered on the mark
        assertEqual(name, mark + math.floor(size * 0.2 + 0.5), "a font string's top stands above its capitals, at " .. size)
    end
end))

-- The y each of `parts` is last hung at while `fn` runs.
local function topsAt(parts, fn)
    for _, p in pairs(parts) do
        rawset(p, "SetPoint", function(self, point, _, _, _, y) if point == "TOPLEFT" then self.top = y end end)
    end
    fn()
    for _, p in pairs(parts) do rawset(p, "SetPoint", nil) end
end

test("card_header_stays: the colored band stands over the scrolling part, which starts under it", fresh(function()
    local key = seeDaegun()
    NS.MainWindow.ShowCard(key)
    local card = NS.Window.Frame().cardHost.card
    local s, h = card.scroller, card.header
    -- red under: the header drawn in the scrolled content, so the wheel took it away
    assertTrue(h.host ~= s.content and card.tags.host == s.content, "the header alone stands still")
    local parts = { scroll = s.scroll, scan = card.scan, header = h }
    local height
    rawset(h, "SetHeight", function(_, v) height = v end)
    topsAt(parts, function() NS.MainWindow.ShowCard(key) end)
    rawset(h, "SetHeight", nil)
    assertEqual(h.top, 0)
    assertEqual(s.scroll.top, -height, "the thumb's own region starts under the band")
    assertEqual(card.scan.top, 0, "nothing left empty in the header's old place")
    -- scrolled, by the wheel over the band too
    s.scroll:__setGeom(350, 200)
    h:__fire("OnMouseWheel", -1)
    assertEqual(s.scroll:GetVerticalScroll(), 45)
    assertEqual(s.contentH > 200, true)
    -- no guild, a lower band: the scrolling part follows
    seeDaegun(NOW - DAY, { guild = "" })
    local lower
    rawset(h, "SetHeight", function(_, v) lower = v end)
    topsAt(parts, function() NS.MainWindow.ShowCard(key) end)
    rawset(h, "SetHeight", nil)
    assertTrue(lower < height)
    assertEqual(s.scroll.top, -lower)
    -- red under: a band left standing over the tab that took the card's place
    assertTrue(h:IsShown())
    NS.MainWindow.ClearCard()
    assertFalse(h:IsShown() or s.scroll:IsShown())
end))

test("card_pop_out: the header's button opens the popup for the same person", fresh(function()
    local key = seeDaegun()
    NS.MainWindow.ShowCard(key)
    local h = NS.Window.Frame().cardHost.card.header
    assertTrue(NS.Tip.Read(h.popOut) ~= nil)
    h.popOut:__fire("OnClick", "LeftButton")
    assertTrue(NS.Popup.IsShown())
    assertEqual(NS.Popup.Key(), key)
    assertEqual(NS.Popup.Frame().header.popOut, nil, "not on the popup itself")
    NS.Popup.Hide()
end))

-- ── the stars ───────────────────────────────────────────────────────────────────────────────────

test("card_stars: a click in the header rates at once and repaints, on the last star it clears", fresh(function()
    local key = seeDaegun()
    NS.MainWindow.ShowCard(key)
    local stars = NS.Window.Frame().cardHost.card.header.stars
    assertEqual(stars.value, 0, "not rated yet")
    stars.stars[4]:__fire("OnClick", "LeftButton")
    assertEqual(Store.Rating(key), 4)
    -- red under: a card that waits for the next paint
    assertEqual(stars.value, 4)
    stars.stars[4]:__fire("OnClick", "LeftButton")
    assertEqual(Store.Rating(key), nil)
    assertEqual(stars.value, 0)

    -- the next person's card has their own
    Store.SetRating(key, 2)
    local new = Store.Key("Nobody", "Argent Dawn")
    NS.MainWindow.ShowCard(new)
    assertEqual(stars.value, 0)
    stars.stars[1]:__fire("OnClick", "LeftButton")
    -- red under: a rating given to the person shown before
    assertEqual(Store.Rating(new), 1, "someone never seen can be rated, as they can be given a note")
    assertEqual(Store.Rating(key), 2)
    assertEqual(CD.Build(new).verdict.line, "Never seen", "which does not make them someone seen")
end))

test("card_stars_note: rating someone leaves the note being typed alone", fresh(function()
    local key = seeDaegun()
    NS.MainWindow.ShowCard(key)
    local box = noteBox()
    box:SetFocus()
    box:SetText("half a thou")
    NS.Window.Frame().cardHost.card.header.stars.stars[3]:__fire("OnClick", "LeftButton")
    assertEqual(box:GetText(), "half a thou")
    assertEqual(Store.Rating(key), 3)
end))

test("card_stars_height: the header holds the stars under the guild, or in its place with none, and never cuts the mark",
    fresh(function()
        local key = seeDaegun()
        know(key, { title = "%s of the Shattered Sun", guildRank = "Officer" })
        NS.MainWindow.ShowCard(key)
        local h = NS.Window.Frame().cardHost.card.header
        -- the header's height and the stars' top, in a name font `size` high and a body `w` wide
        local function at(vm, size, w)
            local top, left
            rawset(h.name, "GetFont", function() return "face", size end)
            rawset(h.stars, "SetPoint", function(_, _, _, _, x, y) left, top = x, -y end)
            local height = NS.CardView.PaintHeader(h, vm, w)
            rawset(h.name, "GetFont", nil)
            rawset(h.stars, "SetPoint", nil)
            return height, top, left
        end
        local full = CD.Build(key).verdict
        local bare = CD.Build(Store.Key("Nobody", "Argent Dawn")).verdict
        for _, size in ipairs({ 12, 16, 24 }) do
            for _, w in ipairs({ NS.Constants.WINDOW.CARD_MIN, NS.Constants.WINDOW.CARD_W }) do
                local h1, top1, x = at(full, size, w)
                local h2, top2 = at(bare, size, w)
                -- red under: a header as high as its class mark, the stars over the tags
                assertTrue(top1 + 16 < h1 and top2 + 16 < h2, "the stars inside, at " .. size)
                assertEqual(top1 - top2, NS.CardView.LINE, "the guild's line closed up")
                assertTrue(h2 >= 10 + 46, "the mark inside: " .. h2)
                assertTrue(x + h.stars:GetWidth() < w)
            end
        end
        measured(40, h.name, function()
            local h1 = at(full, 16, 260)
            assertEqual(h.name:GetText(), "Dae'gun", "the title dropped")
            assertEqual(h1, (at(full, 16, 900)), "the same height as with it")
        end)
    end))

test("card_role_tag: an automatic tag says where it came from and that it stays off, a typed one keeps its words", fresh(function()
    local key = seeDaegun(NOW - 60)
    assertTrue(Store.AddRoleTag(key, "TANK"))
    -- red under: an automatic tag read as the player's own words
    assertTrue(tagOf(CD.Build(key), "new") ~= nil, "a role alone does not make them known")
    Store.AddTag(key, "good healer", "good")
    NS.MainWindow.ShowCard(key)
    local chips = NS.Window.Frame().cardHost.card.tags.chips
    assertEqual(chips[1].text:GetText(), "Tank")
    assertEqual(NS.Tip.Read(chips[1]), "Added from the role they had.\nClick to remove it, and it stays off.")
    assertEqual(NS.Tip.Read(chips[2]), "A tag you added.\nClick to remove it.")
    -- red under: a role in the color of praise
    assertEqual(CD.Build(key).verdict.tags[1].tone, "info")
    chips[1]:__fire("OnClick", "LeftButton")
    assertEqual(#Store.Person(key).tags, 1)
    assertFalse(Store.AddRoleTag(key, "TANK"), "and it stays off")
end))
