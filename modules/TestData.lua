local _, NS = ...
-- modules/TestData.lua — NS.TestData, test mode's sample world (preview-mode; BW-TESTSIM): sample
-- people with their sightings, level-ups and guild moves, groups and contacts with you,
-- gear from an inspect, ratings, notes and tags, a recruit already contacted, guilds, saved searches with what
-- changed since their last run and recent searches, and a sample /who search on the Search tab.
--
-- WHAT IT SHOWS OFF. More guilds and zones than one menu lists, so the Guild and Zone filters open by
-- letter; a guild and a player with names as long as the game allows; a week with quiet and busy hours,
-- so the Insights heatmap shades; a few people last seen more than 30 days ago (TD.AWAY), whom the date filters leave out;
-- gear with an empty slot, a slot not loaded yet (TD.PENDING) and one
-- inspect from before slots were kept (TD.OLD_INSPECT); titles before and after a name, one too long for
-- the header, guild ranks, the talent split and PvP figures this client gives and on Retail a Mythic+
-- rating, statistics and boss kills; the bar that says what a scan did not read: one person of whom only the gear was
-- read (TD.PLAIN), one a rescan is offered for (TD.PENDING), one never inspected (TD.UNSEEN), and one read in full who
-- has next to nothing to show (TD.FRESH); every talent's
-- rank for the classes NS.SampleTalents knows, one of them inspected before ranks were kept (TD.SPLIT_ONLY);
-- one person with more groups and contacts than the interactions window shows at once, of every kind, more tags than a row
-- of the party summary holds, in every tone, and a long note (TD.REGULAR);
-- item levels in every rank, sample enchants on some, and a place you are said to be in (TD.HERE), so the cards show what
-- NS.PersonFacts knows, with one at the cap nobody inspected (TD.UNSEEN);
-- one known by a whisper alone (TD.Whisperer), next to last in the sample search; players rated
-- five, four and one star among many not rated, one of them marked Always keep (TD.KEPT), so the lock on their card has
-- more than one reason, the last group, larger than the party summary shows at once, with the role tags Better Who adds; and a stranger (TD.Stranger), the last row of the
-- sample search, whom the store has never seen, so their card is the short one.
--
-- THE SAME RENDER PATH. Nothing here draws. TestData.Build writes the sample world into a scratch
-- root through NS.Store's own API (Record, OpenGroup, AddContact, SetInspect, SetNote, SetKept...), with the
-- scratch attached for the length of the build; Enter lays that root over the real one
-- (NS.Store.Overlay) and lays the sample search over the runner's (NS.WhoRunner.Preview), so every tab,
-- the card and the popup read sample data exactly as they read real data. Exit takes both away and
-- the window reads the real history again.
--
-- NOTHING REAL IS TOUCHED. A note, a tag, Forget or a saved search made in test mode lands in the
-- scratch root and goes with it. What Better Who sees while test mode is on still lands in the real
-- history: the capture engine writes past the overlay (modules/Store.lua, THE OVERLAY). Test mode is
-- session-only, so nothing here is ever written to SavedVariables. A note not saved as the mode turns
-- on or off stays with the history it was typed over (NS.CardView.LeaveWorld, modules/Drafts.lua), and a card
-- left on a sample person closes with the sample world (NS.Card.CloseSamples).
--
-- THE PEOPLE are LibKa0s-Sim-1.0's (preview-mode, *Sample characters*, rule 6): the five
-- protagonists (NS.SampleCharacters) and the library's crowd (NS.SampleCrowd, seed 1), in this
-- client's identity shape. The player is the library's sample "you" (Sim.SampleYou) and the crowd's
-- next person past the ones seen their alt, so "Seen by" never names the real character; the two after
-- that are the stranger and the whisperer. Without the library there is no sample person and test mode shows an empty window
-- under its strip. Level, race, guild, zone and
-- sex are this file's data (rules 1 to 5): the guilds start Sample or Mock, the races are ones the
-- class can be on this client, and the zones are real places on both clients.
--
-- THE GEAR names real items only (preview-mode, *MUST NOT hand an invented game-content id*): old
-- items both clients still hold, so a Gear slot's item tooltip shows the item the row names. The
-- item levels are sample numbers per client. The talents are real trees by name (TREES on WoW Forever; on
-- Retail the client's own class and spec, and HERO's hero tree), their points sample numbers that add up to
-- what the person's level has; so are the PvP figures. The ranks are spent over the class's own nodes (modules/SampleTalents.lua), and the
-- statistics are the client's own ids (defaults/Statistics.lua, TD.BOSSES) with sample counts. There is no
-- loadout string: a made-up one would fail
-- to import.

NS.TestData = NS.TestData or {}
local TD = NS.TestData
local L = NS.L

local DAY, HOUR = 86400, 3600

