local _, NS = ...
-- defaults/RaceModels.lua: NS.RACE_MODELS, each playable race's own body by the client's race id: { male, female }, the
-- creature display of its character model. The gear window dresses it for someone the client cannot draw now
-- (Compat.ShowRaceModel). From the client's ChrRaceXChrModel and ChrModel (WoW Forever 1.60.1.71619, 2026-12-27; Retail
-- 12.1.7.71586 has the same but for the last two, which are WoW Forever's alone and have no player there).
--
-- LOAD ORDER. Conventional: reads nothing.

NS.RACE_MODELS = {
    [1] = { 57899, 56658 }, -- Human
    [2] = { 51894, 53762 }, -- Orc
    [3] = { 49242, 53768 }, -- Dwarf
    [4] = { 54918, 54439 }, -- Night Elf
    [5] = { 54041, 56327 }, -- Undead
    [6] = { 55077, 56316 }, -- Tauren
    [7] = { 51877, 53291 }, -- Gnome
    [8] = { 59071, 59223 }, -- Troll
    [9] = { 6894, 6895 },   -- Goblin
    [10] = { 62127, 62128 },-- Blood Elf
    [11] = { 57027, 58232 },-- Draenei
    [22] = { 29422, 29423 },-- Worgen
    [24] = { 38551, 38552 },-- Pandaren
    [25] = { 38551, 38552 },-- Pandaren
    [26] = { 38551, 38552 },-- Pandaren
    [27] = { 75078, 75079 },-- Nightborne
    [28] = { 75080, 75081 },-- Highmountain Tauren
    [29] = { 75082, 75083 },-- Void Elf
    [30] = { 75084, 75085 },-- Lightforged Draenei
    [31] = { 79100, 79101 },-- Zandalari Troll
    [32] = { 80387, 80388 },-- Kul Tiran
    [34] = { 83910, 83911 },-- Dark Iron Dwarf
    [35] = { 83913, 83914 },-- Vulpera
    [36] = { 84558, 84560 },-- Mag'har Orc
    [37] = { 90786, 90787 },-- Mechagnome
    [52] = { 104597, 104597 },-- Dracthyr
    [70] = { 104597, 104597 },-- Dracthyr
    [84] = { 115279, 115281 },-- Earthen
    [85] = { 115279, 115281 },-- Earthen
    [86] = { 116539, 116687 },-- Haranir
    [91] = { 116539, 116687 },-- Haranir
    [95] = { 139407, 139408 },-- High Order Skyborne
    [96] = { 139407, 139408 },-- Windshaper Skyborne
}
