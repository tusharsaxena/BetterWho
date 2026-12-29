local _, NS = ...
-- core/CompatInspect.lua — the compat family's second file (compat): what a player's unit shows beyond
-- its identity (the title, the guild and its rank, the faction, the Mythic+ rating), and what an inspect
-- answers beyond the gear (the points spent in each talent tree, every talent's rank and place, the PvP
-- figures and a rank's title), and a link to a stored build that the game opens itself. The gear, the spec and
-- the inspect request itself are core/Compat.lua's.
--
-- WHERE EACH READ COMES FROM. Blizzard's own inspect and talent windows on both clients
-- (Gethe/wow-ui-source, branches live and forever): Blizzard_InspectUI's PvP tab, Blizzard_PlayerSpells'
-- talent frame, and the API documentation beside them. Two of the calls have no documentation file
-- (GetInspectHonorData, GetInspectArenaData), and a few names are missing from the published global lists
-- though Blizzard's own code calls them, so each is looked up at call time and may be absent.
--
-- NO UNIT. The trait config and every PvP call answer for whoever the client inspected LAST and take no
-- unit. This file cannot tell whose figures they are: modules/Inspect.lua asks only while it knows.
--
-- SECRETS. Each value is plain or nil, and a sealed table is never indexed (sealed). A tree whose points
-- cannot be read makes the whole answer nil: a split with a missing part would read as another split.
--
-- LOAD ORDER. LOAD-BEARING: after core/Compat.lua (NS.Compat) and before core/SimSetup.lua, which wraps
-- every NS.Compat member at load.

local Compat = NS.Compat

local function plainNumber(v)
  if Compat.IsSecret(v) or type(v) ~= "number" or v ~= v then return nil end
  return v
end

local function plainText(v)
  if Compat.IsSecret(v) or type(v) ~= "string" or v == "" then return nil end
  return v
end

-- A table answer that can be read, or nil: a secret, one the client says this code may not index
-- (canaccesstable, issecrettable), or no table.
local function readable(t)
  if Compat.IsSecret(t) or type(t) ~= "table" then return nil end
  local can, isSecretTable = _G.canaccesstable, _G.issecrettable
  if can then return can(t) and t or nil end
  if isSecretTable and isSecretTable(t) then return nil end
  return t
end

-- `fn(...)`'s first answer, or nil for no function or a raise.
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if not ok then return nil end
  return v
end

-- `ns[name]` of a client namespace, or nil without either.
local function member(ns, name)
  return type(ns) == "table" and ns[name] or nil
end

--- `unit`'s level, or nil for one the client hides (-1) or hands back as a secret.
--- @param unit string
--- @return number|nil
function Compat.UnitLevel(unit)
  local level = _G.UnitLevel and plainText(unit) and plainNumber(_G.UnitLevel(unit))
  if not level or level <= 0 then return nil end
  return level
end

--- The GUID of the player Blizzard's inspect window was opened on, or nil: Blizzard_InspectUI keeps the unit on
--- its frame (`InspectFrame.unit`) from the request until the window shuts, so it is there before the window shows.
--- @return string|nil
function Compat.InspectWindowGUID()
  local unit = plainText(member(_G.InspectFrame, "unit"))
  return unit and Compat.UnitGUID(unit) or nil
end

-- ── what a unit shows (no inspect needed) ─────────────────────────────────────────────────────

-- A byte of a word: a letter, a digit, or part of a UTF-8 letter.
local function inWord(s, i)
  local b = s:byte(i)
  if not b then return false end
  return b >= 128 or s:find("^%w", i) ~= nil
end

-- Where `name` stands in `s`: as a word of its own first ("Al" in "Alchemist Al"), else anywhere (a
-- client whose titles touch the name). Nil when it is not there.
local function findName(s, name)
  local a, b = s:find(name, 1, true)
  local first, last = a, b
  while a do
    if not inWord(s, a - 1) and not inWord(s, b + 1) then return a, b end
    a, b = s:find(name, a + 1, true)
  end
  return first, last
end

-- `full` as a title pattern around `name`: the name's place is %s and any other % is doubled. False
-- when `full` is the bare name, nil when the name is not in it.
local function titlePattern(full, name)
  if full == name then return false end
  local a, b = findName(full, name)
  if not a then return nil end
  local before, after = full:sub(1, a - 1), full:sub(b + 1)
  if not (before .. after):find("%S") then return false end
  return (before:gsub("%%", "%%%%")) .. "%s" .. (after:gsub("%%", "%%%%"))
end

--- The title `unit` wears (UnitPVPName), as a pattern with %s where the name `name` stands ("Private
--- %s", "%s the Explorer") and every other % doubled; false when the client plainly answers the bare
--- name; nil when it answers a secret, nothing, or text without the name. On WoW Forever `name` is
--- "First Surname" and the answer may hold only the first name, so UnitName's own answer is tried after
--- the whole one. NS.Store.Titled puts a name back into the pattern.
--- @param unit string
--- @param name string the whole character name (Compat.UnitCharacterName)
--- @return string|boolean|nil
function Compat.UnitTitle(unit, name)
  unit, name = plainText(unit), plainText(name)
  local fn = _G.UnitPVPName
  if not (unit and name and fn) then return nil end
  local full = plainText(fn(unit))
  if not full then return nil end
  local title = titlePattern(full, name)
  if title ~= nil then return title end
  local first = UnitName and plainText((UnitName(unit)))
  if not first or first == name then return nil end
  return titlePattern(full, first)
end

--- `unit`'s guild and their rank's name in it (GetGuildInfo), each nil when blank, secret or not known;
--- never a rank without its guild.
--- @param unit string
--- @return string|nil guild, string|nil rank
function Compat.UnitGuild(unit)
  if not (GetGuildInfo and plainText(unit)) then return nil, nil end
  local guild, rank = GetGuildInfo(unit)
  guild = plainText(guild)
  return guild, guild and plainText(rank) or nil
end

--- Whether the player is in a guild, whatever its name says yet; nil when that cannot be told (no API, a secret).
--- @return boolean|nil
function Compat.InGuild()
  if not IsInGuild then return nil end
  local v = IsInGuild()
  if Compat.IsSecret(v) then return nil end
  return v and true or false
end

--- `unit`'s faction token ("Alliance", "Horde", "Neutral"), the player's own for "player", or nil (no API,
--- a secret, none).
--- @param unit string
--- @return string|nil
function Compat.UnitFaction(unit)
  if not (UnitFactionGroup and plainText(unit)) then return nil end
  return plainText((UnitFactionGroup(unit)))
end

--- Whether the player `guid` is a member of the player's party or raid.
--- @param guid string|nil
--- @return boolean
function Compat.GUIDInGroup(guid)
  if not guid then return false end
  for _, token in ipairs(Compat.GroupUnits()) do
    if Compat.UnitGUID(token) == guid then return true end
  end
  return false
end

--- Whether `unit` is in the player's party or raid. A group's own token is, and where the client hides its answer
--- the unit's GUID is looked for among the members' (a secret is never tested, not even for truth).
--- @param unit string
--- @return boolean
function Compat.UnitInGroup(unit)
  if not plainText(unit) then return false end
  if unit:find("^party%d") or unit:find("^raid%d") then return true end
  local hidden = false
  for _, inGroup in ipairs({ UnitInParty or false, UnitInRaid or false }) do
    local answer = inGroup and inGroup(unit)
    if Compat.IsSecret(answer) then
      hidden = true
    elseif answer then
      return true
    end
  end
  return hidden and Compat.GUIDInGroup(Compat.UnitGUID(unit))
end

-- RETAIL, DEAD CODE (#11): the function below answers nil on WoW Forever.
--- `unit`'s Mythic+ rating this season (C_PlayerInfo.GetPlayerMythicPlusRatingSummary), or nil: 0 (no
--- rating, or not loaded), a secret, a raise or no API. Retail's alone, a declaration (clients-§4): WoW
--- Forever has the function and no Mythic+. The client builds a table of every run for each call, so it
--- is asked for the target, the group and an inspect, never for a nameplate.
--- @param unit string
--- @return number|nil
function Compat.MythicPlusRating(unit)
  if not (Compat.ForClient({ "retail" }) and plainText(unit)) then return nil end
  local summary = readable(ask(member(_G.C_PlayerInfo, "GetPlayerMythicPlusRatingSummary"), unit))
  local score = summary and plainNumber(summary.currentSeasonScore)
  if not score or score <= 0 then return nil end
  return score
end

-- ── the inspected player's talent trees ──────────────────────────────────────────────────────

-- The id of the inspect's trait config, or nil with no inspect data.
local function inspectConfigID()
  local valid = ask(member(_G.C_Traits, "HasValidInspectData"))
  if Compat.IsSecret(valid) or valid ~= true then return nil end
  return plainNumber(member(member(_G.Constants, "TraitConsts"), "INSPECT_TRAIT_CONFIG_ID"))
end

-- The id of the player's own trait config, or nil: none, or one with points placed and not applied yet, which the
-- client counts in its answers.
local function ownConfigID()
  local config = plainNumber(ask(member(_G.C_ClassTalents, "GetActiveConfigID")))
  local staged = config and ask(member(_G.C_Traits, "ConfigHasStagedChanges"), config)
  if Compat.IsSecret(staged) or staged then return nil end
  return config
end

-- The trait config to read, the inspect's or with `own` the player's, and its first tree, or nil when there is none or
-- it cannot be read.
local function traitConfig(own)
  local traits = _G.C_Traits
  local config
  if own then config = ownConfigID() else config = inspectConfigID() end
  local info = config and readable(ask(member(traits, "GetConfigInfo"), config))
  local ids = info and readable(info.treeIDs)
  local tree = ids and plainNumber(ids[1])
  if not tree then return nil end
  return config, tree
end

local function byOrder(a, b)
  if a.order ~= b.order then return a.order < b.order end
  return a.id < b.id
end

-- WoW Forever's trees are the groups of the config's one tree: their rows { id, name, icon, order } in
-- display order and their ids, or nil when one cannot be read.
local function groupRows(tree)
  local displays = readable(ask(member(_G.C_Traits, "GetGroupDisplayInfoByTreeID"), tree))
  local rows, ids = {}, {}
  for i, d in ipairs(displays or {}) do
    d = readable(d)
    local id = d and plainNumber(d.groupID)
    if not id then return nil end
    rows[i] = { id = id, name = plainText(d.displayName), icon = plainNumber(d.icon) or plainText(d.icon),
      order = plainNumber(d.orderIndex) or i }
  end
  if #rows == 0 then return nil end
  table.sort(rows, byOrder)
  for i, r in ipairs(rows) do ids[i] = r.id end
  return rows, ids
end

-- The points spent in one group's row: its id and its first currency's `spent`, 0 for a row that plainly
-- has no currency or no `spent`; nil when any of it is secret or sealed.
local function groupSpent(info)
  info = readable(info)
  local id = info and plainNumber(info.traitNodeGroupID)
  if not id then return nil end
  local list = info.currencyInfos
  if list == nil then return id, 0 end
  list = readable(list)
  if not list then return nil end
  if list[1] == nil then return id, 0 end
  local first = readable(list[1])
  if not first then return nil end
  if first.spent == nil then return id, 0 end
  local spent = plainNumber(first.spent)
  if not spent then return nil end
  return id, spent
end

-- WoW Forever leaves a tree nobody put a point in out of its answer (measured 2026-12-26: 13 stored splits,
-- none with an empty tree, and 28 inspects with no split), so a tree with no row has 0 points. With no point
-- anywhere there is no split to show.
local function foreverTrees(config, tree)
  local rows, ids = groupRows(tree)
  if not rows then return nil end
  local infos = readable(ask(member(_G.C_Traits, "GetGroupCurrencyInfo"), config, ids))
  local spent, out, total = {}, {}, 0
  for _, info in ipairs(infos or {}) do
    local id, points = groupSpent(info)
    if not id then return nil end
    spent[id] = points
  end
  for i, r in ipairs(rows) do
    if not r.name then return nil end
    out[i] = { name = r.name, icon = r.icon, points = spent[r.id] or 0 }
    total = total + out[i].points
  end
  if total > 0 then return out end
  return nil, infos ~= nil
end

-- The tree's currencies as { id, spent } in the client's order (the class's first, then the
-- specialization's, then the hero trees'), or nil when one cannot be read.
local function treeCurrencies(config, tree)
  local infos = readable(ask(member(_G.C_Traits, "GetTreeCurrencyInfo"), config, tree, false))
  local out = {}
  for i, info in ipairs(infos or {}) do
    info = readable(info)
    local spent = info and plainNumber(info.spent)
    if not spent then return nil end
    out[i] = { id = plainNumber(info.traitCurrencyID), spent = spent }
  end
  if #out < 2 then return nil end
  return out
end

-- The hero tree in use as { name, points }, or nil when the player has none.
local function heroTree(config, specID, currencies)
  local ids = readable(ask(member(_G.C_ClassTalents, "GetHeroTalentSpecsForClassSpec"), config, specID))
  for _, id in ipairs(ids or {}) do
    id = plainNumber(id)
    local info = id and readable(ask(member(_G.C_Traits, "GetSubTreeInfo"), config, id))
    local active = info and info.isActive
    if info and not Compat.IsSecret(active) and active == true then
      local currency = plainNumber(info.traitCurrencyID)
      for _, c in ipairs(currencies) do
        if currency and c.id == currency then return { name = plainText(info.name), points = c.spent } end
      end
      return nil
    end
  end
  return nil
end

--- A specialization's icon (the spec tree's on the cards), or nil: no such spec, no icon, a raise or no API.
--- @param specID number|nil
--- @return number|string|nil
function Compat.SpecIcon(specID)
  local fn = _G.GetSpecializationInfoByID
  if type(fn) ~= "function" then return nil end
  local ok, _, _, _, icon = pcall(fn, specID)
  return ok and (plainNumber(icon) or plainText(icon)) or nil
end

-- RETAIL, DEAD CODE (#11): the function below.
local function retailTrees(config, tree, specID, classToken)
  if not specID then return nil end
  local currencies = treeCurrencies(config, tree)
  if not currencies then return nil end
  local out = {
    { name = Compat.ClassName(classToken), points = currencies[1].spent },
    { name = Compat.SpecName(specID), icon = Compat.SpecIcon(specID), points = currencies[2].spent },
  }
  out[3] = heroTree(config, specID, currencies)
  return out
end

--- The points the player the client inspected LAST has spent in each talent tree, in tree order,
--- `{ { name, icon, points } }` (`icon` a file id or path, nil where the client gives only an atlas), or
--- nil. WoW Forever: the class's trees. Retail: the class's, the specialization's and the hero tree's,
--- which need the inspected spec's id. It takes no unit: ask only while the inspect is known to be the
--- player's (modules/Inspect.lua).
--- @param specID number|nil
--- @param classToken string|nil
--- @param own boolean|nil the player's own trees, which need no inspect
--- @return table|nil trees
--- @return boolean|nil unspent WoW Forever: the client answered, with no point in any tree
function Compat.InspectTrees(specID, classToken, own)
  local config, tree = traitConfig(own)
  if not config then return nil end
  if Compat.ForClient({ "forever" }) then return foreverTrees(config, tree) end
  return retailTrees(config, tree, plainNumber(specID), classToken)
end

-- ── the inspected player's talents, one by one ──────────────────────────────────────────────

-- The numbers of a list the client answered, or nil when it or one of them cannot be read.
local function plainList(list)
  list = readable(list)
  if not list then return nil end
  local out = {}
  for i, v in ipairs(list) do
    v = plainNumber(v)
    if not v then return nil end
    out[i] = v
  end
  return out
end

-- RETAIL, DEAD CODE (#11): the function below.
-- Retail's trees as a read of the nodes tells them apart: the class's and the specialization's by the currency
-- their talents cost, then each hero tree of the specialization by its id. Nil when one cannot be read.
local function retailSource(config, tree, specID, classToken)
  local currencies = treeCurrencies(config, tree)
  if not currencies then return nil end
  local out = {
    { name = Compat.ClassName(classToken), currency = currencies[1].id },
    { name = Compat.SpecName(specID), icon = Compat.SpecIcon(specID), currency = currencies[2].id },
  }
  local heroes = plainList(ask(member(_G.C_ClassTalents, "GetHeroTalentSpecsForClassSpec"), config, specID))
  for _, id in ipairs(heroes or {}) do
    local info = readable(ask(member(_G.C_Traits, "GetSubTreeInfo"), config, id))
    out[#out + 1] = { name = info and plainText(info.name), sub = id }
  end
  return out
end

local function foreverSource(tree)
  local rows = groupRows(tree)
  if not rows then return nil end
  local out = {}
  for i, r in ipairs(rows) do out[i] = { name = r.name, icon = r.icon, group = r.id } end
  return out
end

--- What a read of the talents of the player the client inspected LAST starts from, or nil: { key, build,
--- config, grouped, trees, nodes }. `key` names the layout (the class token on WoW Forever, "class:specID" on
--- Retail), `build` the game's build, `nodes` the ids of every node, `trees` { name, icon } with what its nodes
--- have in common: `group` (WoW Forever, where `grouped` is true), `currency` or `sub`. Ask only while the
--- inspect is known to be the player's.
--- @param specID number|nil
--- @param classToken string|nil
--- @param own boolean|nil the player's own talents, which need no inspect
--- @return table|nil
function Compat.InspectTalentSource(specID, classToken, own)
  local config, tree = traitConfig(own)
  classToken, specID = plainText(classToken), plainNumber(specID)
  if not (config and classToken) then return nil end
  local grouped, key, trees = Compat.ForClient({ "forever" }), classToken, nil
  if grouped then
    trees = foreverSource(tree)
  elseif specID then
    key, trees = ("%s:%d"):format(classToken, specID), retailSource(config, tree, specID, classToken)
  end
  local nodes = trees and plainList(ask(member(_G.C_Traits, "GetTreeNodes"), tree))
  if not (nodes and nodes[1]) then return nil end
  local ok, _, build = pcall(_G.GetBuildInfo)
  return { key = key, build = ok and plainText(build) or nil, config = config, grouped = grouped, trees = trees,
    nodes = nodes }
end

-- The entry a player chose on a node that offers several, false when it cannot be read, nil with no choice.
local function chosenEntry(info, entries)
  if #entries < 2 or info.activeEntry == nil then return nil end
  local active = readable(info.activeEntry)
  return active and plainNumber(active.entryID) or false
end

--- One node of the inspected player's talents: { id, rank, max, x, y, visible, entries, groups, sub, entry }.
--- `rank` counts granted points too, `sub` is a hero tree's id, `entry` the one chosen of several. Nil when
--- the client has no such node, false when it will not say plainly.
--- @param config number
--- @param id number
--- @return table|boolean|nil
function Compat.InspectNode(config, id)
  local raw = ask(member(_G.C_Traits, "GetNodeInfo"), config, id)
  if not Compat.IsSecret(raw) and raw == nil then return nil end
  local info = readable(raw)
  if not info then return false end
  local out = { id = id, rank = plainNumber(info.activeRank), max = plainNumber(info.maxRanks),
    x = plainNumber(info.posX), y = plainNumber(info.posY), entries = plainList(info.entryIDs),
    groups = plainList(info.groupIDs) }
  if not (out.rank and out.max and out.x and out.y and out.entries) then return false end
  if Compat.IsSecret(info.isVisible) or Compat.IsSecret(info.subTreeID) then return false end
  out.visible, out.sub = info.isVisible ~= false, plainNumber(info.subTreeID)
  local entry = chosenEntry(info, out.entries)
  if entry == false then return false end
  out.entry = entry
  return out
end

--- The currency a node's talent costs, or nil: free, a secret or no API.
--- @param config number
--- @param id number
--- @return number|nil
function Compat.InspectNodeCurrency(config, id)
  local costs = readable(ask(member(_G.C_Traits, "GetNodeCost"), config, id))
  local first = costs and readable(costs[1])
  return first and plainNumber(first.ID) or nil
end

--- A spell's icon, or nil: a secret, none or no API.
--- @param spell number
--- @return number|string|nil
function Compat.SpellIcon(spell)
  local icon = ask(member(_G.C_Spell, "GetSpellTexture"), spell)
  return plainNumber(icon) or plainText(icon)
end

--- The spell of one entry of a node, and its icon; nil for an entry that is no spell.
--- @param config number
--- @param entryID number
--- @return number|nil spell, number|string|nil icon
function Compat.InspectEntry(config, entryID)
  local traits = _G.C_Traits
  local entry = readable(ask(member(traits, "GetEntryInfo"), config, entryID))
  local def = entry and plainNumber(entry.definitionID)
  local info = def and readable(ask(member(traits, "GetDefinitionInfo"), def))
  local spell = info and (plainNumber(info.spellID) or plainNumber(info.overriddenSpellID))
  if not spell then return nil end
  return spell, plainNumber(info.overrideIcon) or Compat.SpellIcon(spell)
end

-- ── the inspected player's PvP figures ───────────────────────────────────────────────────────

--- Whether this client answers an inspected player's PvP figures at all (GetInspectHonorData), so an
--- inspect is worth holding for INSPECT_HONOR_UPDATE.
--- @return boolean
function Compat.HasInspectPvP()
  return type(_G.GetInspectHonorData) == "function"
end

-- A rating worth keeping: plain and above 0.
local function rating(v)
  v = plainNumber(v)
  if not v or v <= 0 then return nil end
  return v
end

-- RETAIL, DEAD CODE (#11): the function below answers nil on WoW Forever.
-- Retail's rated brackets, each left out at 0; nil with none.
local function ratings()
  if not Compat.ForClient({ "retail" }) then return nil end
  local pd = _G.C_PaperDollInfo
  local function of(name)
    local data = readable(ask(member(pd, name)))
    return data and rating(data.rating) or nil
  end
  local out = {
    v2 = rating(ask(_G.GetInspectArenaData, 1)), v3 = rating(ask(_G.GetInspectArenaData, 2)),
    rbg = of("GetInspectRatedBGData"), shuffle = of("GetInspectRatedSoloShuffleData"),
    blitz = of("GetInspectRatedBGBlitzData"),
  }
  return next(out) and out or nil
end

--- WoW Forever's own title for the PvP rank `rank` ("Sergeant"), or nil: a side not known, or a client
--- without the PVP_RANK_* strings. Read as Blizzard's inspect window reads it: the strings count from
--- Enum.PvPRanks.Rank_1 (5), end in _1 for the Alliance and _0 for the Horde, and a woman's title, where
--- there is one, ends in _FEMALE.
--- @param rank number the rank's number, 0 for none
--- @param faction string|nil "Alliance" or "Horde"
--- @param sex number|nil UnitSex's numbering (3 is female)
--- @return string|nil
function Compat.PvPRankTitle(rank, faction, sex)
  rank = plainNumber(rank)
  if not rank then return nil end
  if rank <= 0 then return plainText(_G.PVP_RANK_0_NAME) end
  local side = faction == "Alliance" and 1 or faction == "Horde" and 0
  if not side then return nil end
  local key = ("PVP_RANK_%d_%d"):format(rank + 4, side)
  return sex == 3 and plainText(_G[key .. "_FEMALE"]) or plainText(_G[key])
end

--- The player's own equipped item level (GetAverageItemLevel's second answer), or nil: 0, a secret answer or no API.
--- @return number|nil
function Compat.PlayerItemLevel()
  local fn = _G.GetAverageItemLevel
  if type(fn) ~= "function" then return nil end
  local ok, _, equipped = pcall(fn)
  equipped = ok and plainNumber(equipped)
  return equipped and equipped > 0 and equipped or nil
end

--- The player's own specialization id (C_SpecializationInfo), or nil: none, a secret or no API.
--- @return number|nil
function Compat.OwnSpecID()
  local si = _G.C_SpecializationInfo
  local index = plainNumber(ask(member(si, "GetSpecialization")))
  local id = index and plainNumber(ask(member(si, "GetSpecializationInfo"), index))
  return id and id > 0 and id or nil
end

--- The player's own talents as the client's loadout string, or nil: no talents, points not applied yet, or no answer.
--- @return string|nil
function Compat.OwnTalents()
  local config = ownConfigID()
  return config and plainText(ask(member(_G.C_Traits, "GenerateImportString"), config)) or nil
end

-- The faction whose renown is the PvP rank on WoW Forever (Blizzard_UIPanels_Game/Camelot/PVPRankFrame.lua).
local PVP_RANK_FACTION = 2800

--- The player's own PvP figures in Compat.InspectPvP's shape, `{ honor, kills }`, or nil. WoW Forever's alone.
--- @return table|nil
function Compat.OwnPvP()
  if not Compat.ForClient({ "forever" }) then return nil end
  local info = readable(ask(member(_G.C_MajorFactions, "GetMajorFactionProgressionInfo"), PVP_RANK_FACTION))
  local out = { honor = info and plainNumber(info.renownLevel), kills = plainNumber(ask(_G.GetPVPLifetimeStats)) }
  return next(out) and out or nil
end

-- The weapons that are not simply "weapon", by subclass: bows, guns and crossbows, thrown, wands, fishing poles.
local WEAPON_KIND = { [2] = "ranged", [3] = "ranged", [18] = "ranged", [16] = "thrown", [19] = "wand", [20] = "pole" }
local ARMOR_KIND = { INVTYPE_SHIELD = "shield", INVTYPE_HOLDABLE = "held" }

--- What kind of item a link is, by the client's own item data (C_Item.GetItemInfoInstant, then GetItemInfoInstant): "weapon",
--- "ranged", "thrown", "wand", "pole", "shield", "held" or "other", and whether it takes both hands. Nil for no link, a
--- secret, or an item the client does not know.
--- @param link string
--- @return string|nil kind, boolean|nil both
function Compat.ItemKind(link)
  link = plainText(link)
  local fn = member(_G.C_Item, "GetItemInfoInstant") or _G.GetItemInfoInstant
  if not link or type(fn) ~= "function" then return nil end
  local ok, _, _, _, equip, _, class, sub = pcall(fn, link)
  if not ok or not plainNumber(class) then return nil end
  equip = plainText(equip)
  if class ~= 2 then return ARMOR_KIND[equip or ""] or "other", false end
  local kind = WEAPON_KIND[plainNumber(sub) or 0] or "weapon"
  return kind, kind == "ranged" or equip == "INVTYPE_2HWEAPON" or kind == "pole"
end

-- ── a link to a stored build (docs/taint.md, probe P-TALENTLINK) ───────────────────────────────

local BUILD_LINK = "talentbuild"
local LINK_TEMPLATE = "InlineHyperlinkFrameTemplate"
local BASE64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local HEADER_BITS, HASH_BYTES = 152, 16   -- what a build's text starts with: version 8, specialization 16, hash 16 x 8

-- The number in the `width` bits of the build `text` from bit `at` (0 the first) on, six to a character, the lowest first.
local function bitsOf(text, at, width)
  local v = 0
  for i = 0, width - 1 do
    local pos = at + i
    local c = math.floor(pos / 6) + 1
    local six = (BASE64:find(text:sub(c, c), 1, true) or 1) - 1
    v = v + math.floor(six / 2 ^ (pos % 6)) % 2 * 2 ^ i
  end
  return v
end

-- Whether the build `text` was made for the talent trees its specialization has now, by the hash of them it carries. The
-- game asks this when a build is imported and not when one is looked at, where another patch's build shows wrong
-- talents. A build with no hash (all zero) passes, as it does there; a client that cannot say does not.
local function isOfTheseTrees(text)
  local tree = plainNumber(ask(member(_G.C_ClassTalents, "GetTraitTreeForSpec"), bitsOf(text, 8, 16)))
  local now = tree and ask(member(_G.C_Traits, "GetTreeHash"), tree)
  if type(now) ~= "table" then return false end
  local same, empty = true, true
  for i = 1, HASH_BYTES do
    local byte = bitsOf(text, 24 + (i - 1) * 8, 8)
    same = same and byte == plainNumber(now[i])
    empty = empty and byte == 0
  end
  return same or empty
end

--- A frame in `parent` whose links the game opens itself, made from Blizzard's template, or nil on a client without
--- it. Set no script for its click and write no field on it: either would put this addon on the click's path.
--- @param parent table
--- @return table|nil
function Compat.NewLinkFrame(parent)
  local ok, frame = pcall(CreateFrame, "Frame", nil, parent, LINK_TEMPLATE)
  return ok and type(frame) == "table" and frame or nil
end

-- Whether `text` is a build this client would open as it was saved.
local function isReadable(text)
  if #text * 6 < HEADER_BITS or text:find("[^%w+/=]") then return false end
  local version = plainNumber(ask(member(_G.C_Traits, "GetLoadoutSerializationVersion")))
  return version ~= nil and bitsOf(text, 0, 8) == version and isOfTheseTrees(text)
end

--- `words` as a link to the talent build `text` of a player of `level`, or nil when the client would not open it: no
--- such link type, a text that is no build or cut short, or one written in another version than the client reads or for
--- other talent trees than today's. The words carry no
--- color, so they take their font string's.
--- @param text string
--- @param level number
--- @param words string
--- @return string|nil
function Compat.TalentBuildLink(text, level, words)
  text, level = plainText(text), plainNumber(level)
  if not (text and level) then return nil end
  if ask(member(_G.LinkUtil, "IsLinkHandlerRegistered"), BUILD_LINK) ~= true then return nil end
  if not isReadable(text) then return nil end
  return ("|H%s:0:%d:%s|h%s|h"):format(BUILD_LINK, level, text, words)
end

--- The PvP figures of the player the client inspected LAST, once INSPECT_HONOR_UPDATE has come:
--- `{ honor, kills, ratings = { v2, v3, rbg, shuffle, blitz } }`, or nil. `honor` is the honor level (on
--- WoW Forever the PvP rank, 0 for none), `kills` the lifetime honorable kills; each is nil when secret
--- or missing, a rating of 0 is left out, and `ratings` is nil with none (always on WoW Forever). It takes
--- no unit: ask only while the inspect is known to be the player's (modules/Inspect.lua).
--- @return table|nil
function Compat.InspectPvP()
  if not Compat.HasInspectPvP() then return nil end
  local ok, _, _, _, _, kills, _, honor = pcall(_G.GetInspectHonorData)
  if not ok then return nil end
  local out = { honor = plainNumber(honor), kills = plainNumber(kills), ratings = ratings() }
  return next(out) and out or nil
end
