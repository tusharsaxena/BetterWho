local _, NS = ...
-- defaults/Statistics.lua: which of another player's statistics are read after an inspect, per client
-- (clients-§5). Data: modules/InspectStats.lua reads the ids, modules/Statistics.lua draws the rows.
--
-- `rows`, in the order they are shown: { id, section, label }, `section` one of character, combat, pvp, instances,
-- primary, secondary (the professions, whose figure is the highest skill ever reached), or one of the statistics
-- window's own (SHEET below). `money` marks an amount in copper. A row is a pair when it names a second statistic: `id`
-- counts the won ones, `played` all of them, or `lost` the others.
--
-- SHEET. WoW Forever's reputation, gear, collection, duels and battlegrounds are drawn by the statistics window alone
-- (NS.Statistics.Sheet), never by a card. Such a row can have `of`, the statistic its figure is a part of; `side`, the
-- faction it is for (both sides' are read, the player's own is drawn); `counts`, what else a battleground counted, each
-- { id, one, many }; and `card`, the label the cards' PvP section has for it. `since` is the NS.STATISTICS_REV that
-- first read it, none for the first list's: a read older than that says nothing of it, where a later one without a
-- figure is a 0. `bosses.since` is the same for the boss kills. Retail's own set is issue #7.
--
-- `bosses` are the statistics that count one boss's kills each. `kinds` sorts their ids: dungeon, raid10, raid20,
-- raid40, or raid where the size is not one alone. With a `category` the client lists them at run time (Retail: this
-- expansion's alone), `kinds` has them as { first, last }, and an id in no kind is a boss added since. Without one
-- `kinds` is the whole list, a { level, ids... } for each place, `first` on one that goes over the others of its level.
-- That is WoW Forever's: a boss's statistic can carry the client's hidden mark (GetStatistic's second answer), likely
-- until one's own character has the kill (not proven), so the client's list is not one to go by. Asked for by id it
-- answers for another player all the same (the owner, 1095, 2026-12-26).
--
-- `sections`, the statistics window's lists of boss kills in order: the `kind` ("other": the ids in no kind) and its
-- `label`. One with no kill is left out unless `always`.
--
-- `pve`, the rows of the cards' PvE section: `kills`, the kind whose boss kills it adds up, under `label`, 0 too with
-- `always`; `entered`, the statistic (one of `rows`) of the ways in, named by a hover, or the row itself without
-- `kills`; `note`, what a hover says of what is counted.
--
-- `ranks`, a profession's ranks as { the highest skill of it, name }, the last one's the highest there is. The
-- statistic is a number alone, so a rank is told by it: 150 reads Journeyman, though one who has trained Expert may
-- stand at 150 too. Retail has none: its skills go by expansion, with no one highest.
--
-- `line`, a profession's skill line. One's own statistic does not move with the skill until the next login (the owner,
-- WoW Forever, 2026-12-31: Fishing 290, the statistic 265), so modules/Self.lua takes the skill list's rank over it.
--
-- `adds`, { [id] = other }: a statistic that the client answers with another one's figure added to it, so the other is
-- taken off before anything is stored (NS.Statistics.Untangle). WoW Forever's First Aid has the Alchemy in it
-- (BetterWho#13: of 483 players read, the 76 over the 300 there is were all alchemists, up to 600 at Alchemy 300).
--
-- NS.STATISTICS_REV: raise it when a client gets ids it did not have, and everyone read before is read once more
-- at their next chance (modules/InspectStats.lua). 2 brought the boss kills, 3 WoW Forever's own sections.
--
-- Every id was checked against each client's own Achievement table (Retail 12.1.7, WoW Forever 1.60.1.71619,
-- 2026-12-26). WoW Forever's 934 counts 20-player raids, Retail's 25-player ones; Forever has no 1540, and three
-- raids alone have a kill statistic. Their sizes are from its Difficulty and MapDifficulty, and a place's level is the
-- lowest of its map's normal difficulty (MapDifficulty and ContentTuning of the same build). It has two for Baron Rivendare with the same title: 1097 is
-- on Stratholme's own map, 15031 on Blackrock Spire's, where 15030 (Scholomance) is too, so the map is a slip and not
-- another place. modules/Statistics.lua makes one row of the two.

local L = NS.L

local function row(id, section, label, more)
    local r = more or {}
    r.id, r.section, r.label = id, section, label
    return r
end

