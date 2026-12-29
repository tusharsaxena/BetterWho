local _, NS = ...
-- core/Compat.lua — the compat family's root (compat): every client read Better Who makes goes
-- through NS.Compat, so feature modules never touch a varying or deprecated API directly.
--
-- THE CLIENT (clients-§3). The client questions (IsForever, IsRetail, ClientKey, ForClient) and the
-- character-name readers (RegionalNames, UnitCharacterName, CharacterKey, RealmKey) are
-- LibKa0s-Compat-1.0 members (vendored in libs/LibKa0s/Compat.lua, loaded by LibKa0s.xml), so this
-- file routes them, each with its library-absent stub, rather than re-implementing them. This is the
-- ONE file in the addon that reads a WOW_PROJECT_* constant or RegionalUniqueNamesEnabled; every
-- other file asks NS.Compat. Feature presence on a client is a declaration through ForClient
-- (clients-§4), never feature detection.
--
-- THE STUBS are the library's bodies, globals read bare at call time, so an install missing
-- LibKa0s answers the client questions exactly as one with it. The character keys (CharacterKey,
-- RealmKey) answer nil without the library: they mirror AceDB-3.0's key block, and a second copy of
-- it here would be one more place for the two to drift. A secret part is never answered or joined.
--
-- THE WORLD. InCombatLockdown, IsInInstance and IsInGroup are read here so the in-game simulator
-- can answer them (core/SimSetup.lua wraps every member that is not a fact of the install), and so
-- the simulator's refusals read the same seam the rest of the addon reads.
--
-- THE PROBED SEAMS (/who, inspect, menus, the roster's classes, races and max level, and the sighting
-- reads: a player unit's facts, the zone, the group's units), and Blizzard's /who surfaces (the typed
-- /who's slash entry, the Who list's frames, the chat filter; docs/taint.md). Each reads its
-- client the way docs/forever-probes.md says the code assumes, so a probe that answers otherwise is
-- a finding in one place, never a crash. The class and race lists are per-client seed data, two
-- lists picked once by ClientKey (clients-§5), never one Retail list filtered at run time.
--
-- RETAIL IS DEAD CODE FOR NOW. The addon ships on WoW Forever alone since 2026-12-27 and its TOC keeps it off Retail, so no
-- branch or data list for Retail ever runs, here or in any file: `ForClient({ "retail" })`, IsRetail, `clients = { "retail" }`
-- and every `retail = ` list. They wait for the port (BetterWho#11), are tested by nothing, and are marked
-- "RETAIL, DEAD CODE (#11)" where they are more than a word. What to do about them: CLAUDE.md, "Retail code is dead code".
--
-- THE SECOND FILE. core/CompatInspect.lua adds what a unit shows beyond its identity and what an inspect
-- answers beyond the gear, under the same rules.
--
-- LOAD-BEARING POSITION: straight after core/Namespace.lua and before core/SimSetup.lua, which wraps
-- every NS.Compat function member at load (Sim-1.0 host contract H2). Read inside functions only.

NS.Compat = NS.Compat or {}
local Compat = NS.Compat
local CompatLib = LibStub and LibStub("LibKa0s-Compat-1.0", true)

--- True when `v` is a 12.0 secret value: the library's guard, else the same one-rung body.
local isSecret = CompatLib and CompatLib.IsSecret or function(v)
  return issecretvalue ~= nil and issecretvalue(v) and true or false
end

-- A plain (non-secret) string, or nil.
local function plainString(v)
  if isSecret(v) or type(v) ~= "string" then return nil end
  return v
end

-- ── The client: LibKa0s-Compat-1.0's, with the stub arm (clients-§3) ──────────────────────────
-- The nil guard keeps a client with neither constant from reading as Forever (nil == nil).

local function isForeverStub()
  return WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
end

local function isRetailStub()
  return WOW_PROJECT_MAINLINE ~= nil and WOW_PROJECT_ID == WOW_PROJECT_MAINLINE and not isForeverStub()
end

local function clientKeyStub()
  if isForeverStub() then return "forever" end
  if isRetailStub() then return "retail" end
  return nil
end

local CLIENT_TOKENS = { retail = true, forever = true, both = true }

local function forClientStub(clients)
  if clients == nil or clients == "both" then return true end
  if type(clients) ~= "table" then error('ForClient: unknown client "' .. tostring(clients) .. '"', 2) end
  local key, hit = clientKeyStub(), false
  for _, token in ipairs(clients) do
    if not CLIENT_TOKENS[token] then error('ForClient: unknown client "' .. tostring(token) .. '"', 2) end
    hit = hit or token == "both" or token == key
  end
  return hit
end

--- Whether this is a WoW Forever client. Exactly one boolean.
Compat.IsForever = CompatLib and CompatLib.IsForever or isForeverStub

--- Whether this is a Retail client (the mainline project id and NOT Forever). Exactly one boolean.
Compat.IsRetail = CompatLib and CompatLib.IsRetail or isRetailStub

--- The client's key: "retail", "forever", or nil when the project constants say neither. The key a
--- per-client table is seeded by, once (clients-§5).
Compat.ClientKey = CompatLib and CompatLib.ClientKey or clientKeyStub

--- Whether a `clients` declaration (nil, "both", or an array of "retail" / "forever" / "both")
--- includes this client; nil means both (clients-§4). An unknown token raises on any client.
Compat.ForClient = CompatLib and CompatLib.ForClient or forClientStub

-- ── The character's name (forever-quirks-§4) ──────────────────────────────────────────────────

--- Whether character names are unique per region (true on WoW Forever, where a character is its
--- first name and surname together and carries no realm). False where the switch is absent.
--- @return boolean
Compat.RegionalNames = CompatLib and CompatLib.RegionalNames or function()
  return RegionalUniqueNamesEnabled ~= nil and RegionalUniqueNamesEnabled() == true
end

--- A unit's whole character name and its realm: "Traxex Silentshot" and a nil realm with regional
--- names (WoW Forever); UnitName's name and realm otherwise (the realm nil on the player's own).
--- With the library absent, the library's own answer from UnitName: with regional names its second
--- value is the SURNAME, joined into the name and never read as a realm (BL-REV: dropping it gave
--- two Forever characters who share a first name one record key). The name is nil for no unit, a
--- secret or ""; the realm nil for a secret or "".
--- @param unit string
--- @return string|nil name, string|nil realm
function Compat.UnitCharacterName(unit)
  local read = CompatLib and CompatLib.UnitCharacterName or UnitName
  if not (unit and read) then return nil end
  local name, realm = read(unit)
  name = plainString(name)
  if not name or name == "" then return nil end
  realm = plainString(realm)
  if realm == "" then realm = nil end
  if not CompatLib and Compat.RegionalNames() then
    if realm then name = name .. " " .. realm end
    realm = nil
  end
  return name, realm
