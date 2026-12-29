local _, NS = ...
-- modules/PersonFacts.lua: NS.PersonFacts, what one person's record says next to the others' and to you: how their item
-- level ranks, how it compares with yours, the gaps in their gear, how many of their guild you have met, the guild they
-- left, your history with them in short, and the bosses of the place you are in that they have killed. The tooltip's block
-- (modules/UnitTip.lua) and the cards draw them.
--
-- EVERY FACT IS A PURE READ of the store: a key in, a small new table or nil out, nil for nothing to say. Nothing here
-- writes, records, inspects or makes a frame. Each is worked out as it is asked for and is cheap, but not free: a drawer
-- that repaints often keeps the answer (the tooltip does, a minute at most).
--
-- THE CHARACTER WHO BEARS THE NAME NOW. After another character took a name (`former`, modules/StoreEncounter.lua) only
-- what came after that is told: their guilds, levels, groups and contacts from then on.
--
-- THE COUNTS over everyone (the item levels by level, the members met by guild) are kept, never added up at a hover. The
-- first question starts a walk of the history in steps (NS.Reads), and until it is done there is no answer: no rank, no
-- members. When it is, NS.MSG.FACTS_READY goes out. From then on each person who changes is counted again by themself;
-- a change to everyone (a purge, a clean-up) has them walked again, the old counts answering meanwhile. Counts of
-- another world (test mode, the simulator) never answer for this one.
--
-- MET is someone Better Who has a GUID for: seen, grouped with or in touch. A /who row alone gives none.
--
-- LOAD ORDER. LOAD-BEARING: after core/Bus.lua (NS.MSG), core/BetterWho.lua (NS.STAND_DOWN) and
-- modules/Reads.lua (NS.Reads.New), all used at FILE SCOPE; the store, defaults/Facts.lua and the rest at CALL time.

NS.PersonFacts = NS.PersonFacts or {}
local PF = NS.PersonFacts

PF.MIN_RANKED = 20   -- item levels known at one level before they are ranked

-- The bands of the item level's rank: the most of the others that are lower, and the color. The last has no end.
local BANDS = { { "gray", 0.10, "gtip.muted" }, { "white", 0.35, "gtip.value" }, { "green", 0.60, "sem.good" },
    { "yellow", 0.80, "gtip.emphasis" }, { "orange", 0.95, "sem.warn" }, { "red", nil, "sem.bad" } }
local TOKEN = {}
for _, b in ipairs(BANDS) do TOKEN[b[1]] = b[3] end

local function config()
    return NS.FACTS[NS.Compat.ClientKey()] or NS.FACTS.retail
end

local function whole(n) return math.floor(n + 0.5) end

-- ── the counts over everyone ─────────────────────────────────────────────────────────────────

local counts   -- the finished ones, or nil
local making   -- the ones being walked, or nil

-- counts: `root`, the world they are of; `levels`: [level] = { n, [item level] = how many }; `guilds`: [name] = how many;
-- `of`: [key] = { level, ilvl, guild }, what each person was counted as.
local function newCounts() return { root = NS.Store.World(), levels = {}, guilds = {}, of = {} } end

local function addTo(c, what, by)
    if what.ilvl then
        local at = c.levels[what.level] or { n = 0 }
        c.levels[what.level] = at
        at.n, at[what.ilvl] = at.n + by, (at[what.ilvl] or 0) + by
        if at[what.ilvl] == 0 then at[what.ilvl] = nil end
    end
    if what.guild then c.guilds[what.guild] = (c.guilds[what.guild] or 0) + by end
end

local function inspected(p)
    local ins = p.inspect
    if ins and type(ins.ilvl) == "number" and type(ins.level) == "number" then return ins.level, whole(ins.ilvl) end
    return nil
end

-- Count the person `p` (nil: gone) under `key` as they are now, in place of what they were.
local function count(c, key, p)
    local was = c.of[key]
    if was then addTo(c, was, -1) end
    c.of[key] = nil
    if not p then return end
    local level, ilvl = inspected(p)
    local guild = p.guid and p.guild and p.guild ~= "" and p.guild or nil
    if not (ilvl or guild) then return end
    local what = { level = level, ilvl = ilvl, guild = guild }
    c.of[key] = what
    addTo(c, what, 1)
end

local read = NS.Reads.New({
    name = "facts",
    step = function(budgetMs)
        if not making then return true end
        return making.walker.Step(budgetMs, function(key, p) count(making, key, p) end)
    end,
    done = function()
        local made = making
        making = nil
        if not made or made.root ~= NS.Store.World() then return end   -- another world came: asked again, it is walked
        made.walker, counts = nil, made
        NS.bus:SendMessage(NS.MSG.FACTS_READY)
    end,
})

local function start()
    if NS.IsStoodDown() then return end
    if making and making.root == NS.Store.World() then return end
    read.Cancel()
    making = newCounts()
    making.walker = NS.Store.PeopleWalker()
    read.Start()
end

