local addonName, NS = ...
-- modules/UnitTip.lua: NS.UnitTip, the Better Who block under the game's own unit tooltip for another player
-- (BetterWho#5): the stars, the tags, the note, the groups together, when they were last seen, the gear and on
-- Retail Raider.IO's score. A line with nothing to show is left out, and with no line there is no block. Someone met
-- just now has the lines there are, like anyone.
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
local STAR_SIZE = 12
local RULE = { token = "gtip.line" }

local TB = LibStub and LibStub("LibKa0s-TooltipBlock-1.0", true)
local block = TB and TB.NewBlock({ name = addonName .. ".Unit", owner = addonName, perf = NS.Perf, perfKey = "unitTip" })

local hook = "none"        -- "postcall", "script" or "none"
local scripted = false     -- the script hook is in place (it cannot be taken out)
local counters = { drawn = 0, refused = 0 }

--- How the tooltip is hooked, the blocks drawn and the tooltips whose player was secret, since load.
--- @return table { hook, drawn, refused }
function UnitTip.Counters()
    return { hook = hook, drawn = counters.drawn, refused = counters.refused }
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

local function toned(tag)
    local r, g, b = NS.SkinColor(NS.CardView.TONE_TOKEN[tag.tone] or "sem.good")
    if not r then return tag.text end
    local function hex(v) return math.floor(v * 255 + 0.5) end
    return ("|cff%02x%02x%02x%s|r"):format(hex(r), hex(g), hex(b), tag.text)
end

-- A line's label as every tooltip of ours has it (core/Tip.lua, THE STYLE): a bullet, in the title's gold.
local BULLET = "• "
local function labeled(label, words) return NS.Tip.Tint(BULLET .. L["%s:"]:format(label), "gtip.title") .. " " .. words end

-- The block's row for what a line answered (LINES below).
local function rowOf(id, left, right, whole)
    if whole then return { id = id, left = left, wrap = true, lt = "gtip.body" } end
    return { id = id, left = BULLET .. left, right = right, lt = "gtip.title", rt = "gtip.body" }
end

-- Each: fn(key, person, now, before) -> its label, its value; or a whole line, nil, true, which wraps.
-- `before` = { cutoff, t, zone }: what came up to `cutoff` is before this encounter, and `t` and `zone` are the last time it remembers.
local LINES = {}

function LINES.tags(_, p)
    local words = {}
    for i, tag in ipairs(p.tags or {}) do words[i] = toned(tag) end
    if #words == 0 then return nil end
    return labeled(L["Tags"], table.concat(words, ", ")), nil, true
end

function LINES.note(_, p)
    local first = p.note and p.note:match("%S[^\r\n]*")
    return first and labeled(L["Note"], L["“%s”"]:format(cut(first, UnitTip.NOTE_MAX))), nil, true
end

-- "Blackmaw Hold, 3 d ago", or the age alone for a place not known.
local function placed(where, t, now)
    local age = NS.CardData.Age(t, now)
    return where and where ~= "" and where .. ", " .. age or age
end

function LINES.groups(_, p, now)
    local list = p.groups or {}
    local g = list[#list]
    if not g then return nil end
    if not g.stop then g = list[#list - 1] or g end
    return L["Grouped %d×"]:format(#list), placed(g.instance or g.zone, g.stop or now, now)
end

-- When and where the person was last seen before this encounter, or nil.
local function seenBefore(key, before)
    if before.t and before.t <= before.cutoff then return before.t, before.zone end
    for s in NS.Store.Sightings(key) do
        if s.t <= before.cutoff then return s.t, s.zone end
    end
    return nil
end

function LINES.seen(key, p, now, before)
    local t, zone = seenBefore(key, before)
    if not t or (p.former and t < p.former.t) then return nil end
    return L["Last seen"], placed(zone, t, now) .. " · " .. L["%d×"]:format(p.seen or 0)
end

-- "Warrior 5/5/41", "Fury Warrior", or the specialization alone from an inspect that read no talents.
local function buildText(key, p)
    local read = NS.Talents.For(key)
    if read then return read.headline end
    local spec = NS.Compat.SpecName(p.inspect.spec)
    return spec ~= NS.Compat.ClassName(p.class) and spec or nil
end

function LINES.gear(key, p, now)
    local ins = p.inspect
    if not ins then return nil end
    local ilvl, build = ins.ilvl, buildText(key, p)
    local left = type(ilvl) == "number" and L["Item level %d"]:format(math.floor(ilvl + 0.5)) or build and L["Talents"]
    if not left then return nil end
    local parts = { build }
    if ins.t and now - ins.t >= DAY then parts[#parts + 1] = NS.CardData.Age(ins.t, now) end
    return left, parts[1] and table.concat(parts, " · ")
end

function LINES.raiderio(_, p)
    if not p.name then return nil end
    local ok, read = pcall(NS.CardData.ReadRaiderIO, NS.Compat.RaiderIOProfile(p.name, p.realm))
    local score = ok and read and read.score
    if not score then return nil end
    return L["Raider.IO"], tostring(score)
end

local ORDER = { "tags", "note", "groups", "seen", "gear", "raiderio" }

-- The block's rows (LibKa0s-TooltipBlock-1.0's AppendRows), each line's with its `id`, or false for none.
local function build(key, p, cfg, now)
    local Store = NS.Store
    local start, t, zone = Store.Encounter(key, now)
    p = Store.Bearer(p)
    local open = p.groups and p.groups[#p.groups]
    if open and not open.stop then start = math.min(start, open.start) end
    local before = { cutoff = start - Store.ENCOUNTER, t = t, zone = zone }
    local stars = cfg.rating and NS.Stars.Text(Store.RatingOf(p), STAR_SIZE) or ""
    local rows = { { left = " " }, { left = NS.Constants.BRAND_SHORT, right = stars ~= "" and stars or nil, lt = "gtip.title" } }
    for _, id in ipairs(ORDER) do
        if cfg[id] then
            local left, right, whole = LINES[id](key, p, now, before)
            if left then rows[#rows + 1] = rowOf(id, left, right, whole) end
        end
    end
    return (#rows > 2 or stars ~= "") and rows
end

-- ── the lines kept ───────────────────────────────────────────────────────────────────────────

local kept, count, keptFor = {}, 0, nil   -- key -> { t, rows }, how many, and the settings they were made with

local function drop() kept, count = {}, 0 end

--- Forget every kept line: the settings changed. The next hover makes them again.
function UnitTip.ApplySettings() drop() end

local function rowsFor(key, p, cfg)
    local now = NS.CardData.now()
    if keptFor ~= cfg or count >= UnitTip.CACHE_MAX then   -- another profile's settings are another table
        drop()
        keptFor = cfg
    end
    local got = kept[key]
    if got and now >= got.t and now - got.t < UnitTip.CACHE_S then return got.rows end
    if not got then count = count + 1 end
    got = { t = now, rows = build(key, p, cfg, now) }
    kept[key] = got
    return got.rows
end

local addNews   -- the drawing's, below

local ev = NS.NewBusTarget()
if ev then
    ev:RegisterMessage(NS.MSG.PERSON_UPDATED, function(_, key)
        if key == nil then return drop() end
        if kept[key] then kept[key], count = nil, count - 1 end
        if block and hook ~= "none" then addNews(key) end
    end)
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

-- [tooltip] = the block on it: `rows`, those it has, and `last`, how many lines the tooltip had once they were on.
local drawn = setmetatable({}, { __mode = "k" })

-- The block on `tip` about `key`, or nil: none, or gone with a fill (FILLED AGAIN).
local function drawnOn(tip, key)
    local on = block:Marked(tip, key) and drawn[tip]
    local n = on and on.last and TB.NumLines(tip)
    return on and not (n and n < on.last) and on or nil
end

local function noteDrawn(tip, rows)
    local on = drawn[tip] or {}
    on.rows, on.last = rows, TB.NumLines(tip)
    drawn[tip] = on
end

-- Add the lines of `rows` the block `on` the tooltip does not have, when it is still the last thing there.
local function addMissing(tip, on, rows)
    if on.rows == rows or on.last ~= TB.NumLines(tip) then return false end
    local has, missing = {}, {}
    for _, row in ipairs(on.rows) do has[row.id or ""] = true end
    for _, row in ipairs(rows) do
        if row.id and not has[row.id] then missing[#missing + 1] = row end
    end
    if #missing == 0 or not block:AppendRows(tip, missing) then return false end
    noteDrawn(tip, rows)
    return true
end

local function draw(tip, data, cfg)
    local key, p = personOf(tip, data)
    if not key then return false end
    local rows = rowsFor(key, p, cfg)
    if not rows then return false end
    local on = drawnOn(tip, key)
    if on then return addMissing(tip, on, rows) end
    local first = block:AppendRows(tip, rows)
    if not first then return false end
    block:Mark(tip, key)
    noteDrawn(tip, rows)
    counters.drawn = counters.drawn + 1
    if type(first) == "number" then block:Separator(tip, first, RULE) end
    return true
end

-- Whether the settings have a block now, the modifier key aside.
local function switchedOn(cfg)
    return cfg.enabled and (cfg.combat or not NS.Compat.InCombatLockdown())
end

--- Add the block to the unit tooltip `tip`, whose player is `data`'s GUID or else the tooltip's unit, or to one that
--- has it the lines it lacks. Answers whether anything was added.
--- @param tip table
--- @param data table|nil the tooltip data
--- @return boolean
function UnitTip.OnUnit(tip, data)
    if not block or NS.IsStoodDown() or not TB.Writable(tip) then return false end
    local cfg = config()
    if not switchedOn(cfg) then return false end
    if cfg.modifier ~= "none" and not NS.Compat.ModifierDown(cfg.modifier) then return false end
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

-- The key the block waits for went down or up while a player's tooltip with lines is up: the client fills it again,
-- and the hook above adds the block or not.
NS.addon.OnTipModifier = function(_, _, pressed)
    local cfg = config()
    if cfg.modifier == "none" or not block or not switchedOn(cfg) then return end
    if NS.Compat.IsSecret(pressed) or type(pressed) ~= "string" or pressed:sub(2):lower() ~= cfg.modifier then return end
    local tip = GameTooltip
    if not TB.Writable(tip) or tip:IsShown() ~= true then return end
    local key, p = personOf(tip)
    if key and rowsFor(key, p, cfg) then NS.Compat.RefreshUnitTooltip(tip) end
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

local sample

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