end

--- The player's character key, AceDB-3.0's: "First Surname" with regional names, "Name - Realm"
--- otherwise. Nil until the client can answer, for a secret, and with the library absent.
--- @return string|nil
function Compat.CharacterKey()
  if not (CompatLib and CompatLib.CharacterKey) then return nil end
  return plainString(CompatLib.CharacterKey())
end

--- The player's realm key, AceDB-3.0's: the ruleset ("Hardcore", "RP-PvP", "RP", "PvP", "PvE")
--- with regional names, GetRealmName() otherwise. Nil until the client can answer, for a secret,
--- and with the library absent.
--- @return string|nil
function Compat.RealmKey()
  if not (CompatLib and CompatLib.RealmKey) then return nil end
  return plainString(CompatLib.RealmKey())
end

-- ── The world the simulator can answer ────────────────────────────────────────────────────────

--- Whether the player's combat lockdown is on. False where the API is absent.
--- @return boolean
function Compat.InCombatLockdown()
  return InCombatLockdown ~= nil and InCombatLockdown() == true
end

--- Whether the player is in an instance, and its type ("party", "raid", "pvp", "arena",
--- "scenario"), or false and "none".
--- @return boolean, string
function Compat.IsInInstance()
  if IsInInstance == nil then return false, "none" end
  local inside, kind = IsInInstance()
  return inside == true, kind or "none"
end

--- Whether the player is in a party or raid. False where the API is absent.
--- @return boolean
function Compat.IsInGroup()
  return IsInGroup ~= nil and IsInGroup() == true
end

-- ── Secret values ─────────────────────────────────────────────────────────────────────────────