-- Each profession's icon, the client's own (SkillLine's SpellIconFileID, Retail 12.1.7.71586 and WoW Forever
-- 1.60.1.71619, 2026-12-27), by its statistic. WoW Forever has no Inscription and no Jewelcrafting.
local ICONS = {
    -- RETAIL, DEAD CODE (#11)
    retail = { [1527] = 4620669, [1532] = 4620670, [1535] = 4620672, [1544] = 4620673, [1538] = 4620675, [1539] = 4620676,
        [1540] = 4620677, [1536] = 4620678, [1537] = 4620679, [1541] = 4620680, [1542] = 4620681, [1524] = 4620671,
        [281] = 135966, [1519] = 4620674 },
    forever = { [1527] = 136240, [1532] = 136241, [1535] = 136244, [1544] = 136243, [1538] = 136246, [1536] = 136247,
        [1537] = 136248, [1541] = 134366, [1542] = 136249, [1524] = 133971, [281] = 135966, [1519] = 136245 },
}

-- Each profession's skill line (SkillLine), by its statistic.
local LINES = { [1527] = 171, [1532] = 164, [1535] = 333, [1544] = 202, [1538] = 182, [1539] = 773, [1540] = 755,
    [1536] = 165, [1537] = 186, [1541] = 393, [1542] = 197, [1524] = 185, [281] = 129, [1519] = 356 }

-- `fights` are the battlegrounds' and the duels' rows.
local function build(fights, raids, crafts, icons)
    local rows = {
        row(328, "character", L["Total gold acquired"], { money = true }),
        row(98, "character", L["Quests completed"]),
        row(1197, "combat", L["Total kills"]),
        row(107, "combat", L["Creatures killed"]),
        row(588, "pvp", L["Honorable kills"]),
    }
    for _, r in ipairs(fights) do rows[#rows + 1] = r end
    rows[#rows + 1] = row(932, "instances", L["5-player dungeons entered"])
    for _, r in ipairs(raids) do rows[#rows + 1] = r end
    for _, r in ipairs({
        row(1527, "primary", L["Alchemy"]), row(1532, "primary", L["Blacksmithing"]),
        row(1535, "primary", L["Enchanting"]), row(1544, "primary", L["Engineering"]),
        row(1538, "primary", L["Herbalism"]), row(1539, "primary", L["Inscription"]),
    }) do rows[#rows + 1] = r end
    for _, r in ipairs(crafts) do rows[#rows + 1] = r end
    for _, r in ipairs({
        row(1536, "primary", L["Leatherworking"]), row(1537, "primary", L["Mining"]),
        row(1541, "primary", L["Skinning"]), row(1542, "primary", L["Tailoring"]),
        row(1524, "secondary", L["Cooking"]), row(281, "secondary", L["First Aid"]), row(1519, "secondary", L["Fishing"]),
    }) do rows[#rows + 1] = r end
    for _, r in ipairs(rows) do r.icon, r.line = icons[r.id], LINES[r.id] end
    return rows
end

local RECENT = L["Bosses of this expansion."]

-- WoW Forever's own sections (SHEET), in the order each lists them.
local function sheet()
    local FLAGS = { L["1 flag captured"], L["%s flags captured"] }
    local BASES = { L["1 base assaulted"], L["%s bases assaulted"] }
    local TOWERS = { L["1 tower captured"], L["%s towers captured"] }
    local DEFENDED, RETURNED = { L["%s defended"], L["%s defended"] }, { L["%s returned"], L["%s returned"] }
    local function count(id, words) return { id = id, one = words[1], many = words[2] } end
    local function ground(id, played, label, ...) return row(id, "battlegrounds", label, { played = played, since = 3, counts = { ... } }) end
    return {
        row(840, "battlegrounds", L["All battlegrounds"], { played = 839, card = L["Battlegrounds won / played"] }),
        ground(105, 52, L["Warsong Gulch"], count(395, FLAGS), count(586, RETURNED)),
        ground(51, 55, L["Arathi Basin"], count(64348, BASES), count(64349, DEFENDED)),
        ground(49, 53, L["Alterac Valley"], count(394, TOWERS), count(393, DEFENDED)),
        ground(64176, 64179, L["Darkspear Islands"], count(64352, FLAGS), count(64350, BASES), count(64351, DEFENDED)),
        row(319, "duels", L["Duels"], { lost = 320 }),
        row(377, "reputation", L["Exalted"], { of = 931, since = 3 }),
        row(378, "reputation", L["Revered or higher"], { of = 931, since = 3 }),
        row(529, "reputation", L["Honored or higher"], { of = 931, since = 3 }),
        row(1466, "reputation", L["Alliance factions at Exalted"], { side = "Alliance", since = 3 }),
        row(926, "reputation", L["Horde factions at Exalted"], { side = "Horde", since = 3 }),
        row(927, "gear", L["Epic items worn"], { since = 3 }),
        row(342, "gear", L["Epic items acquired"], { since = 3 }),
        row(341, "gear", L["Epic items looted"], { since = 3 }),
        row(336, "gear", L["Legendary items acquired"], { since = 3 }),
        row(339, "collection", L["Mounts"], { since = 3 }),
        row(338, "collection", L["Vanity pets"], { since = 3 }),
    }
end

NS.STATISTICS_REV = 3

NS.STATISTICS = {
    -- RETAIL, DEAD CODE (#11)
    retail = {
        rows = build({
            row(840, "pvp", L["Battlegrounds won / played"], { played = 839 }),
            row(319, "pvp", L["Duels won / played"], { lost = 320 }),
        }, {
            row(933, "instances", L["10-player raids entered"]),
            row(934, "instances", L["25-player raids entered"]),
        }, { row(1540, "primary", L["Jewelcrafting"]) }, ICONS.retail),
        bosses = {
            since = 2,
            category = 15542,
            kinds = {
                dungeon = { { 41293, 41295 }, { 61215, 61217 }, { 61273, 61275 }, { 61511, 61513 }, { 61650, 61661 },
                    { 62285, 62287 } },
                raid = { { 61276, 61307 }, { 61474, 61477 }, { 63233, 63236 }, { 63533, 63541 }, { 63547, 63569 },
                    { 63613, 63616 }, { 63839, 63842 } },
            },
            sections = {
                { kind = "dungeon", label = L["Dungeon bosses"] },
                { kind = "raid", label = L["Raid bosses"] },
                { kind = "other", label = L["Other bosses"] },
            },
        },
        pve = {
            { entered = 932 },
            { entered = 933 },
            { entered = 934 },
            { label = L["Dungeon boss kills"], kills = "dungeon", note = RECENT },
            { label = L["Raid boss kills"], kills = "raid", note = RECENT },
            { label = L["Other boss kills"], kills = "other", note = RECENT },
        },
    },
    forever = {
        rows = build(sheet(), {
            row(934, "instances", L["20-player raids entered"]),
            row(64184, "instances", L["40-player raids entered"]),
        }, {}, ICONS.forever),
        adds = { [281] = 1527 },
        ranks = { { 75, L["Apprentice"] }, { 150, L["Journeyman"] }, { 225, L["Expert"] }, { 300, L["Artisan"] } },
        bosses = {
            since = 2,
            kinds = {
                dungeon = {
                    { level = 60, 63574, 63590, 63592, 63593 }, -- Nanaya, Cinder, Bolt, Snowtalon (Shaper's Terrace)
                    { level = 57, 15030 },                      -- Darkmaster Gandling (Scholomance)
                    { level = 55, 1097, 15031 },                -- Baron Rivendare, twice (Stratholme)
                    { level = 54, 6146 },                       -- King Gordok (Dire Maul)
                    { level = 53, first = true, 1096 },         -- General Drakkisath (Upper Blackrock Spire)
                    { level = 53, 6145 },                       -- Overlord Wyrmthalak (Lower Blackrock Spire)
                    { level = 48, 1095 },                       -- Emperor Dagran Thaurissan (Blackrock Depths)
                    { level = 48, 63575 },                      -- Blazeroar (Alcaz Prison)
                    { level = 45, 6144 },                       -- Shade of Eranikus (Sunken Temple)
                    { level = 42, 1094 },                       -- Chief Ukorz Sandscalp (Zul'Farrak)
                    { level = 42, 6143 },                       -- Princess Theradras (Maraudon)
                    { level = 35, 6142 },                       -- Archaedas (Uldaman)
                    { level = 34, 6141 },                       -- Amnennar the Coldbringer (Razorfen Downs)
                    { level = 30, 1093, 6786 },                 -- Mograine, Whitemane (Scarlet Monastery)
                    { level = 28, 63572, 63589 },               -- Shade of the Archmage, Lyn the Ignored (City of Dalaran)
                    { level = 25, 6140 },                       -- Mekgineer Thermaplugg (Gnomeregan)
                    { level = 24, 6139 },                       -- Charlga Razorflank (Razorfen Kraul)
                    { level = 23, 15029 },                      -- Bazil Thredd (Stormwind Stockade)
                    { level = 22, 6137 },                       -- Aku'mai (Blackfathom Deeps)
                    { level = 18, 1092 },                       -- Archmage Arugal (Shadowfang Keep)
                    { level = 17, 15028 },                      -- Mutanus the Devourer (Wailing Caverns)
                    { level = 16, 63570 },                      -- Edwin VanCleef (Deadmines)
                    { level = 15, 63571 },                      -- Rath'mael (Ruins of Lordaeron)
                    { level = 13, 15027 },                      -- Bazzalan (Ragefire Chasm)
                    { level = 13, 63573 },                      -- Durgen Dirgehammer (Hall of Thanes)
                },
                raid10 = { { level = 60, 63581 } },             -- Sonya Darkhallow (Barrow Deeps)
                raid20 = { { level = 60, 63580 } },             -- The Wild King (Hyjal Summit)
                raid40 = { { level = 60, 1098 } },              -- Onyxia (Onyxia's Lair)
            },
            sections = {
                { kind = "dungeon", label = L["5-player dungeon bosses"], always = true },
                { kind = "raid10", label = L["10-player raid bosses"], always = true },
                { kind = "raid20", label = L["20-player raid bosses"], always = true },
                { kind = "raid40", label = L["40-player raid bosses"], always = true },
                { kind = "other", label = L["Other bosses"] },
            },
        },
        pve = {
            { label = L["5-player boss kills"], kills = "dungeon", entered = 932, always = true },
            { label = L["10-player raid boss kills"], kills = "raid10", always = true },
            { label = L["20-player raid boss kills"], kills = "raid20", entered = 934, always = true },
            { label = L["40-player raid boss kills"], kills = "raid40", entered = 64184, always = true },
        },
    },
}
