-- tests/test_card.lua — modules/CardData.lua and modules/Card.lua (BW-CARD, spec §5): the full card's
-- sections in order, each hidden without data; the verdict strip's tags (Grouped N×, M+ score, New to
-- you, the player's own); Raider.IO only when the addon is loaded on Retail; the note, the tags and
-- the actions (Whisper, Invite, Add friend, and the … menu's Ignore, Inspect, Forget player and Copy
-- name).
local T = _G.BW_TEST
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

-- ── the cases ───────────────────────────────────────────────────────────────────────────────────

test("card_hides_empty_sections: a section with no data is left out, the rest keep the spec's order", fresh(function()
    local key = seeDaegun()
    assertEqual(ids(CD.Build(key)), "verdict,seen,note,actions", "a /who sighting alone: Seen, no Gear, no With you")

    Store.SetInspect({ name = "Dae'gun", realm = "Argent Dawn" }, { t = NOW - 2 * DAY, ilvl = 61, items = { [16] = SWORD } })
    Store.OpenGroup({ name = "Dae'gun", realm = "Argent Dawn" }, NOW - 3 * DAY, { zone = "Blackrock Spire" })
    Store.CloseGroup(key, NOW - 3 * DAY + 3600)
    assertEqual(ids(CD.Build(key)), "verdict,gear,withYou,seen,note,actions", "Gear and With you in their places")

    -- someone never seen: the strip, the note and the actions, nothing else, and the strip says so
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
    assertEqual(host.card.name:GetText(), "Dae'gun", "the verdict strip's name")
    NS.MainWindow.ShowCard(never)
    assertFalse(host.card.sections.gear:IsShown(), "a never-seen player's card hides Gear")
    assertFalse(host.card.sections.seen:IsShown(), "and Seen")
    assertTrue(host.card.sections.note:IsShown(), "the note stays, to write one")
end))

test("card_raiderio_absent_hidden: Raider.IO shows only when the addon is loaded, on Retail", fresh(function()
    local key = seeDaegun()
    local m = CD.Build(key)
    assertEqual(ids(m), "verdict,seen,note,actions", "no Raider.IO loaded: no section")
    assertTrue(tagOf(m, "mplus") == nil, "and no M+ tag")

    raiderIO(RIO_PROFILE)
    m = CD.Build(key)
    if T.forever then
        assertEqual(ids(m), "verdict,seen,note,actions", "WoW Forever never reads Raider.IO")
        assertTrue(tagOf(m, "mplus") == nil)
        return
    end
    assertEqual(ids(m), "verdict,raiderio,seen,note,actions", "Raider.IO right under the strip")
    local rio = m.sections[2]
    assertEqual(rio.score, 2640)
    assertEqual(rio.role, "Healer")
    assertEqual(rio.best, "+14 Ara-Kara, City of Echoes (timed)")
    assertEqual(rio.raid, "8/8 H Liberation of Undermine")
    assertEqual(rio.main, 2900, "the main's score when Raider.IO knows a higher one")
    assertEqual(tagOf(m, "mplus").text, "M+ 2640")

    -- a profile with nothing to render hides the section again
    raiderIO({ mythicKeystoneProfile = { hasRenderableData = false, currentScore = 0 } })
    assertEqual(ids(CD.Build(key)), "verdict,seen,note,actions", "an empty profile: no section")
    -- a raise inside Raider.IO is a missing source, never an error
    M.RaiderIO = { GetProfile = function() error("boom") end }
    assertEqual(ids(CD.Build(key)), "verdict,seen,note,actions", "a raise: no section")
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

    -- a never-seen player is not "new to you" either: there is nobody to be new
    assertTrue(tagOf(CD.Build(Store.Key("Nobody", "Argent Dawn")), "new") == nil)
end))

test("card_grouped_tag: Grouped N× with when last, from Better Who's own group record", fresh(function()
    local key = seeDaegun()
    assertTrue(tagOf(CD.Build(key), "grouped") == nil, "never grouped: no tag")
    local who = { name = "Dae'gun", realm = "Argent Dawn" }
    Store.OpenGroup(who, NOW - 20 * DAY, { zone = "Stratholme" })
    Store.CloseGroup(key, NOW - 20 * DAY + 1800)
    Store.OpenGroup(who, NOW - 9 * DAY - 3600, { zone = "Scholomance" })
    Store.CloseGroup(key, NOW - 9 * DAY)
    local m = CD.Build(key)
    assertEqual(tagOf(m, "grouped").text, "Grouped 2× · last 9 d ago")
    assertEqual(tagKinds(m), "grouped", "the strip's only tag")

    -- an open group is "now"
    Store.OpenGroup(who, NOW - 600, { zone = "Blackrock Spire" })
    assertEqual(tagOf(CD.Build(key), "grouped").text, "Grouped 3× · last now")

    -- the player's own tags follow the system ones, each with its tone
    Store.AddTag(key, "left-mid-run", "caution")
    m = CD.Build(key)
    assertEqual(tagKinds(m), "grouped,own")
    assertEqual(m.verdict.tags[2].tone, "caution")
    assertEqual(m.verdict.tags[2].text, "left-mid-run")
end))

