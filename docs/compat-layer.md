# Compat layer — Ka0s Better Who

Every client call this addon makes outside LibKa0s's majors goes through `NS.Compat`
(`core/Compat.lua`, `core/CompatInspect.lua`, `core/CompatStats.lua`, `core/CompatGroup.lua`,
`core/CompatTooltip.lua`, `core/CompatContact.lua`, `core/CompatModel.lua`; compat).

## The rules

- Globals are read bare at call time, never cached at file load.
- A value that may be a 12.0 secret is checked with the library's `IsSecret` (else one
  `issecretvalue` rung) and never answered, stored or joined.
- A missing API answers its documented absent value and never raises.
- `core/CompatInspect.lua` is the seam's second file, for what a unit and an inspect say past the gear, and
  `core/CompatStats.lua` its third, for another player's statistics, and `core/CompatGroup.lua` its fourth, for
  what the client says of a group and its instance, and `core/CompatTooltip.lua` its fifth, for the unit tooltip, and
  `core/CompatContact.lua` its sixth, for whom a whisper, an invite, a trade or a duel is with, and
  `core/CompatModel.lua` its seventh, for a character's model and an item's data; all
  load straight after `core/Compat.lua`, before `core/SimSetup.lua` wraps the members.
- `core/Compat.lua` is the one file that reads a `WOW_PROJECT_*` constant or
  `RegionalUniqueNamesEnabled`; every other file asks `NS.Compat` (clients-§3).

## The members