--- True when `v` is a 12.0 secret value (LibKa0s-Compat-1.0's guard, else one issecretvalue rung).
--- A secret is skipped, never stored, compared or joined (spec §6.1).
--- @param v any
--- @return boolean
function Compat.IsSecret(v)
  return isSecret(v)
end

local function plainNumber(v)
  if isSecret(v) or type(v) ~= "number" then return nil end
  return v
end

local function plainText(v)
  v = plainString(v)
  if v == "" then return nil end
  return v
end

-- ── The roster: classes, races, max level (per-client seed data, clients-§5) ──────────────────

-- Class tokens (classFile). Forever's class ids skip 6 and 10 (forever-quirks-§5), so the list is a
-- declaration, never a 1..GetNumClasses() loop (probe P-CLASS).
local CLASSES = {
  -- RETAIL, DEAD CODE (#11)
  retail = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE",
             "WARLOCK", "MONK", "DRUID", "DEMONHUNTER", "EVOKER" },
  forever = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" },
}

-- Race names as /who's r-"…" filter takes them (enUS), with the faction that can see them. "both" is
-- a neutral race either faction plays. /who lists the player's own faction only (probe P-WHO5).
local RACES = {
  -- RETAIL, DEAD CODE (#11)
  retail = {
    { "Human", "Alliance" }, { "Dwarf", "Alliance" }, { "Night Elf", "Alliance" }, { "Gnome", "Alliance" },
    { "Draenei", "Alliance" }, { "Worgen", "Alliance" }, { "Void Elf", "Alliance" },
    { "Lightforged Draenei", "Alliance" }, { "Dark Iron Dwarf", "Alliance" }, { "Kul Tiran", "Alliance" },
    { "Mechagnome", "Alliance" },
    { "Orc", "Horde" }, { "Undead", "Horde" }, { "Tauren", "Horde" }, { "Troll", "Horde" },
    { "Blood Elf", "Horde" }, { "Goblin", "Horde" }, { "Nightborne", "Horde" },
    { "Highmountain Tauren", "Horde" }, { "Mag'har Orc", "Horde" }, { "Zandalari Troll", "Horde" },
    { "Vulpera", "Horde" },
    { "Pandaren", "both" }, { "Dracthyr", "both" }, { "Earthen", "both" }, { "Haranir", "both" },
  },
  forever = {
    { "Human", "Alliance" }, { "Dwarf", "Alliance" }, { "Night Elf", "Alliance" }, { "Gnome", "Alliance" },
    { "High Order Skyborne", "Alliance" },
    { "Orc", "Horde" }, { "Undead", "Horde" }, { "Tauren", "Horde" }, { "Troll", "Horde" },
    { "Windshaper Skyborne", "Horde" },   -- both Skyborne: ChrRaces 95 and 96 of 1.60.1.71619, one token
  },
}

-- A race's token (the client's own word for it, the same in every language) -> its faction.
local raceSides

--- The faction the race `token` ("NightElf", "Scourge"), or its English name ("Night Elf", "Undead"), belongs to, or nil for one either plays or not known.
--- @param token string|nil
--- @return string|nil
function Compat.RaceFaction(token)
  if not raceSides then
    raceSides = { Scourge = "Horde" }
    for _, races in pairs(RACES) do
      for _, row in ipairs(races) do
        if row[2] ~= "both" then raceSides[row[1]], raceSides[(row[1]:gsub("[ ']", ""))] = row[2], row[2] end
      end
    end
  end
  return token and raceSides[token] or nil
end

-- RETAIL, DEAD CODE (#11): the `retail` level below.
-- The level cap when the client cannot answer (probe P-LEVEL): Midnight's on Retail, vanilla's on Forever.
local MAX_LEVEL = { retail = 90, forever = 60 }

-- Picked once, at first use, by ClientKey (clients-§5); Retail's when the client says neither.
local seedKey
local function seed()
  if not seedKey then seedKey = Compat.ClientKey() == "forever" and "forever" or "retail" end
  return seedKey
end

--- This client's class tokens ("WARRIOR", ...), a fresh copy the caller may change. The split planner
--- divides a single level still at the /who cap by these.
--- @return string[]
function Compat.Classes()
  local out = {}
  for i, token in ipairs(CLASSES[seed()]) do out[i] = token end
  return out
end

--- A class token's display name as /who's c-"…" filter takes it (LOCALIZED_CLASS_NAMES_MALE), else
--- the token itself. Nil for a secret or a non-string token.
--- @param token string
--- @return string|nil
function Compat.ClassName(token)
  token = plainText(token)
  if not token then return nil end
  local names = LOCALIZED_CLASS_NAMES_MALE
  return type(names) == "table" and plainText(names[token]) or token
end

--- A class token's color as r, g, b (the Search tab's Class column): C_ClassColor.GetClassColor, then
--- the RAID_CLASS_COLORS table. Nil for an unknown class, a secret answer or neither source.
--- @param token string
--- @return number|nil r, number|nil g, number|nil b
function Compat.ClassColor(token)
  token = plainText(token)
  if not token then return nil end
  local api = C_ClassColor and C_ClassColor.GetClassColor
  local c = api and api(token)
  if c == nil and type(RAID_CLASS_COLORS) == "table" then c = RAID_CLASS_COLORS[token] end
  if isSecret(c) or type(c) ~= "table" then return nil end
  local r, g, b = plainNumber(c.r), plainNumber(c.g), plainNumber(c.b)
  if not (r and g and b) then return nil end
  return r, g, b
end

--- A class token's icon as an atlas name ("classicon-warrior", the class mark on both cards), or nil: no
--- token, or a client that does not hold the atlas (C_Texture.GetAtlasInfo), which would draw nothing.
--- @param token string
--- @return string|nil
function Compat.ClassIcon(token)
  token = plainText(token)
  local tex = C_Texture
  if not (token and type(tex) == "table" and type(tex.GetAtlasInfo) == "function") then return nil end
  local atlas = "classicon-" .. token:lower()
  local ok, info = pcall(tex.GetAtlasInfo, atlas)
  return ok and type(info) == "table" and atlas or nil
end

--- This client's race names the player's /who can return: the player's faction's and the neutral
--- ones, or every race when the faction is not known (a fresh copy).
--- @return string[]
function Compat.Races()
  local faction = UnitFactionGroup and plainText((UnitFactionGroup("player")))
  if faction ~= "Alliance" and faction ~= "Horde" then faction = nil end
  local out = {}
  for _, row in ipairs(RACES[seed()]) do
    if not faction or row[2] == "both" or row[2] == faction then out[#out + 1] = row[1] end
  end
  return out
end

--- The highest level any character on this client can be: GetMaxLevelForLatestExpansion when it
--- answers a plain positive number, else this client's seeded cap. Never the player's own expansion
--- cap (GetMaxLevelForPlayerExpansion): the planner searches other players, and an account behind the
--- latest expansion would plan no band above its own cap.
--- @return number
function Compat.MaxLevel()
  local v = GetMaxLevelForLatestExpansion and plainNumber(GetMaxLevelForLatestExpansion())
  if v and v > 0 then return v end
  return MAX_LEVEL[seed()]
end

-- ── /who (probes P-WHO1..P-WHO8) ──────────────────────────────────────────────────────────────

--- Send a /who query (C_FriendList.SendWho). The client allows it only from a hardware-event path
--- (P-WHO1), so callers are click and slash handlers. `origin` names an Enum.SocialWhoOrigin member
--- ("Chat" for a typed line, as Blizzard's own /who sends it); a client without the enum, or without
--- that member, gets the query alone. False with no API or an empty query.
--- @param text string
--- @param origin string|nil
--- @return boolean
function Compat.SendWho(text, origin)
  local fl = C_FriendList
  text = plainText(text)
  if not (text and fl and fl.SendWho) then return false end
  local enum = type(_G.Enum) == "table" and _G.Enum.SocialWhoOrigin
  local o = type(origin) == "string" and type(enum) == "table" and enum[origin] or nil
  if o ~= nil then fl.SendWho(text, o) else fl.SendWho(text) end
  return true
end

--- Route the next /who replies to the Who list (true) or to chat (false), C_FriendList.SetWhoToUi.
--- With the list, every reply fires WHO_LIST_UPDATE; with chat, a small one may print there instead
--- (P-WHO4). False with no API.
--- @param on boolean
--- @return boolean
function Compat.SetWhoToUi(on)
  local fl = C_FriendList
  if not (fl and fl.SetWhoToUi) then return false end
  fl.SetWhoToUi(on and true or false)
  return true
end

--- How many rows the last /who reply holds, and how many matched in total (the server caps the rows
--- at 50, P-WHO3). 0, 0 with no API; a secret count reads 0.
--- @return number shown, number total
function Compat.WhoCount()
  local fl = C_FriendList
  if not (fl and fl.GetNumWhoResults) then return 0, 0 end
  local shown, total = fl.GetNumWhoResults()
  shown = plainNumber(shown) or 0
  return shown, plainNumber(total) or shown
end

-- A /who row's `gender` is Enum.UnitSex (0 male, 1 female, 2 none); a unit's UnitSex answers 2 male,
-- 3 female, 1 unknown. The person stores UnitSex's scheme alone (docs/schema.md), so the row's value
-- is mapped onto it; "none" and anything else read as unknown (nil), never a value that overwrites a
-- known one (P-WHO2 confirms Forever's field).
local WHO_SEX = { [0] = 2, [1] = 3 }

-- A listed character's whole name as name and realm: with regional names (WoW Forever, forever-quirks-§4) the
-- name is whole and the realm nil; otherwise "Name-Realm" is split at its first hyphen (a character name never
-- holds one).
local function listedName(full)
  if not Compat.RegionalNames() then
    local n, r = full:match("^([^%-]+)%-(.+)$")
    if n then return n, r end
  end
  return full, nil
end

--- Row `i` of the last /who reply as a plain table, each field skipped when secret or blank (except
--- the guild, "" for a guildless player, the store's known "no guild"):
--- { name, realm, fullName, guild, level, race, class, classToken, zone, sex (UnitSex's 2/3) }, the name and
--- realm as listedName has them. Nil when the row or its name is missing or secret (P-WHO2, P-WHO8).
--- @param i number
--- @return table|nil
function Compat.WhoInfo(i)
  local fl = C_FriendList
  if not (fl and fl.GetWhoInfo and plainNumber(i)) then return nil end
  local row = fl.GetWhoInfo(i)
  if isSecret(row) or type(row) ~= "table" then return nil end
  local full = plainText(row.fullName)
  if not full then return nil end
  local name, realm = listedName(full)
  return {
    name = name, realm = realm, fullName = full,
    -- "" is a plain empty guild, a known guildless player (BW-CAPTURE); a secret is skipped
    guild = plainString(row.fullGuildName),
    level = plainNumber(row.level),
    race = plainText(row.raceStr),
    class = plainText(row.classStr),
    classToken = plainText(row.filename),
    zone = plainText(row.area),
    sex = WHO_SEX[plainNumber(row.gender) or -1],
  }
end

-- ── The player's guild list (modules/GuildRoster.lua, probe P-ROSTER) ────────────────────────
-- C_GuildInfo.GuildRoster asks the server for the list, at most about every 10 seconds, and needs no hardware
-- event; GUILD_ROSTER_UPDATE follows. The reads answer what the client holds, which may be old until then. In
-- Retail combat an answer may be secret. SetGuildRosterShowOffline is the player's own choice: never called.

--- Ask the server for the player's guild list. False with no API.
--- @return boolean
function Compat.RequestGuildRoster()
  local gi = C_GuildInfo
  if not (gi and gi.GuildRoster) then return false end
  gi.GuildRoster()
  return true
end

--- How many members the client's guild list holds, and how many of them are online in the game. 0, 0 with no
--- API, no guild or secret counts.
--- @return number total, number online
function Compat.GuildRosterCount()
  if not GetNumGuildMembers then return 0, 0 end
  local total, online = GetNumGuildMembers()
  return plainNumber(total) or 0, plainNumber(online) or 0
end

--- Member `i` of the guild list while they are online in the game, in WhoInfo's shape: { name, realm, fullName,
--- level, class, classToken, zone }, each field but the name skipped when secret or blank (the list has no race).
--- Else nil and why: "offline" (the phone app is no presence in the game), "secret" for one whose name or
--- presence cannot be read, or nil for no such member.
--- @param i number
--- @return table|nil row, string|nil why
function Compat.GuildMember(i)
  if not (GetGuildRosterInfo and plainNumber(i)) then return nil end
  local full, _, _, level, class, zone, _, _, online, _, token, _, _, mobile = GetGuildRosterInfo(i)
  if isSecret(full) or isSecret(online) or isSecret(mobile) then return nil, "secret" end
  full = plainText(full)
  if not full then return nil end
  if not online or mobile then return nil, "offline" end
  local name, realm = listedName(full)
  return { name = name, realm = realm, fullName = full, level = plainNumber(level), class = plainText(class),
    classToken = plainText(token), zone = plainText(zone) }
end

-- ── Blizzard's /who surfaces (modules/WhoHook.lua; docs/taint.md, probes P-WHO4, P-WHO9) ──────
-- The typed /who's handler lives in SlashCmdList.WHO on both clients (Blizzard_ChatFrameBase's
-- Shared/SlashCommands.lua). The Who list differs: on Retail it is FriendsFrame's WhoFrame tab, and
-- FriendsFrame hears WHO_LIST_UPDATE; on WoW Forever it is LFGWhoListFrame, the third tab of
-- LFGParentFrame (Blizzard_GroupFinder_VanillaStyle), which hears the event itself. Either one shows
-- its window on every reply. Names per client, picked once by ClientKey (clients-§5).
local WHO_LIST = {
  -- RETAIL, DEAD CODE (#11)
  retail  = { events = "FriendsFrame", list = "WhoFrame", dock = "FriendsFrame" },
  forever = { events = "LFGWhoListFrame", list = "LFGWhoListFrame", dock = "LFGParentFrame" },
}

-- A frame-like table (it answers the methods the hook calls), or nil.
local function frameish(v)
  if type(v) ~= "table" then return nil end
  for _, m in ipairs({ "RegisterEvent", "UnregisterEvent", "IsEventRegistered", "HookScript", "IsVisible" }) do
    if type(v[m]) ~= "function" then return nil end
  end
  return v
end

--- Blizzard's Who list as `{ events, list, dock }`: the frame that hears WHO_LIST_UPDATE, the tab
--- whose OnShow means the player opened the list, and the window Better Who docks beside. Nil while
--- the list's Blizzard addon is not loaded (each answer read at call time).
--- @return table|nil
function Compat.WhoListFrames()
  local names = WHO_LIST[seed()]
  local events, list, dock = frameish(_G[names.events]), frameish(_G[names.list]), _G[names.dock]
  if not (events and list and type(dock) == "table") then return nil end
  return { events = events, list = list, dock = dock }
end

--- Whether Blizzard's Who list is on screen (Retail WhoFrame, WoW Forever LFGWhoListFrame). Blizzard keeps
--- SetWhoToUi equal to this: each list's OnShow sets it true and its OnHide false (wow-ui-source: Retail
--- Blizzard_FriendsFrame/Mainline/FriendsFrame.xml's WhoFrame scripts, and LFGWhoListMixin's OnShow/OnHide in
--- Blizzard_GroupFinder_VanillaStyle/Mainline/WhoList.lua, which is the list WoW Forever loads).
--- @return boolean
function Compat.WhoListShown()
  local f = _G[WHO_LIST[seed()].list]
  return type(f) == "table" and type(f.IsVisible) == "function" and f:IsVisible() == true
end

--- Put the /who reply routing back where Blizzard keeps it: on the list while its Who list shows, in chat
--- otherwise (BetterWho#1). False with no API.
--- @return boolean
function Compat.RestoreWhoToUi()
  return Compat.SetWhoToUi(Compat.WhoListShown())
end

--- The typed /who's handler as it stands (SlashCmdList.WHO, read through the slash table's proxy),
--- or nil.
--- @return function|nil
function Compat.SlashWho()
  local list = _G.SlashCmdList
  if type(list) ~= "table" then return nil end
  local fn = list.WHO
  return type(fn) == "function" and fn or nil
end

--- Make `fn(msg, editBox)` the typed /who's handler. The client moves the entry into its slash hash
--- the next time a line is typed (ChatFrameUtil.ImportAllListsToHash), so it takes effect from then.
--- False with no slash table or no handler to replace.
--- @param fn function
--- @return boolean
function Compat.SetSlashWho(fn)
  local list = _G.SlashCmdList
  if type(list) ~= "table" or type(fn) ~= "function" or not Compat.SlashWho() then return false end
  list.WHO = fn   -- luacheck: ignore 122 (the one write: the typed /who's entry, modules/WhoHook.lua)
  return true
end

--- Whether the game has /who switched off (a kiosk, or the IngameWhoListDisabled game rule): the
--- typed /who then does nothing, as Blizzard's handler would.
--- @return boolean
function Compat.WhoListDisabled()
  local kiosk = _G.Kiosk
  if type(kiosk) == "table" and type(kiosk.IsEnabled) == "function" and kiosk.IsEnabled() == true then return true end
  local rules, enum = _G.C_GameRules, _G.Enum
  local rule = type(enum) == "table" and type(enum.GameRule) == "table" and enum.GameRule.IngameWhoListDisabled
  if not (rule and type(rules) == "table" and type(rules.IsGameRuleActive) == "function") then return false end
  return rules.IsGameRuleActive(rule) == true
end

--- The query an empty /who searches: Blizzard's default, the player's zone and the levels around
--- theirs (WhoFrame_GetDefaultWhoCommand, a getter). Nil when the client has none.
--- @return string|nil
function Compat.DefaultWhoQuery()
  local fn = _G.WhoFrame_GetDefaultWhoCommand
  if type(fn) ~= "function" then return nil end
  local ok, text = pcall(fn)
  return ok and plainText(text) or nil
end

--- Add `fn(chatFrame, event, msg, ...)` to the chat's message filters for `event` (a true answer drops
--- the line). ChatFrameUtil.AddMessageEventFilter, else the older ChatFrame_AddMessageEventFilter.
--- Additive, so call it once per RemoveChatFilter. False with neither.
--- @param event string
--- @param fn function
--- @return boolean
function Compat.AddChatFilter(event, fn)
  if type(event) ~= "string" or type(fn) ~= "function" then return false end
  local util = _G.ChatFrameUtil
  if type(util) == "table" and type(util.AddMessageEventFilter) == "function" then
    util.AddMessageEventFilter(event, fn)
    return true
  end
  local old = _G.ChatFrame_AddMessageEventFilter
  if type(old) ~= "function" then return false end
  old(event, fn)
  return true
end

--- Take `fn`, the same function AddChatFilter was given, out of `event`'s message filters:
--- ChatFrameUtil.RemoveMessageEventFilter, else the older ChatFrame_RemoveMessageEventFilter. False with
--- neither, and the filter is still in.
--- @param event string
--- @param fn function
--- @return boolean
function Compat.RemoveChatFilter(event, fn)
  if type(event) ~= "string" or type(fn) ~= "function" then return false end
  local util = _G.ChatFrameUtil
  if type(util) == "table" and type(util.RemoveMessageEventFilter) == "function" then
    util.RemoveMessageEventFilter(event, fn)
    return true
  end
  local old = _G.ChatFrame_RemoveMessageEventFilter
  if type(old) ~= "function" then return false end
  old(event, fn)
  return true
end

-- ── Sightings (probes P-NAMEPLATE, P-ZONE) ────────────────────────────────────────────────────

-- A plain GUID string, or nil (absent API, no unit, a secret).
local function unitGUID(unit)
  if not UnitGUID then return nil end
  return plainText(UnitGUID(unit))
end

--- A unit's GUID as a plain string, or nil for no unit, a secret or no API.
--- @param unit string
--- @return string|nil
function Compat.UnitGUID(unit)
  unit = plainText(unit)
  return unit and unitGUID(unit) or nil
end

-- Whether a unit is in sight (UnitIsVisible): true where the API is absent or answers a secret, so
-- only a plain "no" drops a sighting.
local function inSight(unit)
  if not UnitIsVisible then return true end
  local v = UnitIsVisible(unit)
  if isSecret(v) then return true end
  return v == true or v == 1
end

-- Another player's GUID for `unit` (plain text already), or nil: not a player, the player themself,
-- or a player flag or GUID that is missing or secret.
local function otherPlayerGUID(unit)
  if not UnitIsPlayer then return nil end
  local isPlayer = UnitIsPlayer(unit)
  if isSecret(isPlayer) or not isPlayer then return nil end
  local guid = unitGUID(unit)
  if not guid or guid == unitGUID("player") then return nil end
  return guid
end

-- `unit`'s level, or nil for one the client hides (-1, "??") or hands back as a secret.
local function unitLevel(unit)
  local level = UnitLevel and plainNumber(UnitLevel(unit))
  if level and level <= 0 then return nil end
  return level
end

-- `unit`'s class token and localized race, each nil when the client gives none or a secret.
local function unitClassRace(unit)
  local class, race
  if UnitClass then class = plainText(select(2, UnitClass(unit))) end
  if UnitRace then race = plainText((UnitRace(unit))) end
  return class, race
end

--- The player's own class token ("MAGE"), or nil (no API, a secret).
--- @return string|nil
function Compat.PlayerClass()
  return (unitClassRace("player"))
end

--- The player's own race, localized as /who's r- filter takes it, or nil (no API, a secret).
--- @return string|nil
function Compat.PlayerRace()
  return (select(2, unitClassRace("player")))
end

--- The player's own level, or nil (no API, a secret).
--- @return number|nil
function Compat.PlayerLevel()
  return unitLevel("player")
end

-- The facts of `unit`, whose GUID is `guid`: Compat.UnitPlayer's shape, or nil for a name that is missing, secret or not
-- loaded yet.
local function unitFacts(unit, guid)
  local name, realm = Compat.UnitCharacterName(unit)
  if not name or rawequal(name, plainString(_G.UNKNOWNOBJECT)) then return nil end
  local class, race = unitClassRace(unit)
  local guild, guildRank = Compat.UnitGuild(unit)
  return {
    name = name, realm = realm, guid = guid, level = unitLevel(unit), class = class, race = race,
    sex = UnitSex and plainNumber(UnitSex(unit)) or nil,
    guild = guild, guildRank = guildRank, title = Compat.UnitTitle(unit, name), faction = Compat.UnitFaction(unit),
    visible = inSight(unit),
  }
end

--- The player's own character in Compat.UnitPlayer's shape, or nil while its name or GUID cannot be read. `guild` is ""
--- when the client plainly says there is none.
--- @return table|nil
function Compat.OwnPlayer()
  local guid = unitGUID("player")
  local who = guid and unitFacts("player", guid)
  if who and not who.guild and Compat.InGuild() == false then who.guild = "" end
  return who
end

--- Another player's unit as a sighting's facts, or nil: no unit, not a player, the player
--- themself, a name, GUID or player flag that is missing or secret (a secret one skips the whole
--- sighting, spec §6.1), or a name the client has not loaded yet (UNKNOWNOBJECT, "Unknown", which a
--- group member reads as for a moment after login). Every other field is nil when the client hands back a secret or nothing:
--- { name, realm, guid, level, class (the token, as /who's classToken), race (localized, as /who's),
--- sex, guild, guildRank, title, faction, visible }. `level` is nil for a level the client hides (-1,
--- "??"); `guild` is nil when the client gives none, never "" (a unit's missing guild may only be
--- unloaded), and `guildRank` is the rank's name in it; `title` is Compat.UnitTitle's (a pattern, or
--- false for a plainly bare name) and `faction` the token (core/CompatInspect.lua); `visible` is
--- whether the unit is in sight (a group member far away is not, and is not in the player's zone).
--- @param unit string
--- @return table|nil
function Compat.UnitPlayer(unit)
  unit = plainText(unit)
  local guid = unit and otherPlayerGUID(unit)
  return guid and unitFacts(unit, guid) or nil
end

--- Whether `unit` is another player who is there but whose facts the client has not loaded yet (a
--- group member reading UNKNOWNOBJECT for a moment after login, or a secret name): the unit exists,
--- is not the player, is not plainly a non-player, and Compat.UnitPlayer cannot read it. Answers
--- true and the plain GUID (nil when missing or secret), else false. A unit that does not exist is
--- gone, never loading (modules/Groups.lua keeps a loading member's entry open, BW-VFY-M2).
--- @param unit string
--- @return boolean loading, string|nil guid
function Compat.UnitLoading(unit)
  unit = plainText(unit)
  if not (unit and UnitExists) then return false end
  local exists = UnitExists(unit)
  if isSecret(exists) or not exists then return false end
  local guid = unitGUID(unit)
  if guid and guid == unitGUID("player") then return false end
  if UnitIsPlayer then
    local isPlayer = UnitIsPlayer(unit)
    if not isSecret(isPlayer) and not isPlayer then return false end
  end
  if Compat.UnitPlayer(unit) then return false end
  return true, guid
end

--- The player's zone and sub-zone (GetRealZoneText, GetSubZoneText), each nil when blank or secret.
--- The sub-zone is nil too when it only repeats the zone.
--- @return string|nil zone, string|nil subzone
function Compat.ZoneText()
  local zone = GetRealZoneText and plainText(GetRealZoneText()) or nil
  local sub = GetSubZoneText and plainText(GetSubZoneText()) or nil
  if sub == zone then sub = nil end
  return zone, sub
end

--- The instance the player is in: its name and its difficulty's name (GetInstanceInfo), each nil
--- when blank or secret; nil, nil outside an instance or with no API (probe P-INSTANCE).
--- @return string|nil name, string|nil difficulty
function Compat.InstanceInfo()
  if not (GetInstanceInfo and IsInInstance) then return nil, nil end
  local inside = IsInInstance()
  if isSecret(inside) or not inside then return nil, nil end
  local name, _, _, difficulty = GetInstanceInfo()
  return plainText(name), plainText(difficulty)
end

--- The client's GlobalString `name` (ERR_INVITE_PLAYER_S, a WHO_LIST* line), raw, read at call time, so a string another
--- addon rewrites at run time is read as it now stands; nil for a non-string name. The caller treats
--- a secret or empty answer as absent.
--- @param name string
--- @return any
function Compat.GlobalString(name)
  if type(name) ~= "string" then return nil end
  return _G[name]
end

--- The unit tokens of the player's group: raid1..N in a raid (the player among them), party1..N-1
--- in a party, none alone. A fresh list.
--- @return string[]
function Compat.GroupUnits()
  local out = {}
  local n = GetNumGroupMembers and plainNumber(GetNumGroupMembers()) or 0
  if n <= 0 then return out end
  if IsInRaid and IsInRaid() == true then
    for i = 1, math.min(n, 40) do out[i] = "raid" .. i end
  else
    for i = 1, math.min(n - 1, 4) do out[i] = "party" .. i end
  end
  return out
end

-- ── Inspect (probe P-INSPECT) ─────────────────────────────────────────────────────────────────

--- True when the client allows inspecting `unit` now (CanInspect). False for a secret answer or no API.
--- @param unit string
--- @return boolean
function Compat.CanInspect(unit)
  if not (CanInspect and plainText(unit)) then return false end
  local v = CanInspect(unit)
  if isSecret(v) then return false end
  return v == true or v == 1
end

--- True when `unit` is within inspect range (CheckInteractDistance, index 1). A secret answer is out
--- of range; with no API the range is not known and the inspect is let through (its timeout answers).
--- @param unit string
--- @return boolean
function Compat.InInspectRange(unit)
  if not plainText(unit) then return false end
  if not CheckInteractDistance then return true end
  local v = CheckInteractDistance(unit, 1)
  if isSecret(v) then return false end
  return v == true or v == 1
end

--- Ask the client to inspect `unit` (NotifyInspect). True when it was called.
--- @param unit string
--- @return boolean
function Compat.NotifyInspect(unit)
  if not (NotifyInspect and plainText(unit)) then return false end
  NotifyInspect(unit)
  return true
end

--- Release the client's inspect target (ClearInspectPlayer). True when it was called.
--- @return boolean
function Compat.ClearInspectPlayer()
  if not ClearInspectPlayer then return false end
  ClearInspectPlayer()
  return true
end

-- Whether `frame` is there and shown.
local function isShown(frame)
  if not (type(frame) == "table" and frame.IsShown) then return false end
  local v = frame:IsShown()
  if isSecret(v) then return false end
  return v == true
end

--- Whether the game's talent window is on the screen. Read only: nothing of it is called but IsShown.
--- @return boolean
function Compat.TalentWindowShown() return isShown(_G.PlayerSpellsFrame) end

--- Whether a mouse button is down, `button` alone when given.
--- @param button string|nil
--- @return boolean
function Compat.MouseHeld(button)
  local down = type(IsMouseButtonDown) == "function" and IsMouseButtonDown(button)
  return not isSecret(down) and down == true
end

--- True when the player is inspecting someone by hand: Blizzard's inspect window is open, or its talent
--- window shows an inspected player's talents (PlayerSpellsFrame:GetInspectUnit, which outlives the
--- inspect window). Another inspect then would swap the player shown.
--- @return boolean
function Compat.IsInspectFrameShown()
  if isShown(_G.InspectFrame) then return true end
  local spells = _G.PlayerSpellsFrame
  if not isShown(spells) or type(spells.GetInspectUnit) ~= "function" then return false end
  return spells:GetInspectUnit() ~= nil
end

--- Run `fn()` after every NotifyInspect call, anyone's (hooksecurefunc: the hook can never be
--- removed, so the caller guards its own state). True when the hook was installed.
--- @param fn function
--- @return boolean
function Compat.HookNotifyInspect(fn)
  if not (hooksecurefunc and NotifyInspect) or type(fn) ~= "function" then return false end
  hooksecurefunc("NotifyInspect", fn)
  return true
end

--- The link of the item the inspected `unit` wears in slot `slot`, or nil (an empty slot, data the
--- client does not hold, a secret answer, or no API).
--- @param unit string
--- @param slot number
--- @return string|nil
function Compat.InventoryItemLink(unit, slot)
  if not (GetInventoryItemLink and plainText(unit)) then return nil end
  return plainText(GetInventoryItemLink(unit, slot))
end

--- The id of the item the inspected `unit` wears in slot `slot`, which the client knows before the
--- item's link (forever-quirks-§2): nil for an empty slot, no unit or no API. A secret id is never
--- answered; the second value is then true, so the slot is known to hold something.
--- @param unit string
--- @param slot number
--- @return number|nil id, boolean|nil hidden
function Compat.InventoryItemID(unit, slot)
  if not (GetInventoryItemID and plainText(unit)) then return nil end
  local id = GetInventoryItemID(unit, slot)
  if isSecret(id) then return nil, true end
  id = plainNumber(id)
  if not id or id <= 0 then return nil end
  return id
end

--- Ask the client to load item `id`'s data (C_Item.RequestLoadItemDataByID), so its link can be read a
--- moment later. True when it was asked.
--- @param id number
--- @return boolean
function Compat.RequestItemData(id)
  id = plainNumber(id)
  local fn = C_Item and C_Item.RequestLoadItemDataByID
  if not (id and fn) then return false end
  fn(id)
  return true
end

--- The inspected `unit`'s equipped item level (C_PaperDollInfo.GetInspectItemLevel), or nil: 0 (not
--- known yet), a secret answer or no API.
--- @param unit string
--- @return number|nil
function Compat.InspectItemLevel(unit)
  local pd = C_PaperDollInfo
  if not (pd and pd.GetInspectItemLevel and plainText(unit)) then return nil end
  local v = plainNumber(pd.GetInspectItemLevel(unit))
  if not v or v <= 0 then return nil end
  return v
end

--- The inspected `unit`'s specialization id, or nil: 0 (not known), a secret answer or no API.
--- C_SpecializationInfo.GetInspectSpecialization first, the global second (on Retail the global
--- exists only under a deprecation CVar). On WoW Forever the id is class-wide (forever-quirks-§6,
--- probe P-TALENTS).
--- @param unit string
--- @return number|nil
function Compat.InspectSpecID(unit)
  if not plainText(unit) then return nil end
  local si = C_SpecializationInfo
  local fn = si and si.GetInspectSpecialization or GetInspectSpecialization
  if not fn then return nil end
  local id = plainNumber(fn(unit))
  if not id or id <= 0 then return nil end
  return id
end

--- The inspected `unit`'s talents as the client's loadout import string
--- (C_Traits.GenerateInspectImportString), or nil: a raise, a secret or an empty answer. WoW Forever has no
--- loadouts to import one into, but the string tells one build from another with the same split
--- (modules/StoreInspect.lua); there it is asked for only while the client holds inspect data.
--- @param unit string
--- @return string|nil
function Compat.InspectTalents(unit)
  local traits = C_Traits
  local fn = traits and traits.GenerateInspectImportString
  if type(fn) ~= "function" or not plainText(unit) then return nil end
  if Compat.ForClient({ "forever" }) then
    local held, valid = pcall(traits.HasValidInspectData)
    if not held or isSecret(valid) or valid ~= true then return nil end
  end
  local ok, v = pcall(fn, unit)
  if not ok then return nil end
  return plainText(v)
end

-- ── Menus (probes P-MENU1, P-MENU2) ───────────────────────────────────────────────────────────

--- Add `fn(owner, rootDescription)` to every menu the game builds with each tag in `tags`
--- (Menu.ModifyMenu; its callbacks run after the game's own entries). Additive: each call adds one
--- more callback per tag, so call it once. Answers how many tags took the callback (0 with no API).
--- @param tags string[]
--- @param fn function
--- @return number
function Compat.ModifyMenus(tags, fn)
  local M = Menu
  if type(M) ~= "table" or type(M.ModifyMenu) ~= "function" then return 0 end
  if type(tags) ~= "table" or type(fn) ~= "function" then return 0 end
  local n = 0
  for _, tag in ipairs(tags) do
    if pcall(M.ModifyMenu, tag, fn) then n = n + 1 end
  end
  return n
end

-- ── Chat links and Group Finder applicants (probe P-SHIFT; docs/taint.md) ────────────────────

--- Run `fn(link, text, button, chatFrame)` after every SetItemRef call, the chat's hyperlink click
--- (hooksecurefunc: a post-hook that can never be removed, so the caller guards its own state; it runs
--- after Blizzard's link handler, inside the same click). True when the hook was installed.
--- @param fn function
--- @return boolean
function Compat.HookSetItemRef(fn)
  if not (hooksecurefunc and type(_G.SetItemRef) == "function") or type(fn) ~= "function" then return false end
  hooksecurefunc("SetItemRef", fn)
  return true
end

--- Whether the click in progress is the "chat link" modified click (IsModifiedClick("CHATLINK"),
--- shift by default). False for a secret answer or no API.
--- @return boolean
function Compat.IsChatLinkClick()
  local fn = _G.IsModifiedClick
  if type(fn) ~= "function" then return false end
  local v = fn("CHATLINK")
  if isSecret(v) then return false end
  return v == true or v == 1
end

--- Whether a chat edit box is open (ChatFrameUtil.GetActiveWindow, else the older
--- ChatEdit_GetActiveWindow). False with neither.
--- @return boolean
function Compat.ChatEditBoxOpen()
  local util = _G.ChatFrameUtil
  local fn = type(util) == "table" and util.GetActiveWindow or _G.ChatEdit_GetActiveWindow
  if type(fn) ~= "function" then return false end
  return fn() ~= nil
end

-- The dialogs a shift-clicked player name is typed into instead of a /who (Blizzard's player link
-- handler, docs/taint.md).
local NAME_DIALOGS = { "ADD_IGNORE", "ADD_FRIEND", "ADD_GUILDMEMBER", "CHANNEL_INVITE" }

--- Whether a dialog that takes a shift-clicked name is open (StaticPopup_Visible). False with no API.
--- @return boolean
function Compat.NameDialogOpen()
  local fn = _G.StaticPopup_Visible
  if type(fn) ~= "function" then return false end
  for _, which in ipairs(NAME_DIALOGS) do
    if fn(which) then return true end
  end
  return false
end

local APPLICANT_PAINTER = "LFGListApplicationViewer_UpdateApplicantMember"

-- RETAIL, DEAD CODE (#11): the function below answers false on WoW Forever.
--- Run `fn(member, applicantID, memberIdx, ...)` after Blizzard paints each Group Finder applicant
--- member row (hooksecurefunc on LFGListApplicationViewer_UpdateApplicantMember; never removed).
--- Retail's alone, a declaration (clients-§4): the owner keeps WoW Forever's applicants out for now.
--- True when the hook was installed.
--- @param fn function
--- @return boolean
function Compat.HookApplicantMember(fn)
  if not Compat.ForClient({ "retail" }) then return false end
  if not (hooksecurefunc and type(_G[APPLICANT_PAINTER]) == "function") or type(fn) ~= "function" then
    return false
  end
  hooksecurefunc(APPLICANT_PAINTER, fn)
  return true
end

--- An applicant member's name ("Name-Realm", or "Name" on the player's own realm) as a plain
--- string, or nil: no API, a raise, a name still loading, a secret or a blank.
--- @param applicantID number
--- @param memberIdx number
--- @return string|nil
function Compat.ApplicantMemberName(applicantID, memberIdx)
  local lfg = _G.C_LFGList
  if not (type(lfg) == "table" and type(lfg.GetApplicantMemberInfo) == "function") then return nil end
  local ok, name = pcall(lfg.GetApplicantMemberInfo, applicantID, memberIdx)
  if not ok then return nil end
  return plainText(name)
end

-- ── The character card (BW-CARD): its reads and its actions ─────────────────────────────────

--- A specialization id's name (GetSpecializationInfoByID's second answer), or nil: no id, no API, a
--- raise, a secret or a blank. On WoW Forever the inspect cache's spec id is class-wide (probe
--- P-TALENTS), and a name the client answers for it is shown as it is.
--- @param id number|nil
--- @return string|nil
function Compat.SpecName(id)
  id = plainNumber(id)
  local fn = GetSpecializationInfoByID
  if not (id and id > 0 and type(fn) == "function") then return nil end
  local ok, _, name = pcall(fn, id)
  if not ok then return nil end
  return plainText(name)
end

-- RETAIL, DEAD CODE (#11): the function below answers nil on WoW Forever.
--- Raider.IO's profile for a character (RaiderIO.GetProfile, the addon's public API), the raw table
--- for modules/CardData.lua to read, or nil: not Retail (Raider.IO is Retail's alone, a declaration,
--- clients-§4; spec §2), the addon not loaded, a raise or no profile.
--- @param name string
--- @param realm string|nil
--- @return table|nil
function Compat.RaiderIOProfile(name, realm)
  if not Compat.ForClient({ "retail" }) then return nil end
  name = plainText(name)
  local rio = RaiderIO
  if not (name and type(rio) == "table" and type(rio.GetProfile) == "function") then return nil end
  local ok, prof = pcall(rio.GetProfile, name, plainText(realm))
  if not ok or type(prof) ~= "table" then return nil end
  return prof
end

--- An item link's icon (C_Item.GetItemIconByID, then GetItemIcon), or nil.
--- @param link string
--- @return number|string|nil
function Compat.ItemIcon(link)
  link = plainText(link)
  if not link then return nil end
  local ci = C_Item
  local fn = ci and ci.GetItemIconByID or GetItemIcon
  if type(fn) ~= "function" then return nil end
  local ok, icon = pcall(fn, link)
  if not ok or isSecret(icon) then return nil end
  return icon
end

--- An item quality's color as r, g, b (C_Item.GetItemQualityColor, then ITEM_QUALITY_COLORS), or nil.
--- The client's own meaning colors, never a value of this addon's (skinning-§9).
--- @param q number|nil
--- @return number|nil r, number|nil g, number|nil b
function Compat.QualityColor(q)
  q = plainNumber(q)
  if not q then return nil end
  local ci = C_Item
  if ci and type(ci.GetItemQualityColor) == "function" then
    local ok, r, g, b = pcall(ci.GetItemQualityColor, q)
    if ok and plainNumber(r) and plainNumber(g) and plainNumber(b) then return r, g, b end
  end
  local c = type(ITEM_QUALITY_COLORS) == "table" and ITEM_QUALITY_COLORS[q]
  if type(c) ~= "table" or not (plainNumber(c.r) and plainNumber(c.g) and plainNumber(c.b)) then return nil end
  return c.r, c.g, c.b
end

--- Open the chat edit box with a whisper to `name` ready (ChatFrameUtil.SendTell, then
--- ChatFrame_SendTell). Never sends anything. Answers whether a path was there.
--- @param name string
--- @return boolean
function Compat.SendTell(name)
  name = plainText(name)
  if not name then return false end
  local util = ChatFrameUtil
  local fn = util and util.SendTell or ChatFrame_SendTell
  if type(fn) ~= "function" then return false end
  fn(name)
  return true
end

--- Invite `name` to the group (C_PartyInfo.InviteUnit, then InviteUnit). Answers whether a path was
--- there.
--- @param name string
--- @return boolean
function Compat.InviteByName(name)
  name = plainText(name)
  if not name then return false end
  local pi = C_PartyInfo
  local fn = pi and pi.InviteUnit or InviteUnit
  if type(fn) ~= "function" then return false end
  fn(name)
  return true
end

--- Add `name` to the friends list (C_FriendList.AddFriend). Answers whether the API was there.
--- @param name string
--- @return boolean
function Compat.AddFriend(name)
  name = plainText(name)
  local fl = C_FriendList
  if not (name and fl and type(fl.AddFriend) == "function") then return false end
  fl.AddFriend(name)
  return true
end

--- Add `name` to the ignore list (C_FriendList.AddIgnore). Answers whether the API was there.
--- @param name string
--- @return boolean
function Compat.AddIgnore(name)
  name = plainText(name)
  local fl = C_FriendList
  if not (name and fl and type(fl.AddIgnore) == "function") then return false end
  fl.AddIgnore(name)
  return true
end

--- Open the chat edit box with a whisper to `name` ready and `text` typed in it (Compat.SendTell,
--- then the open box's Insert: ChatFrameUtil.GetActiveWindow, else the older ChatEdit_GetActiveWindow).
--- The whisper target is set whole, so a WoW Forever name with a space reaches its player, where a
--- typed "/w First Surname text" would not. Never sends anything: the player edits and presses Enter.
--- Answers whether the whisper opened (a box with no Insert still has the whisper ready).
--- @param name string
--- @param text string|nil
--- @return boolean
function Compat.OpenWhisper(name, text)
  if not Compat.SendTell(name) then return false end
  text = plainText(text)
  if not text then return true end
  local util = _G.ChatFrameUtil
  local fn = type(util) == "table" and util.GetActiveWindow or _G.ChatEdit_GetActiveWindow
  local box = type(fn) == "function" and fn() or nil
  if type(box) == "table" and type(box.Insert) == "function" then box:Insert(text) end
  return true
end

--- Whether the player's guild rank may invite (CanGuildInvite). False with no API or a secret answer.
--- @return boolean
function Compat.CanGuildInvite()
  local fn = _G.CanGuildInvite
  if type(fn) ~= "function" then return false end
  local v = fn()
  return not isSecret(v) and v == true
end

--- Invite `name` to the player's guild (C_GuildInfo.Invite, then the older GuildInvite). Answers whether
--- a path was there; whether the player may invite is Compat.CanGuildInvite's question.
--- @param name string
--- @return boolean
function Compat.GuildInvite(name)
  name = plainText(name)
  if not name then return false end
  local gi = _G.C_GuildInfo
  local fn = type(gi) == "table" and gi.Invite or _G.GuildInvite
  if type(fn) ~= "function" then return false end
  fn(name)
  return true
end
