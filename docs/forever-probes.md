# Forever probes — Ka0s Better Who

The in-game reads Better Who's design leaves open (spec §10 of the planning bundle,
`Ka0sAddonsCommonTasks/docs/2026-12-24-BETTER_WHO/03_SPEC.md`), gathered into one sheet. Each probe is
a line to type and what to read. Run them on the WoW Forever client unless a probe says Retail too,
and record the answer on its `Result:` line with the date and the client build. The checks that lean
on a probe ([`smoke-tests.md`](smoke-tests.md)) name it. These are the owner's to run; an agent never
fills a result.

Each probe says what the code assumes and which `NS.Compat` member reads it
([`compat-layer.md`](compat-layer.md)), so a different answer is a finding in one place, not a crash.
A recorded result that contradicts the assumption becomes a finding in the own section of
[`forever-quirks.md`](forever-quirks.md).

Type each `/run` line in the chat box: a typed line is a hardware event, so it may send a `/who`. A
line run from a timer is not, and P-WHO1 uses that difference on purpose.

## /who

**P-WHO1. A /who without a hardware event.** On Forever and on Retail, type
`/run C_Timer.After(1, function() C_FriendList.SendWho("1-10") end)`, then
`/run C_FriendList.SendWho("1-10")`. Read whether the first line (sent from a timer, no click behind it)
is blocked, with an "action blocked" message or nothing, and whether the second sends and fills the
Who list. Assumed: the timer's send is blocked on both clients, as on Retail since 8.2.5, so the
search's sub-queries each wait for a click on **Continue** (`Compat.SendWho` is called only from click
and slash handlers). If Forever lets the timer's send through, that is a finding: the runner could
chain sub-queries without a click there. Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-WHO2. The reply event and the row's fields.** On Forever and on Retail, type
`/run local f=CreateFrame("Frame") f:RegisterEvent("WHO_LIST_UPDATE") f:SetScript("OnEvent",function() local i=C_FriendList.GetWhoInfo(1) print("WHO_LIST_UPDATE", C_FriendList.GetNumWhoResults()) if i then for k,v in pairs(i) do print(k,v) end end end)`,
then `/who 1-60`. Read whether `WHO_LIST_UPDATE` fires once per reply, and which fields row 1 carries.
Assumed: the table has `fullName`, `fullGuildName`, `level`, `raceStr`, `classStr`, `area`, `filename`
(the class token) and `gender`, as on Retail (`Compat.WhoInfo`), with `gender` in `Enum.UnitSex`'s
numbering (0 male, 1 female, 2 none), which `Compat.WhoInfo` maps onto `UnitSex`'s 2/3/1. A missing or renamed field reads as
absent on the card, never as an error. Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-WHO3. The cap and the total.** On Forever and on Retail, `/who 1-80` on a busy realm, then
`/dump C_FriendList.GetNumWhoResults()`. Read both returns: rows shown, and the total that matched.
Assumed: the rows stop at 50 and the second return is the true total (or 50 when the server will not
say), so a reply of 50 rows means "split further" (`Compat.WhoCount`). Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-WHO4. Where the reply goes, and the system lines.** On Forever and on Retail, with P-WHO2's frame
in place, type `/run C_FriendList.SetWhoToUi(false) C_FriendList.SendWho("1-5")` and then
`/run C_FriendList.SetWhoToUi(true) C_FriendList.SendWho("1-5")`. Read, for each: does the Who list
(FriendsFrame) open by itself, do the result lines print in chat, does the "N players total" line
print, and does `WHO_LIST_UPDATE` still fire. Replacing `/who` output ([`taint.md`](taint.md))
depends on this. Assumed: with `SetWhoToUi(true)` the reply goes to the list and
`WHO_LIST_UPDATE` fires with no chat lines; small replies (three rows or fewer) may still print in
chat. The restore rule no longer waits on this probe (BetterWho#1, 2026-12-25): Blizzard's own code keeps the
flag equal to "its Who list is shown" on both clients, so the runner restores that value once its query
is settled. Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-WHO5. The other faction.** On Retail and on Forever, with a friend or alt of the other faction
online, `/who n-"<their name>"`. Read whether they are listed. Assumed: `/who` lists the player's own
faction only, so the split planner divides by the player's faction's races and the neutral ones
(`Compat.Races`). If the other faction is listed, that is a finding: the faction filter goes. Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-WHO6. The race filter's names.** On Forever: `/dump C_FriendList.GetWhoRaceFilters()` (this
function exists on Forever only), then `/who r-"Night Elf"` and `/who r-"Undead"`. On Retail:
`/who r-"Haranir"`, `/who r-"Earthen"` and `/who r-"Mag'har Orc"`. Read what the Forever function
answers, and whether each race filter returns that race. Assumed: Forever has the eight vanilla races
(Human, Dwarf, Night Elf, Gnome, Orc, Undead, Tauren, Troll); Retail has the 26 races in
`core/Compat.lua`'s seed, Pandaren, Dracthyr, Earthen and Haranir neutral; `r-"<name>"` takes the
race's English name. A race the function lists that the seed lacks, or a filter that returns nobody,
is a finding against the seed. Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.
Since then (2026-12-27) the seed has Forever's two others too, High Order Skyborne (Alliance) and Windshaper Skyborne
(Horde), from the client's own ChrRaces table and the owner's history. Still to read: `/who r-"High Order Skyborne"`
on an Alliance character lists that race. Result:

