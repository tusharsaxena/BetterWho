local _, NS = ...
-- defaults/Statistics.lua: which of another player's statistics are read after an inspect, per client
-- (clients-§5). Data: modules/InspectStats.lua reads the ids, modules/Statistics.lua draws the rows.
--
-- `rows`, in the order they are shown: { id, section, label }, `section` one of character, combat, instances,
-- skills. `money` marks an amount in copper. A row is a pair when it names a second statistic: `id` counts the
-- won ones, `played` all of them, or `lost` the others. `bosses`: the categories whose statistics are one
-- boss's kills each, listed by the client at run time (Retail: this expansion's alone).
--
-- Every id was checked against each client's own Achievement table (Retail 12.1.7, WoW Forever 1.60.1,
-- 2026-12-26). WoW Forever's 934 counts 20-player raids, Retail's 25-player ones; Forever has no 1540.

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

NS.STATISTICS = {
    retail = {
        rows = build({
            row(933, "instances", L["10-player raids entered"]),
            row(934, "instances", L["25-player raids entered"]),
        }, { row(1540, "skills", L["Jewelcrafting"]) }),
        bosses = { 15542 },
    },
    forever = {
        rows = build({
            row(934, "instances", L["20-player raids entered"]),
            row(64184, "instances", L["40-player raids entered"]),
        }, {}),
        bosses = { 14821 },
    },
}