test("card_with_you_and_seen: the timeline lists groups and their loot; Seen reads the history", fresh(function()
    local key = seeDaegun(NOW - 40 * DAY, { level = 41, guild = "" })
    seeDaegun(NOW - 2 * DAY, { level = 60, guild = "RUNT", zone = "Blackrock Spire" })
    local who = { name = "Dae'gun", realm = "Argent Dawn" }
    Store.OpenGroup(who, NOW - 2 * DAY, { zone = "Burning Steppes", instance = "Scholomance" })
    Store.GroupLoot(key, NOW - 2 * DAY + 600, SWORD)
    Store.CloseGroup(key, NOW - 2 * DAY + 3600)
    local m = CD.Build(key)
    local with, seen
    for _, s in ipairs(m.sections) do
        if s.id == "withYou" then with = s elseif s.id == "seen" then seen = s end
    end
    assertEqual(#with.rows, 2, "the group and its loot")
    assertEqual(with.rows[1].text, "Scholomance · 1 h")
    assertEqual(with.rows[2].text, "Received " .. SWORD)
    assertEqual(seen.first, "40 d ago · level 41")
    assertEqual(seen.last, "2 d ago · Blackrock Spire")
    assertEqual(seen.pace, "41 to 60 in 38 d")
    assertEqual(seen.guilds, "RUNT (since 2 d ago) · none before")
end))

test("card_note_and_tags: the note saves on Enter, a tag adds with its tone and a click removes it", fresh(function()
    local key = seeDaegun()
    NS.MainWindow.ShowCard(key)
    local card = NS.Window.Frame().cardHost.card
    card.note:SetText("Great healer, chill")
    card.note:GetScript("OnEnterPressed")(card.note)
    assertEqual(Store.Person(key).note, "Great healer, chill", "the note is stored")

    NS.Card.AddTag(key, "healer", "good")
    assertEqual(Store.Person(key).tags[1].text, "healer")
    assertEqual(Store.Person(key).tags[1].tone, "good")
    assertFalse(NS.Card.AddTag(key, "   ", "good"), "a blank tag is refused")
    assertFalse(NS.Card.AddTag(key, "x", "purple"), "an unknown tone is refused")
    NS.Card.RemoveTag(key, 1)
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

test("card_note_draft_follows_its_person: a focused draft is saved to its own person, never the next", fresh(function()
    local a = seeDaegun()
    local b = Store.Key("Healz-Stormrage")
    NS.MainWindow.ShowCard(a)
    local card = NS.Window.Frame().cardHost.card
    realFocus(card.note)
    card.note:SetFocus()
    card.note:SetText("ninja looter")
    NS.MainWindow.ShowCard(b)
    assertFalse(card.note:HasFocus(), "switching people drops the note's focus")
    assertEqual(card.note:GetText(), "", "B's card shows B's (empty) note, not A's draft")
    assertTrue(Store.Person(b) == nil, "nothing written to B")
    assertEqual(Store.Person(a).note, "ninja looter", "A's draft is A's")
    card.note:__fire("OnEnterPressed")
    assertTrue(Store.Person(b) == nil, "Enter on B's empty note writes nothing")
end))

test("card_forget_with_a_focused_note: Forget never brings the person back through the note", fresh(function()
    local a = seeDaegun()
    NS.MainWindow.ShowCard(a)
    local card = NS.Window.Frame().cardHost.card
    realFocus(card.note)
    card.note:SetFocus()
    card.note:SetText("ninja looter")
    -- in the client, hiding the scroll frame takes the focus from the box inside it
    local hide = card.scroll.Hide
    rawset(card.scroll, "Hide", function(self, ...)
        card.note:ClearFocus()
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

test("card_age_text: ages read now, minutes, hours, days, months", function()
    assertEqual(CD.Age(NOW, NOW), "now")
    assertEqual(CD.Age(NOW - 30, NOW), "now")
    assertEqual(CD.Age(NOW - 300, NOW), "5 min ago")
    assertEqual(CD.Age(NOW - 3 * 3600, NOW), "3 h ago")
    assertEqual(CD.Age(NOW - 9 * DAY, NOW), "9 d ago")
    assertEqual(CD.Age(NOW - 70 * DAY, NOW), "2 months ago")
    assertEqual(CD.Age(nil, NOW), nil)
end)