| Member | Answers | Source |
|---|---|---|
| `IsForever`, `IsRetail`, `ClientKey`, `ForClient` | the client | LibKa0s-Compat-1.0, with a stub |
| `RegionalNames` | whether names are unique per region (WoW Forever) | LibKa0s-Compat-1.0, with a stub |
| `UnitCharacterName(unit)` | the whole character name and its realm | LibKa0s-Compat-1.0, else `UnitName` |
| `CharacterKey`, `RealmKey` | AceDB's character and realm keys | LibKa0s-Compat-1.0; nil without it |
| `PlayerLevel()` | the player's own level, nil for a secret | `UnitLevel` |
| `PlayerClass()` | the player's own class token, nil for a secret | `UnitClass` |
| `PlayerRace()` | the player's own race in the client's language, as `/who` takes it, nil for a secret | `UnitRace` |
| `InCombatLockdown` | the combat lockdown | the client |
| `IsInInstance` | inside, and the instance type | the client |
| `IsInGroup` | whether the player is in a group | the client |
| `IsSecret(v)` | whether `v` is a 12.0 secret value | LibKa0s-Compat-1.0, with the one-rung stub |
| `Classes()` | this client's class tokens (a copy) | per-client seed (clients-§5) |
| `ClassName(token)` | a class's name as `/who`'s `c-"…"` takes it | `LOCALIZED_CLASS_NAMES_MALE`, else the token |
| `ClassColor(token)` | a class's color as r, g, b (the Search tab's Class column), nil when unknown or secret | `C_ClassColor.GetClassColor`, else `RAID_CLASS_COLORS` |
| `Races()` | the race names the player's `/who` can return: own faction plus neutral | per-client seed, `UnitFactionGroup` |
| `MaxLevel()` | the level cap | `GetMaxLevelForLatestExpansion` (the highest level on the server, never the account's own cap), else the seed (Retail 90, Forever 60) |
| `SendWho(text, origin)` | sends a `/who` (hardware-event paths only); `origin` names an `Enum.SocialWhoOrigin` member (`"Chat"` for a typed line), dropped when the client lacks it | `C_FriendList.SendWho` |
| `SetWhoToUi(on)` | routes the next `/who` replies to the Who list (true) or chat; answers whether the API was there | `C_FriendList.SetWhoToUi` |
| `WhoListShown()` | whether Blizzard's Who list is on screen (Retail `WhoFrame`, WoW Forever `LFGWhoListFrame`), which is what Blizzard keeps `SetWhoToUi` equal to | the list frame's `IsVisible` |
| `RestoreWhoToUi()` | puts the reply routing back where Blizzard keeps it: `SetWhoToUi(WhoListShown())` (BetterWho#1) | `C_FriendList.SetWhoToUi` |
| `WhoCount()` | rows in the last reply, and the total matched | `C_FriendList.GetNumWhoResults` |
| `WhoInfo(i)` | row `i` as `{ name, realm, fullName, guild, level, race, class, classToken, zone, sex }` | `C_FriendList.GetWhoInfo` |
| `RequestGuildRoster()` | asks the server for the player's guild list (`GUILD_ROSTER_UPDATE` follows; the client asks at most about every 10 seconds); needs no hardware event; false with no API | `C_GuildInfo.GuildRoster` |
| `GuildRosterCount()` | members in the client's guild list, and how many are online in the game | `GetNumGuildMembers` |
| `GuildMember(i)` | member `i` while online, as `{ name, realm, fullName, level, class, classToken, zone }`; else nil and `"offline"`, `"secret"` (the name or presence cannot be read) or nothing (no such member) | `GetGuildRosterInfo` |
| `WhoListFrames()` | Blizzard's Who list as `{ events, list, dock }`, or nil while not loaded: Retail `FriendsFrame`, `WhoFrame`, `FriendsFrame`; WoW Forever `LFGWhoListFrame`, `LFGWhoListFrame`, `LFGParentFrame` (per-client names, clients-§5) | the client's frames ([taint.md](taint.md)) |
| `SlashWho()`, `SetSlashWho(fn)` | the typed `/who`'s handler, and replacing it (false with nothing to replace) | `SlashCmdList.WHO` |
| `WhoListDisabled()` | whether the game has `/who` switched off (a kiosk, the `IngameWhoListDisabled` rule) | `Kiosk`, `C_GameRules` |
| `DefaultWhoQuery()` | the query an empty `/who` searches (the zone and the levels around the player's), or nil | `WhoFrame_GetDefaultWhoCommand` (a getter) |
| `AddChatFilter(event, fn)` | adds a chat message filter; false with no API | `ChatFrameUtil.AddMessageEventFilter`, else `ChatFrame_AddMessageEventFilter` |
| `RemoveChatFilter(event, fn)` | takes that same function out again; false with no API, and the filter stays | `ChatFrameUtil.RemoveMessageEventFilter`, else `ChatFrame_RemoveMessageEventFilter` |
| `CanInspect(unit)` | whether `unit` can be inspected now | `CanInspect` |
| `InInspectRange(unit)` | whether `unit` is in inspect range (true with no API, false for a secret) | `CheckInteractDistance` |
| `NotifyInspect(unit)` | asks the client to inspect `unit`; answers whether it was called | `NotifyInspect` |
| `ClearInspectPlayer()` | releases the client's inspect target | `ClearInspectPlayer` |
| `IsInspectFrameShown()` | whether Blizzard's inspect window, or its talent window over an inspected player, is open | `InspectFrame`, `PlayerSpellsFrame` |
| `TalentWindowShown()` | whether the game's talent window is open | `PlayerSpellsFrame` |
| `MouseHeld(button)` | whether a mouse button is down, `button` alone when given | `IsMouseButtonDown` |
| `HookNotifyInspect(fn)` | runs `fn` after anyone's `NotifyInspect` (installed once) | `hooksecurefunc` |
| `InventoryItemLink(unit, slot)` | the inspected unit's item link in `slot`, or nil (empty, secret) | `GetInventoryItemLink` |
| `InventoryItemID(unit, slot)` | the id of the item in `slot`, known before its link; nil for an empty slot, and nil with a second value of true for a secret id | `GetInventoryItemID` |
| `RequestItemData(id)` | asks the client to load an item, so its link can be read; answers whether it asked | `C_Item.RequestLoadItemDataByID` |
| `PlayerItemLevel()` | the player's own equipped item level, nil for 0 or a secret | `GetAverageItemLevel` |
| `ItemKind(link)` | what kind of item a link is (`weapon`, `ranged`, `thrown`, `wand`, `pole`, `shield`, `held`, `other`) and whether it takes both hands; nil for one the client does not know | `C_Item.GetItemInfoInstant`, `GetItemInfoInstant` |
| `InspectItemLevel(unit)` | the inspected unit's equipped item level, nil for 0 or a secret | `C_PaperDollInfo.GetInspectItemLevel` |
| `InspectSpecID(unit)` | the inspected unit's spec id, nil for 0 or a secret | `C_SpecializationInfo.GetInspectSpecialization`, else `GetInspectSpecialization` |
| `InspectTalents(unit)` | the inspected unit's loadout import string, or nil; on WoW Forever asked for only while the client plainly holds inspect data (probe P-LOADOUT) | `C_Traits.GenerateInspectImportString`, `C_Traits.HasValidInspectData` |
| `NewLinkFrame(parent)` | a frame whose links the game opens itself, or nil without the template; set no script for its click and no field on it ([taint.md](taint.md)) | `CreateFrame` with `InlineHyperlinkFrameTemplate` |
| `TalentBuildLink(text, level, words)` | `words` as a link to a stored build, or nil when the client has no such link or the build is cut short, written in another version or made for other talent trees than today's (probe P-TALENTLINK) | `LinkUtil.IsLinkHandlerRegistered`, `C_Traits.GetLoadoutSerializationVersion`, `C_Traits.GetTreeHash`, `C_ClassTalents.GetTraitTreeForSpec` |
| `InspectTrees(specID, classToken, own)` | the inspected player's points by talent tree (with `own` the player's own, which needs no inspect), `{{name, icon, points}}`; takes no unit (whoever the client inspected last), nil when any tree is unreadable. On WoW Forever a tree the answer leaves out has no points and counts 0 (measured, [forever-quirks.md](forever-quirks.md)); with no point in any tree it answers nil | `C_Traits` on the inspect config; WoW Forever's tree groups, Retail's class, spec and hero trees (`ForClient`) |
| `InspectTalentSource(specID, classToken, own)` | what the inspected player's talents (with `own` the player's own) are read from: `{ key, build, config, grouped, trees, nodes }`, `key` the layout's (the class on WoW Forever, the class and spec on Retail), or nil; takes no unit | `C_Traits` on the inspect config, `GetBuildInfo` |
| `OwnSpecID()`, `OwnTalents()` | the player's own specialization id; their loadout string, nil with talents placed and not applied yet | `C_SpecializationInfo`; `C_ClassTalents.GetActiveConfigID`, `C_Traits.ConfigHasStagedChanges`, `GenerateImportString` |
| `OwnPvP()` | the player's own `{ honor, kills }` as `InspectPvP`, WoW Forever only: the rank is the renown level of faction 2800 | `C_MajorFactions.GetMajorFactionProgressionInfo`, `GetPVPLifetimeStats` |
| `InspectNode(config, id)` | one talent node: its place, rank (granted points too), most ranks, entries and the one chosen of several; nil when the client has no such node, `false` when it will not say plainly | `C_Traits.GetNodeInfo` |
| `InspectNodeCurrency(config, id)` | the currency a node costs, which says its tree on Retail | `C_Traits.GetNodeCost` |
| `InspectEntry(config, entryID)` | a talent entry's spell and icon | `C_Traits.GetEntryInfo`, `C_Traits.GetDefinitionInfo` |
| `HasInspectPvP()` | whether the client has inspect PvP figures at all | `GetInspectHonorData` |
| `InspectPvP()` | the inspected player's `{ honor, kills, ratings }`; takes no unit; the ratings on Retail only | `GetInspectHonorData`, `GetInspectArenaData`, `C_PaperDollInfo` |
| `PvPRankTitle(rank, faction, sex)` | WoW Forever's title for a PvP rank (the window card's PvP section), nil for a side not known or a client without the strings | the `PVP_RANK_*` GlobalStrings |
| `UnitLevel(unit)` | a unit's level, nil when the client hides it or it is secret | `UnitLevel` |
| `InspectWindowGUID()` | the GUID of the player Blizzard's inspect window was opened on, or nil | `InspectFrame.unit` |
| `GUIDInGroup(guid)` | whether that player is in the player's party or raid | `UnitGUID` |
| `UnitInGroup(unit)` | whether the unit is in the player's party or raid | `UnitInParty`, `UnitInRaid`, `UnitGUID` |
| `UnitTitle(unit, name)` | the unit's title as a pattern with `%s` for the name, `false` for plainly none, nil for unknown or secret | `UnitPVPName` |
| `InGuild()` | whether the player is in a guild, whatever its name says yet; nil when unknown or secret | `IsInGuild` |
| `UnitGuild(unit)` | the unit's guild and rank, each nil when unknown or secret | `GetGuildInfo` |
| `UnitFaction(unit)` | the unit's faction token, or nil; `"player"` is the player's own, and the cards name a faction only when it differs | `UnitFactionGroup` |
| `MythicPlusRating(unit)` | the unit's Mythic+ rating this season, nil for 0; Retail only (declared) | `C_PlayerInfo.GetPlayerMythicPlusRatingSummary` |
| `ModifyMenus(tags, fn)` | adds `fn` to each tagged menu; answers how many took it | `Menu.ModifyMenu` |
| `HookSetItemRef(fn)` | runs `fn(link, text, button, frame)` after every chat hyperlink click (installed once) | `hooksecurefunc`, `SetItemRef` |
| `IsChatLinkClick()` | whether the click in progress is the chat-link modified click (shift) | `IsModifiedClick("CHATLINK")` |
| `ChatEditBoxOpen()` | whether a chat edit box is open | `ChatFrameUtil.GetActiveWindow`, else `ChatEdit_GetActiveWindow` |
| `NameDialogOpen()` | whether a dialog that takes a shift-clicked name is open (Add friend, Ignore, guild invite, channel invite) | `StaticPopup_Visible` |
| `HookApplicantMember(fn)` | runs `fn(member, applicantID, memberIdx, ...)` after each Group Finder applicant row is painted; Retail only (declared), false on WoW Forever | `hooksecurefunc`, `LFGListApplicationViewer_UpdateApplicantMember` |
| `ClassIcon(token)` | a class's icon as an atlas name, for the class mark on both cards, or nil (the card then draws the class's initial) | `C_Texture.GetAtlasInfo` |
| `ApplicantMemberName(id, idx)` | an applicant member's name, plain, or nil (loading, secret, a raise) | `C_LFGList.GetApplicantMemberInfo` |
| `UnitGUID(unit)` | a unit's GUID, plain, or nil | `UnitGUID` |
| `RaceFaction(token)` | the faction a race belongs to, nil for one either side plays or an unknown one | none: the race list per client |
| `UnitPlayer(unit)` | another player's unit as `{ name, realm, guid, level, class, race, sex, guild, guildRank, title, faction, visible }`, or nil (no unit, not a player, the player, a name still loading, a secret name, GUID or player flag) | `UnitIsPlayer`, `UnitGUID`, `UnitCharacterName`, `UnitLevel`, `UnitClass`, `UnitRace`, `UnitSex`, `GetGuildInfo`, `UnitTitle`, `UnitFaction`, `UnitIsVisible` |
| `OwnPlayer()` | the player's own character in the same shape, `guild` `""` when the client plainly says there is none; nil while its name or GUID cannot be read | as `UnitPlayer`, `IsInGuild` |
| `UnitLoading(unit)` | `true, guid` for another player who is there but `UnitPlayer` cannot read yet (a name still "Unknown", or secret); the GUID is nil when missing or secret. False for no unit, the player or a plain non-player | `UnitExists`, `UnitGUID`, `UnitIsPlayer` |
| `ZoneText()` | the player's zone and sub-zone, each nil when blank or secret | `GetRealZoneText`, `GetSubZoneText` |
| `GroupUnits()` | the group's unit tokens: `raid1..N`, or `party1..N-1` | `GetNumGroupMembers`, `IsInRaid` |
| `InstanceInfo()` | the instance's name and difficulty name, each nil when blank or secret; nil, nil outside an instance | `IsInInstance`, `GetInstanceInfo` |
| `GlobalString(name)` | the client's GlobalString `name`, raw, read at call time (the invite line, the `/who` lines) | `_G` |
| `PlayerFacts(guid)` | who a GUID is, as `{ class, race, sex, realm, faction }`, each nil when unknown or secret; the realm nil on the player's own and with regional names; nil for a GUID the client has not met | `GetPlayerInfoByGUID` |
| `TradePartner()` | the player the open trade window trades with, as `UnitPlayer`, or nil | the unit `"NPC"` |
| `DuelerGUID()` | the GUID of whoever asked for the open duel, or nil (WoW Forever has no answer) | `C_DuelInfo.GetDuelerInfo` |
| `InvitedName(text)` | the name in the system message that the player invited someone, without its codes; nil for any other or secret line | `ERR_INVITE_PLAYER_S` |
| `HookStartDuel(fn)` | a post-hook with the unit or the typed name a duel was asked of | `hooksecurefunc` on `StartDuel` |
| `SpecName(id)` | a specialization id's name (the card's identity line and Gear), or nil | `GetSpecializationInfoByID` |
| `SpellIcon(spell)` | a spell's icon (the sample people's talents), or nil | `C_Spell.GetSpellTexture` |
| `SpecIcon(id)` | a specialization's icon (Retail's spec tree on the cards), or nil | `GetSpecializationInfoByID` |
| `RaiderIOProfile(name, realm)` | Raider.IO's raw profile table for the card, or nil (not Retail, the addon not loaded, a raise); Retail only (declared) | `RaiderIO.GetProfile` |
| `ItemIcon(link)` | an item link's icon (the card's gear slots), or nil | `C_Item.GetItemIconByID`, `GetItemIcon` |
| `QualityColor(q)` | an item quality's r, g, b, the client's own, or nil | `C_Item.GetItemQualityColor`, `ITEM_QUALITY_COLORS` |
| `NewDressModel(parent)` | a model frame that can be dressed (the gear window's), or nil on a client without one | `CreateFrame("DressUpModel")` |
| `ShowUnitModel(model, unit)`, `ShowOwnModel(model)` | puts a unit, or the player's own character, on the model; answers whether the client did (probe P-MODEL). Never a unit in a simulation | the model's `SetUnit` |
| `KeepModel(model)` | the model holds what it shows while it is hidden; false on a client that cannot | the model's `SetKeepModelOnHide` |
| `SetModelView(model, turn, near, x, y)` | how the model is looked at | the model's `SetFacing`, `SetCamDistanceScale`, `SetPosition` |
| `CursorPosition(frame)` | where the mouse is, in the frame's units | `GetCursorPosition` |
| `UndressModel(model)`, `TryOnModel(model, link, hand)` | takes everything off the model, or puts an item on it, a weapon in `hand` | the model's `Undress`, `TryOn` |
| `ItemLoaded(link)` | whether the client holds the item's data, and the item's id; asks for one it does not hold (`ITEM_DATA_LOAD_RESULT` follows), in a simulation too | `C_Item.IsItemDataCachedByID`, `C_Item.RequestLoadItemDataByID` |
| `ItemLevel(link)` | the level of the very item the link names, or nil | `C_Item.GetDetailedItemLevelInfo` |
| `EnchantName(link)` | the name of the enchant on the item the link names, out of the item's own tooltip, or nil while the client does not say; and whether it has one | `C_TooltipInfo.GetHyperlink`, `ENCHANTED_TOOLTIP_LINE` |
| `HasStatistics()` | whether this client can compare statistics with another player | the comparison's functions |
| `IsAchievementWindowShown()` | whether the achievement window, or WoW Forever's statistics window, is open | `AchievementFrame`, `StatisticsFrame` |
| `StartComparison(unit)` | clears the last comparison and asks for `unit`'s; answers whether it asked | `ClearAchievementComparisonUnit`, `SetAchievementComparisonUnit` |
| `QuietComparisonPanel()` | keeps Blizzard's comparison panel, if loaded, from hearing `INSPECT_ACHIEVEMENT_READY` | `AchievementFrameComparison` |
| `RestoreComparisonPanel()` | lets it hear again, if we stopped it | `AchievementFrameComparison` |
| `ClearComparison()` | lets the client's comparison go | `ClearAchievementComparisonUnit` |
| `HookComparison(fn)` | runs `fn("set")` or `fn("clear")` after anyone's comparison call (installed once) | `hooksecurefunc` on the two |
| `ComparisonStatistic(id)` | the compared player's figure for statistic `id`, as the client's own text, or nil | `GetComparisonStatistic` |
| `OwnSkillRanks()` | the player's skills as they are now, `{ [skill line] = rank }`, a child line's rank under its parent too; nil without a skill list | `C_SkillInfo.GetNumSkillLines`, `GetSkillLineInfo` |
| `OwnSkillRank(id)` | the player's rank in one skill line, for one under a folded header, or nil | `C_SkillInfo.GetSkillLineInfoByID` |
| `OwnStatistic(id)` | the player's own figure for statistic `id`, as the client's own text, or nil | `GetStatistic` |
| `StatisticCount(category)`, `StatisticAt(category, i)` | how many statistics a category has, and the id and name of one, hidden or not | `GetCategoryNumAchievements`, `GetAchievementInfo` |
| `StatisticName(id)` | the client's name of a statistic (boss kills are named by it) | `GetAchievementInfo` |
| `UnitRole(unit)` | the role given in the group (`TANK`, `HEALER`, `DAMAGER`), or nil | `UnitGroupRolesAssigned` |
| `SpecRole(id)` | the role of a specialization, Retail only, or nil | `GetSpecializationRoleByID` |
| `InstanceKind()` | `dungeon` (a scenario too), `raid` or `battleground` (an arena too) and the map id; nil outside | `IsInInstance`, `GetInstanceInfo` |
| `TooltipPlayer(tip, data)` | the player a unit tooltip is about: the GUID, the unit where the data named no plain GUID, and whether a secret value stood in the way; nil for a creature or nobody | the tooltip data's `guid`, else `TooltipUnit`, `UnitIsPlayer`, `UnitGUID` |
| `TooltipUnit(tip, guid)` | the unit a tooltip shows (with `guid`, only the unit that has it), or nil | the tooltip's `GetUnit`, else `mouseover` for `GameTooltip` |
| `ModifierDown(key)` | whether `shift`, `ctrl` or `alt` is held | `IsShiftKeyDown`, `IsControlKeyDown`, `IsAltKeyDown` |
| `PointedPlayer(tip)` | the GUID of the player a unit tooltip is about while the mouse is on them; nil for a spell's or an item's tooltip, and once the mouse has left | the tooltip's `GetUnit`, `UnitGUID("mouseover")` |
| `RefreshUnitTooltip(tip)` | has the client fill a unit tooltip again; answers whether it was asked | the tooltip's `RefreshData`, else `SetUnit` |
| `PlayerDead()` | whether the player is dead or a ghost (false with no API or a secret answer) | `UnitIsDeadOrGhost` |
| `SendTell(name)` | opens the chat box with a whisper to `name` ready, never sends | `ChatFrameUtil.SendTell`, `ChatFrame_SendTell` |
| `InviteByName(name)` | invites `name` to the group | `C_PartyInfo.InviteUnit`, `InviteUnit` |
| `AddFriend(name)`, `AddIgnore(name)` | add `name` to the friends or ignore list | `C_FriendList.AddFriend`, `C_FriendList.AddIgnore` |
| `OpenWhisper(name, text)` | opens the chat box with a whisper to `name` ready and `text` typed in (the recruiting view's Whisper), never sends; the target is set whole, so a Forever name with a space reaches its player | `SendTell`, then the open box's `Insert` (`ChatFrameUtil.GetActiveWindow`, else `ChatEdit_GetActiveWindow`) |
| `CanGuildInvite()` | whether the player's guild rank may invite (false with no API or a secret answer) | `CanGuildInvite` |
| `GuildInvite(name)` | invites `name` to the player's guild | `C_GuildInfo.Invite`, else `GuildInvite` |

The client and name members and `PlayerClass` are pure: the simulator never wraps them, and neither does it wrap
`IsSecret`, `Classes`, `ClassName`, `ClassColor`, `MaxLevel`, the card's `SpecName`, `SpecIcon`, `SpellIcon`, `ItemIcon`, `ItemKind` and `QualityColor`, `ModifyMenus`, `GlobalString`,
`StatisticName`, `HookNotifyInspect`, `HookComparison`, the hook installs `HookSetItemRef`, `HookApplicantMember` and `HookStartDuel`, or Blizzard's `/who` surfaces (`WhoListFrames`, `SlashWho`, `SetSlashWho`,
`WhoListDisabled`, `AddChatFilter`, `RemoveChatFilter`). The three world reads, the `/who` reads (`DefaultWhoQuery` among them), the guild list's (`GuildRosterCount`, `GuildMember`), the inspect reads (`CanInspect`
through `InspectTalents`, the rest of `core/CompatInspect.lua` and `core/CompatStats.lua`), `Races`, the four sighting reads, what a contact is read from (`PlayerFacts`, `TradePartner`, `DuelerGUID`, `InvitedName`), `InstanceInfo` and the card's `RaiderIOProfile` and actions (`SendTell`, `InviteByName`, `AddFriend`, `AddIgnore`), and the recruiting view's (`OpenWhisper`, `CanGuildInvite`, `GuildInvite`), are wrapped by `core/SimSetup.lua`, so a
simulation can answer them (scripted `/who` replies and the players a scenario shows among them). `StartComparison` and `ShowUnitModel` answer false there, so no statistics are asked for and no stranger is drawn, the rest of `core/CompatModel.lua` answers live, and `RequestGuildRoster` asks nobody.

## The probed seams

Every assumption the `/who`, inspect, menu and roster seams make is a probe in
[`forever-probes.md`](forever-probes.md), with the line to type and the answer the code reads. A
secret field is skipped field by field; a secret or missing name drops the whole `/who` row, and a
secret name, GUID or player flag drops a unit's sighting. `WhoInfo` keeps a plain empty guild as `""`,
the store's known "no guild"; `UnitPlayer` never answers `""` for a guild, because a unit's missing
guild may only be unloaded. Classes,
races and the level cap are two seed lists picked once by `ClientKey()` (clients-§5): Forever's class
ids skip 6 and 10 (forever-quirks-§5), so no list comes from a `GetNumClasses()` loop. Races are
filtered to the player's faction plus the neutral ones because `/who` lists only the player's own
faction (probe P-WHO5); a different answer there drops the filter.