-- The counts of the world on show, or nil while they are being made.
local function known()
    local here = NS.Store.World()
    if not counts or counts.root ~= here or counts.stale then start() end
    return counts and counts.root == here and counts or nil
end

--- Whether the counts over everyone are there, starting them when not. Their arrival is NS.MSG.FACTS_READY.
--- @return boolean
function PF.Ready() return known() ~= nil end

local function forget()
    read.Cancel()
    counts, making = nil, nil
end

--- The person `key` changed, or with nil everyone did. NS.Store.Changed calls it before NS.MSG.PERSON_UPDATED goes out and
--- it is no listener of that message: those are called in no order, and a card called first would paint the old counts.
--- @param key string|nil
function PF.Changed(key)
    if key == nil then
        read.Cancel()
        making = nil
        if counts then counts.stale = true end
        return
    end
    local here = NS.Store.World()
    for _, c in ipairs({ counts or false, making or false }) do
        -- straight from the world's own people: a guest, whom nothing keeps, is not counted
        if c and c.root == here then count(c, key, here.people[key]) end
    end
end
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = forget   -- what changes while the addon is down is not heard

--- You are in another place, so PF.Here has another answer for everyone: the open cards and the tooltip hear it.
function NS.addon.OnFactsPlace() NS.bus:SendMessage(NS.MSG.FACTS_READY) end
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
    NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { event, "OnFactsPlace" }
end

-- ── the item level ───────────────────────────────────────────────────────────────────────────

local function ilvlOf(key)
    local p = NS.Store.Person(key)
    local ilvl = p and p.inspect and p.inspect.ilvl
    return type(ilvl) == "number" and whole(ilvl) or nil, p
end

--- The band of someone with the share `share` (0 to 1) of the others under them.
--- @param share number
--- @return string
function PF.BandOf(share)
    for i, b in ipairs(BANDS) do
        if not b[2] or share < b[2] or i > 1 and share == b[2] then return b[1] end
    end
end

--- How `key`'s item level ranks among the inspected players of the level they had at the inspect: { ilvl, band, share,
--- of }. `band` is "gray", "white", "green", "yellow", "orange" or "red", `share` how many of them are lower (0 to 1) and
--- `of` how many there are. White, with no share, under PF.MIN_RANKED of them and until they are counted. Nil without an
--- item level.
--- @param key string
--- @return table|nil
function PF.Rank(key)
    local ilvl, p = ilvlOf(key)
    if not ilvl then return nil end
    local c, level = known(), p.inspect.level
    local at = c and level and c.levels[level]
    local out = { ilvl = ilvl, band = "white", of = at and at.n or 0 }
    if out.of < PF.MIN_RANKED then return out end
    local lower = 0
    for other, n in pairs(at) do
        if other ~= "n" and other < ilvl then lower = lower + n end
    end
    out.share = lower / at.n
    out.band = PF.BandOf(out.share)
    return out
end

--- The skin token of a band's color (NS.SkinColor, NS.Skin.Text).
--- @param band string
--- @return string
function PF.RankToken(band) return TOKEN[band] or TOKEN.white end

--- Their item level against the one you wear now: { diff, theirs, yours }, `diff` over 0 when theirs is higher. Nil while
--- either is not known.
--- @param key string
--- @return table|nil
function PF.Against(key)
    local theirs = ilvlOf(key)
    local yours = theirs and NS.Compat.PlayerItemLevel()
    if not yours then return nil end
    yours = whole(yours)
    return { diff = theirs - yours, theirs = theirs, yours = yours }
end

-- ── the gear ─────────────────────────────────────────────────────────────────────────────────

local OFF_HAND, MAIN_HAND = 17, 16

-- Whether nothing can go in the empty off hand, or nobody can say: what the main hand holds takes both, or its kind is
-- not known.
local function handsFull(ins)
    if ins.slots[MAIN_HAND] == "empty" then return false end
    local link = ins.items and ins.items[MAIN_HAND]
    local kind, both = nil, nil
    if link then kind, both = NS.Compat.ItemKind(link) end
    return kind == nil or both
end

local function bare(link, takes)
    if not takes or type(link) ~= "string" then return false end
    if takes ~= true and not takes[NS.Compat.ItemKind(link) or ""] then return false end
    local enchant = link:match("|?H?item:%d+:(%d*)")
    return enchant ~= nil and (tonumber(enchant) or 0) == 0
end

-- What is missing in `slot` of the inspect `ins`: "empty", "bare" or nil. `enchant` = the slots that can have one, nil for
-- someone whose enchants are not looked at.
local function gapAt(ins, slot, enchant)
    local state = ins.slots[slot]
    if state == "empty" then
        return not (slot == OFF_HAND and handsFull(ins)) and "empty" or nil
    end
    if state ~= "item" or not enchant then return nil end
    return bare(ins.items and ins.items[slot], enchant[slot]) and "bare" or nil
end

