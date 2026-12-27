-- tests/test_compat.lua — core/Compat.lua: the client questions and name readers routed to
-- LibKa0s-Compat-1.0, and the world reads the simulator answers (compat, clients-§3).
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("compat: the client key matches the kit profile this run loads", function()
    -- red under: a stub that reads the wrong WOW_PROJECT_* constant
    assertEqual(NS.Compat.ClientKey(), T.forever and "forever" or "retail")
    assertEqual(NS.Compat.IsForever(), T.forever)
    assertEqual(NS.Compat.IsRetail(), not T.forever)
end)

test("compat: every world read answers a plain value, and the API's absence answers no", function()
    local realCombat, realInst, realGroup = M.InCombatLockdown, M.IsInInstance, M.IsInGroup
    M.InCombatLockdown = function() return true end
    M.IsInInstance = function() return true, "raid" end
    M.IsInGroup = function() return true end
    local inside, kind = NS.Compat.IsInInstance()
    assertEqual(NS.Compat.InCombatLockdown(), true)
    assertEqual(inside, true)
    assertEqual(kind, "raid")
    assertEqual(NS.Compat.IsInGroup(), true)
    M.InCombatLockdown, M.IsInInstance, M.IsInGroup = nil, nil, nil
    inside, kind = NS.Compat.IsInInstance()
    -- red under: a read that calls an absent global
    assertEqual(NS.Compat.InCombatLockdown(), false)
    assertEqual(inside, false)
    assertEqual(kind, "none")
    assertEqual(NS.Compat.IsInGroup(), false)
    M.InCombatLockdown, M.IsInInstance, M.IsInGroup = realCombat, realInst, realGroup
end)

test("compat: a secret unit name is never answered", function()
    local real = M.UnitName
    M.UnitName = function() return T.secret("Somebody"), nil end
    local name = NS.Compat.UnitCharacterName("target")
    M.UnitName = real
    -- red under: a reader that hands a secret on
    assertEqual(name, nil)
end)

test("compat: the simulator wraps every member that is not a fact of the install (Sim-1.0 H2)", function()
    local seam = NS.SimSeam
    local wrapped = {}
    for _, k in ipairs(seam:Keys()) do wrapped[k] = true end
    for _, k in ipairs({ "InCombatLockdown", "IsInInstance", "IsInGroup", "SendWho", "WhoCount", "WhoInfo",
        "CanInspect", "Races", "InstanceInfo", "InInspectRange", "NotifyInspect", "ClearInspectPlayer",
        "IsInspectFrameShown", "InventoryItemLink", "InventoryItemID", "RequestItemData", "InspectItemLevel", "PlayerItemLevel", "InspectSpecID", "InspectTalents",
        "InspectTrees", "InspectPvP", "HasInspectPvP", "InspectTalentSource", "InspectNode", "StartComparison",
        "ClearComparison", "ComparisonStatistic", "IsAchievementWindowShown", "UnitTitle", "UnitGuild", "UnitFaction", "MythicPlusRating",
        "DefaultWhoQuery", "RequestGuildRoster", "GuildRosterCount", "GuildMember" }) do
        assertTrue(wrapped[k], k .. " is wrapped by the seam")
    end
    for _, k in ipairs({ "IsForever", "ClientKey", "UnitCharacterName", "PlayerClass", "IsSecret", "Classes", "ClassName",
        "ClassColor", "MaxLevel", "ModifyMenus", "GlobalString", "HookNotifyInspect", "HookComparison", "StatisticName", "ItemKind", "HookSetItemRef", "HookApplicantMember",
        "WhoListFrames", "SlashWho", "SetSlashWho",
        "WhoListDisabled", "AddChatFilter", "RemoveChatFilter" }) do
        assertTrue(type(NS.Compat[k]) == "function", k .. " is a member")
        assertTrue(not wrapped[k], k .. " is pure and never wrapped")
    end
end)