TD.CROWD = 60          -- crowd people besides the five (the library's seed-1 crowd)
TD.SEED = 1
TD.SEARCH_ROWS = 24    -- people the sample /who search found, the stranger besides
TD.PENDING = 5         -- the person whose last inspect still waits for an item (TD.PENDING_SLOT), said to be in range
TD.PENDING_SLOT = 15
TD.OLD_INSPECT = 10    -- the person inspected before the slots were kept: links and no states, and no figures
TD.UNSEEN = 6          -- the person at the cap nobody inspected
TD.PLAIN = 4           -- the person of whom an inspect read the gear alone: no title, rank, talents, PvP figures or statistics
TD.FRESH = 35          -- a low-level person read in full: no talent point, no profession, no boss and no PvP yet
TD.FRESH_FIGURES = { [98] = 21, [1197] = 164 }   -- all their statistics: the quests and the kills
TD.SPLIT_ONLY = 2      -- a person whose talent split is known and no talent of it; their statistics are older, from before the window's own sections
TD.KEPT = 2            -- the person marked Always keep, who was in groups too
TD.AWAY = { [26] = 40, [32] = 65, [38] = 50 }   -- { [person] = days }, how much longer ago than the others these were seen
TD.REGULAR = 3         -- the person with the most groups and contacts

-- The guilds (rule 1: obviously fictional, Sample or Mock). "" is a known "no guild".
TD.GUILDS = { "Sample Company", "Mock Brigade", "Sample Wardens", "" }
-- The long one (24 letters, the most a guild's name can have), the first person's, whose own name is long.
TD.LONG_GUILD = "Sample Keepers of Embers"
-- One guild each for the people from SMALL_FROM on, so the Guild menu opens by letter.
TD.SMALL_GUILDS = {
    "Mock Anvil", "Mock Banner", "Mock Caravan", "Mock Dawn", "Mock Ember Guard", "Mock Falcons", "Mock Garrison",
    "Mock Harvest", "Mock Lanterns", "Mock Moonlight", "Mock Regiment", "Mock Voyage",
    "Sample Armada", "Sample Bastion", "Sample Circle", "Sample Delvers", "Sample Expedition", "Sample Foundry",
    "Sample Gale", "Sample Hearth", "Sample Order", "Sample Pilgrims", "Sample Rangers", "Sample Tide",
}
TD.SMALL_FROM = 34

-- Real places on both clients: { zone, sub-zone }. The first is the "online now" zone of the search; the
-- first BUSY_ZONES are where most people are seen.
TD.ZONES = {
    { "Stormwind City", "Trade District" }, { "Ironforge", "The Commons" }, { "Elwynn Forest", "Goldshire" },
    { "Westfall", "Sentinel Hill" }, { "Duskwood", "Darkshire" }, { "Orgrimmar", "Valley of Strength" },
    { "Ashenvale", "Astranaar" }, { "Burning Steppes", "Morgan's Vigil" }, { "Desolace", "Nijel's Point" },
    { "Dun Morogh", "Kharanos" }, { "Durotar", "Razor Hill" }, { "Eastern Plaguelands", "Light's Hope Chapel" },
    { "Felwood", "Talonbranch Glade" }, { "Feralas", "Camp Mojache" }, { "Loch Modan", "Thelsamar" },
    { "Mulgore", "Bloodhoof Village" }, { "Redridge Mountains", "Lakeshire" }, { "Swamp of Sorrows", "Stonard" },
    { "Tanaris", "Gadgetzan" }, { "The Hinterlands", "Aerie Peak" }, { "Thunder Bluff" },
    { "Tirisfal Glades", "Brill" }, { "Un'Goro Crater", "Fire Plume Ridge" }, { "Wetlands", "Menethil Harbor" },
    { "Winterspring", "Everlook" },
}
TD.BUSY_ZONES = 6
TD.DUNGEON = "The Deadmines"
TD.DUNGEON_SUB = "Ironclad Cove"
TD.DUNGEON_MAP = 36     -- its map, the same on both clients
TD.OWN_ILVL = { retail = 240, forever = 58 }   -- what you wear yourself in a simulation, for the lines that compare with you
TD.OTHER_DUNGEON = "Stratholme"
-- The place test mode says you are in while you are in none, so the cards' line about its bosses shows: { name, map, kind }.
TD.HERE = { retail = { "March on Quel'Danas", 2913, "raid" }, forever = { "Blackrock Spire", 229, "dungeon" } }
TD.DIFFICULTY = "Normal"
TD.RAID = "Barrow Deeps"  -- WoW Forever's 10-player raid (defaults/Statistics.lua), where the party summary's sample group was
TD.RAID_LAST = 10         -- its members: person 2 to this one
TD.PARTY_SECS = 72 * 60   -- how long they were together

-- The hours (local) people are seen at: mostly evenings, a few by day, none in the small hours.
TD.HOURS = { 20, 21, 20, 19, 13, 20, 21, 22, 18, 20, 9, 19, 21, 16, 20, 23, 12, 21, 19 }

-- A race each class can be on its client (English, as /who prints it on enUS).
local RACE = {
    WARRIOR = "Human", PALADIN = "Dwarf", HUNTER = "Night Elf", ROGUE = "Human", PRIEST = "Dwarf",
    SHAMAN = "Dwarf", MAGE = "Gnome", WARLOCK = "Gnome", DRUID = "Night Elf",
    DEATHKNIGHT = "Human", MONK = "Pandaren", DEMONHUNTER = "Night Elf", EVOKER = "Dracthyr",
}

-- Real items on both clients: { slot, itemID, name, quality }. Only these ids reach a link.
TD.GEAR = {
    { 1, 12640, "Lionheart Helm", 4 }, { 2, 18404, "Onyxia Tooth Pendant", 4 },
    { 3, 12927, "Truestrike Shoulders", 3 }, { 5, 14637, "Cadaverous Armor", 3 },
    { 6, 19137, "Onslaught Girdle", 4 }, { 7, 15062, "Devilsaur Leggings", 3 },
    { 10, 15063, "Devilsaur Gauntlets", 3 }, { 13, 11815, "Hand of Justice", 3 },
    { 14, 13965, "Blackhand's Breadth", 3 }, { 16, 19019, "Thunderfury, Blessed Blade of the Windseeker", 5 },
}
-- What some of them have enchanted: the client's own enchant ids (SpellEffect 53, 2026-12-27): Greater Stats, Crusader, and on
-- the legs WoW Forever's Rugged Armor Kit and Retail's Forest Hunter's.
TD.ENCHANTS = { retail = { [5] = 1891, [7] = 8159, [16] = 1900 }, forever = { [5] = 1891, [7] = 8490, [16] = 1900 } }
-- What people wear and do (docs/schema.md: a title is a pattern, %s the name). The first person's title is
-- too long for the header, over the long guild name.
TD.TITLES = { [1] = "%s, Defender of a Shattered World", [2] = "Sergeant %s", [3] = "%s the Explorer", [5] = "Knight %s" }
TD.CROWD_TITLES = { [0] = "Private %s", [2] = "%s the Patient", [3] = "Corporal %s" }   -- by i % 5; the rest wear none
TD.RANKS = { "Officer", "Veteran", "Member", "Initiate" }

-- WoW Forever's three trees of each class in the client's order: { name, icon }.
local TREES = {
    WARRIOR = { { "Arms", "Ability_Rogue_Eviscerate" }, { "Fury", "Ability_Warrior_InnerRage" }, { "Protection", "INV_Shield_06" } },
    PALADIN = { { "Holy", "Spell_Holy_HolyBolt" }, { "Protection", "Spell_Holy_DevotionAura" }, { "Retribution", "Spell_Holy_AuraOfLight" } },
    HUNTER = { { "Beast Mastery", "Ability_Hunter_BeastTaming" }, { "Marksmanship", "Ability_Marksmanship" }, { "Survival", "Ability_Hunter_SwiftStrike" } },
    ROGUE = { { "Assassination", "Ability_Rogue_Eviscerate" }, { "Combat", "Ability_BackStab" }, { "Subtlety", "Ability_Stealth" } },
    PRIEST = { { "Discipline", "Spell_Holy_WordFortitude" }, { "Holy", "Spell_Holy_HolyBolt" }, { "Shadow", "Spell_Shadow_ShadowWordPain" } },
    SHAMAN = { { "Elemental", "Spell_Nature_Lightning" }, { "Enhancement", "Spell_Nature_LightningShield" }, { "Restoration", "Spell_Nature_MagicImmunity" } },
    MAGE = { { "Arcane", "Spell_Holy_MagicalSentry" }, { "Fire", "Spell_Fire_FireBolt02" }, { "Frost", "Spell_Frost_FrostBolt02" } },
    WARLOCK = { { "Affliction", "Spell_Shadow_DeathCoil" }, { "Demonology", "Spell_Shadow_Metamorphosis" }, { "Destruction", "Spell_Shadow_RainOfFire" } },
    DRUID = { { "Balance", "Spell_Nature_StarFall" }, { "Feral", "Ability_Racial_BearForm" }, { "Restoration", "Spell_Nature_HealingTouch" } },
}
-- One hero tree each Retail specialization can take, by its id.
local HERO = {
    [71] = "Colossus", [72] = "Slayer", [73] = "Mountain Thane", [65] = "Herald of the Sun", [66] = "Lightsmith",
    [70] = "Templar", [253] = "Pack Leader", [254] = "Sentinel", [255] = "Sentinel", [259] = "Deathstalker",
    [260] = "Trickster", [261] = "Deathstalker", [256] = "Voidweaver", [257] = "Archon", [258] = "Voidweaver",
    [250] = "Deathbringer", [251] = "Rider of the Apocalypse", [252] = "San'layn", [262] = "Stormbringer",
    [263] = "Stormbringer", [264] = "Farseer", [62] = "Sunfury", [63] = "Sunfury", [64] = "Frostfire",
    [265] = "Hellcaller", [266] = "Diabolist", [267] = "Diabolist", [268] = "Shado-Pan", [269] = "Shado-Pan",
    [270] = "Conduit of the Celestials", [102] = "Elune's Chosen", [103] = "Druid of the Claw",
    [104] = "Druid of the Claw", [105] = "Wildstalker", [577] = "Aldrachi Reaver", [581] = "Aldrachi Reaver",
    [1467] = "Scalecommander", [1468] = "Chronowarden", [1473] = "Chronowarden",
}
TD.POINTS = { class = 34, spec = 34, hero = 13, heroFrom = 71 }   -- Retail's at the cap, and the level hero talents start

-- Boss statistics of each client (defaults/Statistics.lua's `bosses`), some of every kind: real ids. WoW Forever's
-- two for Baron Rivendare (1097, 15031) are one line.
TD.BOSSES = {
    -- RETAIL, DEAD CODE (#11)
    retail = { 41293, 41294, 41295, 61215, 61273, 61277, 61281, 61285, 61289, 61293, 61297, 61301, 61475, 61650, 61656 },
    forever = { 1092, 1093, 1094, 1095, 1096, 1097, 1098, 6137, 6140, 6142, 6143, 6144, 6786, 15028, 15030, 15031, 63570,
        63580, 63581 },
}
-- A sample figure of each statistic at the cap, by its id (defaults/Statistics.lua; money in copper). A pair's
-- first is the won ones.
local FIGURE = {
    [328] = 48127312, [98] = 1204, [1197] = 41873, [107] = 31770, [588] = 289, [840] = 41, [839] = 77,
    [319] = 12, [320] = 9, [932] = 164, [933] = 58, [934] = 23, [64184] = 31,
    [377] = 3, [378] = 8, [529] = 14, [931] = 26, [1466] = 3, [926] = 3, [927] = 6, [342] = 23, [341] = 11, [336] = 1,
    [339] = 5, [338] = 9, [105] = 17, [52] = 30, [395] = 26, [586] = 8, [51] = 12, [55] = 24, [64348] = 61, [64349] = 27,
    [49] = 8, [53] = 15, [394] = 11, [393] = 5, [64176] = 4, [64179] = 8, [64352] = 5, [64350] = 16, [64351] = 3,
}
-- WoW Forever's battlegrounds, won and played: every other person has never been to the last one.
local GROUNDS = { { 105, 52 }, { 51, 55 }, { 49, 53 }, { 64176, 64179, 64352, 64350, 64351 } }
-- The skills one person has: two crafts, then the three anyone can learn.
local CRAFTS = { 1527, 1532, 1535, 1544, 1538, 1539, 1536, 1537, 1541, 1542 }
local SECONDARY = { 1524, 281, 1519 }

local QUALITY_HEX = { [3] = "ff0070dd", [4] = "ffa335ee", [5] = "ffff8000" }
-- A sample item level per client: a base, plus one per slot worn.
TD.ILVL = { retail = 236, forever = 58 }
local ILVL = TD.ILVL

--- The item link for one TD.GEAR row (a real item id, so its tooltip is that item).
--- @param row table
--- @param enchant number|nil a real enchant's id
--- @return string
function TD.Link(row, enchant)
    return ("|c%s|Hitem:%d:%s:::::::::::|h[%s]|h|r"):format(QUALITY_HEX[row[4]] or "ffffffff", row[2], enchant or "", row[3])
end

local function client() return NS.SAMPLE_CLIENT or "retail" end

local function lib()
    return LibStub and LibStub("LibKa0s-Sim-1.0", true)
end

-- Person `n` of the library's crowd past the seen ones: the alt, the stranger, the whisperer, as TD.People's rows
-- are. Nil without the library. The crowd's copy is taken once: test mode asks for them five times a start.
local spare = {}
local function past(n)
    if spare.of ~= client() then spare = { of = client(), crowd = NS.SampleCrowd(TD.CROWD + 3, TD.SEED) } end
    local p = spare.crowd[TD.CROWD + n]
    if not p then return nil end
    p.i, p.level, p.race, p.guild, p.sex = TD.CROWD + n, NS.Compat.MaxLevel(), RACE[p.classFile] or "Human", "", 2
    return p
end

--- The sample player ("you") and their alt, as "seen by" names, with the alt's class
--- token: { you, alt, altClass }, or {} without the library.
--- @return table
function TD.Seers()
    local Sim = lib()
    if not (Sim and type(Sim.SampleYou) == "function") then return {} end
    local you = Sim.SampleYou(client())
    -- the alt is the crowd's next person past the ones seen, so it is never one of them
    local alt = past(1)
    return { you = you.fullName, alt = alt and alt.fullName or you.fullName,
        altClass = alt and alt.classFile or nil }
end

--- The person no one has met. Nil without the library.
--- @return table|nil
function TD.Stranger() return past(2) end

--- The person who has whispered and was never seen. Nil without the library.
--- @return table|nil
function TD.Whisperer() return past(3) end

-- Person `i`'s guild: the long name for the first, one of the four shared answers (no guild is one),
-- and from SMALL_FROM on a small guild of their own for everyone who is not guildless.
local function guildOf(i)
    if i == 1 then return TD.LONG_GUILD end
    local shared = TD.GUILDS[(i - 1) % #TD.GUILDS + 1]
    if i < TD.SMALL_FROM or shared == "" then return shared end
    return TD.SMALL_GUILDS[(i - TD.SMALL_FROM) % #TD.SMALL_GUILDS + 1]
end

-- What `p` shows any player who sees them: the title, the guild rank, the faction and Retail's rating.
-- All are of the player's own side: the other one is never recorded (modules/Capture.lua).
local function dress(p, faction)
    p.faction = faction
    if p.i == TD.PLAIN then return end
    if p.i <= 5 then p.title = TD.TITLES[p.i] else p.title = TD.CROWD_TITLES[p.i % 5] end
    if p.guild ~= "" then p.guildRank = TD.RANKS[p.i % #TD.RANKS + 1] end
    if client() == "retail" and p.level == NS.Compat.MaxLevel() then p.mplus = 1200 + p.i * 97 % 1900 end
end

-- WoW Forever: a point a level from the tenth, most in the person's own tree and the rest in the next.
local function foreverTrees(p)
    local out, spent = {}, math.max(0, p.level - 9)
    local main = math.min(spent, 30 + p.i % 6)
    for n, tree in ipairs(TREES[p.classFile] or {}) do
        out[n] = { name = tree[1], icon = "Interface\\Icons\\" .. tree[2], points = 0 }
    end
    local own = out[p.tree or 1]
    if not own or spent == 0 then return nil end
    own.points = main
    out[(p.tree or 1) % #out + 1].points = spent - main
    return out
end

-- RETAIL, DEAD CODE (#11): the function below.
local function retailTrees(p)
    local C, P = NS.Compat, TD.POINTS
    local grown = math.min(1, math.max(0, (p.level - 9) / (C.MaxLevel() - 9)))
    if grown == 0 then return nil end
    local out = {
        { name = C.ClassName(p.classFile), points = math.ceil(P.class * grown) },
        { name = C.SpecName(p.specID) or p.spec, icon = C.SpecIcon(p.specID), points = math.ceil(P.spec * grown) },
    }
    if p.level >= P.heroFrom and HERO[p.specID] then out[3] = { name = HERO[p.specID], points = P.hero } end
    return out
end

-- RETAIL, DEAD CODE (#11): the function below.
-- Retail's rated brackets for every other person, not the same ones for each.
local function ratings(p)
    if p.i % 2 == 0 then return nil end
    return { v2 = 1400 + p.i * 31 % 900, v3 = p.i == 1 and 1688 or nil, rbg = p.i == 1 and 1520 or nil,
        shuffle = p.i % 3 == 0 and 1750 or nil, blitz = p.i % 5 == 0 and 1610 or nil }
end

-- Whether an inspect of `p` brought nothing but the gear.
local function bare(p) return p.i == TD.PLAIN or p.i == TD.OLD_INSPECT end

--- What an inspect of the sample person `p` answers besides the gear, as this client gives it: { trees, unspent, pvp },
--- the shapes of NS.Compat.InspectTrees (`unspent` with no point in any tree) and InspectPvP; empty for one it reads none of.
--- @param p table
--- @return table
function TD.Figures(p)
    if bare(p) then return {} end
    local retail = client() == "retail"
    local trees = (retail and retailTrees or foreverTrees)(p)
    return {
        trees = trees, unspent = trees == nil or nil,
        pvp = p.i == TD.FRESH and { kills = 0, honor = 0 } or { kills = p.i * 613 % 9000, honor = retail and 10 + p.i * 13 % 400 or p.i * 3 % 15,
            ratings = retail and ratings(p) or nil },
    }
end

-- `row`'s figures taken out of `out`.
local function forget(out, row)
    out[row.id] = nil
    if row.played or row.of then out[row.played or row.of] = nil end
    for _, c in ipairs(row.counts or {}) do out[c.id] = nil end
end

-- All battlegrounds, the four added up.
local function grounds(out, p)
    if p.i % 2 == 0 then
        for _, id in ipairs(GROUNDS[4]) do out[id] = nil end
    end
    out[840], out[839] = 0, 0
    for _, g in ipairs(GROUNDS) do
        out[840], out[839] = out[840] + (out[g[1]] or 0), out[839] + (out[g[2]] or 0)
    end
end

--- The statistics of the sample person `p`, { [id] = n } by this client's own ids, or nil for someone with none.
--- @param p table
--- @return table|nil
function TD.Statistics(p)
    if bare(p) then return nil end
    if p.i == TD.FRESH then return TD.FRESH_FIGURES end
    local config = NS.Statistics.Config()
    local out, share = {}, p.level / NS.Compat.MaxLevel() * (60 + p.i * 17 % 70) / 100
    for _, id in ipairs(NS.Statistics.IDs(config)) do
        if FIGURE[id] then out[id] = math.floor(FIGURE[id] * share) end
    end
    for _, row in ipairs(config.rows) do
        -- the other side's factions, and what someone last read by an older version was never asked for
        if row.side and row.side ~= p.faction or row.since and p.i == TD.SPLIT_ONLY then forget(out, row) end
    end
    if out[52] then grounds(out, p) end
    local skill = math.min(300, p.level * 5)
    for n = 0, 1 do out[CRAFTS[(p.i + n * 3) % #CRAFTS + 1]] = skill end
    for n, id in ipairs(SECONDARY) do out[id] = math.floor(skill / n) end
    for n, id in ipairs(TD.BOSSES[client()]) do
        out[id] = math.floor((p.i * 7 + n * 7) % 24 * share)
    end
    return out
end

-- What an inspect of `p` brought, worked out once a session, since it is the same at every start and the store
-- copies what it keeps: { trees, pvp, stats, ranks, key, layout }. `ranks` is the split's, packed, `key` and
-- `layout` their class's; all three nil for a class with no set.
local inspected = {}

local function inspectOf(p)
    local id = ("%s:%d:%d"):format(client(), p.i, p.level)
    if inspected[id] then return inspected[id] end
    local out = TD.Figures(p)
    out.stats = TD.Statistics(p)
    local key, set
    if out.trees and p.i ~= TD.SPLIT_ONLY then key, set = NS.SampleTalents.Set(p.classFile, p.specID) end
    if key then
        out.key, out.layout = key, NS.SampleTalents.Layout(set, out.trees)
        out.ranks = NS.SampleTalents.Pack(set, NS.SampleTalents.Ranks(set, out.trees))
    end
    inspected[id] = out
    return out
end

-- Keep the layout of `got`, unless one with as many trees is there (someone below the hero talents has two).
local function keepLayout(Store, got)
    if not got.layout then return end
    local known = Store.TalentLayout(got.key, true)
    if not known or #known.trees < #got.layout.trees then Store.SetTalentLayout(got.key, got.layout) end
end

--- The sample people in order: the five protagonists, then `crowd` of the library's crowd (default
--- TD.CROWD), each a copy of the library's row plus this file's level, race, guild, sex, guid, title,
--- guild rank, faction, rating and `i`. The simulator's scenarios read the same people.
--- @param crowd number|nil
--- @return table[]
function TD.People(crowd)
    local out, maxLevel = {}, NS.Compat.MaxLevel()
    local faction = NS.Compat.UnitFaction("player") or "Alliance"
    local rows = NS.SampleCharacters()
    for _, p in ipairs(NS.SampleCrowd(crowd or TD.CROWD, TD.SEED)) do rows[#rows + 1] = p end
    for i, p in ipairs(rows) do
        p.i = i
        -- the five at the cap; the crowd spread over the levels, a third of it at the cap
        if i <= 5 or i % 3 == 0 then
            p.level = maxLevel
        else
            p.level = 1 + math.floor((i * 7) % maxLevel)
        end
        p.race = RACE[p.classFile] or "Human"
        p.guild = guildOf(i)
        p.sex = i % 2 == 0 and 3 or 2
        p.guid = ("Player-0-%08X"):format(i)
        dress(p, faction)
        out[#out + 1] = p
    end
    return out
end

--- A person as Store.Record's and Store.OpenGroup's `who` (Compat.UnitPlayer's shape: on WoW Forever
--- the whole name and no realm), with `over`'s fields on top.
--- @param p table
--- @param over table|nil
--- @return table
function TD.Who(p, over)
    local s = { name = p.name, realm = p.realm, guid = p.guid, level = p.level, guild = p.guild,
        race = p.race, class = p.classFile, sex = p.sex, title = p.title, guildRank = p.guildRank,
        faction = p.faction }
    if NS.Compat.RegionalNames() then s.name, s.realm = p.fullName, nil end
    for k, v in pairs(over or {}) do s[k] = v end
    return s
end
local who = TD.Who

local SOURCES = { "who", "nameplate", "target", "mouseover", "group", "who" }

-- A sighting as its source gives it: a /who row names no title, rank or faction, and only a target and a
-- group member are asked for their rating (modules/Capture.lua).
local function asSource(p, s)
    if s.source == "who" then
        s.title, s.guildRank, s.faction = nil, nil, nil
    elseif s.source == "target" or s.source == "group" then
        s.mplus = p.mplus
    end
    return s
end

-- The time of a sighting `days` before `now`, at one of the sample hours, `pick` choosing which. A day
-- or more back, so never in the future. `dates` keeps each day's date for the length of one build.
local function seenAt(now, days, pick, dates)
    local d = dates[days] or date("*t", now - days * DAY)
    dates[days] = d
    d.hour, d.min, d.sec, d.isdst = TD.HOURS[pick % #TD.HOURS + 1], pick * 7 % 60, 0, nil
    return time(d)
end

-- Where: every other sighting in a busy zone, the rest spread over all of them.
local function placeOf(p, j)
    if (p.i + j) % 2 == 0 then return TD.ZONES[(p.i + j) % TD.BUSY_ZONES + 1] end
    return TD.ZONES[(p.i * 3 + j) % #TD.ZONES + 1]
end

-- One person's sightings, oldest first: up to six over the last 30 days (longer ago for TD.AWAY's), a level-up on every fourth
-- person, a guild left on every seventh (the recruiting view's "left N d ago").
local function sightings(Store, p, now, seers, dates)
    local n, away = 1 + p.i % 6, TD.AWAY[p.i] or 0
    for j = n, 1, -1 do
        local zone = placeOf(p, j)
        local s = who(p, {
            zone = zone[1], subzone = zone[2], source = SOURCES[(p.i + j) % #SOURCES + 1],
            t = seenAt(now, away + (j - 1) * 4 + 1 + p.i % 4, p.i * 7 + j * 5, dates),
            by = (p.i + j) % 5 == 0 and seers.alt or seers.you,
        })
        if j > 1 and p.i % 4 == 0 and p.level > 1 then s.level = p.level - 1 end
        if j > 1 and p.i % 7 == 0 then s.guild = "Mock Brigade" end
        Store.Record(asSource(p, s))
    end
    if p.i % 7 == 0 then
        -- the newest sighting shows them guildless, so the guild above is the one they left
        Store.Record(asSource(p, who(p, { guild = "", zone = TD.ZONES[1][1], subzone = TD.ZONES[1][2],
            source = "who", t = now - HOUR * 2, by = seers.you })))
    end
end

-- The groups with you, oldest first: who was in each (a person's `i`), and where. The one with
-- no `sub` is from before places were kept.
local RUNS = {
    { days = 20, members = { 3 }, place = { zone = TD.ZONES[4][1], sub = TD.ZONES[4][2] } },
    { days = 16, members = { 3, 5 }, place = { zone = TD.ZONES[12][1], instance = TD.OTHER_DUNGEON } },
    { days = 9, members = { 2, 3, 4, 5, 6, 7 }, place = { zone = TD.ZONES[1][1], instance = TD.DUNGEON } },
    { days = 5, members = { 3, 4 }, place = { zone = TD.ZONES[1][1], instance = TD.DUNGEON, sub = TD.DUNGEON_SUB } },
    { days = 2, members = { 2, 3, 4, 5 }, place = { zone = TD.ZONES[1][1], instance = TD.DUNGEON, sub = TD.DUNGEON_SUB } },
    { days = TD.PARTY_SECS / DAY, secs = TD.PARTY_SECS, members = {}, place = { zone = TD.RAID, instance = TD.RAID } },   -- TD.PartyRun's
}
for i = 2, TD.RAID_LAST do table.insert(RUNS[#RUNS].members, i) end

local function groups(Store, people, now)
    for _, run in ipairs(RUNS) do
        local at = now - DAY * run.days
        for _, i in ipairs(run.members) do
            local place = { difficulty = run.place.instance and TD.DIFFICULTY or nil }
            for k, v in pairs(run.place) do place[k] = v end
            local key = Store.OpenGroup(who(people[i]), at, place)
            if key then
                Store.CloseGroup(key, at + (run.secs or 2400))
            end
        end
    end
end

-- The contacts with you, oldest first. TD.REGULAR's take turns, a day and a bit apart, the talks of two or three
-- whispers; every fourth has no sub-zone and one has no place.
local WAYS = { { "whisper", true, 3 }, { "invite", true }, { "whisper", false, 2 }, { "duel", false }, { "trade", true },
    { "invite", false }, { "duel", true }, { "trade", true, 2 } }
TD.CONTACTS = 18

local function contacts(Store, people, now)
    local function talk(p, t, way, place)
        for n = 1, way[3] or 1 do
            -- a talk goes both ways
            Store.AddContact(who(p), { t = t + 40 * (n - 1), kind = way[1], out = way[2] == (way[1] ~= "whisper" or n ~= 2),
                zone = place[1], sub = place[2] })
        end
    end
    for j = 1, TD.CONTACTS do
        local place = TD.ZONES[j % #TD.ZONES + 1]
        talk(people[TD.REGULAR], now - (TD.CONTACTS - j) * 26 * HOUR - 2 * HOUR, WAYS[(j - 1) % #WAYS + 1],
            j == 9 and {} or j % 4 == 0 and { place[1] } or place)
    end
    talk(people[5], now - 2 * DAY - 600, WAYS[2], TD.ZONES[1])
    talk(people[4], now - 3 * HOUR, WAYS[3], TD.ZONES[1])
    talk(TD.Whisperer(), now - 5 * HOUR, WAYS[3], TD.ZONES[2])
end

-- The rest at the cap but one were inspected in passing: the same `gear` ({ items, slots }) each, an item level of their own,
-- so a rank has enough to go by, and no statistics.
local function passed(Store, p, now, base, gear)
    if p.i == TD.UNSEEN or p.level < NS.Compat.MaxLevel() then return end
    Store.SetInspect(who(p), { t = now - DAY - HOUR * p.i, ilvl = base - 12 + p.i % 31, items = gear.items, slots = gear.slots,
        nearby = true })
end

-- What those in passing wear: all the sample gear, enchanted where there is a sample for it.
local function passingGear(enchants)
    local items, slots = {}, {}
    for _, slot in ipairs(NS.Inspect.GEAR_SLOTS) do slots[slot] = "empty" end
    for _, row in ipairs(TD.GEAR) do items[row[1]], slots[row[1]] = TD.Link(row, enchants[row[1]]), "item" end
    return { items = items, slots = slots }
end

-- What `p`, inspected for themselves, wears: the items, the slots' states and how many they wear.
local function worn(p, enchants)
    local items, slots, n = {}, {}, 6 + p.i % 5
    for _, slot in ipairs(NS.Inspect.GEAR_SLOTS) do slots[slot] = "empty" end
    for g = 1, n do
        local row = TD.GEAR[g]
        items[row[1]], slots[row[1]] = TD.Link(row, p.i % 2 == 1 and enchants[row[1]] or nil), "item"
    end
    if p.i == TD.PENDING then slots[TD.PENDING_SLOT] = "pending" end
    return items, p.i ~= TD.OLD_INSPECT and slots or nil, n
end

-- Gear and figures from an inspect on the five and every fifth of the crowd: what the sample gear leaves bare is
-- empty, one slot of one person is not loaded yet, and one inspect has no slot states at all.
local function gear(Store, people, now)
    local base, enchants = ILVL[client()] or ILVL.retail, TD.ENCHANTS[client()] or {}
    local passing = passingGear(enchants)
    for _, p in ipairs(people) do
        if p.i > 5 and p.i % 5 ~= 0 then
            passed(Store, p, now, base, passing)
        else
            local items, slots, n = worn(p, enchants)
            local t, got = now - HOUR * (p.i % 12 + 1), inspectOf(p)
            keepLayout(Store, got)
            Store.SetInspect(who(p, { mplus = p.mplus }), { t = t, ilvl = base + n, items = items, slots = slots,
                spec = p.specID, trees = got.trees, unspent = got.unspent, ranks = got.ranks, pvp = got.pvp })
            if got.stats then
                Store.SetStatistics(who(p), { t = p.i == TD.SPLIT_ONLY and t - 3 * DAY or t, values = got.stats,
                    rev = p.i == TD.SPLIT_ONLY and 2 or NS.STATISTICS_REV })
            end
        end
    end
end

local function notes(Store, people, now)
    local tank, healer, recruit = people[5], people[4], nil
    for _, p in ipairs(people) do
        if p.i > 5 and p.guild == "" then recruit = recruit or p end
    end
    local function key(p) return p and Store.Key(who(p).name, who(p).realm) end
    Store.SetNote(key(tank), L["Steady tank. Happy to run dungeons again."])
    Store.AddTag(key(tank), L["Friend"], "good")
    Store.SetRating(key(tank), 5)
    Store.SetRating(key(healer), 4)
    Store.SetRating(key(people[3]), 1)
    Store.AddTag(key(healer), L["Great healer"], "good")
    local regular = key(people[TD.REGULAR])
    Store.AddTag(regular, L["Stood in fire"], "caution")
    Store.AddTag(regular, L["Rolled on everything"], "bad")
    Store.AddTag(regular, L["Pulls before the tank"], "caution")
    Store.AddTag(regular, L["Always online"], "good")
    Store.SetNote(regular, L["Good damage and always up for one more run, but pulls before the tank is ready and rolls on everything that drops. Ask about loot before you start."])
    Store.SetKept(key(people[TD.KEPT]), true)
    for i = 2, TD.RAID_LAST do Store.AddRoleTag(key(people[i]), people[i].role) end   -- the last group's
    if recruit then
        Store.SetNote(key(recruit), L["Asked about joining. Whispered back."])
        Store.MarkContacted(key(recruit), now - DAY * 3)
    end
end

-- The saved searches: the five defaults, as every history has, and five more, so the start page's ten rows show:
-- one pinned, one reminded, one of several terms. Three have a last run, two of those with what changed; *My zone* last ran in another zone.
local function saved(people, now, maxLevel)
    local S = NS.Saved
    if not (S and S.Create) then return end
    local function k(p) return NS.Store.Key(who(p).name, who(p).realm) end
    S.AddDefaults(NS.Store.SavedSearches())
    local zone = S.List()[2]
    zone.lastRun, zone.found, zone.queries, zone.last = now - HOUR * 2, 21, 1, { [k(people[4])] = people[4].level }
    zone.ran = ('z-"%s"'):format(TD.ZONES[#TD.ZONES][1])
    local mage = NS.Compat.ClassName("MAGE") or "Mage"
    local a = S.Create(L["Mages at the cap"], ('c-"%s" %d'):format(mage, maxLevel))
    local b = S.Create(L["Guild check"], ('g-"%s"'):format(TD.GUILDS[1]))
    S.Create(L["Recruits"], ("%d-%d"):format(math.max(1, maxLevel - 10), maxLevel), { noGuild = true })
    S.Create(L["Rival guild"], ('g-"%s"'):format(TD.GUILDS[2]))
    local priest = NS.Compat.ClassName("PRIEST") or "Priest"
    S.Create(L["Healers near you"], { ('c-"%s" $mylevel-3$-$mylevel+3$'):format(priest),
        ('c-"%s" $mylevel-3$-$mylevel+3$'):format(NS.Compat.ClassName("DRUID") or "Druid") })
    if a then
        a.lastRun, a.found, a.queries = now - HOUR * 5, 6, 1
        a.last = { [k(people[3])] = maxLevel }
        a.delta = { new = { k(people[3]) }, gone = {}, ups = {} }
        S.SetOption(a.id, "pin", true)
    end
    if b then
        b.lastRun, b.found, b.queries = now - DAY, 9, 1
        -- Sample Company's people: four new, one gone, one a level up
        b.last = { [k(people[5])] = maxLevel, [k(people[29])] = people[29].level }
        b.delta = { new = { k(people[9]), k(people[13]), k(people[17]), k(people[33]) }, gone = { k(people[25]) },
            ups = { { key = k(people[29]), from = people[29].level - 1, to = people[29].level } } }
        S.SetOption(b.id, "remind", true)
    end
    -- each with how many it found; the third was stopped at the cap
    local function recent(text, t, found, partial)
        S.NoteRecent(text, t)
        local r = S.Recent()[1]
        r.found, r.partial = found, partial
    end
    recent(('g-"%s"'):format(TD.LONG_GUILD), now - DAY * 2, 1)
    recent(('%d c-"%s"%s%d c-"%s"'):format(maxLevel, priest, S.SEP, maxLevel, mage), now - HOUR * 7, 17)
    recent(('z-"%s"'):format(TD.ZONES[4][1]), now - HOUR, 50, true)
    recent(('c-"%s" 40-45'):format(mage), now - 1200, 3)
end

--- The sample /who search: rows in Runner.Results' shape (the people in the search's zone, online
--- now, then the whisperer and the stranger), and its text.
--- @param people table[]
--- @return table[] rows, string text
function TD.SearchRows(people)
    local rows, zone, found = {}, TD.ZONES[1][1], {}
    for i = 1, math.min(#people, TD.SEARCH_ROWS) do found[i] = people[i] end
    found[#found + 1] = TD.Whisperer()
    found[#found + 1] = TD.Stranger()
    for _, p in ipairs(found) do
        local w = who(p)
        local guild = p.i % 7 == 0 and "" or p.guild
        rows[#rows + 1] = { key = NS.Store.Key(w.name, w.realm), name = w.name, realm = w.realm,
            fullName = p.fullName, guild = guild, level = p.level, race = p.race,
            class = NS.Compat.ClassName(p.classFile), classToken = p.classFile, zone = zone, sex = p.sex }
    end
    return rows, ("1-%d"):format(NS.Compat.MaxLevel())
end

--- The part of the sample search shown as unanswered, in words: the widest run of levels nobody in `rows` has.
--- @param rows table[]
--- @return string
function TD.SearchMissing(rows)
    local has, cap = {}, NS.Compat.MaxLevel()
    for _, r in ipairs(rows) do has[r.level] = true end
    local lo, hi, from = 1, 1, nil
    for lv = 1, cap do
        if has[lv] then from = nil else from = from or lv end
        if from and lv - from > hi - lo then lo, hi = from, lv end
    end
    return NS.WhoQuery.PartWords({ { minLevel = lo, maxLevel = hi } }, true)
end

local building = false   -- the sample world is being made, so its notes and stars are nobody's doing

--- Whether the sample world is being made now (the debug trace says nothing of what it is made of).
--- @return boolean
function TD.IsBuilding() return building end

--- Build the sample world into a fresh scratch root stamped from `now`, and answer it. The real
--- root is attached again before this returns.
--- @param now number|nil
--- @return table root, table[] people
function TD.Build(now)
    now = now or time()
    local Store, scratch = NS.Store, {}
    local before = Store.Attach(scratch)
    local was = Store.Overlay(nil)
    building = true
    local ok, err = pcall(function()
        local people, seers, dates = TD.People(), TD.Seers(), {}
        -- the sample "you" is of the player's own class, as the library's SampleYouAs has it
        Store.SetCharClass(seers.you, NS.Compat.PlayerClass())
        Store.SetCharClass(seers.alt, seers.altClass)
        for _, p in ipairs(people) do sightings(Store, p, now, seers, dates) end
        groups(Store, people, now)
        contacts(Store, people, now)
        gear(Store, people, now)
        notes(Store, people, now)
        saved(people, now, NS.Compat.MaxLevel())
        TD.__people = people
    end)
    building = false
    Store.Overlay(was)
    Store.Attach(before)
    if not ok then error(err, 0) end
    return scratch, TD.__people
end

local shown      -- the scratch root laid over the store while test mode is on
local overlaid   -- the overlay that was there before (nil in play)
local sampleKeys -- { [key] = true }: the people Enter built, the stranger too (a note on a real player adds one to `shown`)

--- Whether the sample world is laid over the store now.
--- @return boolean
function TD.IsShown() return shown ~= nil end

--- The sample root while it is shown, else nil (the suites).
--- @return table|nil
function TD.Root() return shown end

--- Whether `key` is a sample person of the world shown now, and so not a player any action can reach:
--- prints one line and answers true for one (the card's Whisper, Invite, Add friend and Ignore, the
--- recruiting view's Whisper and Guild invite refuse on it). A real person seen while test mode is on
--- is not one.
--- @param key string|nil
--- @return boolean
function TD.Refused(key)
    if not (shown and type(key) == "string" and sampleKeys[key]) then return false end
    NS.Print(L["Test mode: a sample player is not real, so nothing was sent."])
    return true
end

--- Whether test mode says that the sample person `key` is close enough to be inspected (TD.PENDING is, so the bar on
--- their card has its Rescan); nil for anyone who is no sample.
--- @param key string|nil
--- @return boolean|nil
function TD.IsNear(key)
    if not (shown and key and sampleKeys[key]) then return nil end
    local w = who(TD.__people[TD.PENDING])
    return NS.Store.Key(w.name, w.realm) == key
end

--- Where test mode says you are (TD.HERE): the kind, the map id and the name. Nil while it is off.
--- @return string|nil, number|nil, string|nil
function TD.Place()
    local at = shown and TD.HERE[client()]
    if not at then return nil end
    return at[3], at[2], at[1]
end

--- The sample group the party summary shows in test mode (NS.PartyRun.Last's shape): the nine of the raid
--- just done, more than it has rows for. Nil without the sample world.
--- @return table|nil
function TD.PartyRun()
    if not shown then return nil end
    local now, members = NS.PartyRun.now(), {}
    local start = now - TD.PARTY_SECS
    for i = 2, TD.RAID_LAST do
        local w = who(TD.__people[i])
        members[#members + 1] = { key = NS.Store.Key(w.name, w.realm), joined = start, role = TD.__people[i].role }
    end
    return { start = start, stop = now, kind = "raid", place = TD.RAID, members = members }
end

--- Lay the sample world over the store and the sample search over the runner (test mode turning on).
function TD.Enter()
    if shown then return end
    NS.CardView.LeaveWorld()
    local root, people = TD.Build(time())
    shown, sampleKeys = root, {}
    for key in pairs(root.people) do sampleKeys[key] = true end
    local rows, text = TD.SearchRows(people)
    for _, row in ipairs(rows) do sampleKeys[row.key] = true end   -- the stranger is in no list of the store's
    overlaid = NS.Store.Overlay(root)
    NS.WhoRunner.Preview(rows, text, TD.SearchMissing(rows))
    NS.Store.Changed(nil)
    NS.Debug("Test", "sample world shown: %d people", #people)
end

--- Take the sample world and the sample search away (test mode ending: its switch, combat, the
--- stand-down). The window reads the real history again.
function TD.Exit()
    if not shown then return end
    NS.CardView.LeaveWorld(true)
    shown = nil
    NS.Store.Overlay(overlaid)
    overlaid = nil
    NS.WhoRunner.Preview(nil)
    NS.Card.CloseSamples(function(key) return sampleKeys[key] == true end)
    NS.Store.Changed(nil)
    NS.Debug("Test", "sample world taken away")
end