**P-WHO7. The class filter's names.** On Forever: `/dump GetNumClasses(), C_SpecializationInfo.GetAllClassIDs()`,
then `/who c-"Druid"` and `/who c-"Paladin"`. Read the class count and ids, and whether each filter
returns that class. Assumed: nine classes (Warrior, Paladin, Hunter, Rogue, Priest, Shaman, Mage,
Warlock, Druid), ids 1 to 5, 7, 8, 9 and 11 (forever-quirks-§5), and `c-"<name>"` takes
`LOCALIZED_CLASS_NAMES_MALE`'s name (`Compat.Classes`, `Compat.ClassName`). Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-WHO8. A name in a /who row.** On Forever, `/who n-"<a two-word name you can see>"` with P-WHO2's
frame in place. On Retail, `/who` a cross-realm player and a same-realm one. Read `fullName`: on
Forever "First Surname" (a space, no realm); on Retail "Name-Realm" across realms and "Name" on your
own. Assumed: `Compat.WhoInfo` keeps a regional name whole and splits a Retail name at its first
hyphen (a realm may hold one, a character name never does). Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-WHO9. Replacing /who, and the Who list beside it.** On Forever and on Retail, with Better Who
enabled and *Replace /who output* on, type `/console taintLog 1`, then `/who 1-10`. Read whether
Better Who opens with the results, whether Blizzard's Who list stays shut (Retail: the Social window;
Forever: the Looking For Group window's Who tab), and whether any `/who` lines print in chat. Then
`/dump FriendsFrame:IsEventRegistered("WHO_LIST_UPDATE")` on Retail, or
`/dump LFGWhoListFrame:IsEventRegistered("WHO_LIST_UPDATE")` on Forever (expected `false` while the
list is shut). Open the Who list by hand (Retail: Social > Who; Forever: the Looking For Group
window's Who tab), search there, and read whether Better Who opens docked to its right, whether the
list fills, and whether the same `/dump` now answers `true`. Last, `/reload` and look in
`Logs\taint.log` for a line naming BetterWho. Assumed: the typed line opens Better Who and nothing of
Blizzard's; `UnregisterEvent` and `RegisterEvent` on the list's frame, the `SlashCmdList.WHO` wrap
and the chat filter leave no taint that blocks anything (`NS.Compat.WhoListFrames`,
`NS.Compat.SetSlashWho`, `NS.Compat.AddChatFilter`; [`taint.md`](taint.md)). A list that pops, a
line that prints, or a BetterWho line in the taint log is a finding. Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-LEVEL. The level cap.** On Forever and on Retail:
`/dump GetMaxLevelForLatestExpansion(), GetMaxLevelForPlayerExpansion(), GetMaxPlayerLevel()`. Assumed: 60 on Forever and 90 on Retail;
`Compat.MaxLevel` reads the first (the server's highest level, not the account's own cap) and falls back to those numbers. The split planner's top level band
ends there. Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-WHO10. How soon a second /who is answered.** On Forever and on Retail, with *Replace /who output* off, type
`/who 60`, wait the seconds under test, then `/who 59`. Try 4, 3 and 2 seconds, each a few times and with half a
minute's pause between tries. Read whether the second one answers. Assumed: 5 seconds is always enough (`WhoRunner.GAP`);
measured on Forever 2026-12-27 by the owner, 1 second gets no reply and about 5 seconds does. A smaller figure that never
fails shortens the wait on Continue. Result:

## Chat links and menus

**P-SHIFT. Shift-click on a player name.** On Forever and on Retail, with the chat edit box closed,
shift-click a player's name in chat. Read whether the game itself sends a `/who` for that exact name
(a "1 player total" line, or the Who list filling). Assumed: it does on both clients, so Better Who's
hook (BW-HOOKS) opens the full card and lets that one `/who` refresh it rather than sending a second.
Blizzard's source sends it on both clients (`ItemRefHandlers.lua:34-39` at `wow-ui-source@1b7e710` and
`@2b3f093`, [taint.md](taint.md)); the probe confirms the client does what the source says. Also
shift-click a "First Surname" character's name on Forever and read whether the card names them.
Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-MENU1. The menu system.** On Forever:
`/dump Menu ~= nil, Menu and Menu.ModifyMenu ~= nil, MenuUtil ~= nil`. Assumed: all three true, as on
Retail, so the **Better Who** menu entry is added with `Menu.ModifyMenu` (`Compat.ModifyMenus`, which
answers 0 and adds nothing when the API is missing). Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-MENU2. The menus' tags.** On Forever and on Retail, type `/run Menu.PrintOpenMenuTags()`, then
right-click: a player's name in chat, a guild member's name in chat, your own unit frame, your target
(a player), your focus, a party member and a raid member's frame, and an enemy player. Read the tag
each menu prints. If the function is absent, record that instead. Assumed tags (BW-HOOKS,
`NS.Hooks.CHAT_MENUS` and `UNIT_MENUS`, read in Blizzard's `UnitPopupSharedMenus.lua`): the chat names
`MENU_UNIT_FRIEND`, `MENU_UNIT_CHAT_ROSTER`, `MENU_UNIT_GUILD`, `MENU_UNIT_COMMUNITIES_GUILD_MEMBER`
and `MENU_UNIT_COMMUNITIES_WOW_MEMBER`; the unit frames `MENU_UNIT_PLAYER`, `MENU_UNIT_ENEMY_PLAYER`,
`MENU_UNIT_PARTY`, `MENU_UNIT_RAID_PLAYER`, `MENU_UNIT_TARGET` and `MENU_UNIT_FOCUS`. Your own frame
(`MENU_UNIT_SELF`) carried no entry then and does since 2026-12-30. A tag the list lacks is a menu without the entry, never an
error. Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

## Inspect

**P-INSPECT. Inspecting another player.** On Forever, target a player in range out of combat:
`/run local f=CreateFrame("Frame") f:RegisterEvent("INSPECT_READY") f:SetScript("OnEvent",function(_,_,g) print("INSPECT_READY", g == UnitGUID("target"), C_PaperDollInfo.GetInspectItemLevel("target"), GetInventoryItemLink("target", 1), GetInventoryItemLink("target", 16)) end) print(CanInspect("target")) NotifyInspect("target")`.
Read whether `CanInspect` answers true, whether `INSPECT_READY` fires with the target's GUID, the item
level, and whether the two item links come back. Assumed: the same as Retail (`Compat.CanInspect`; the
inspect cache, BW-INSPECT, reads the rest). If `INSPECT_READY` never fires, the card's gear section
stays hidden on Forever. Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-TALENTS. Another player's talents (reopened 2026-12-26; answered for reading, below).** On Forever, right-click a player of level 10
or more > Inspect, keep the game's inspect window open, and paste
`/dump (function(T,c,r) for i,g in ipairs(T.GetGroupDisplayInfoByTreeID(T.GetConfigInfo(c).treeIDs[1])) do r[i]=T.GetGroupCurrencyInfo(c,{g.groupID})[1].currencyInfos[1].spent end return r end)(C_Traits,Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID,{})`.
Read three numbers and compare them with the talents the inspect window shows for that player. An error
or `nil` is an answer too: record it, and what `/dump C_Traits.HasValidInspectData()` says. Assumed: the
inspected player's trait config is readable, as Blizzard's own talent window reads it, so the three numbers
are the points in each tree in the window's order (`Compat.InspectTrees`), and the card shows the split.
If they are not readable, the card has no Talents section on Forever and nothing else changes. The probe
first asked for a class-wide spec id and no readable trees, and passed that way on 2026-12-25 (Forever
16001, owner ruling); Blizzard's source, read on 2026-12-26, says the trees are there, so that answer no
longer covers it. Answered for reading from the owner's stored data, 2026-12-26: 13 inspected players had their
split stored, none of them with an empty tree, and 28 had none, so the trees are readable and a tree with no
points is left out of the answer. `Compat.InspectTrees` counts such a tree as 0
([forever-quirks.md](forever-quirks.md)). Still the owner's to confirm by typing the line: the three numbers
against the window. Result:

**P-NODES. Each talent's rank and place.** On Forever, with the game's inspect window open on a player of level
10 or more, paste
`/run local T,c=C_Traits,Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID for _,n in pairs(T.GetTreeNodes(T.GetConfigInfo(c).treeIDs[1])) do local i=T.GetNodeInfo(c,n) if i.activeRank>0 then print(n,i.activeRank,i.maxRanks,i.posX,i.posY,i.groupIDs[1]) end end`.
Read one line for each talent with a point: the talent's id, its rank, its most ranks, two places and a group, and compare the ranks with
the talents the window shows. Assumed: all six are plain numbers, the ranks are that player's, and the group is one of the three trees
(`Compat.InspectNode`, `modules/Talents.lua`). If a value is missing or secret, the card keeps the split and
the talent window says the talents are read at the next inspect. Result:

**P-LOADOUT. A loadout string.** On Forever, with the inspect window open on your target, type
`/dump C_Traits.HasValidInspectData(), C_Traits.GenerateInspectImportString("target")`. Read whether a string
comes back. Assumed: it is there while the client holds inspect data (`Compat.InspectTalents`). It only tells one
build from another with the same points per tree; with none, kept ranks show their own date. Result:

**P-TALENTLINK. A stored build in the game's own window.** What the owner saw on WoW Forever on 2026-12-27: opened by a script, a
stored build of a player who was not there showed (17/34/0), and an action bar was then blocked in combat
(`MultiBar6Button1:SetShown()`); opened by a click on a link of the game's own template, the same build showed and
`/run print(issecurevariable(MultiBar6,"showAllButtons"))` answered `true nil` after the window closed ([taint.md](taint.md)). Left
to read, on Forever and on Retail, `/reload` first: click **See talents** on the card of an inspected player who is gone, close the
game's window, type that same line, then fight. Assumed: it answers `true`, no action is blocked, and Retail's window opens the
build with 0 for its specialization, as Forever's does (`Compat.TalentBuildLink`, `modules/TalentLink.lua`). If it answers false
or an action is blocked, the link goes and the words are the button everywhere. Result:

**P-MODEL. Your own character in someone else's items.** On Forever and on Retail, type
`/run local m=CreateFrame("DressUpModel",nil,UIParent) m:SetSize(300,400) m:SetPoint("LEFT") m:SetUnit("player") m:Undress() for _,i in ipairs{12640,14637,15062,19019} do print(i,m:TryOn("item:"..i)) end BWM=m`,
wait a few seconds, then `/run BWM:TryOn("item:12640") BWM:TryOn("item:19019","MAINHANDSLOT")`, and last, with another player as your
target, `/run print(BWM:SetUnit("target"))`. `/reload` takes the picture away. Read, for the first line: is your character
there, does it wear only the four items and none of your own, and what each line prints. For the second: does an item that
was missing go on now, and is the sword in the main hand. For the third: is the target drawn as they look, and what does
it print for one far away. Assumed: an item goes on once its data is loaded, whatever the class and the kind of armor, and
`Undress` leaves nothing of your own (`Compat.TryOnModel`, `modules/GearWindow.lua`). If an item is refused, the picture lacks it
and its line in the window is still right. Result:

**P-RACEBODY. A race's own body in someone's items.** Answered 2026-12-27, WoW Forever 1.60.1: no. A `DressUpModel` given a race's
display (`SetDisplayInfo`, ChrModel's DisplayID) shows a body all white, items too, weapons apart: those displays carry no texture in
the client's CreatureDisplayInfo, for any race. Nor does a creature of the race do, whose display has a skin: its clothes are
painted into that skin, so `Undress` took only the skirt's shape off and neither the robe nor the shoulders of `TryOn` showed. Someone
far away is drawn on your own character. Result: 2026-12-27, WoW Forever 1.60.1 (owner): neither can be dressed.

## Statistics

**P-STATS. Another player's statistics.** On Forever and on Retail, out of combat, with the achievement window
shut and another player in range as your target, type
`/run local f,G=CreateFrame("Frame"),GetComparisonStatistic f:RegisterEvent("INSPECT_ACHIEVEMENT_READY") f:SetScript("OnEvent",function(_,e,g) print(e,g==UnitGUID("target"),G(588),G(1197),G(98)) end) SetAchievementComparisonUnit("target")`.
Read how long the line takes, whether its second value is true, and compare honorable kills, total kills and quests
with the game's own comparison of statistics with that player. Assumed: the answer comes within 5 seconds, names the
player, and each figure is the client's own text ("31,770", or "--" for none) (`Compat.StartComparison`,
`Compat.ComparisonStatistic`, `IS.READY_TIMEOUT`). If it never comes, the cards have no Statistics section and
nothing else changes. Result:

**P-BOSSKILLS. Boss kills one's own character has not made.** On Forever, set up as for P-STATS, on a player who has killed dungeon bosses
(your group after a run is best), type
`/run local f,G=CreateFrame("Frame"),GetComparisonStatistic f:RegisterEvent("INSPECT_ACHIEVEMENT_READY") f:SetScript("OnEvent",function() for _,i in ipairs{932,1095,1098,6137,63570} do print(i,G(i)) end end) SetAchievementComparisonUnit("target")`.
The first is dungeons entered; the others are kills of Thaurissan, Onyxia, Aku'mai and VanCleef. Then read
`/dump GetStatistic(1095)`: a second value `true` is the client's hidden mark on that boss. Do it on a character that has
the kill and on one that does not, and read the `boss kills in the last statistics` line of `/bwho diagnostics`. Known: 1095
answers for another player (the owner, 2026-12-26), and of 76 players in the owner's data seven had a boss kill, for ten
bosses out of 34. Assumed, not proven: the client hides a boss's statistic until one's own character has the kill
(`Compat.ComparisonStatistic`, `defaults/Statistics.lua`). If that holds, others' kills of that boss read as none, the cards' lines
count too few, and their hover says so where a line reads 0. Result:

**P-GOLD. How the client writes gold.** Right after P-STATS, on the same target, type
`/run print((GetComparisonStatistic(328):gsub("|","||")))`. Read the raw text of *Total gold acquired*: how the
gold, silver and copper are marked (a picture, an atlas or a letter) and how thousands are grouped. Assumed: one of
those three, with any grouping (`IS.Parse` in `modules/InspectStats.lua`). Another spelling leaves gold
off the card, never a wrong amount. Result:

**P-PVP. Another player's PvP figures.** On Forever and on Retail, type
`/run local f=CreateFrame("Frame") f:RegisterEvent("INSPECT_READY") f:RegisterEvent("INSPECT_HONOR_UPDATE") f:SetScript("OnEvent",function(_,e) print(e,GetTime(),(select(5,GetInspectHonorData()))) end)`,
right-click a player > Inspect, open the inspect window's PvP tab, and then
`/dump GetInspectHonorData()`. Read whether `INSPECT_HONOR_UPDATE` comes by itself, before or after
`INSPECT_READY` and how long after, and compare the fifth value (lifetime honorable kills) and the seventh
(Retail: the honor level; Forever: the PvP rank, 0 for none) with the PvP tab. Assumed: the event comes
within 1.5 seconds of `INSPECT_READY`, on either side of it, and the figures are that player's from then on
(`Compat.InspectPvP`, `Inspect.HONOR_WAIT`). If it never comes, every inspect is held 1.5 seconds longer and
the card has no PvP section. Result:

## Sightings

**P-NAMEPLATE. Other players' nameplates.** On Forever, in a town with friendly and enemy player
nameplates turned on:
`/run local f=CreateFrame("Frame") f:RegisterEvent("NAME_PLATE_UNIT_ADDED") f:SetScript("OnEvent",function(_,_,u) if UnitIsPlayer(u) then print(u, UnitName(u), UnitGUID(u), UnitLevel(u), UnitClass(u), (GetGuildInfo(u))) end end)`.
Read whether players' plates fire, and whether name, GUID, level, class and guild come back. On Retail,
run it in the open world and inside a dungeon in combat, adding `issecretvalue(UnitName(u))` to the
print. Assumed: plates fire on both clients; on Retail any of those values may be secret inside an
instance, and a secret name or GUID skips the sighting (BW-CAPTURE). Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-ZONE. Zone and sub-zone everywhere.** On Forever, in a city, the open world, a dungeon and a
battleground: `/dump GetRealZoneText(), GetSubZoneText()`. Read whether both answer, and whether the
sub-zone is blank anywhere. Assumed: the zone always answers and the sub-zone may be blank (a sighting
stores a blank sub-zone, as a `/who` sighting does). Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-TITLE. A player's title.** On Forever, target a player who wears a title, out of combat:
`/dump UnitPVPName("target"), UnitName("target")`. Do it again on one without a title. Read whether the
first value holds the title, and whether the name in it is the whole "First Surname" or the first name
alone (`UnitName` gives the two parts apart). Assumed: either spelling, and the bare name for no title;
`Compat.UnitTitle` looks for the whole name first and the first name after it. A title that holds neither
is not stored, and the card shows the plain name. Result:

## Groups

**P-INSTANCE. The instance's name and difficulty.** On Forever and on Retail, inside a dungeon:
`/dump IsInInstance(), GetInstanceInfo()`. Read whether the first value is true and whether the name
and the difficulty name (the fourth value) come back. Assumed: both answer on both clients, and a
group entry names the dungeon and its difficulty (`Compat.InstanceInfo`). A blank difficulty leaves
the entry without one, never an error. Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-CONTACT. Who a whisper, an invite, a trade and a duel are with.** On Forever and on Retail, with a second player
(on Retail also one from another realm), type
`/run local f=CreateFrame("Frame") for _,e in ipairs{"CHAT_MSG_WHISPER","CHAT_MSG_WHISPER_INFORM","PARTY_INVITE_REQUEST","TRADE_SHOW","DUEL_REQUESTED","DUEL_TO_THE_DEATH_REQUESTED"} do print(e,pcall(f.RegisterEvent,f,e)) end f:SetScript("OnEvent",function(_,e,a,b,...) print(e,e:find("WHISPER") and b or a,UnitIsPlayer("NPC"),UnitGUID("NPC"),UnitName("NPC")) end)`
and `/dump ERR_INVITE_PLAYER_S`. Whisper each other, invite each other, open a trade, ask each other to a duel. Read
that every event name prints `true`; how each event spells the name (`Name-Realm`, a bare name, or on Forever the whole
name); what the trade prints for `NPC` (true, the player's GUID, their name); and that your own invite prints a system
line shaped as `ERR_INVITE_PLAYER_S`, with the name spelled the same way. Assumed: all of that holds, the unit `NPC` is
the other player during a trade, and on Retail a bare name in a duel or an invite comes with a GUID that tells the realm
(`core/CompatContact.lua`). A name spelled another way would make a second person of them. On Retail, whisper
once inside a running boss fight or keystone too: the name may be secret there, and then that whisper is not kept.
Result:

**P-ROLE. The role each member was given.** On Forever and on Retail, in a party, type
`/run for i=1,4 do local u="party"..i if UnitExists(u) then print(u,UnitGroupRolesAssigned(u)) end end`. Do it once in
a party made by inviting, and once in one made through the group finder. Read one role a member: `TANK`, `HEALER`,
`DAMAGER` or `NONE`. Assumed: the function is there on both clients, and may say `NONE` on Forever
(`Compat.UnitRole`). With `NONE`, or without the function, the role tag comes from the inspect, else from a class that
only deals damage, else there is none (`modules/PartyRun.lua`). Result:

**P-RUNDONE. The client says a run is complete.** On Forever and on Retail, before a dungeon, type
`/run local f=CreateFrame("Frame") for _,e in ipairs{"LFG_COMPLETION_REWARD","CHALLENGE_MODE_COMPLETED","PVP_MATCH_COMPLETE"} do print(e,pcall(f.RegisterEvent,f,e)) end f:SetScript("OnEvent",function(_,e) print(GetTime(),e) end)`.
Read which of the three names print `true`. Then finish the dungeon, without a `/reload`, and read whether one of them
prints at the last boss. Do it again with a battleground, and on Retail with a group finder dungeon and a keystone.
Assumed: Retail sends each of the three, and Forever may know none of them. An event that never comes costs nothing
but time: the party summary then opens a minute after leaving, or when the group ends (`modules/PartyRun.lua`).
Result:

**P-BOSS. The client says a boss died.** On Forever and on Retail, before a dungeon, type
`/run local f=CreateFrame("Frame") for _,e in ipairs{"ENCOUNTER_END","BOSS_KILL"} do print(e,pcall(f.RegisterEvent,f,e)) end f:SetScript("OnEvent",function(_,...) print(...) end)`.
Read whether both names print `true`. Then fight a boss, once losing if it happens, and read what prints. Assumed:
`ENCOUNTER_END` gives the boss's number, its name, two more numbers and 1 for a win or 0 for a loss, `BOSS_KILL` the
number and the name, and at least one of them comes for every dungeon boss. If neither does, leaving a dungeon does not
open the party summary and the group's end still does (`modules/PartyRun.lua`). Result:

**P-TREES. The order of the talent trees.** On Forever, with the game's inspect window open on a player of level 10
or more, type
`/run local T,c=C_Traits,Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID for i,g in ipairs(T.GetGroupDisplayInfoByTreeID(T.GetConfigInfo(c).treeIDs[1])) do print(i,g.orderIndex,g.displayName) end`.
Read the three names in the order of the second number. Do it once each for a Warrior, a Paladin, a Priest, a Shaman
and a Druid. Assumed: Warrior Arms, Fury, Protection; Paladin Holy, Protection, Retribution; Priest Discipline, Holy,
Shadow; Shaman Elemental, Enhancement, Restoration; Druid Balance, Feral Combat, Restoration (`TREE_ROLES` in
`modules/PartyRun.lua`). Another order gives wrong Tank and Healer tags to players the group gave no role. Result:

**P-WHEN. What sets off an inspect.** On Forever and on Retail type
`/run local f=CreateFrame("Frame") for _,e in ipairs{"READY_CHECK","TRADE_SHOW","DUEL_REQUESTED","DUEL_TO_THE_DEATH_REQUESTED"} do print(e,pcall(f.RegisterEvent,f,e)) end f:SetScript("OnEvent",function(_,e,a) print(e,a,UnitName("npc")) end)`.
Read whether the four names print `true`. Then have another player start a ready check, trade with you and ask you
for a duel, and for one to the death where the game has it, one from another realm too on Retail. Assumed: `TRADE_SHOW` prints the other player's name as the unit
`npc`, and either duel event the challenger's name, with `-Realm` for another realm and with the surname on Forever
(`modules/InspectWhen.lua`). An event or a name that differs costs that one inspect, nothing else. Result:

**P-INSPECTWINDOW. Whom Blizzard's inspect window shows.** On Forever and on Retail, open the game's inspect window on
your target and type `/dump InspectFrame.unit, UnitName(InspectFrame.unit)`. Assumed: a unit that names that player
(`Compat.InspectWindowGUID`). Without it, a stranger inspected in that window is not recorded in a capital while
*In capital cities* is *Only players you look up*. Result:

## The unit tooltip

**P-TIP. The game's unit tooltip.** On Forever and on Retail, type
`/dump TooltipDataProcessor ~= nil, Enum.TooltipDataType and Enum.TooltipDataType.Unit, GameTooltip:HasScript("OnTooltipSetUnit"), GameTooltip.RefreshData ~= nil`.
Read the four values, and the `unit tooltip` line of `/bwho diagnostics`. Then type
`/run TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit,function(t,d) if t==GameTooltip then print(issecretvalue(d.guid)) end end)`
and point at another player in the open world, in a dungeon, and in combat there. An error is an answer too; `/reload`
stops the printing. Blizzard's source for both clients (read 2026-12-26) has the first two and `RefreshData`, runs the post call after its own
lines and before `Show`, with the tooltip and data that has the GUID, so `hook=postcall` is expected on both. Assumed: `false`
is printed at least in the open world (`Compat.TooltipPlayer`, `Compat.RefreshUnitTooltip`,
`modules/UnitTip.lua`). `hook=postcall` or `hook=script` means the lines can show. With `hook=none` there are none on
that client, and nothing else changes. Where the GUID is secret the player is looked up by the unit instead. Result:

## Guilds

**P-GUILD. Guild invite and the recruit whisper.** On Forever and on Retail, as a guild member whose
rank may invite: `/dump CanGuildInvite(), C_GuildInfo and C_GuildInfo.Invite ~= nil, GuildInvite ~= nil`.
Then on the Guilds tab's No guild view press **Whisper** on a player whose name has a space (Forever's
"First Surname") and on one without. Assumed: `CanGuildInvite` answers true for an inviting rank and
false otherwise, one of the two invite functions is there (`Compat.GuildInvite` tries `C_GuildInfo.Invite`
first), and Whisper leaves the chat box open as a whisper to the whole name with the recruit message
typed in and nothing sent (`Compat.OpenWhisper`: `SendTell`, then the open box's `Insert`). A missing
API hides Guild invite or leaves the whisper box empty, never an error. Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.

**P-ROSTER. The guild list.** On Forever and on Retail, in a guild, type
`/run local f=CreateFrame("Frame") f:RegisterEvent("GUILD_ROSTER_UPDATE") f:SetScript("OnEvent",function(_,e,more) print(e,more,GetTime()) end) C_GuildInfo.GuildRoster()`,
then `/run C_GuildInfo.GuildRoster()` again at once and once more after 12 seconds. Read when the event comes and what its
argument is. Then `/dump GetNumGuildMembers()` and `/dump GetGuildRosterInfo(1)`, on Retail in combat too. Assumed:
the event follows each request but one made within about 10 seconds of the last; its argument is false or nil for the
list that was asked for and true when the client may ask again; value 1 is the whole name (Forever's "First Surname",
Retail's "Name-Realm"), 4 the level, 5 the class, 6 the zone, 9 online, 11 the class token and 14 the phone app
(`Compat.GuildMember`). No event, or a secret name in combat, makes a search for one's own guild offer `/who`
instead, never an error. Result:

## Saved searches

**P-LINK. The login reminder's link.** On Forever and on Retail, make a saved search with *Remind me on
login* on, `/reload`, and click the chat line's **[Run]**. Assumed: the chat shows the line with a
clickable link of the `addon:BetterWho:saved:<id>` type, a click reaches `SetItemRef` (whose post-hook,
`modules/Hooks.lua`'s, hands it to `NS.Saved.OnItemRef`) with no error from Blizzard's own link handler,
and the click counts as the hardware event the `/who` needs (P-WHO1), so the search's first query is sent
and the window opens on the Search tab. A client that does not show or route the link leaves a line with
no working link, never an error and never a `/who` sent by itself (`modules/Saved.lua`). Result: 2026-12-25, Forever 16001: passed (owner ruling), behaves as the code assumes.