test("compat: InstanceInfo names the instance only inside one, and skips a secret", function()
    local ctx = M.__context
    local saved = { ctx.inInstance, ctx.instanceType, ctx.instanceName, ctx.difficultyName }
    ctx.inInstance, ctx.instanceType, ctx.instanceName, ctx.difficultyName = false, "none", "Stale", "Normal"
    local name, diff = NS.Compat.InstanceInfo()
    assertEqual(name, nil, "outside an instance there is none")
    assertEqual(diff, nil)
    ctx.inInstance, ctx.instanceType = true, "party"
    name, diff = NS.Compat.InstanceInfo()
    assertEqual(name, "Stale")
    assertEqual(diff, "Normal")
    ctx.instanceName, ctx.difficultyName = T.secret("Secret Keep"), ""
    name, diff = NS.Compat.InstanceInfo()
    -- red under: a reader that hands a secret or a blank on
    assertEqual(name, nil)
    assertEqual(diff, nil)
    ctx.inInstance, ctx.instanceType, ctx.instanceName, ctx.difficultyName = saved[1], saved[2], saved[3], saved[4]
end)

test("compat: a unit whose name the client has not loaded (Unknown) is no player yet", function()
    local real = M.UNKNOWNOBJECT
    M.UNKNOWNOBJECT = "Unknown"
    M.__units.party1 = { name = "Unknown", guid = "Player-1-0Z" }
    local u = NS.Compat.UnitPlayer("party1")
    M.__units.party1 = { name = "Zul", guid = "Player-1-0Z" }
    local known = NS.Compat.UnitPlayer("party1")
    M.__units.party1, M.UNKNOWNOBJECT = nil, real
    -- red under: a reader that records a placeholder name as a person
    assertEqual(u, nil)
    assertEqual(known and known.name, "Zul")
end)

-- ── BW-PROBES: the /who, inspect, menu and roster seams (docs/forever-probes.md) ──────────────

local RETAIL_CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN",
    "MAGE", "WARLOCK", "MONK", "DRUID", "DEMONHUNTER", "EVOKER" }
local FOREVER_CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE",
    "WARLOCK", "DRUID" }

local function asSet(list)
    local s = {}
    for _, v in ipairs(list) do s[v] = true end
    return s
end

test("compat_classes_per_client: each client splits by its own classes, never a filtered Retail list", function()
    local got = NS.Compat.Classes()
    local want = T.forever and FOREVER_CLASSES or RETAIL_CLASSES
    -- red under: one Retail list on both clients (Forever would plan Monk and Evoker sub-queries)
    assertEqual(#got, #want)
    local have = asSet(got)
    for _, token in ipairs(want) do assertTrue(have[token], token .. " is a class on this client") end
    -- a copy: the planner may sort or trim what it gets without changing the seed
    got[1] = "NOPE"
    assertEqual(NS.Compat.Classes()[1], want[1])
    -- the max level is this client's (Forever 60) when the client cannot answer
    local realLatest, realPlayer = M.GetMaxLevelForLatestExpansion, M.GetMaxLevelForPlayerExpansion
    M.GetMaxLevelForLatestExpansion, M.GetMaxLevelForPlayerExpansion = nil, nil
    assertEqual(NS.Compat.MaxLevel(), T.forever and 60 or 90)
    M.GetMaxLevelForLatestExpansion = function() return 70 end
    assertEqual(NS.Compat.MaxLevel(), 70)
    -- red under: the player's own expansion cap (an account without the latest expansion would plan
    -- no band above its own cap, and miss every higher-level character on the server)
    M.GetMaxLevelForLatestExpansion = function() return 90 end
    M.GetMaxLevelForPlayerExpansion = function() return 80 end
    assertEqual(NS.Compat.MaxLevel(), 90)
    -- a secret or non-positive answer falls back to the seed
    M.GetMaxLevelForLatestExpansion = function() return T.secret(95) end
    assertEqual(NS.Compat.MaxLevel(), T.forever and 60 or 90)
    M.GetMaxLevelForLatestExpansion = function() return 0 end
    assertEqual(NS.Compat.MaxLevel(), T.forever and 60 or 90)
    M.GetMaxLevelForLatestExpansion, M.GetMaxLevelForPlayerExpansion = realLatest, realPlayer
end)

