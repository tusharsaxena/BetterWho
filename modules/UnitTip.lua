local addonName, NS = ...
-- modules/UnitTip.lua: NS.UnitTip, the Better Who block under the game's own unit tooltip for a player, your own character too
-- (BetterWho#5): the stars, then the lines of NS.TipLines (modules/TipLines.lua) in the player's order, their class, talents
-- and item level first. A line with nothing to show is left out, and with no line there is no block. Someone met just now
-- has the lines there are, like anyone.
--
-- HEADINGS. Every line stands under the heading of its section (TipLines.SECTIONS). Only a line that comes while the block
-- is up can stand away from the others of its section, under the heading again.
--
-- WITH SHIFT. A line set to it shows while Shift is held, and the block's last line says how many there are. Where the
-- block waits for a key of its own, that key shows the block and Shift the rest; where the key is Shift, both at once.
--
-- READ ONLY. It reads one stored person, found by GUID, else by name. It records, inspects and writes nothing,
-- and it only adds lines: the drawing is LibKa0s-TooltipBlock-1.0's, which replaces no script. Without that
-- library there is no block.
--
-- THIS ENCOUNTER lasts while they keep being seen near you (Store.Encounter), and in a group from before it began.
-- A sighting within Store.ENCOUNTER seconds before it (a /who row, the way to the group) counts as part of it.
-- *Last seen* is the last time before that: the one the encounter remembers, else the newest kept sighting old
-- enough (at most the sightings kept per person are read, and only when the lines are made). Someone new, or whose
-- older sightings were all pruned, has none, and the line is left out. *Grouped* counts as the card does and names the
-- last group that ended, the open one only when it is the first.
--
-- ANOTHER CHARACTER OF THE NAME shows only what is theirs (Store.Bearer), until the player rates, notes or tags
-- under that name again. The card still shows everything.
--
-- THE HOT PATH. The client fills a hovered tooltip several times a second. A person's lines are kept until they
-- change (PERSON_UPDATED), the settings or the skin do, or UnitTip.CACHE_S passes; a repeat hover is a lookup
-- and the client's own AddLine calls. A person with no block is kept too.
--
-- FILLED AGAIN. The client, a skin or another addon may clear the tooltip and fill it again while it is up. Each fill
-- runs the hook, and the block goes on again: the clear takes the library's mark off, and a mark on a tooltip that has
-- fewer lines than the block left it with is no longer true either. A second call for one fill adds nothing.
--
-- WHAT COMES WHILE IT IS UP (an inspect that lands, a note). The new lines are added at once, the block or the lines
-- it did not have, and the tooltip shown again so it takes their size: AddLine and Show from our own code, never a
-- refill, which would run Blizzard's under our taint (docs/taint.md). Only out of combat, only while the mouse is on
-- that player (Show would hold a tooltip that is fading out), and a line for a block that has other lines below it, or
-- a new value on a line already there, waits for the next fill.
--
-- THE HOOK. A tooltip data post call for units; on a client without one, the game tooltip's OnTooltipSetUnit
-- script where it has it. Never both, installed by the stand-up. Only GameTooltip is written to: unit frames,
-- nameplates and the world all use it, and other addons' scanning tooltips are left alone.
--
-- LOAD ORDER. LOAD-BEARING: after core/BetterWho.lua (NS.addon, NS.FEATURE_EVENTS, NS.STAND_UP, NS.STAND_DOWN),
-- core/Bus.lua (NS.MSG, NS.NewBusTarget), core/PerfSetup.lua (NS.Perf) and core/SkinSetup.lua (NS.SkinPaint), all
-- used at FILE SCOPE; the store, the cards' data and the talents are read at CALL time.

NS.UnitTip = NS.UnitTip or {}
local UnitTip = NS.UnitTip
local L = NS.L

UnitTip.CACHE_S = 60      -- seconds a person's lines are kept
UnitTip.CACHE_MAX = 200   -- people whose lines are kept at once
UnitTip.NOTE_MAX = 60     -- letters of the note shown
local DAY = 86400
local STAR_SIZE, ICON_SIZE = 12, 14

local TB = LibStub and LibStub("LibKa0s-TooltipBlock-1.0", true)
local block = TB and TB.NewBlock({ name = addonName .. ".Unit", owner = addonName, perf = NS.Perf, perfKey = "unitTip" })

local hook = "none"        -- "postcall", "script" or "none"
local scripted = false     -- the script hook is in place (it cannot be taken out)
local counters = { drawn = 0, refused = 0, unknown = 0 }

--- How the tooltip is hooked, the blocks drawn and the tooltips whose player was secret, since load.
--- @return table { hook, drawn, refused }
function UnitTip.Counters()
    return { hook = hook, drawn = counters.drawn, refused = counters.refused, unknown = counters.unknown }
end

-- ── the lines ────────────────────────────────────────────────────────────────────────────────

local function config()
    local p = NS.db and NS.db.profile
    return p and p.tooltip or NS.defaults.profile.tooltip
end

-- `text` with no more than `max` letters.
local function cut(text, max)
    local n = 0
    for at in text:gmatch("()[%z\1-\127\194-\244]") do
        n = n + 1
        if n > max then return (text:sub(1, at - 1):gsub("%s+$", "")) .. "…" end
    end
    return text
end

-- `text` in the color of the skin's `token`.
local function colored(text, token)
    local r, g, b = NS.SkinColor(token)
    if not r then return text end
    local function hex(v) return math.floor(v * 255 + 0.5) end
    return ("|cff%02x%02x%02x%s|r"):format(hex(r), hex(g), hex(b), text)
end

local function toned(tag) return colored(tag.text, NS.CardView.TONE_TOKEN[tag.tone] or "sem.good") end

-- The way to one line: `key`, `p` (Store.Bearer's), `now`, `before` = { cutoff, t, zone } (what came up to `cutoff` is
-- before this encounter, and `t` and `zone` are the last time it remembers) and `stats`, the statistics read once.
local function statsOf(c)
    if c.stats == nil then c.stats = NS.Statistics.For(c.key) or false end
    return c.stats or {}
end

-- Each: fn(c) -> one row of LibKa0s-TooltipBlock-1.0's AppendRows or a list of them, nil with nothing to show. A row with
-- a left token of none has the client's gray (labelTone), its right side in the skin's value color.
local LINES = {}

function LINES.tags(c)
    local words = {}
    for i, tag in ipairs(c.p.tags or {}) do words[i] = toned(tag) end
    if #words == 0 then return nil end
    return { left = table.concat(words, ", "), lt = "gtip.body", wrap = true }
end

function LINES.note(c)
    local first = c.p.note and c.p.note:match("%S[^\r\n]*")
    return first and { left = L["“%s”"]:format(cut(first, UnitTip.NOTE_MAX)), lt = "gtip.body", wrap = true }
end

-- "Blackmaw Hold, 3 d ago", or the age alone for a place not known.
local function placed(where, t, now)
    local age = NS.CardData.Age(t, now)
    return where and where ~= "" and where .. ", " .. age or age
end

function LINES.groups(c)
    local list = c.p.groups or {}
    local g = list[#list]
    if not g then return nil end
    if not g.stop then g = list[#list - 1] or g end
    return { left = L["Grouped %d×"]:format(#list), right = placed(g.instance or g.zone, g.stop or c.now, c.now) }
end

-- When and where the person was last seen before this encounter, or nil.
local function seenBefore(key, before)
    if before.t and before.t <= before.cutoff then return before.t, before.zone end
    for s in NS.Store.Sightings(key) do
        if s.t <= before.cutoff then return s.t, s.zone end
    end
    return nil
end

function LINES.seen(c)
    local t, zone = seenBefore(c.key, c.before)
    if not t or (c.p.former and t < c.p.former.t) then return nil end
    return { left = L["Last seen"], right = placed(zone, t, c.now) .. " · " .. L["%d×"]:format(c.p.seen or 0) }
end

-- "Mage (32/16/2)", "Fury Warrior", or the class alone; and when the talents were read. The second is nil without any.
local function buildText(c, class)
    local read = NS.Talents.For(c.key)
    if read then return read.split and class and L["%s (%s)"]:format(class, read.split) or read.headline, read.t end
    local spec = NS.Compat.SpecName(c.p.inspect.spec)
    if spec and spec ~= class then return class and spec .. " " .. class or spec, c.p.inspect.t end
    return class, nil
end

-- Talents a day or more older than the gear say so: the two were not read together.
function LINES.class(c)
    local ins, rank = c.p.inspect, NS.PersonFacts.Rank(c.key)
    if not ins then return nil end
    local class = NS.Compat.ClassName(c.p.class)
    local text, t = buildText(c, class)
    if not (rank or t) then return nil end
    text = text or L["Gear"]
    if t and ins.t and ins.t - t >= DAY then text = text .. colored(" · " .. NS.CardData.Age(t, c.now), "gtip.muted") end
    local art = NS.Compat.ClassIcon(c.p.class)
    if art then text = ("|A:%s:%d:%d|a "):format(art, ICON_SIZE, ICON_SIZE) .. text end
    local r, g, b = NS.Compat.ClassColor(c.p.class)
    return { left = text, lr = r, lg = g, lb = b, lt = not r and "gtip.value" or nil,
        right = rank and L["Item level %d"]:format(rank.ilvl), rt = rank and NS.PersonFacts.RankToken(rank.band) }
end

-- "57 · 21 bosses": the kills, and of how many different bosses.
local function killsText(kills, bosses)
    if kills == 0 then return "0" end
    return NS.Statistics.Number(kills) .. " · " .. NS.Statistics.BossCount(bosses)
end

-- The kinds of boss (defaults/Statistics.lua) each line counts, and what the tooltip calls it.
local BOSSES = {
    dungeons = { label = L["Dungeon bosses"], dungeon = true },
    raids = { label = L["Raid bosses"], raid = true, raid10 = true, raid20 = true, raid40 = true },
    raid10 = { label = L["10-player"], raid10 = true }, raid20 = { label = L["20-player"], raid20 = true },
    raid40 = { label = L["40-player"], raid40 = true }, otherbosses = { label = L["Other bosses"], other = true },
}

-- Whether a row of one of `kinds` is there with no kill too.
local function alwaysThere(kinds)
    for _, sec in ipairs(NS.Statistics.Config().bosses.sections) do
        if sec.always and kinds[sec.kind] then return true end
    end
    return false
end

-- One with none is there only beside another with some, and only where its row is always there.
local function bossLine(kinds, c)
    local kills, bosses, any = 0, 0, false
    for _, b in ipairs(statsOf(c).bosses or {}) do
        any = any or b.n > 0
        if b.n > 0 and kinds[b.kind] then kills, bosses = kills + b.n, bosses + 1 end
    end
    if not any or kills == 0 and not alwaysThere(kinds) then return nil end
    return { left = kinds.label, right = killsText(kills, bosses) }
end
for id, kinds in pairs(BOSSES) do LINES[id] = function(c) return bossLine(kinds, c) end end

function LINES.here(c)
    local at = NS.PersonFacts.Here(c.key)
    return at and { left = at.place, right = (at.all == 1 and L["%d of 1 boss"] or L["%d of %d bosses"]):format(at.killed, at.all) }
end

function LINES.raiderio(c)
    if not c.p.name then return nil end
    local ok, read = pcall(NS.CardData.ReadRaiderIO, NS.Compat.RaiderIOProfile(c.p.name, c.p.realm))
    local score = ok and read and read.score
    return score and { left = L["Raider.IO"], right = tostring(score) }
end

-- The rank or honor level and the lifetime kills, as the cards have them.
function LINES.pvp(c)
    local rows = {}
    for _, r in ipairs(NS.CardData.Standing(c.p, statsOf(c))) do rows[#rows + 1] = { left = r.label, right = r.text } end
    return rows
end

function LINES.battlegrounds(c)
    local r = statsOf(c).battlegrounds
    return r and { left = L["Battlegrounds"], right = r.text }
end

local function skills(label, list)
    local words = {}
    for i, r in ipairs(list or {}) do
        words[i] = r.icon and ("|T%s:%d:%d:0:0:64:64:5:59:5:59|t %s"):format(r.icon, ICON_SIZE, ICON_SIZE, r.text)
            or r.label .. " " .. r.text
    end
    return words[1] and { left = label, right = table.concat(words, "  ") }
end
function LINES.professions(c) return skills(L["Primary professions"], statsOf(c).primary) end
function LINES.secondary(c) return skills(L["Secondary professions"], statsOf(c).secondary) end

function LINES.against(c)
    local r = NS.PersonFacts.Against(c.key)
    if not r then return nil end
    return { left = L["Against yours"], right = r.diff == 0 and L["the same"] or ("%+d"):format(r.diff),
        rt = r.diff > 0 and "sem.good" or r.diff < 0 and "sem.bad" or nil }
end

-- Not for a guild they are the only one you met of: that is no news.
function LINES.guildmet(c)
    local r = NS.PersonFacts.GuildMet(c.key)
    return r and r.n > 1 and { left = L["From their guild"], right = L["you have met %d"]:format(r.n) }
end

function LINES.levels(c)
    local r = NS.PersonFacts.Leveled(c.key)
    if not r then return nil end
    return { left = L["Since you met"], right = (r.gained == 1 and L["+%d level in %s"] or L["+%d levels in %s"])
        :format(r.gained, NS.CardData.Span(r.span)) }
end

function LINES.gaps(c)
    local r, words = NS.PersonFacts.Gaps(c.key), {}
    if r and r.empty > 0 then words[1] = L["%d empty"]:format(r.empty) end
    if r and r.bare > 0 then words[#words + 1] = L["%d not enchanted"]:format(r.bare) end
    return words[1] and { left = L["Gear gaps"], right = table.concat(words, " · "), rt = "sem.warn" }
end

function LINES.leftguild(c)
    local r = NS.PersonFacts.LeftGuild(c.key)
    return r and { left = L["Left %s"]:format(r.guild), right = NS.CardData.Age(r.t, c.now) }
end

-- "12 d · grouped 2× · whispered". Someone met today and nothing else has none.
function LINES.history(c)
    local r, words = NS.PersonFacts.History(c.key), {}
    if not r then return nil end
    if r.since and c.now - r.since >= DAY then words[1] = NS.CardData.Span(c.now - r.since) end
    if r.grouped > 0 then words[#words + 1] = L["grouped %d×"]:format(r.grouped) end
    if r.whispered then words[#words + 1] = L["whispered"] end
    return words[1] and { left = L["You and them"], right = table.concat(words, " · ") }
end

function LINES.inspected(c)
    local t = c.p.inspect and c.p.inspect.t
    return t and { left = L["Inspected"], right = NS.CardData.Age(t, c.now) }
end

-- The row of a statistics list with this label.
local function figure(list, label)
    for _, r in ipairs(list or {}) do
        if r.label == label then return { left = label, right = r.text } end
    end
    return nil
end

function LINES.quests(c) return figure(statsOf(c).character, L["Quests completed"]) end
function LINES.gold(c) return figure(statsOf(c).character, L["Total gold acquired"]) end
function LINES.kills(c) return figure(statsOf(c).combat, L["Total kills"]) end

local DUELS_WON, DUELS_LOST = 319, 320

function LINES.duels(c)
    local read = NS.Store.Statistics(c.key)
    local won, lost = read and read.values[DUELS_WON], read and read.values[DUELS_LOST]
    local all = (won or 0) + (lost or 0)
    if all == 0 then return nil end
    return { left = L["Duels won / fought"], right = L["%s / %s"]:format(NS.Statistics.Number(won or 0), NS.Statistics.Number(all)) }
end

-- A label's color on `row`: the client's own gray, that of a poor item. The skin's muted one is a tan beside white.
local function labelTone(row)
    row.lr, row.lg, row.lb = NS.Compat.QualityColor(0)
    if not row.lr then row.lt = "gtip.subtle" end
end


-- The line `id` as it goes on the block, { id, section, shift, rows }, or nil: switched off, or nothing to show.
local function lineOf(id, c, cfg)
    local when = NS.TipLines.When(id, cfg)
    local rows = when ~= "never" and LINES[id](c)
    if not rows then return nil end
    if rows.left then rows = { rows } end
    return rows[1] and { id = id, section = NS.TipLines.Line(id).section, shift = when == "shift", rows = rows } or nil
end

-- The lines about you and somebody else, which your own character's tooltip has none of.
local BETWEEN = { seen = true, groups = true, against = true, history = true, levels = true, guildmet = true }

-- What the block can say of a person: { stars (nil for none), lines (lineOf) in the player's order, more = how many of them
-- wait for Shift }, or false for nothing at all.
local function gather(key, p, cfg, now)
    local Store = NS.Store
    local start, t, zone = Store.Encounter(key, now)
    p = Store.Bearer(p)
    local open = p.groups and p.groups[#p.groups]
    if open and not open.stop then start = math.min(start, open.start) end
    local c = { key = key, p = p, now = now, before = { cutoff = start - Store.ENCOUNTER, t = t, zone = zone } }
    local out = { lines = {}, more = 0 }
    local stars = cfg.rating and NS.Stars.Text(Store.RatingOf(p), STAR_SIZE) or ""
    if stars ~= "" then out.stars = stars end
    local own = NS.Self.Is(key)
    for _, id in ipairs(NS.TipLines.Shown(cfg)) do
        local line = not (own and BETWEEN[id]) and lineOf(id, c, cfg) or nil
        out.lines[#out.lines + 1] = line
        if line and line.shift then out.more = out.more + 1 end
    end
    return (out.lines[1] or out.stars) and out
end

-- Put `lines` on `rows`, each under its section's heading where the one before (`last`, first) stands under another; those
-- that wait for Shift only `withShift`. Answers the last one's section.
local function lay(rows, lines, withShift, last)
    for _, line in ipairs(lines) do
        if withShift or not line.shift then
            if line.section ~= last then rows[#rows + 1] = { left = NS.TipLines.SECTION[line.section], lt = "gtip.title" } end
            last = line.section
            for _, row in ipairs(line.rows) do
                if not (row.lt or row.lr) then labelTone(row) end
                rows[#rows + 1] = row
            end
        end
    end
    return last
end

-- The line that closes a block with something waiting for Shift: LibKa0s' key hint, the small gap over it.
local function moreHint(n) return L["Hold Shift for %d more"]:format(n) end

-- The block's rows under its header, and `hint`, what Shift would add.
local function build(got, withShift)
    local rows = {}
    lay(rows, got.lines, withShift, nil)
    if got.more > 0 and not withShift then rows.hint = moreHint(got.more) end
    return rows
end

-- ── the lines kept ───────────────────────────────────────────────────────────────────────────

-- key -> { t, got, plain, full }, how many, and the settings they were made with. `got` is what there is to say (gather),
-- `plain` the block's rows without Shift and `full` with it, each made the first time it is drawn.
local kept, count, keptFor = {}, 0, nil

local function drop() kept, count = {}, 0 end

--- Forget every kept line: the settings changed. The next hover makes them again.
function UnitTip.ApplySettings() drop() end

local function keptOf(key, p, cfg)
    local now = NS.CardData.now()
    if keptFor ~= cfg or count >= UnitTip.CACHE_MAX then   -- another profile's settings are another table
        drop()
        keptFor = cfg
    end
    local got = kept[key]
    if got and now >= got.t and now - got.t < UnitTip.CACHE_S then return got end
    if not got then count = count + 1 end
    got = { t = now, got = gather(key, p, cfg, now) }
    kept[key] = got
    return got
end

-- The block's rows for what is kept, or nil for no block, and whether they are the ones with Shift. The key is asked for
-- only where something waits for it.
local function rowsOf(entry)
    local got = entry.got
    if not got then return nil end
    if got.more > 0 and NS.Compat.ModifierDown("shift") then
        entry.full = entry.full or build(got, true)
        return entry.full, true
    end
    entry.plain = entry.plain or build(got, false)
    return entry.plain, false
end

local addNews           -- the drawing's, below

local ev = NS.NewBusTarget()
if ev then
    ev:RegisterMessage(NS.MSG.PERSON_UPDATED, function(_, key)
        if key == nil then return drop() end
        if kept[key] then kept[key], count = nil, count - 1 end
        if block and hook ~= "none" then addNews(key) end
    end)
    ev:RegisterMessage(NS.MSG.FACTS_READY, drop)   -- the item levels have their rank, or you are in another place
end
NS.SkinPaint(UnitTip, drop)   -- the stars and the tags carry their colors

-- ── the drawing ──────────────────────────────────────────────────────────────────────────────

-- The stored person `tip` is about, or nil. A name whose stored GUID is another's is another character.
local function personOf(tip, data)
    local Compat, Store = NS.Compat, NS.Store
    local guid, unit, refused = Compat.TooltipPlayer(tip, data)
    if refused then counters.refused = counters.refused + 1 end
    if not (guid or unit) then return nil end
    local key = guid and Store.KeyForGUID(guid)
    if not key then
        unit = unit or Compat.TooltipUnit(tip, guid)
        if not unit then return nil end
        key = Store.Key(Compat.UnitCharacterName(unit))
    end
    local p = Store.Person(key)
    if not p or (guid and p.guid and p.guid ~= guid) then return nil end
    return key, p
end

-- [tooltip] = the block on it: `rows`, those it was made of last, `has`, the ids of its lines, `section`, the heading its
-- last one stands under, and `last`, how many lines the tooltip had once they were on.
local drawn = setmetatable({}, { __mode = "k" })

-- The block on `tip` about `key`, or nil: none, or gone with a fill (FILLED AGAIN).
local function drawnOn(tip, key)
    local on = block:Marked(tip, key) and drawn[tip]
    local n = on and on.last and TB.NumLines(tip)
    return on and not (n and n < on.last) and on or nil
end

-- What is on `tip` now: `rows` of `got`, with the lines that wait for Shift or without. Nothing is made for it at a fill
-- like the last one: the lines are read off `got` only when they are asked for (hasOf).
local function noteDrawn(tip, rows, got, full, has)
    local on = drawn[tip] or {}
    on.rows, on.got, on.full, on.has, on.last = rows, got, full, has, TB.NumLines(tip)
    drawn[tip] = on
end

-- The ids of the lines the block `on` has, and the section its last one stands under.
local function hasOf(on)
    if on.has then return on.has, on.has.section end
    local has = {}
    for _, line in ipairs(on.got.lines) do
        if on.full or not line.shift then has[line.id], has.section = true, line.section end
    end
    return has, has.section
end

-- Add the lines of `got` the block `on` the tooltip does not have, when it is still the last thing there. They go under
-- its last line, with their section's heading where that stood under another; how many Shift would add is said by a block
-- that did not say so yet, the number on one that did stays until the next fill.
local function addMissing(tip, on, got, rows, full)
    if on.rows == rows or on.last ~= TB.NumLines(tip) then return false end
    local has, last = hasOf(on)
    local missing, add = {}, {}
    for _, line in ipairs(got.lines) do
        if not has[line.id] and (full or not line.shift) then missing[#missing + 1] = line end
    end
    if #missing == 0 then return false end
    last = lay(add, missing, true, last)
    -- the gap under the header, which a block of stars alone was drawn without
    if not (on.rows[1] or on.rows.hint) then block:Gap(tip) end
    if not block:AppendRows(tip, add) then return false end
    if got.more > 0 and not full and on.got.more == 0 then block:Hint(tip, moreHint(got.more)) end
    for _, line in ipairs(missing) do has[line.id] = true end
    has.section = last
    noteDrawn(tip, rows, got, full, has)
    return true
end

-- The header with no row under it: no gap of its own (nothing follows the stars alone, and the hint brings its own).
local BARE = { gap = false }

local function draw(tip, data, cfg)
    local key, p = personOf(tip, data)
    if not key then
        counters.unknown = counters.unknown + 1
        return false
    end
    local entry = keptOf(key, p, cfg)
    local rows, full = rowsOf(entry)
    if not rows then return false end
    local on = drawnOn(tip, key)
    if on then return addMissing(tip, on, entry.got, rows, full) end
    -- the header every tooltip block of ours has, LibKa0s' own; with stars alone nothing follows it
    if not block:Header(tip, NS.Constants.BRAND_SHORT, entry.got.stars, not rows[1] and BARE or nil) then return false end
    if rows[1] then block:AppendRows(tip, rows) end
    if rows.hint then block:Hint(tip, rows.hint) end
    block:Mark(tip, key)
    noteDrawn(tip, rows, entry.got, full, nil)
    counters.drawn = counters.drawn + 1
    return true
end

-- Whether the settings have a block now, the modifier key aside.
local function switchedOn(cfg)
    return cfg.enabled and (cfg.combat or not NS.Compat.InCombatLockdown())
end

-- One debug line for hovers with no block, when the reason is another than last time. Answers false for them.
local function noBlock(why, what) NS.DebugChanged("UnitTip.none", "Tooltip", "no block: %s%s", why, what) return false end

--- Add the block to the unit tooltip `tip`, whose player is `data`'s GUID or else the tooltip's unit, or to one that
--- has it the lines it lacks. Answers whether anything was added.
--- @param tip table
--- @param data table|nil the tooltip data
--- @return boolean
function UnitTip.OnUnit(tip, data)
    if not block or NS.IsStoodDown() or not TB.Writable(tip) then return false end
    local cfg = config()
    if not switchedOn(cfg) then return noBlock("switched off", cfg.enabled and " in a fight" or "") end
    if cfg.modifier ~= "none" and not NS.Compat.ModifierDown(cfg.modifier) then return noBlock("it waits for its key: ", cfg.modifier) end
    return block:Guard(draw, tip, data, cfg)
end

local function onTooltip(tip, data)
    if rawequal(tip, GameTooltip) then UnitTip.OnUnit(tip, data) end
end

-- Something of `key` changed: when the game's tooltip is up about them, its new lines come now (WHAT COMES WHILE IT
-- IS UP). Three looks at the client while a tooltip is up, none otherwise.
addNews = function(key)
    local tip = GameTooltip
    if not TB.Writable(tip) or tip:IsShown() ~= true or NS.Compat.InCombatLockdown() then return end
    local guid = NS.Compat.PointedPlayer(tip)
    if guid and NS.Store.KeyForGUID(guid) == key and UnitTip.OnUnit(tip, { guid = guid }) then tip:Show() end
end

-- Whether the key `pressed` ("LSHIFT") changes the block about `key`: the one the block waits for, or Shift where lines
-- wait for it and nothing else hides the block.
local function keyMatters(cfg, pressed, key, p)
    local got = keptOf(key, p, cfg).got
    if not got then return false end
    if pressed == cfg.modifier then return true end
    return got.more > 0 and (cfg.modifier == "none" or NS.Compat.ModifierDown(cfg.modifier))
end

-- Whether `tip` may be filled again now: up, about the player under the mouse, and no fight.
local function canRefill(tip)
    local Compat = NS.Compat
    return TB.Writable(tip) and tip:IsShown() == true and not Compat.InCombatLockdown() and Compat.PointedPlayer(tip) ~= nil
end

local sample, sampleOf   -- the simulator's sample tooltip (below), and the GUID it is about

-- The key the block or some of its lines wait for went down or up while a player's tooltip is up: the client fills it
-- again, and the hook above adds what belongs there now. Not in a fight: filled from addon code, a tooltip with a value
-- the game hides can come out empty (docs/taint.md), so the client's own next fill has the lines there. And only for the
-- player the tooltip itself is about.
NS.addon.OnTipModifier = function(_, _, pressed)
    local cfg = config()
    if not block or not switchedOn(cfg) then return end
    if sample and sample:IsShown() then UnitTip.ShowSample(sampleOf) end   -- filled again, as the client fills the game's own
    pressed = not NS.Compat.IsSecret(pressed) and type(pressed) == "string" and pressed:sub(2):lower() or nil
    if not pressed or pressed ~= "shift" and pressed ~= cfg.modifier then return end
    local tip = GameTooltip
    if not canRefill(tip) then return end
    local key, p = personOf(tip)
    if key and keyMatters(cfg, pressed, key, p) then NS.Compat.RefreshUnitTooltip(tip) end
end

-- ── the hook ─────────────────────────────────────────────────────────────────────────────────

--- Hook the unit tooltip (THE HOOK), once however often it is called.
function UnitTip.Install()
    if not block then return end
    if not scripted and TB.HookType("Unit", onTooltip) then
        hook = "postcall"
        return
    end
    local tip = GameTooltip
    if scripted or not TB.Writable(tip) then return end
    if type(tip.HasScript) == "function" and tip:HasScript("OnTooltipSetUnit") == true then
        tip:HookScript("OnTooltipSetUnit", onTooltip)
        hook, scripted = "script", true
    end
end

-- ── the simulator's sample ───────────────────────────────────────────────────────────────────

--- Show a tooltip of our own over the Better Who window, filled as the game fills one for the stored person
--- `guid` names, with the block under it by the same path a real hover takes. Answers whether the block was
--- added (the settings may have it off), or nil for nobody.
--- @param guid string
--- @return boolean|nil
function UnitTip.ShowSample(guid)
    local key = NS.Store.KeyForGUID(guid)
    if not key then return nil end
    sample = sample or CreateFrame("GameTooltip", addonName .. "SampleTip", UIParent, "GameTooltipTemplate")
    local v = NS.CardData.Build(key).verdict
    local window = NS.Window.IsShown() and NS.Window.Frame() or UIParent
    sample:SetOwner(UIParent, "ANCHOR_NONE")
    sample:ClearAllPoints()
    sample:SetPoint("CENTER", window, "CENTER", 0, 0)
    sample:SetText(v.name, NS.Compat.ClassColor(v.classToken))
    if v.guild then sample:AddLine("<" .. v.guild .. ">", NS.SkinColor("gtip.title")) end
    sample:AddLine(v.line, NS.SkinColor("gtip.value"))
    sampleOf = guid
    local added = UnitTip.OnUnit(sample, { guid = guid })
    sample:Show()
    return added
end

--- Take the sample tooltip down.
function UnitTip.HideSample()
    if sample then sample:Hide() end
end

local EV = NS.FEATURE_EVENTS
EV[#EV + 1] = { "MODIFIER_STATE_CHANGED", "OnTipModifier" }

NS.STAND_UP[#NS.STAND_UP + 1] = function()
    drop()   -- what changed while the addon stood down sent no message
    UnitTip.Install()
end
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    drop()
    UnitTip.HideSample()
    if not block then return end
    if hook == "postcall" then
        TB.UnhookType("Unit", onTooltip)
        hook = "none"
    end
    block:ReleaseAll()
end