--- The gaps in `key`'s gear at the last inspect: { empty, bare, at, checked }. `empty` and `bare` count the empty slots and
--- the items without an enchant, `at` = { [slot] = "empty"|"bare" }. A missing enchant counts only when they were of the
--- level cap then (`checked`), in a slot that can have one (defaults/Facts.lua). A slot still loading is no gap, nor is an
--- off hand beside a weapon held in both hands. Nil with no inspect, or one from before the slots were kept.
--- @param key string
--- @return table|nil
function PF.Gaps(key)
    local p = NS.Store.Person(key)
    local ins = p and p.inspect
    if not (ins and ins.slots) then return nil end
    local cfg = config()
    local level = type(ins.level) == "number" and ins.level or 0   -- a damaged save's may be anything
    local out = { empty = 0, bare = 0, at = {}, checked = level >= (cfg.enchantLevel or NS.Compat.MaxLevel()) }
    for _, slot in ipairs(NS.Inspect.GEAR_SLOTS) do
        local gap = gapAt(ins, slot, out.checked and cfg.enchant or nil)
        if gap then out.at[slot], out[gap] = gap, out[gap] + 1 end
    end
    return out
end

-- ── the guilds and the levels ────────────────────────────────────────────────────────────────

--- How many of `key`'s guild you have met, them included and your own characters not: { guild, n }. Nil without a guild, with nobody of it met, and
--- until the counts are there.
--- @param key string
--- @return table|nil
function PF.GuildMet(key)
    local p = NS.Store.Person(key)
    local guild = p and p.guild
    if not guild or guild == "" then return nil end
    local c = known()
    local n = c and c.guilds[guild] or 0
    for own in pairs(NS.Store.OwnKeys()) do
        local you = c and c.of[own]
        if you and you.guild == guild then n = n - 1 end
    end
    return n > 0 and { guild = guild, n = n } or nil
end

-- The entries of a { { t, value } } history that are of the character who bears the name now.
local function own(p, list)
    if not p.former then return list or {} end
    local out = {}
    for _, e in ipairs(list or {}) do
        if e[1] >= p.former.t then out[#out + 1] = e end
    end
    return out
end

--- The guild they were in before the present one (or before none), and when they were first seen out of it: { guild, t }.
--- Nil when they were never seen in another.
--- @param key string
--- @return table|nil
function PF.LeftGuild(key)
    local p = NS.Store.Person(key)
    if not p then return nil end
    local guild, t = NS.Guilds.LastGuild({ guild = p.guild, guilds = own(p, p.guilds) })
    return guild and { guild = guild, t = t } or nil
end

--- The levels they gained since you first met: { gained, from, to, span }, `span` the seconds from the first to the last
--- of them. Nil with none.
--- @param key string
--- @return table|nil
function PF.Leveled(key)
    local p = NS.Store.Person(key)
    local list = p and own(p, p.levels) or {}
    local first, last = list[1], list[#list]
    if not first or last[2] <= first[2] then return nil end
    return { gained = last[2] - first[2], from = first[2], to = last[2], span = last[1] - first[1] }
end

-- ── you and them ─────────────────────────────────────────────────────────────────────────────

-- Whether a whisper is among `contacts`, not counting those before `from`.
local function whispered(contacts, from)
    for _, c in ipairs(contacts) do
        if c.kind == "whisper" and (not from or c.t >= from) then return true end
    end
    return false
end

--- Your history with `key` in short: { since, grouped, whispered }: when they were first known, how many groups, and
--- whether you have whispered, either way. Nil for someone never recorded.
--- @param key string
--- @return table|nil
function PF.History(key)
    local p = NS.Store.Person(key)
    if not p then return nil end
    local from = p.former and p.former.t or nil
    local out = { since = from or p.firstSeen, grouped = 0, whispered = whispered(NS.Store.Contacts(key), from) }
    for _, g in ipairs(p.groups or {}) do
        if not from or g.start >= from then out.grouped = out.grouped + 1 end
    end
    return (out.since or out.grouped > 0 or out.whispered) and out or nil
end

-- The instance you are in: its kind, map id and name; test mode has one of its own while you are in none.
local function placeNow()
    local kind, map = NS.Compat.InstanceKind()
    if kind then return kind, map, (NS.Compat.InstanceInfo()) end
    return NS.TestData.Place()
end

--- The bosses of the instance you are in that `key` has killed: { place, kind, killed, all }, `kind` "dungeon" or "raid". Nil outside one, in one whose
--- bosses the game does not count or whose statistics are not certain (defaults/Facts.lua), and when their kills were
--- never asked for.
--- @param key string
--- @return table|nil
function PF.Here(key)
    local kind, map, place = placeNow()
    local bosses = kind and map and config().places[map]
    local stats = bosses and NS.Store.Statistics(key)
    if not stats or (stats.rev or 0) < NS.Statistics.Config().bosses.since then return nil end
    if not place then return nil end
    local killed = 0
    for _, ids in ipairs(bosses) do
        local n = 0
        for _, id in ipairs(ids) do n = math.max(n, stats.values[id] or 0) end
        if n > 0 then killed = killed + 1 end
    end
    return { place = place, kind = kind, killed = killed, all = #bosses }
end
