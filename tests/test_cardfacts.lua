-- tests/test_cardfacts.lua: what modules/PersonFacts.lua knows of someone, as both cards draw it: the item level's rank and
-- yours beside it, the gaps in the gear, the guild's members you met, the guild they left, the bosses of the place you are
-- in, and your past in one line; when an open card is painted again for them, and test mode's sample of each.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, CD, PF, Popup = NS.Store, NS.CardData, NS.PersonFacts, NS.Popup
local HOUR, DAY = 3600, 86400
local NOW = os.time({ year = 2026, month = 12, day = 24, hour = 12 })
local MAX = NS.Compat.MaxLevel()
local ME = { name = "Sefa", realm = "Argent Dawn", guid = "Player-1-0A", class = "WARRIOR", level = MAX }
local KEY = Store.Key(ME.name, ME.realm)

local function settle()
    for _ = 1, 400 do if M.__fireTimers() == 0 then return end end
end

-- A case on an empty history with the clock held, everything it touched put back.
local function fresh(fn)
    return function()
        settle()
        local before, now, groupsNow, own, ctx = Store.Attach({}), CD.now, NS.Groups.now, M.GetAverageItemLevel, {}
        local info, names, clock = M.C_Item.GetItemInfoInstant, NS.Compat.StatisticName, M.time
        M.time = function(t) if t then return os.time(t) end return NOW end
        for k, v in pairs(M.__context) do ctx[k] = v end
        CD.now = function() return NOW end
        NS.Groups.now, M.GetAverageItemLevel = CD.now, nil
        M.C_Item.GetItemInfoInstant = function(link)
            local id = tonumber(link:match("item:(%d+)"))
            return id, "", "", id == 2 and "INVTYPE_WEAPON" or "INVTYPE_CHEST", 1, id == 2 and 2 or 4, 7
        end
        NS.Compat.StatisticName = function(id) return ("Boss %d kills (Place %d)"):format(id, id) end
        local ok, err = pcall(fn)
        if NS.IsTestMode() then NS.ToggleTestMode() end
        Popup.Hide()
        NS.Window.Hide()
        NS.MainWindow.ClearCard()
        for k in pairs(M.__context) do M.__context[k] = nil end
        for k, v in pairs(ctx) do M.__context[k] = v end
        CD.now, NS.Groups.now, M.GetAverageItemLevel = now, groupsNow, own
        M.C_Item.GetItemInfoInstant, NS.Compat.StatisticName, M.time = info, names, clock
        Store.Attach(before)
        settle()
        if not ok then error(err, 0) end
    end
end

local function seen(t, over)
    local s = { zone = "Westfall", source = "target", t = t or NOW - DAY }
    for k, v in pairs(ME) do s[k] = v end
    for k, v in pairs(over or {}) do s[k] = v end
    Store.Record(s)
end

local function inspect(over)
    local got = { t = NOW, ilvl = 61, items = {} }
    for k, v in pairs(over or {}) do got[k] = v end
    Store.SetInspect(ME, got)
end

-- `n` inspected players of the same level with the item levels from, from + 1, ...
local function crowd(n, from)
    for i = 1, n do
        Store.SetInspect({ name = "Extra" .. i, realm = "Argent Dawn", guid = "Player-9-" .. i, level = MAX },
            { t = NOW, ilvl = from + i - 1, items = {} })
    end
end

local function counted()
    PF.Ready()
    settle()
end

-- The height CardView.Place gave each part while `fn` ran, by part.
local function heights(fn)
    local real, out = NS.CardView.Place, {}
    NS.CardView.Place = function(part, y, h, ...) out[part] = h; return real(part, y, h, ...) end
    local ok, err = pcall(fn)
    NS.CardView.Place = real
    if not ok then error(err, 0) end
    return out
end

-- Each card with KEY on it: fn(its parts, its name).
local function onBoth(fn)
    NS.MainWindow.ShowCard(KEY)
    fn(NS.Window.Frame().cardHost.card, "history")
    assertTrue(Popup.Show(KEY))
    fn(Popup.Frame(), "full")
end

