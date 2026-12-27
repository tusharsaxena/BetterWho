local _, NS = ...
-- defaults/Facts.lua: what modules/PersonFacts.lua goes by, per client (clients-§5): which gear slots can carry an
-- enchant, and which boss statistics belong to which instance. Data only.
--
-- `enchant`: { [slot] = true, or the kinds of item that can }. A slot is here only where a profession of that client makes
-- something for it, so a slot left out is one nothing was found for, and it is never called a gap. The sources are the
-- clients' own tables (wago.tools, WoW Forever 1.60.1.71619 and Retail 12.1.7.71586, 2026-12-27):
--   WoW Forever   the permanent enchants (SpellEffect 53) with the items each goes on (SpellEquippedItems), taught by
--                 Enchanting (SkillLineAbility 333: necklace, chest, bracer, gloves, boots, cloak, weapon, shield, off-hand),
--                 the armor kits (legs) and the scopes (bows, guns and crossbows). Heads and shoulders have such spells,
--                 but none any profession makes, and whether a player can get one is not known: left out.
--   Retail        this expansion's formulas and patterns (SkillLineAbility with its TradeSkillCategory, "Midnight
--                 Formulas": helm, shoulder, chest, boot, ring and weapon enchants; armor kits and spellthreads: legs).
--                 It has none for cloaks, bracers, gloves, belts or shields. A wand is left out: nothing says it can.
-- Shirt and tabard are no gear slots here (NS.Inspect.GEAR_SLOTS).
--
-- `enchantLevel`: the level from which a missing enchant counts, the level cap where there is none.
--
-- `places`: { [map id] = the bosses, each a list of the statistics that count it }: one of them is a kill of it. From each
-- statistic's own map (Achievement's Instance_ID, checked against Map) in the same builds. Retail has one a difficulty.
-- THREE OF WOW FOREVER'S name a wrong map: 15030 and 15031 Blackrock Spire's, 6786 one that client does not have. Each
-- one's title names its place, "(Scholomance)", "(Stratholme)" and "(Scarlet Monastery)", as Map names 289, 329 and 189,
-- so they count there. Both halves of Blackrock Spire are one map.

-- Every id of `first` to `last` as bosses of `each` statistics in a row.
local function run(first, last, each)
    local out = {}
    for id = first, last, each do
        local boss = {}
        for i = 0, each - 1 do boss[#boss + 1] = id + i end
        out[#out + 1] = boss
    end
    return out
end

NS.FACTS = {
    -- RETAIL, DEAD CODE (#11)
    retail = {
        enchant = { [1] = true, [3] = true, [5] = true, [7] = true, [8] = true, [11] = true, [12] = true,
            [16] = { weapon = true, ranged = true }, [17] = { weapon = true } },
        places = {
            [2805] = run(41293, 41295, 3), [2811] = run(61215, 61217, 3), [2813] = run(61273, 61275, 3),
            [2923] = run(61511, 61513, 3), [2825] = run(61650, 61652, 3), [2874] = run(61653, 61655, 3),
            [2915] = run(61656, 61658, 3), [2859] = run(61659, 61661, 3), [2993] = run(62285, 62287, 3),
            [2912] = run(61276, 61299, 4), [2913] = run(61300, 61307, 4), [2939] = run(61474, 61477, 4),
            [1592] = run(63233, 63236, 4), [2987] = run(63613, 63616, 4), [3095] = run(63839, 63842, 4),
            [3004] = {
                { 63533, 63534, 63535, 63536 }, { 63537, 63538, 63539, 63540 }, { 63541, 63552, 63553, 63554 },
                { 63547, 63555, 63556, 63557 }, { 63548, 63558, 63559, 63560 }, { 63549, 63561, 63562, 63563 },
                { 63550, 63564, 63565, 63566 }, { 63551, 63567, 63568, 63569 },
            },
        },
    },
    forever = {
        enchantLevel = 60,
        enchant = { [2] = true, [5] = true, [7] = true, [8] = true, [9] = true, [10] = true, [15] = true,
            [16] = { weapon = true }, [17] = { weapon = true, shield = true, held = true }, [18] = { ranged = true } },
        places = {
            [3001] = { { 63574 }, { 63590 }, { 63592 }, { 63593 } }, -- Shaper's Terrace
            [289] = { { 15030 } },                                   -- Scholomance
            [329] = { { 1097, 15031 } },                             -- Stratholme
            [429] = { { 6146 } },                                    -- Dire Maul
            [229] = { { 1096 }, { 6145 } },                          -- Blackrock Spire
            [230] = { { 1095 } },                                    -- Blackrock Depths
            [2994] = { { 63575 } },                                  -- Alcaz Prison
            [109] = { { 6144 } },                                    -- Sunken Temple
            [209] = { { 1094 } },                                    -- Zul'Farrak
            [349] = { { 6143 } },                                    -- Maraudon
            [70] = { { 6142 } },                                     -- Uldaman
            [129] = { { 6141 } },                                    -- Razorfen Downs
            [189] = { { 1093 }, { 6786 } },                          -- Scarlet Monastery
            [2959] = { { 63572 }, { 63589 } },                       -- City of Dalaran
            [90] = { { 6140 } },                                     -- Gnomeregan
            [47] = { { 6139 } },                                     -- Razorfen Kraul
            [34] = { { 15029 } },                                    -- Stormwind Stockade
            [48] = { { 6137 } },                                     -- Blackfathom Deeps
            [33] = { { 1092 } },                                     -- Shadowfang Keep
            [43] = { { 15028 } },                                    -- Wailing Caverns
            [36] = { { 63570 } },                                    -- Deadmines
            [2999] = { { 63571 } },                                  -- Ruins of Lordaeron
            [389] = { { 15027 } },                                   -- Ragefire Chasm
            [3065] = { { 63573 } },                                  -- Hall of Thanes
            [3052] = { { 63581 } },                                  -- Barrow Deeps
            [2981] = { { 63580 } },                                  -- Hyjal Summit
            [249] = { { 1098 } },                                    -- Onyxia's Lair
        },
    },
}
