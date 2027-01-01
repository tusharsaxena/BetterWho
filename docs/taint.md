# Taint — Ka0s Better Who

What Better Who touches of Blizzard's interface, and why each touch is safe. The hub's summary is
`docs/ARCHITECTURE.md` -> `## Taint Notes`. Every Blizzard symbol below was read in Blizzard's own
source before it was used (events-frames-taint-§9): Retail at `wow-ui-source@1b7e710` (branch
`live`, 12.1.7.71586) and WoW Forever at `wow-ui-source@2b3f093` (branch `forever`, 1.60.1.71619).

## Nothing secure

The window, the two key bindings' buttons (each a plain `Button`, no secure template) and the settings pages
are insecure frames. The settings panel and Reset all settings refuse in combat through the library
(options-ui-§2). The simulator never makes a protected call: it wraps every `NS.Compat`
member but the pure ones, and while one runs the outward members answer without calling the client.

## The inspect hook

`hooksecurefunc("NotifyInspect")` (`NS.Compat.HookNotifyInspect`, installed once by
`modules/Inspect.lua`) is a post-hook that calls nothing of Blizzard's: it notes the time, so anyone's inspect
restarts the cache's spacing, and that the client's inspect is no longer ours. It cannot be removed and does nothing while stood down.

## The duel hook

`hooksecurefunc("StartDuel")` (`NS.Compat.HookStartDuel`, installed once by `modules/Contacts.lua` at the first
stand-up) is a post-hook that reads whom the player asked, a unit of the menu or the name after `/duel`, and writes
only Better Who's own history. The invites, trades and whispers are read from events alone, with no hook on them.
It cannot be removed and does nothing while stood down.

## The statistics comparison (`modules/InspectStats.lua`)