test("compat_classes_per_client: races follow the client and the player's faction, neutral ones in both", function()
    local real = M.UnitFactionGroup
    M.UnitFactionGroup = function() return "Horde", "Horde" end
    local horde = asSet(NS.Compat.Races())
    M.UnitFactionGroup = function() return "Alliance", "Alliance" end
    local alliance = asSet(NS.Compat.Races())
    M.UnitFactionGroup = nil
    local all = asSet(NS.Compat.Races())
    M.UnitFactionGroup = real
    assertTrue(horde["Orc"] and not horde["Human"], "Horde sees Orc, not Human")
    assertTrue(alliance["Human"] and not alliance["Orc"], "Alliance sees Human, not Orc")
    assertTrue(all["Human"] and all["Orc"], "an unknown faction sees every race")
    if T.forever then
        -- red under: Retail's races on Forever
        assertTrue(not all["Pandaren"] and not all["Blood Elf"], "no Retail-only race on Forever")
        local n = 0
        for _ in pairs(all) do n = n + 1 end
        assertEqual(n, 10)
        -- red under: the eight vanilla races alone (a split by race never asked for the two Skyborne)
        assertTrue(alliance["High Order Skyborne"] and not alliance["Windshaper Skyborne"])
        assertTrue(horde["Windshaper Skyborne"] and not horde["High Order Skyborne"])
    else
        assertTrue(horde["Pandaren"] and alliance["Pandaren"], "Pandaren is neutral on Retail")
        assertTrue(horde["Blood Elf"] and alliance["Void Elf"], "Retail's own races")
    end
end)

test("compat_secret_skip: a secret /who field is dropped, a secret name drops the whole row", function()
    local restore = T.kit.installSecretValue(M)
    local realFL, realRegional = M.C_FriendList, M.RegionalUniqueNamesEnabled
    -- WoW Forever names a character "First Surname" with no realm (forever-quirks-§4)
    M.RegionalUniqueNamesEnabled = function() return T.forever end
    local rows = {
        { fullName = "Dae'gun-Argent Dawn", fullGuildName = T.secret("Hidden Guild"), level = 60,
          raceStr = "Orc", classStr = "Warrior", area = T.secret("Orgrimmar"), filename = "WARRIOR", gender = 2 },
        { fullName = T.secret("Somebody"), level = 10, raceStr = "Troll", classStr = "Mage", filename = "MAGE" },
    }
    M.C_FriendList = {
        GetWhoInfo = function(i) return rows[i] end,
        GetNumWhoResults = function() return #rows, 77 end,
    }
    local first = NS.Compat.WhoInfo(1)
    local second = NS.Compat.WhoInfo(2)
    local n, total = NS.Compat.WhoCount()
    M.C_FriendList, M.RegionalUniqueNamesEnabled = realFL, realRegional
    restore()
    -- red under: a reader that copies the client's table through
    assertTrue(first ~= nil, "a row with a plain name is answered")
    assertEqual(first.level, 60)
    assertEqual(first.classToken, "WARRIOR")
    assertEqual(first.race, "Orc")
    assertEqual(first.guild, nil)
    assertEqual(first.zone, nil)
    if T.forever then
        assertEqual(first.name, "Dae'gun-Argent Dawn")
    else
        assertEqual(first.name, "Dae'gun")
        assertEqual(first.realm, "Argent Dawn")
    end
    assertEqual(second, nil)
    assertEqual(n, 2)
    assertEqual(total, 77)
end)