local function plain(s) return ((s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function color(token) return table.concat({ NS.SkinColor(token) }, ",", 1, 3) end
local function colorOf(fs) return table.concat({ fs:GetTextColor() }, ",", 1, 3) end
local function shownLines(list)
    local out = {}
    for _, row in ipairs(list or {}) do
        if row:IsShown() then out[#out + 1] = plain(row.k:GetText()) .. "|" .. plain(row.v:GetText()) end
    end
    return out
end
local function link(id, enchant) return ("|cffffffff|Hitem:%d:%s::::::|h[Sample]|h|r"):format(id, enchant or "") end

-- ── the item level ───────────────────────────────────────────────────────────────────────────

test("cardfacts_ilvl: the figure in its rank's color, and what it is against yours under it", fresh(function()
    M.GetAverageItemLevel = function() return 70, 57 end
    crowd(30, 1)
    inspect()
    counted()
    onBoth(function(card, name)
        local cell = card.stats.cells.ilvl
        -- red under: every item level in the figures' one color
        assertEqual(colorOf(cell.value), color(PF.RankToken("red")), name)
        assertTrue(cell.note:IsShown())
        assertEqual(cell.note:GetText(), "+4 over you")
        assertEqual(colorOf(cell.note), color("sem.good"))
        local tip = NS.Tip.Read(cell)
        assertTrue(tip:find("Higher than: 97% of the 31 you inspected at level " .. MAX, 1, true) ~= nil, tip)
        assertTrue(tip:find("Yours: 57", 1, true) ~= nil, tip)
    end)
end))

test("cardfacts_ilvl: lower than yours, the same, and nothing where yours is not known", fresh(function()
    inspect()
    local want = { [65] = { "4 under you", "sem.bad" }, [61] = { "same as you", "text.muted" } }
    for yours, w in pairs(want) do
        M.GetAverageItemLevel = function() return 70, yours end
        onBoth(function(card)
            assertEqual(card.stats.cells.ilvl.note:GetText(), w[1])
            assertEqual(colorOf(card.stats.cells.ilvl.note), color(w[2]))
        end)
    end
    local function boxes() return heights(function() onBoth(function() end) end) end
    local tall = boxes()
    M.GetAverageItemLevel = nil
    local low = boxes()
    onBoth(function(card)
        assertFalse(card.stats.cells.ilvl.note:IsShown())
        -- red under: a line kept free for words that are not there
        assertTrue(low[card.stats] < tall[card.stats], low[card.stats] .. " under " .. tall[card.stats])
    end)
end))

test("cardfacts_ilvl: white with few to compare with, which the tooltip says once they are counted", fresh(function()
    inspect()
    local s = CD.Build(KEY).stats.ilvl
    assertEqual(s.token, PF.RankToken("white"))
    -- red under: "none of 0 players" while the counts are being made
    assertFalse(NS.Tip.Plain(s.tip):find("inspected at level", 1, true) ~= nil)
    counted()
    assertTrue(NS.Tip.Plain(CD.Build(KEY).stats.ilvl.tip):find("White until you inspected 20 players of level " .. MAX, 1, true) ~= nil)
end))

-- ── the gear ─────────────────────────────────────────────────────────────────────────────────

-- One empty slot and two items without an enchant, the rest enchanted; `over` = { [slot] = link or state }.
local function wear(over, level)
    local items, slots = {}, {}
    for _, slot in ipairs(NS.Inspect.GEAR_SLOTS) do
        local v = over[slot] or link(slot >= 16 and slot <= 17 and 2 or 1, "1900")
        if v == "empty" or v == "pending" then slots[slot] = v else items[slot], slots[slot] = v, "item" end
    end
    local who = {}
    for k, v in pairs(ME) do who[k] = v end
    who.level = level or MAX
    Store.SetInspect(who, { t = NOW - 3 * HOUR, ilvl = 61, items = items, slots = slots })
end
local function cellOf(card, slot)
    for _, b in ipairs(card.sections.gear.cells) do if b.slot == slot then return b end end
end
local function dashed(b)
    local n = 0
    for _, tex in ipairs(b.dashes or {}) do if tex:IsShown() then n = n + 1 end end
    return n > 0
end
local function dotted(b) return b.dot ~= nil and b.dot:IsShown() == true end

test("cardfacts_gear: the heading counts the gaps, a red dashed edge and an orange dot mark them", fresh(function()
    wear({ [13] = "empty", [5] = link(1), [8] = link(1) })
    onBoth(function(card, name)
        local sec = card.sections.gear
        -- red under: a heading with the inspect's age alone
        assertEqual(plain(sec.aside:GetText()):match("^1 empty · 2 not enchanted"), "1 empty · 2 not enchanted", name)
        assertTrue(sec.aside:GetText():find(NS.CardView.Tinted("sem.warn", "1 empty · 2 not enchanted"), 1, true) ~= nil)
        assertTrue(dashed(cellOf(card, 13)) and not dotted(cellOf(card, 13)), "the empty slot")
        assertTrue(dotted(cellOf(card, 5)) and not dashed(cellOf(card, 5)), "not enchanted")
        assertFalse(dashed(cellOf(card, 7)) or dotted(cellOf(card, 7)), "an enchanted item")
        local tip = NS.Tip.Read(sec.gapTip)
        for _, words in ipairs({ "Empty: Trinket", "Not enchanted: Chest, Feet", "Inspected: 3 h ago" }) do
            assertTrue(tip:find(words, 1, true) ~= nil, words .. " in " .. tip)
        end
    end)
end))

test("cardfacts_gear: nothing missing leaves the heading and the icons as they were", fresh(function()
    wear({ [13] = "empty", [5] = link(1) })
    NS.MainWindow.ShowCard(KEY)
    wear({})
    onBoth(function(card)
        -- red under: the last person's marks left on the icons
        assertEqual(card.sections.gear.aside:GetText(), "inspected 3 h ago")
        assertFalse(dashed(cellOf(card, 13)) or dotted(cellOf(card, 5)))
        assertEqual(NS.Tip.Read(card.sections.gear.gapTip), "Inspected: 3 h ago")
    end)
    Store.Forget(KEY)   -- an item read before would stand in for the one still loading
    wear({ [13] = "pending" })
    local slots = #NS.Inspect.GEAR_SLOTS
    onBoth(function(card)
        assertEqual(card.sections.gear.aside:GetText(), ("%d of %d slots · inspected 3 h ago"):format(slots - 1, slots))
    end)
    wear({ [5] = link(1) })
    onBoth(function(card) assertTrue(card.sections.gear.gapTip:IsShown()) end)
    Store.Person(KEY).inspect.items, Store.Person(KEY).inspect.slots = nil, nil
    -- red under: "No gear known" with the last person's tooltip over it
    onBoth(function(card)
        local sec = card.sections.gear
        assertFalse(sec:IsShown() and sec.gapTip:IsShown())
    end)
    -- red under: every leveling player told their gear lacks enchants
    wear({ [5] = link(1) }, MAX - 1)
    assertEqual(CD.Section(CD.Build(KEY), "gear").gaps, nil)
    -- an empty slot a two-handed weapon explains is no gap, and one still loading none either
    M.C_Item.GetItemInfoInstant = function() return 3, "", "", "INVTYPE_2HWEAPON", 1, 2, 8 end
    wear({ [17] = "empty", [13] = "pending" })
    onBoth(function(card)
        assertFalse(dashed(cellOf(card, 17)) or dashed(cellOf(card, 13)))
    end)
end))

test("cardfacts_gear: the item's tooltip says it is not enchanted, and the gear window has the same gaps", fresh(function()
    wear({ [5] = link(1) })
    NS.MainWindow.ShowCard(KEY)
    local b = cellOf(NS.Window.Frame().cardHost.card, 5)
    local lines, real = {}, M.GameTooltip.AddLine
    M.GameTooltip.AddLine = function(_, text) lines[#lines + 1] = text end
    b:__fire("OnEnter")
    M.GameTooltip.AddLine = real
    -- red under: a dot nobody explains
    assertEqual(table.concat(lines, ","), "Not enchanted")
    for _, cell in ipairs(CD.Gear(KEY).slots) do assertEqual(cell.gap, NS.PersonFacts.Gaps(KEY).at[cell.slot]) end
end))

-- ── the guild ────────────────────────────────────────────────────────────────────────────────

test("cardfacts_guild: how many of its members you have met, beside its name", fresh(function()
    seen(nil, { guild = "Sample Vanguard" })
    counted()
    onBoth(function(card) assertEqual(card.header.guild:GetText(), "<Sample Vanguard>", "they are the only one") end)
    for i = 1, 11 do
        Store.Record({ name = "Extra" .. i, realm = "Argent Dawn", guid = "Player-9-" .. i, guild = "Sample Vanguard", zone = "Westfall",
            source = "target", t = NOW })
    end
    onBoth(function(card)
        -- red under: the guild's name alone
        assertEqual(plain(card.header.guild:GetText()), "<Sample Vanguard> 12 members met")
        assertTrue(card.header.guild:GetText():find(NS.CardView.Tinted("text.muted", "12 members met"), 1, true) ~= nil)
        assertTrue(NS.Tip.Read(card.header):find("Members met: 12", 1, true) ~= nil, "whole where the line is cut")
    end)
end))

test("cardfacts_left: the guild they left stands under the one they are in, once", fresh(function()
    seen(NOW - 9 * DAY, { guild = "Sample Marauders" })
    seen(NOW - 5 * DAY, { guild = "Sample Vanguard" })
    onBoth(function(card, name)
        local lines = shownLines(card.sections.whereabouts.kv)
        -- red under: the guild left named twice, or in the line of the present one
        assertEqual(lines[#lines - 1] .. "," .. lines[#lines], "Guilds|Sample Vanguard,|left Sample Marauders 5 d ago", name)
        local kv = card.sections.whereabouts.kv[#lines]
        assertEqual(colorOf(kv.v), color("text.muted"))
        assertTrue(NS.Tip.Read(kv):find("Sample Marauders", 1, true) ~= nil)
    end)
    seen(NOW - HOUR, { guild = "" })
    onBoth(function(card)
        local lines = shownLines(card.sections.whereabouts.kv)
        assertEqual(lines[#lines - 1] .. "," .. lines[#lines], "Guilds|No guild,|left Sample Vanguard 1 h ago")
    end)
end))

test("cardfacts_left: a card painted after it has the line's color back", fresh(function()
    seen(NOW - 9 * DAY, { guild = "Sample Marauders" })
    seen(NOW - 5 * DAY, { guild = "Sample Vanguard" })
    NS.MainWindow.ShowCard(KEY)
    local sec = NS.Window.Frame().cardHost.card.sections.whereabouts
    local n = #shownLines(sec.kv)
    NS.CardView.PaintLines(sec, { { "a", "1" }, { "b", "2" }, { "c", "3" }, { "d", "4" }, { "e", "5" } }, 40, 300)
    -- red under: the muted color of the line that was there
    assertEqual(colorOf(sec.kv[n].v), color("text.body"))
end))

-- ── the place you are in ─────────────────────────────────────────────────────────────────────

local function enter()
    local ctx = M.__context
    ctx.inInstance, ctx.instanceType = true, T.forever and "party" or "raid"
    ctx.instanceName, ctx.instanceMapID = "Sample Hold", T.forever and 229 or 2913
end
local HERE = T.forever and "Sample Hold, this dungeon|1 of 2 bosses" or "Sample Hold, this raid|1 of 2 bosses"

test("cardfacts_here: the bosses of the place you are in come first in PvE, only while you are in it", fresh(function()
    inspect()
    Store.SetStatistics(ME, { t = NOW, rev = NS.STATISTICS_REV, values = { [T.forever and 1096 or 61301] = 3 } })
    local rows
    onBoth(function(card)
        rows = shownLines(card.sections.pve.pairs)
        for _, line in ipairs(rows) do assertFalse(line:find("this ", 1, true) ~= nil, line) end
    end)
    enter()
    onBoth(function(card)
        local now = shownLines(card.sections.pve.pairs)
        -- red under: no line, or one after the kills
        assertEqual(now[1], HERE)
        assertEqual(#now, #rows + 1)
        assertEqual(now[2], rows[1])
        assertEqual(colorOf(card.sections.pve.pairs[1].k), color("text.body"))
        assertEqual(colorOf(card.sections.pve.pairs[2].k), color("text.muted"))
    end)
    -- red under: the line put into the statistics the store keeps, so there again outside
    M.__context.inInstance, M.__context.instanceMapID = nil, nil
    onBoth(function(card)
        assertEqual(#shownLines(card.sections.pve.pairs), #rows)
        assertEqual(colorOf(card.sections.pve.pairs[1].k), color("text.muted"))
    end)
end))

-- ── you and them ─────────────────────────────────────────────────────────────────────────────

test("cardfacts_history: your past with them in one line over the interactions", fresh(function()
    seen(NOW - 12 * DAY)
    for i = 1, 2 do
        Store.OpenGroup(ME, NOW - i * DAY, { zone = "Westfall" })
        Store.CloseGroup(KEY, NOW - i * DAY + HOUR)
    end
    local tall = heights(function() onBoth(function() end) end)
    onBoth(function(card)
        local sec = card.sections.interactions
        assertEqual(sec.lead:GetText(), "Known for 12 d · grouped 2×")
        assertTrue(sec.lead:IsShown())
        -- red under: the first group drawn over the line, or the last one under the section's foot
        assertEqual(sec.kv[1].y, NS.CardView.TITLE + NS.CardView.LINE)
        assertTrue(tall[sec] >= NS.CardView.LinesHeight(3), tall[sec])
    end)
    Store.AddContact(ME, { t = NOW - HOUR, kind = "whisper" })
    onBoth(function(card) assertEqual(card.sections.interactions.lead:GetText(), "Known for 12 d · grouped 2× · whispered") end)
end))

test("cardfacts_history: someone met today has no line and no room for one", fresh(function()
    seen(NOW - 12 * DAY)
    NS.MainWindow.ShowCard(KEY)
    Store.Forget(KEY)
    seen(NOW - 60)
    onBoth(function(card)
        local sec = card.sections.interactions
        -- red under: "Known for 1 min", or the line of the person painted before
        assertFalse(sec.lead ~= nil and sec.lead:IsShown())
        assertEqual(sec.leadH or 0, 0)
    end)
end))

-- ── painted again ────────────────────────────────────────────────────────────────────────────

test("cardfacts_repaint: an open card takes the counts as they arrive, and the place as you enter or leave it", fresh(function()
    crowd(30, 1)
    inspect()
    Store.SetStatistics(ME, { t = NOW, rev = NS.STATISTICS_REV, values = { [T.forever and 1096 or 61301] = 3 } })
    NS.MainWindow.ShowCard(KEY)
    Popup.Show(KEY)
    local cards = { NS.Window.Frame().cardHost.card, Popup.Frame() }
    for _, card in ipairs(cards) do assertEqual(colorOf(card.stats.cells.ilvl.value), color(PF.RankToken("white"))) end
    settle()
    -- red under: white until something else repaints the card
    for i, card in ipairs(cards) do assertEqual(colorOf(card.stats.cells.ilvl.value), color(PF.RankToken("red")), i) end
    enter()
    NS.addon:OnFactsPlace()
    for i, card in ipairs(cards) do assertEqual(shownLines(card.sections.pve.pairs)[1], HERE, i) end
    M.__context.inInstance = nil
    NS.addon:OnFactsPlace()
    for i, card in ipairs(cards) do assertTrue(shownLines(card.sections.pve.pairs)[1] ~= HERE, i) end
    -- both ways into another zone tell it
    local _, by = NS.FeatureEvents()
    for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
        local has = false
        for _, method in ipairs(by[event] or {}) do has = has or method == "OnFactsPlace" end
        assertTrue(has, event)
    end
    -- red under: a closed card painted
    Popup.Hide()
    local paints = Popup.__paints
    NS.addon:OnFactsPlace()
    assertEqual(Popup.__paints, paints)
end))

-- ── test mode ────────────────────────────────────────────────────────────────────────────────

-- Count in `n` what the model `m` of a sample person has and what it has not, and in `bands` the item level's color.
local function tally(n, bands, m, inspected)
    local function note(id, on)
        id = id .. (on and "" or " none")
        n[id] = (n[id] or 0) + 1
    end
    local ilvl, g, pve = m.stats.ilvl, CD.Section(m, "gear"), CD.Section(m, "pve")
    if ilvl then
        bands[ilvl.token] = true
        note(ilvl.note.text:match("%a+ you$"), true)
    end
    local gaps = g and g.gaps or { empty = 0, bare = 0 }
    if inspected then
        note("empty", gaps.empty > 0)
        note("bare", gaps.bare > 0)
        note("here", pve ~= nil and (pve.rows[1].label or ""):find(", this ", 1, true) ~= nil)
    end
    note("met", m.verdict.guildMet ~= nil)
    note("left", (CD.Section(m, "whereabouts") or {}).left ~= nil)
    note("lead", (CD.Section(m, "interactions") or {}).lead ~= nil)
end

test("cardfacts_testmode: the sample people show each of it, and each of it missing", fresh(function()
    M.GetAverageItemLevel = function() return 70, NS.TestData.ILVL[NS.SAMPLE_CLIENT] + 8 end
    NS.ToggleTestMode()
    counted()
    local n, bands = {}, {}
    for key, p in pairs(NS.TestData.Root().people) do tally(n, bands, CD.Build(key), p.inspect ~= nil) end
    for _, id in ipairs({ "over you", "under you", "empty", "bare", "here", "met", "left", "lead", "bare none", "here none", "met none",
        "left none", "lead none" }) do
        -- red under: a state only a real history has
        assertTrue((n[id] or 0) > 0, "no sample person: " .. id)
    end
    for _, band in ipairs({ "gray", "white", "green", "yellow", "orange", "red" }) do
        assertTrue(bands[PF.RankToken(band)], "nobody is " .. band)
    end
    NS.ToggleTestMode()
    assertEqual(PF.Here(KEY), nil, "the sample's place goes with it")
end))