Another player's statistics come through the client's achievement comparison:
`SetAchievementComparisonUnit(unit)` asks, `INSPECT_ACHIEVEMENT_READY` answers, `GetComparisonStatistic(id)`
reads and `ClearAchievementComparisonUnit()` lets go. All four are client functions; none runs Blizzard Lua.
Blizzard's achievement window uses the same one comparison, so Better Who asks for none, reads none and
clears none while that window (`AchievementFrame`, or WoW Forever's `StatisticsFrame`) is open. The two frames
are only asked whether they are shown. Blizzard's hidden comparison panel (`AchievementFrameComparison`) hears every
answer once its addon is loaded and raises an error at one it did not ask for, so from our first question on it is
unregistered from `INSPECT_ACHIEVEMENT_READY`, and registered again when anyone else compares or Better Who stands
down. That is a frame method on an unprotected frame: no field of it is written and none of its functions is called. Two `hooksecurefunc` post-hooks, on the ask and on the
clear (`NS.Compat.HookComparison`), tell when someone else took the comparison; they read nothing and write
only Better Who's own flag. Nothing is asked for in combat.

## The /who hooks (`modules/WhoHook.lua`)

Spec §3.1 asks a typed `/who` to run in Better Who and to keep Blizzard's Who list and the chat's
result lines quiet; spec §3.6 asks Better Who to open beside the Who list the player opens by hand.
The builder's calls, and what each one rests on:

### What Blizzard does with a /who

- The typed `/who` is the general slash table's `WHO` entry:
  `wow-ui-source@1b7e710:Interface/AddOns/Blizzard_ChatFrameBase/Shared/SlashCommands.lua:1106-1117`
  (the same lines at `@2b3f093` on Forever). It writes `WhoFrameEditBox`'s text and calls
  `C_FriendList.SendWho(msg, Enum.SocialWhoOrigin.Chat)`; an empty line shows the Who panel and
  searches `WhoFrame_GetDefaultWhoCommand()`.
- The general slash table is insecure by design. Secure commands live in a separate registry that is
  consulted first and is not reachable from addons
  (`@1b7e710:Interface/AddOns/Blizzard_ChatFrameBase/Shared/SlashCommandsRegistry.lua:1-17`,
  `.../Shared/ChatFrameEditBox.lua:250-255`). `SlashCmdList` itself is a proxy: each typed line moves
  new raw entries into `hash_SlashCmdList` (`.../Shared/ChatFrameUtil.lua:809-834`), so an entry
  written after the hash was built still takes effect on the next line.
- On Retail, `FriendsFrame` registers `WHO_LIST_UPDATE`
  (`@1b7e710:Interface/AddOns/Blizzard_FriendsFrame/Mainline/FriendsFrame.lua:298`) and answers it
  with `WhoList_Update()` (`:1280-1282`), which ends `PanelTemplates_SetTab(FriendsFrame, 2);
  ShowUIPanel(FriendsFrame)` unless the new social UI is on (`:1109-1112`). The Who tab is the
  `WhoFrame` child of `FriendsFrame` (`.../Mainline/FriendsFrame.xml:909`). Showing the Who tab runs
  `WhoList_Update()` itself (`FriendsFrame.lua:493-499`), so the tab fills from the last reply when
  it opens.
- On WoW Forever the Who list is `LFGWhoListFrame`, a tab of `LFGParentFrame`
  (`@2b3f093:Interface/AddOns/Blizzard_GroupFinder_VanillaStyle/Mainline/WhoList.xml:89`). It
  registers `WHO_LIST_UPDATE` itself (`.../Mainline/WhoList.lua:198-199`) and answers with
  `UpdateWhoList()` (`:210-214`), which ends `PanelTemplates_SetTab(LFGParentFrame, 3);
  ShowUIPanel(LFGParentFrame)` (`:257-276`). Its OnShow and OnHide set `SetWhoToUi(true)` and
  `(false)` (`:249-255`). Forever's `ShowWhoPanel` opens `LFGParentFrame`
  (`@2b3f093:Interface/AddOns/Blizzard_FriendsFrame/Camelot/FriendsFrame.lua:1357-1364`).

So every reply, Better Who's included, pops Blizzard's list.

### The typed /who: a wrapped slash entry

`NS.Compat.SetSlashWho` puts Better Who's handler in `SlashCmdList.WHO` once, the first time
*Replace /who output* is on with the addon up (never while it is off, so a player who keeps it off
keeps the game's entry unwritten). That is the general table's documented use (addons register
there), and `/who` is not a protected command. A typed line is a hardware event, so the runner's first
`SendWho` from the wrapper is allowed (probe P-WHO1). Inside the gap between two `/who` it is not sent at all: it waits
for a click on Continue, and the countdown's timer only repaints the button. The request for the guild list
(`C_GuildInfo.GuildRoster`) is no protected call and needs no hardware event.

The wrapper **never calls Blizzard's handler** (M3 review). Once the entry is Better Who's, every
typed `/who` runs under Better Who's taint, and Blizzard's handler called from there would run under
it too: an empty line's `ShowWhoPanel` ends `PanelTemplates_SetTab` (it writes the panel's
`selectedTab`) and `ShowUIPanel`, the very write events-frames-taint-§10 forbids. So with the setting
off, stood down, or a query the runner refuses, the wrapper sends the line itself with the C API
(`NS.Compat.SendWho(text, "Chat")`, the origin Blizzard's own `/who` passes). An empty line sends
`WhoFrame_GetDefaultWhoCommand()` (a getter) with the reply asked for on the list
(`SetWhoToUi(true)`), so the list opens through its own `WHO_LIST_UPDATE` handler, an event the
client delivers to Blizzard's code untainted. The game's Who list switched off sends nothing, as
Blizzard's handler would. What differs from Blizzard's handler: `WhoFrameEditBox` does not take the
typed text (Better Who never writes a Blizzard frame). The entry stays wrapped after a stand-down or
the setting turned off: undoing it would clobber any addon that wrapped it later, and a value
written back by addon code would carry the taint anyway.

### Keeping the list shut: off the event while it is shut

While the setting is on, the addon is up and the list is not on screen, the frame that hears the
event (Retail `FriendsFrame`, Forever `LFGWhoListFrame`; `NS.Compat.WhoListFrames`) is taken off
`WHO_LIST_UPDATE` with `UnregisterEvent`. Its OnShow and OnHide hooks (`HookScript`, after
Blizzard's own), the stand-down, the stand-up and a profile change put it back on or take it off
again (`NS.WhoHook.Sync`), and only a registration Better Who took away is ever put back.

Why this way:

- **No Blizzard code runs under Better Who.** Hiding the popped window afterwards would mean calling
  `HideUIPanel`, a Blizzard function that writes the panel manager's state, from addon code: the
  measured failure of events-frames-taint-§10. Unregistering an event calls no Blizzard Lua and
  writes no Blizzard field; when the list is open again the client delivers the event to Blizzard's
  own handler as before.
- **The open list behaves as Blizzard's.** It hears every reply while it is on screen, so a search
  typed there fills it; Retail's tab also fills from the last reply as it opens.
- **Never `:Hide()` and never a replaced function** (events-frames-taint-§3): nothing of
  Blizzard's is hidden, reparented or reassigned.

Not chosen: routing replies to chat (`SetWhoToUi(false)`, so the list never hears them) prints the
rows in chat, the opposite of what the setting promises; hooking `WhoList_Update` cannot stop the
`ShowUIPanel` it runs.

### Quiet chat: one filter, only around a search

With replies asked for on the list (`SetWhoToUi(true)`, the runner, probe P-WHO4) a small reply may
still print its rows and the total in chat. One `CHAT_MSG_SYSTEM` message filter
(`ChatFrameUtil.AddMessageEventFilter`,
`@1b7e710:Interface/AddOns/Blizzard_ChatFrameBase/Shared/ChatFrameFilters.lua:202-205`, the same at
`@2b3f093`) drops the lines the client's own `WHO_LIST_FORMAT`, `WHO_LIST_GUILD_FORMAT` and
`WHO_NUM_RESULTS` describe, and only inside a quiet window: from a Better Who query's send until its
reply (or the timeout) plus two seconds. Outside it, or with the setting off, every line
passes at the cost of one comparison, and a secret line is never read. The stand-down takes the filter out
(`ChatFrameUtil.RemoveMessageEventFilter`, `ChatFrameFilters.lua:207` at both commits, by the same function
it was added with) and the stand-up adds it again, so a disabled Better Who hears no system line. On a client with
no removal call it stays in, once, and lets every line pass. events-frames-taint-§5
prefers overriding GlobalStrings to a filter; that does not fit here, because the lines must stay
as they are for every `/who` that is not Better Who's.

### Beside the Who list

The list's OnShow hook (`WhoFrame` on Retail, `LFGWhoListFrame` on Forever) opens Better Who and
anchors it to the list's window (`FriendsFrame`, `LFGParentFrame`) with `SetPoint` on Better Who's
own frame: nothing is written on Blizzard's. The dock is never saved; a drag or a resize saves where
the window was dropped, and a close puts it back at its saved place. A Better Who window already open
is left where it is. The list's searches are recorded as sightings by the runner's own
`WHO_LIST_UPDATE` handler whatever the hooks say.

### Load order

Blizzard's Who list may load after Better Who (Forever's group finder in particular). The stand-up
installs what is there; `ADDON_LOADED` retries until the list is hooked. The list's OnShow and OnHide hooks
cannot be removed: each body returns at once while the addon is stood down. The chat filter can, and is.

## The full card's ways in (`modules/Hooks.lua`)

Spec §3.2 to §3.5 ask a shift-clicked name in chat, the player menus and (Retail) the Group Finder's
applicants to open the full card. Each is a post-hook or Blizzard's own extension point; none calls
Blizzard code that writes Blizzard state.

### Shift-click: a post-hook on SetItemRef

- A chat hyperlink click is `SetItemRef(link, text, button, frame)`
  (`wow-ui-source@1b7e710:Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ItemRef.lua:6-27`, the same
  lines at `@2b3f093`), which hands a `player:` link to `HandlePlayerLink`
  (`.../Mainline/ItemRefHandlers.lua:1-46`, the same at `@2b3f093`). With the chat-link click it
  types the name into an open Add friend, Ignore, guild invite or channel invite dialog, else into an
  open chat edit box (`ChatFrameUtil.InsertLink`), else sends
  `C_FriendList.SendWho(WHO_TAG_EXACT .. name, Enum.SocialWhoOrigin.Item)` itself (`:34-39`).
- Better Who post-hooks `SetItemRef` with `hooksecurefunc` (`NS.Compat.HookSetItemRef`), so
  Blizzard's handler runs first and unchanged, and the hook only reads: the link, the modified
  click, the edit box and the dialogs. In the case where Blizzard sent the `/who`, it opens the card.
  It never sends a second `/who` (the server throttles a second query, and the game's one already
  asks for the exact name), and it never changes where the reply goes (`SetWhoToUi`): routed to the
  list, the reply is recorded by the runner's own `WHO_LIST_UPDATE` handler; routed to chat, an
  event handler of Better Who's own (`CHAT_MSG_SYSTEM`) reads the clicked name's result line for a
  few seconds after the click. Reading an event's text calls nothing of Blizzard's.
  A secret link is never read.
- A `talentbuild` link (See talents, below) passes both readers untouched: the hook looks for a player link, the saved
  searches for their own, and it runs after the game has opened the build.
- The same one post-hook hands every link to `NS.Saved.OnItemRef` (BW-SAVED). Only Better Who's own
  `addon:BetterWho:saved:<id>` link (the saved-search login reminder's) does anything: it starts that
  search's first `/who` inside the click (P-WHO1, probe P-LINK). No second hook is installed.

### The menus: Menu.ModifyMenu

The unit popup menus tag each root description `"MENU_UNIT_" .. which`
(`@1b7e710:Interface/AddOns/Blizzard_UnitPopupShared/UnitPopupShared.lua:108-110`; the menus are
registered in `.../UnitPopupSharedMenus.lua`, the same list at `@2b3f093`), and a chat name opens the
`FRIEND` menu (`ItemRefHandlers.lua:41-42`, `FriendsFrame_ShowDropdown`). `Menu.ModifyMenu(tag,
callback)` (`@1b7e710:Interface/AddOns/Blizzard_Menu/Menu.lua:2767-2788`) is Blizzard's documented
way for an addon to add entries: the game populates its own entries securely first
(`securecallfunction`, `:2762-2765`) and then runs the callbacks. Better Who's callback adds a
divider and one button to that description, nothing else, and adds them only when its setting is
on, the addon is up and the menu names a player (your own menu, `MENU_UNIT_SELF`, since 2026-12-30). A callback cannot be
unregistered without the handle, so it stays and returns at once while stood down.

### Applicants (Retail): a post-hook and a child button

`LFGListApplicationViewer_UpdateApplicantMember(member, appID, memberIdx, status, pendingStatus)`
(`@1b7e710:Interface/AddOns/Blizzard_GroupFinder/Mainline/LFGList.lua:2068-2140`) paints each
applicant member row. Better Who post-hooks it (`NS.Compat.HookApplicantMember`, Retail only by
declaration) and gives each row one plain `Button` made with the row as its parent, anchored beside
the row's name; the row-to-button map is Better Who's own weak-keyed table, so no field is written on
Blizzard's frame and nothing of Blizzard's is hidden, moved or reassigned. The name is read with
`C_LFGList.GetApplicantMemberInfo` (a getter); a secret or missing name shows no button.

## The unit tooltip (`modules/UnitTip.lua`)

Better Who adds lines to the game's unit tooltip for a player, your own character too. What it touches:

- **The way in.** `TooltipDataProcessor.AddTooltipPostCall` for units, Blizzard's own way for an addon to add to a
  tooltip, through LibKa0s-TooltipBlock-1.0. On a client without it, a `HookScript` on `GameTooltip`'s
  `OnTooltipSetUnit`, which runs after Blizzard's handler. No script and no function is replaced.
- **What is written.** `AddLine` and `AddDoubleLine` on `GameTooltip` alone, and LibKa0s' tooltip header: one thin rule, textures LibKa0s
  makes on the tooltip once and hangs from the block's first line, and a larger font object on the title's line, put back when the tooltip is cleared. To put the rule away it also hooks the
  tooltip's `OnShow`, `OnHide` and `OnTooltipCleared` with `HookScript`. A forbidden tooltip is left alone.
- **What is read.** The GUID in the tooltip's data, else the tooltip's unit and its GUID or name, each tested for a
  secret value first. No line's text, size or place is read by Better Who. LibKa0s reads the tooltip's scale, to make
  the rule one pixel high.
- **In combat** the lines are added too, unless *Show in combat* is off.

**Lines that come late.** When an inspect lands while its player's tooltip is up, Better Who adds the lines with the same
`AddLine` and `AddDoubleLine` and calls `GameTooltip:Show()` so the tooltip takes the new size. Both are calls on the frame
from Better Who's own code: no Blizzard tooltip code is run for it, and nothing is filled again. It is done out of combat
alone, and only while the mouse is on that player, since `Show` would hold a tooltip that is fading out. Read in
Blizzard's source for both clients (2026-12-26), not seen in game (smoke UNITTIP-14).

**Filling the tooltip again.** With *Only while holding* set to a key, or with a line that waits for Shift, pressing or letting go of it while a player's tooltip is up has the client fill it again: `GameTooltip:RefreshData()`, else `SetUnit` with the unit it shows
(`NS.Compat.RefreshUnitTooltip`), from Better Who's own `MODIFIER_STATE_CHANGED` handler. This is Blizzard code run
from addon code, so it runs under Better Who's taint, and on Retail in combat it may meet secret values. The call is in
a `pcall`, which hides an error and not taint. Blizzard's source (both clients, 2026-12-26) has
`RefreshData` as a plain function, not one of the tooltip's secure calls, so the whole rebuild is tainted, which is why
nothing else here uses it. It has not been seen in game. It is made
out of combat alone, and only while the tooltip's own unit is the player under the mouse; in a fight the client's next
fill has the lines. With *No key*, the default, Shift still asks for it when a line waits for Shift.

## The card's and the Guilds tab's actions (`core/Compat.lua`)

The card's Whisper, Invite, Add friend and Ignore and the recruiting view's Whisper and Guild invite
call the game's social functions from an `OnClick` on Better Who's own button, a hardware event, and
never from a hook, a timer or an event handler: `NS.Compat.InviteByName` (`C_PartyInfo.InviteUnit`,
else `InviteUnit`), `NS.Compat.AddFriend` and `NS.Compat.AddIgnore` (`C_FriendList`),
`NS.Compat.GuildInvite` (`C_GuildInfo.Invite`, else `GuildInvite`, offered only when the `CanGuildInvite`
getter says yes) and `NS.Compat.OpenWhisper` (`ChatFrameUtil.SendTell`, else `ChatFrame_SendTell`,
then `Insert` on the open edit box). None of them sends a chat line (events-frames-taint-§11): the
whisper is typed and the player presses Enter.

## Escape and the windows over the cards (`modules/Modal.lua`)

The client hides every frame named in `UISpecialFrames` on one Escape. While one of these windows is
open, Better Who takes the names of its own window, its popup and the party summary out of that list and puts them back when the window
hides, so Escape closes the window over the cards alone. Only Better Who's own entries are touched. None of the
frames is protected, so closing one in combat is allowed.

## The game's talent and inspect windows (`modules/TalentLink.lua`, `modules/GearWindow.lua`)

**The block.** On 2026-12-27, on WoW Forever, the owner opened a stored build with a typed script, in the
game's own talent window. The build showed, and in the next fight an action bar failed: `ADDON_ACTION_BLOCKED`,
`MultiBar6Button1:SetShown()`. That window's OnShow and OnHide write `showAllButtons` on every action bar, and written
while addon code runs the field is tainted; the bars read it before they show a button (events-frames-taint-§10).

**The clean way.** The same day the owner clicked a `talentbuild:0:<level>:<build>` link on a frame made from Blizzard's
`InlineHyperlinkFrameTemplate`. The same build opened, and after the window closed
`issecurevariable(MultiBar6, "showAllButtons")` answered `true nil`: nothing tainted. The click runs the template's own
script, `InlineHyperlinkFrame_OnClick`, then `SetItemRef` and the game's link handler, all Blizzard's.

So **See talents** is that link, and Better Who keeps off the click:

- no `SetScript` or `HookScript` for `OnHyperlinkClick`, and no field written on the frame (the click reads
  `hasIconHyperlinks`, which is not there). `talentlink_click` checks both, and `gearwindow_never_the_games` that no file
  names the click's script, `PlayerSpellsUtil`, `ShowUIPanel`, `InspectUnit` or `InspectFrame_Show`;
- the two hover scripts are Better Who's. The template's hand the link to `GameTooltip:SetHyperlink`, and a talent build
  has no tooltip: the client may raise an error or show an empty one. They run apart from the click;
- the link is there only for a build this client can read, no older than the trees shown, and outside a fight. Otherwise the
  words are a button to Better Who's own window. Neither frame is protected, so the two change places in combat freely.

**A modified click** is the game's to handle. With the chat-link key (shift) and a chat box open, the link goes into the
box, as "See talents" and in the game's pink; with no box open the build opens. The dress-up key (ctrl) finds nothing to
dress and is expected to open the build too. Whether the server lets that chat link through is not known.

**Our windows beside it.** Opening the game's window closes every window on Escape's list. While the mouse goes down on the link
(`GLOBAL_MOUSE_DOWN`, never a script on the link's click) Better Who takes its own names off `UISpecialFrames` and puts them back once
the button is up and the game's window is gone (`modules/Modal.lua`). Only our own entries move; smoke CARD-54 checks the bars after.

**The inspect window** stays shut. `InspectUnit` from an addon writes `InspectFrame.unit`, which that window's own Talents
button hands to the talent window: the same problem one step on. **See gear** opens a window of Better Who's own. Its
picture is a `DressUpModel` frame that Better Who made and calls (`SetUnit`, `Undress`, `TryOn`): no Blizzard Lua runs,
nothing of Blizzard's is written, and the frame is not protected, so it opens and closes in combat.

Smoke CARD-42 and CARD-43 are the checks in a fight, with the taint log on.

## Not yet read in source (the card's actions, BW-DOCS)

 Unlike every touch above, these callees have not been checked
against `wow-ui-source` at the pinned commits. The C_ functions are client calls; `SendTell` is
Blizzard Lua that opens the chat edit box and sets its whisper target, which is Blizzard state written
under Better Who's taint (events-frames-taint-§10's question). Whether a protected path later reads
that state (a secure slash command typed into the same edit box, in combat) is the open question; the
independent review (BW-REVIEW) reads the source, and smoke CARD-3 with `/console taintLog 1` is the
in-game check.

## What the owner confirms in game

Probe P-WHO9 ([forever-probes.md](forever-probes.md)) on both clients: the list stays shut, no
`/who` line prints, the hand-opened list fills and docks, and the taint log names no BetterWho line.
Probe P-TIP and smoke UNITTIP-5 and UNITTIP-8, with the taint log on, cover the unit tooltip. Probes P-SHIFT and P-MENU2 and smoke HOOKS-1..4 cover the full card's ways in, the last with the
taint log on. Smoke CARD-3 covers the card's actions; run it once with `/console taintLog 1`, then type
a secure slash command such as `/target` in combat, and read `Logs\taint.log`.
