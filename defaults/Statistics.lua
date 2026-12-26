local _, NS = ...
-- defaults/Statistics.lua: which of another player's statistics are read after an inspect, per client
-- (clients-§5). Data: modules/InspectStats.lua reads the ids, modules/Statistics.lua draws the rows.
--
-- `rows`, in the order they are shown: { id, section, label }, `section` one of character, combat, instances,
-- skills. `money` marks an amount in copper. A row is a pair when it names a second statistic: `id` counts the
-- won ones, `played` all of them, or `lost` the others.
--
-- `bosses` are the statistics that count one boss's kills each. `kinds` sorts their ids, one by one or as
-- { first, last }: dungeon, raid20, raid40, or raid where the size is not known or not one alone. With a `category`
-- the client lists them at run time (Retail: this expansion's alone), and an id in no kind is a boss added since.
-- Without one `kinds` is the whole list. That is WoW Forever's: the client marks every one of them hidden
-- (GetStatistic's second answer), though its comparison window shows them all, so it is no list to go by.
--
-- `pve`, the rows of the cards' PvE section: `entered`, the statistic (one of `rows`) that counts the ways in, and
-- `kills`, the kind whose boss kills go with it ("other": the ids in no kind). `tip`: what a hover says first.
--
-- NS.STATISTICS_REV: raise it when a client gets ids it did not have, and everyone read before is read once more
-- at their next chance (modules/InspectStats.lua). 2 brought the boss kills.
--
-- Every id was checked against each client's own Achievement table (Retail 12.1.7, WoW Forever 1.60.1.71619,
-- 2026-12-26). WoW Forever's 934 counts 20-player raids, Retail's 25-player ones; Forever has no 1540, and of the
-- raids of a known size only Onyxia has a kill statistic. It has two for Baron Rivendare with the same title: 1097 is
-- on Stratholme's own map, 15031 on Blackrock Spire's, where 15030 (Scholomance) is too, so the map is a slip and not
-- another place. modules/Statistics.lua makes one row of the two.

local L = NS.L

local function row(id, section, label, more)
    local r = more or {}
    r.id, r.section, r.label = id, section, label
    return r
end

local function build(raids, crafts)
    local rows = {
        row(328, "character", L["Total gold acquired"], { money = true }),
        row(98, "character", L["Quests completed"]),
        row(1197, "combat", L["Total kills"]),
        row(107, "combat", L["Creatures killed"]),
        row(588, "combat", L["Honorable kills"]),
        row(840, "combat", L["Battlegrounds won / played"], { played = 839 }),
        row(319, "combat", L["Duels won / played"], { lost = 320 }),
        row(932, "instances", L["5-player dungeons entered"]),
    }
    for _, r in ipairs(raids) do rows[#rows + 1] = r end
    for _, r in ipairs({
        row(1527, "skills", L["Alchemy"]), row(1532, "skills", L["Blacksmithing"]),
        row(1535, "skills", L["Enchanting"]), row(1544, "skills", L["Engineering"]),
        row(1538, "skills", L["Herbalism"]), row(1539, "skills", L["Inscription"]),
    }) do rows[#rows + 1] = r end
    for _, r in ipairs(crafts) do rows[#rows + 1] = r end
    for _, r in ipairs({
        row(1536, "skills", L["Leatherworking"]), row(1537, "skills", L["Mining"]),
        row(1541, "skills", L["Skinning"]), row(1542, "skills", L["Tailoring"]),
        row(1524, "skills", L["Cooking"]), row(281, "skills", L["First Aid"]), row(1519, "skills", L["Fishing"]),
    }) do rows[#rows + 1] = r end
    return rows
end

local ENTERED_ONLY = L["The game counts no boss kills for these raids."]
local RECENT = L["Bosses of this expansion."]

NS.STATISTICS_REV = 2

NS.STATISTICS = {
    retail = {
        rows = build({
            row(933, "instances", L["10-player raids entered"]),
            row(934, "instances", L["25-player raids entered"]),
        }, { row(1540, "skills", L["Jewelcrafting"]) }),
        bosses = {
            category = 15542,
            kinds = {
                dungeon = { { 41293, 41295 }, { 61215, 61217 }, { 61273, 61275 }, { 61511, 61513 }, { 61650, 61661 },
                    { 62285, 62287 } },
                raid = { { 61276, 61307 }, { 61474, 61477 }, { 63233, 63236 }, { 63533, 63541 }, { 63547, 63569 },
                    { 63613, 63616 }, { 63839, 63842 } },
            },
        },
        pve = {
            { label = L["Dungeons"], entered = 932 },
            { label = L["10-player raids"], entered = 933 },
            { label = L["25-player raids"], entered = 934 },
            { label = L["Dungeon bosses"], kills = "dungeon", tip = RECENT },
            { label = L["Raid bosses"], kills = "raid", tip = RECENT },
            { label = L["Other bosses"], kills = "other", tip = RECENT },
        },
    },
    forever = {
        rows = build({
            row(934, "instances", L["20-player raids entered"]),
            row(64184, "instances", L["40-player raids entered"]),
        }, {}),
        bosses = {
            kinds = {
                dungeon = {
                    1092,  -- Archmage Arugal (Shadowfang Keep)
                    1093,  -- Scarlet Commander Mograine (Scarlet Monastery)
                    1094,  -- Chief Ukorz Sandscalp (Zul'Farrak)
                    1095,  -- Emperor Dagran Thaurissan (Blackrock Depths)
                    1096,  -- General Drakkisath (Upper Blackrock Spire)
                    1097,  -- Baron Rivendare (Stratholme)
                    6137,  -- Aku'mai (Blackfathom Deeps)
                    6139,  -- Charlga Razorflank (Razorfen Kraul)
                    6140,  -- Mekgineer Thermaplugg (Gnomeregan)
                    6141,  -- Amnennar the Coldbringer (Razorfen Downs)
                    6142,  -- Archaedas (Uldaman)
                    6143,  -- Princess Theradras (Maraudon)
                    6144,  -- Shade of Eranikus (Sunken Temple)
                    6145,  -- Overlord Wyrmthalak (Lower Blackrock Spire)
                    6146,  -- King Gordok (Dire Maul)
                    6786,  -- High Inquisitor Whitemane (Scarlet Monastery)
                    15027, -- Bazzalan (Ragefire Chasm)
                    15028, -- Mutanus the Devourer (Wailing Caverns)
                    15029, -- Bazil Thredd (Stormwind Stockade)
                    15030, -- Darkmaster Gandling (Scholomance)
                    15031, -- Baron Rivendare (Stratholme)
                    63570, -- Edwin VanCleef (Deadmines)
                    63571, -- Rath'mael (Ruins of Lordaeron)
                    63572, -- Shade of the Archmage (City of Dalaran)
                    63573, -- Durgen Dirgehammer (Hall of Thanes)
                    63574, -- Nanaya (Shaper's Terrace)
                    63575, -- Blazeroar (Alcaz Prison)
                    63589, -- Lyn the Ignored (City of Dalaran)
                    63590, -- Cinder (Shaper's Terrace)
                    63592, -- Bolt (Shaper's Terrace)
                    63593, -- Snowtalon (Shaper's Terrace)
                },
                raid40 = {
                    1098,  -- Onyxia (Onyxia's Lair)
                },
                raid = {
                    63580, -- The Wild King (Hyjal Summit)
                    63581, -- Sonya Darkhallow (Barrow Deeps)
                },
            },
        },
        pve = {
            { label = L["Dungeons"], entered = 932, kills = "dungeon" },
            { label = L["20-player raids"], entered = 934, kills = "raid20", tip = ENTERED_ONLY },
            { label = L["40-player raids"], entered = 64184, kills = "raid40" },
            { label = L["Other raids"], kills = "raid" },
            { label = L["Other bosses"], kills = "other" },
        },
    },
}
