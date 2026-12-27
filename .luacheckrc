std = "lua51"
max_line_length = false
codes = true

-- Only vendored and frozen trees are out of scope; the test tree is linted (lint).
exclude_files = { "libs/", "docs/audits/", "docs/reviews/", "docs/revendor/", "_dev/", "tests/_kit/" }

globals = {
  "BetterWhoDB",                 -- the SavedVariables write target
  "BetterWhoPerfDB",             -- the perf capture ring (core/PerfSetup.lua, performance-§5)
  "StaticPopupDialogs",          -- the reset confirmation (settings/General.lua)
  "BINDING_HEADER_BETTERWHO",    -- the key binding's category title (modules/Window.lua)
  "UISpecialFrames",             -- Escape closes the Better Who window (modules/Window.lua)
}

read_globals = {
  "_G", "LibStub",
  "CreateFrame", "CreateFont", "UIParent", "tinsert", "date", "time",
  "InCombatLockdown", "IsInInstance", "IsInGroup",
  "C_AddOns",
  "debugprofilestop",            -- the perf bracket's clock (performance-§2)
  "Settings", "StaticPopup_Show", "StaticPopup_Hide", "YES", "NO",
  "GameTooltip", "Enum", "C_Timer", "GetTime", "STANDARD_TEXT_FONT", "issecretvalue",
  -- the slash claim check (settings/Slash.lua): the client's own slash tables, read; the one write is
  -- the typed /who's entry (core/Compat.lua SetSlashWho, an inline ignore at the line)
  "SlashCmdList", "hash_SlashCmdList",
  -- the client questions' library-absent stubs (core/Compat.lua, clients-§3)
  "WOW_PROJECT_ID", "WOW_PROJECT_MAINLINE", "WOW_PROJECT_CAMELOT", "RegionalUniqueNamesEnabled",
  "UnitName", "UnitClass",
  "IsShiftKeyDown", "IsMouseButtonDown",              -- Shift+Tab in the search builder (modules/SearchBuilder.lua)
  -- the probed seams (core/Compat.lua, docs/forever-probes.md)
  "C_FriendList", "CanInspect", "Menu", "UnitFactionGroup", "UnitInParty", "UnitInRaid", "GetMaxLevelForLatestExpansion",
  "LOCALIZED_CLASS_NAMES_MALE", "C_ClassColor", "RAID_CLASS_COLORS",
  -- the sighting reads (core/Compat.lua, probes P-NAMEPLATE and P-ZONE)
  "C_CreatureInfo", "GetCursorPosition", "UnitIsPlayer", "UnitGUID", "UnitLevel", "UnitRace", "UnitSex", "UnitIsVisible", "UnitExists", "GetGuildInfo", "IsInGuild",
  "C_GuildInfo", "GetNumGuildMembers", "GetGuildRosterInfo",   -- the guild list
  "GetRealZoneText", "GetSubZoneText", "GetNumGroupMembers", "IsInRaid", "GetInstanceInfo",
  -- the inspect cache's reads (core/Compat.lua, probes P-INSPECT and P-TALENTS)
  "CheckInteractDistance", "NotifyInspect", "ClearInspectPlayer", "hooksecurefunc", "GetInventoryItemLink", "GetInventoryItemID",
  "C_PaperDollInfo", "C_SpecializationInfo", "GetInspectSpecialization", "C_Traits",
  -- the character card's reads and actions (core/Compat.lua, BW-CARD)
  "GetSpecializationInfoByID", "C_Texture", "CreateColor", "RaiderIO", "C_Item", "GetItemIcon", "ITEM_QUALITY_COLORS", "ChatFrameUtil",
  "ChatFrame_SendTell", "C_PartyInfo", "InviteUnit",
  -- the unit tooltip's keys (core/CompatTooltip.lua)
  "IsControlKeyDown", "IsAltKeyDown",
  "GetBindingKey", "GetBindingText", "GetBindingAction", "SetBinding", "SaveBindings", "GetCurrentBindingSet",
}

-- The harness global is declared here, not in read_globals, so addon source cannot reach it (lint).
files["tests/"] = {
  globals = { "_G.BW_TEST", "_G.BetterWhoDB", "_G.BetterWhoPerfDB" },
}

-- Receivers a calling convention forces, ignored per file and never at the top level (lint):
-- NS:InitDB and NS:RunMigrations are colon methods with self unused, and the AceAddon callbacks
-- (addon:OnInitialize, addon:OnEnable) and the combat event method (addon:OnEnterCombat) are
-- called with self by AceAddon and AceEvent.
files["core/Database.lua"] = { ignore = { "212/self" } }
files["core/BetterWho.lua"] = { ignore = { "212/self" } }