test("compat: a /who row's gender reads in UnitSex's numbering, as a unit's sex does (BW-VFY-M2)", function()
    local realFL = M.C_FriendList
    -- the /who row's gender is Enum.UnitSex (0 male, 1 female, 2 none); UnitSex answers 2 male,
    -- 3 female, 1 unknown, and the person stores that one scheme
    local rows = {}
    for i, g in ipairs({ 0, 1, 2, 7 }) do
        rows[i] = { fullName = "Who" .. i, level = 10, raceStr = "Orc", classStr = "Warrior",
            filename = "WARRIOR", gender = g }
    end
    M.C_FriendList = { GetWhoInfo = function(i) return rows[i] end,
        GetNumWhoResults = function() return #rows, #rows end }
    local male, female, none, odd = NS.Compat.WhoInfo(1), NS.Compat.WhoInfo(2), NS.Compat.WhoInfo(3),
        NS.Compat.WhoInfo(4)
    M.C_FriendList = realFL
    M.__units.party1 = { name = "Zul", guid = "Player-1-0Z", sex = 3 }
    local unit = NS.Compat.UnitPlayer("party1")
    M.__units.party1 = nil
    -- red under: a reader that passes the row's Enum.UnitSex through
    assertEqual(male.sex, 2, "a /who male is UnitSex's 2")
    assertEqual(female.sex, 3, "a /who female is UnitSex's 3")
    assertEqual(none.sex, nil, "no gender is unknown, never a value that overwrites a known one")
    assertEqual(odd.sex, nil)
    assertEqual(unit.sex, 3, "a unit's sex is passed as UnitSex answers it")
end)

test("compat_secret_skip: IsSecret is the client's guard, and the seams degrade without their APIs", function()
    local restore = T.kit.installSecretValue(M)
    assertEqual(NS.Compat.IsSecret(T.secret("x")), true)
    assertEqual(NS.Compat.IsSecret("x"), false)
    local realCan = M.CanInspect
    M.CanInspect = function() return T.secret(true) end
    assertEqual(NS.Compat.CanInspect("target"), false)
    M.CanInspect = function() return true end
    assertEqual(NS.Compat.CanInspect("target"), true)
    M.CanInspect = nil
    assertEqual(NS.Compat.CanInspect("target"), false)
    M.CanInspect = realCan
    restore()
    local realFL, realMenu = M.C_FriendList, M.Menu
    M.C_FriendList, M.Menu = nil, nil
    -- red under: a seam that calls an absent API
    assertEqual(NS.Compat.SendWho("n-Bob"), false)
    assertEqual(NS.Compat.WhoInfo(1), nil)
    assertEqual(NS.Compat.WhoCount(), 0)
    assertEqual(NS.Compat.ModifyMenus({ "MENU_UNIT_PLAYER" }, function() end), 0)
    local sent, tags = {}, {}
    M.C_FriendList = { SendWho = function(text) sent[#sent + 1] = text end }
    M.Menu = { ModifyMenu = function(tag) tags[#tags + 1] = tag end }
    assertEqual(NS.Compat.SendWho("n-Bob"), true)
    assertEqual(NS.Compat.SendWho(""), false)
    assertEqual(NS.Compat.ModifyMenus({ "MENU_UNIT_PLAYER", "MENU_UNIT_FRIEND" }, function() end), 2)
    M.C_FriendList, M.Menu = realFL, realMenu
    assertEqual(sent[1], "n-Bob")
    assertEqual(#sent, 1)
    assertEqual(tags[2], "MENU_UNIT_FRIEND")
end)

test("compat: the inspect reads skip secrets, zeros and absent APIs; talents are Retail's alone", function()
    local restore = T.kit.installSecretValue(M)
    M.__units.target = { name = "Dae'gun", guid = "Player-1-0A", items = { [1] = T.secret("x"), [2] = "|Hitem:1|h" },
        ilvl = 0, spec = 0, talents = "CkEA" }
    assertEqual(NS.Compat.InventoryItemLink("target", 1), nil, "a secret link")
    assertEqual(NS.Compat.InventoryItemLink("target", 2), "|Hitem:1|h")
    assertEqual(NS.Compat.InspectItemLevel("target"), nil, "0 is not known yet")
    assertEqual(NS.Compat.InspectSpecID("target"), nil, "0 is not known")
    assertEqual(NS.Compat.InspectTalents("target"), (not T.forever) and "CkEA" or nil)
    M.__units.target.ilvl, M.__units.target.spec = T.secret(600), T.secret(71)
    assertEqual(NS.Compat.InspectItemLevel("target"), nil, "a secret level")
    assertEqual(NS.Compat.InspectSpecID("target"), nil, "a secret spec")
    M.__units.target.inRange = T.secret(true)
    local realRange = M.CheckInteractDistance
    M.CheckInteractDistance = function() return T.secret(true) end
    assertEqual(NS.Compat.InInspectRange("target"), false, "a secret range is out of range")
    M.CheckInteractDistance = nil
    assertEqual(NS.Compat.InInspectRange("target"), true, "no API lets the inspect through")
    M.CheckInteractDistance = realRange
    local realPD, realTraits = M.C_PaperDollInfo, M.C_Traits
    M.C_PaperDollInfo, M.C_Traits = nil, { GenerateInspectImportString = function() error("boom") end }
    assertEqual(NS.Compat.InspectItemLevel("target"), nil, "no API")
    assertEqual(NS.Compat.InspectTalents("target"), nil, "a raise is nil")
    M.C_PaperDollInfo, M.C_Traits = realPD, realTraits
    M.__units.target = nil
    restore()
end)

test("compat: the worn item's id tells a hidden one from none, and the item load request is guarded", function()
    local restore = T.kit.installSecretValue(M)
    M.__units.target = { name = "Dae'gun", guid = "Player-1-0A", items = { [2] = "|Hitem:12|h" },
        ids = { [1] = T.secret(7), [3] = 19019, [4] = 0 } }
    local id, hidden = NS.Compat.InventoryItemID("target", 1)
    assertEqual(id, nil, "a secret id is never answered")
    assertEqual(hidden, true, "but the slot is not empty")
    assertEqual(NS.Compat.InventoryItemID("target", 2), 12)
    id, hidden = NS.Compat.InventoryItemID("target", 3)
    assertEqual(id, 19019)
    assertEqual(hidden, nil)
    assertEqual(NS.Compat.InventoryItemID("target", 4), nil, "0 is no item")
    assertEqual(NS.Compat.InventoryItemID("target", 5), nil, "an empty slot")
    assertEqual(NS.Compat.InventoryItemID(nil, 5), nil)
    M.__itemRequests = {}
    assertEqual(NS.Compat.RequestItemData(19019), true)
    assertEqual(NS.Compat.RequestItemData(T.secret(1)), false)
    assertEqual(NS.Compat.RequestItemData(nil), false)
    assertEqual(#M.__itemRequests, 1)
    local realID, realItem = M.GetInventoryItemID, M.C_Item
    M.GetInventoryItemID, M.C_Item = nil, nil
    assertEqual(NS.Compat.InventoryItemID("target", 3), nil, "no API")
    assertEqual(NS.Compat.RequestItemData(19019), false, "no API")
    M.GetInventoryItemID, M.C_Item = realID, realItem
    M.__units.target = nil
    restore()
end)

test("compat: a PvP rank's own title by side and sex, and the player's side", function()
    local C = NS.Compat
    M.PVP_RANK_0_NAME, M.PVP_RANK_5_0, M.PVP_RANK_5_1, M.PVP_RANK_5_1_FEMALE = "None", "Scout", "Private", "Privatess"
    assertEqual(C.PvPRankTitle(1, "Horde", 2), "Scout", "rank 1 is the client's fifth")
    assertEqual(C.PvPRankTitle(1, "Alliance", 2), "Private")
    assertEqual(C.PvPRankTitle(1, "Alliance", 3), "Privatess")
    assertEqual(C.PvPRankTitle(1, "Horde", 3), "Scout", "no title of her own")
    assertEqual(C.PvPRankTitle(0), "None")
    assertEqual(C.PvPRankTitle(1), nil, "no side known, no guess")
    assertEqual(C.PvPRankTitle(99, "Horde"), nil, "a title the client lacks")
    assertEqual(C.PvPRankTitle(nil, "Horde"), nil)
    M.PVP_RANK_0_NAME, M.PVP_RANK_5_0, M.PVP_RANK_5_1, M.PVP_RANK_5_1_FEMALE = nil, nil, nil, nil
    local restore, real = T.kit.installSecretValue(M), M.UnitFactionGroup
    assertEqual(C.PvPRankTitle(T.secret(1), "Horde"), nil, "a secret rank")
    M.UnitFactionGroup = function() return "Horde", "Horde" end
    assertEqual(C.UnitFaction("player"), "Horde")
    M.UnitFactionGroup = function() return T.secret("Horde") end
    assertEqual(C.UnitFaction("player"), nil)
    M.UnitFactionGroup = nil
    assertEqual(C.UnitFaction("player"), nil)
    M.UnitFactionGroup = real
    restore()
end)
