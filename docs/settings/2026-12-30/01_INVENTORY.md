# Settings review inventory: Ka0s Better Who, 2026-12-30

- **Addon:** Ka0s Better Who 2.2.0 at `b676f95`, branch `feat/2026-12-30-pre-release`
- **Standard:** v2.153.1
- **Vendored LibKa0s:** v1.150.0, test kit 84
- **Clients:** WoW Forever only (16001). The Retail code is dead code (BetterWho#11); its one row and one tooltip line are listed and marked, and nothing is asked about them.
- **Follows:** nothing. This is the addon's first settings bundle, and no older settings store exists here.
- **Read of the standard:** options-ui-§6, §7, §13 and §21 to §35 in full. Its other sections, and the sections it leans on, were consulted where a finding needed them.
- **Asked for by players:** no open issue names a setting (#7, #8 and #11 are the Retail port). The CurseForge journal has no comment that asks for one.

## Rows

The words are the ones a player reads, resolved through the locale and the library's default sentence. The library draws the Skin tab from the stored rows, so their own tooltips are read only by the slash commands.

| Page | Tab | Section | Path | Type | Label | Chars | Tooltip | Default | min / max / step | Flags | Composed by | Read by | Surface |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| general | Master controls | - | `enabled` | bool | Enable Ka0s Better Who | 22 | Turn the addon off without unloading it. Default: on. | true | - | startsLine | `MasterControls` | core/LifecycleSetup.lua | whole addon |
| general | Master controls | - | `scale` | number | Master scale | 12 | Scales the whole addon's display. Scales the Better Who window. Default: 1. | 1 | 0.5 / 2 / 0.05 | startsLine | `MasterControls` | modules/Window.lua, modules/Popup.lua, modules/PartySummary.lua, modules/Modal.lua | every window of the addon and the notice |
| general | Master controls | - | `alpha` | number | Master opacity | 14 | Opacity of the whole addon's display. Opacity of the Better Who window. Default: 100%. | 1 | 0 / 1 / 0.05 | - | `MasterControls` | modules/Window.lua, modules/Popup.lua, modules/PartySummary.lua, modules/Modal.lua | every window of the addon, not the notice |
| general | Master controls | - | `locked` | bool | Lock frame | 10 | Stop the frame being dragged or resized. Locks the Better Who window in place and hides its resize grip. Default: off. | false | - | startsLine | `MasterControls` | modules/Window.lua | the Better Who window |
| general | Master controls | - | `state.debugConsole` | bool | Debug console | 13 | Show this session's developer log window. Default: off. | nil | - | sessionOnly | `MasterControls` | core/DebugLogSetup.lua | the addon as a whole |
| general | Master controls | - | `global.minimap.shown` | bool | Minimap button | 14 | Show this addon's button on the minimap. Default: on. | true (AceDB: nil) | - | startsLine | `MasterControls` | core/LauncherSetup.lua | the addon as a whole |
| general | Master controls | - | `state.testMode` | bool | Test mode | 9 | Show placeholder content, so the display can be seen and placed without waiting for the real thing. Default: off. | false (AceDB: nil) | - | sessionOnly | `MasterControls` | modules/TestData.lua | the addon as a whole |
| general | Master controls | - | `state.sim` | bool | Sim mode | 8 | Run the addon's simulation, the same as its sim slash command, so the display plays scripted data. Untick it to stop the simulation. Session state: a reload ends it. The same as /bwho sim: ticked while the sim panel is open or a simulation runs. Ticking opens the panel, where you start a scenario; unticking stops a running one and closes the panel. Combat ends a simulation, and test mode must be off to start one. Default: off. | false (AceDB: nil) | - | startsLine, sessionOnly | `MasterControls` | core/SimSetup.lua | the addon as a whole |
| general | Window | - | `general.fade` | bool | Fade windows and displays | 25 | Fade this addon's windows and displays in when they open and out when they close, instead of showing and hiding them at once. Default: on. | true | - | - | `FadeRows` | core/WidgetsSetup.lua (the library fader) | the library's windows and fades |
| general | Window | - | `general.fadeIn` | number | Fade-in duration (s) | 20 | How long a window or display takes to fade in, in seconds. 0 shows it at once. Default: 0.2 seconds. | 0.2 | 0 / 1 / 0.05 | disabledIf | `FadeRows` | core/WidgetsSetup.lua (the library fader) | the library's windows and fades |
| general | Window | - | `general.fadeOut` | number | Fade-out duration (s) | 21 | How long a window or display takes to fade out, in seconds. 0 hides it at once. Default: 0.2 seconds. | 0.2 | 0 / 1 / 0.05 | disabledIf | `FadeRows` | core/WidgetsSetup.lua (the library fader) | the library's windows and fades |
| general | Window | - | `general.toolScale` | number | Tool window scale | 17 | Scales this addon's debug console, copy, export, simulator, performance and skin picker windows. Separate from Master scale. Default: 1. | 1 | 0.5 / 2 / 0.05 | - | `FadeRows` | core/WidgetsSetup.lua (the library fader) | the library's windows and fades |
| general | Skin | - | `skin.source` | string Dropdown | Skin source | 11 | Where this addon's look comes from: the Ka0s skin chosen below, or EllesmereUI. | ka0s | - | skipRender | drawn by `AppearanceTab` | core/SkinSetup.lua | the look of every surface |
| general | Skin | - | `skin.skin` | string Dropdown | Skin | 4 | The Ka0s skin this addon wears. Changes the window, the tool windows and the settings pages right away. | forever | - | skipRender | drawn by `AppearanceTab` | core/SkinSetup.lua | the look of every surface |
| general | Skin | - | `skin.ignorePanel` | bool | Ignore settings panel | 21 | Keep this addon's settings panel in the game's own look. Its other surfaces still wear the skin. | true | - | skipRender | drawn by `AppearanceTab` | core/SkinSetup.lua | the look of every surface |
| general | Skin | - | `skin.ignoreFonts` | bool | Ignore fonts | 12 | Keep every font in this addon as the game draws it. The skin still colors the text. | false | - | skipRender | drawn by `AppearanceTab` | core/SkinSetup.lua | the look of every surface |
| general | Skin | - | `skin.font` | string | Font | 4 | The font this addon's text uses, over the skin's own. Empty keeps the skin's. |  | - | skipRender | drawn by `AppearanceTab` | core/SkinSetup.lua | the look of every surface |
| general | Skin | - | `skin.texture` | string | Texture | 7 | The texture this addon's bars use, over the skin's own. Empty keeps the skin's. |  | - | skipRender | drawn by `AppearanceTab` | core/SkinSetup.lua | the look of every surface |
| general | Skin | - | `skin.outline` | string Dropdown | Font outline | 12 | Where the skin outlines this addon's text: all of it, its HUD text only, or nowhere. | hud | - | skipRender | drawn by `AppearanceTab` | core/SkinSetup.lua | the look of every surface |
| general | Skin | - | `skin.pickerSeen` | bool | Skin picker seen | 16 | Whether the first-run skin picker was closed on this profile. | false | - | skipRender | drawn by `AppearanceTab` | core/SkinSetup.lua | the look of every surface |
| capture | General | - | `capture.who` | bool | Record from /who | 16 | Record every player a /who search lists, typed or from the Search tab. Default: on. | true | - | - | host | modules/Capture.lua | what is recorded |
| capture | General | - | `capture.world` | bool | Record in the open world | 24 | Record the players around you: nameplates, your target and your mouseover, of your own faction only, and everyone in your group. Off also stops the automatic inspects. Default: on. | true | - | - | host | modules/Capture.lua, modules/Inspect.lua | what is recorded |
| capture | General | - | `capture.cities` | string Dropdown | In capital cities | 17 | Who is recorded in capital cities. Only players you look up leaves out everyone around you: nameplates, anyone your mouse passes over and your target. Everyone but nameplates leaves out only the nameplates, so everyone your mouse passes over is still recorded and may be inspected. Whatever you pick, the groups you join, a /who, a shift-click on a name in chat, the Better Who menu entry, its key and an inspect you make yourself still work there and are recorded. Default: Only players you look up. Needs Record in the open world. | lookups | - | disabledIf | host | modules/Capture.lua | what is recorded |
| capture | General | - | `capture.cooldown` | number | Sighting cooldown (seconds) | 27 | How long a player seen again in the same zone is not recorded again. A level or guild change always records, and their last seen time still moves. Default: 3600 seconds. | 3600 | 300 / 86400 / 300 | - | host | modules/Store.lua | what is recorded |
| capture | Never record | - | `capture.zones` | map | Never record in these zones | 27 | The zones where nobody is recorded, by name. Groups with you are still kept. Default: none. | (empty) | - | skipRender | host | modules/Capture.lua | what is recorded |
| search | General | - | `hooks.who` | bool | Replace /who output | 19 | Run a typed /who in Better Who, and keep Blizzard's Who list and the chat's /who lines quiet while it searches. Off leaves Blizzard's /who as it was. Default: on. | true | - | - | host | modules/WhoHook.lua | a search, and the typed /who |
| search | General | - | `hooks.whoFrame` | bool | Open beside the Who list | 24 | Open Better Who beside Blizzard's Who list when you open that list yourself. Default: on. | true | - | - | host | modules/WhoHook.lua | a search, and the typed /who |
| search | General | - | `search.replyTimeout` | number | Reply timeout (seconds) | 23 | How long a search waits for the server's reply before it counts as lost and Continue is offered again. Default: 5 seconds. | 5 | 2 / 30 / 1 | - | host | settings/PageRows.lua (cached for modules/WhoRunner.lua and modules/Hooks.lua) | a search, and the typed /who |
| card | Gear | - | `capture.inspect` | bool | Inspect automatically | 21 | Inspect your target and your group by yourself, out of combat, for the card's gear, item level, talents and PvP figures. It happens when you target someone, when your group changes, at a ready check, after a fight, a boss kill or a finished run, and when someone trades with you or asks you for a duel. Group members who are too far away are tried again until they are read. The card's Inspect still works while this is off. Default: on. Needs Record in the open world (Capture > General). | true | - | disabledIf | host | modules/Inspect.lua | what an inspect reads |
| card | Gear | - | `capture.inspectNearby` | bool | Inspect nearby players | 22 | Inspect the players on nameplates and under your mouse too, when no other inspect is waiting: at most one every 10 seconds, out of combat, and only where that nameplate or mouseover is recorded (see In capital cities, Capture > General). Default: on. Needs Inspect automatically. | true | - | disabledIf | host | settings/PageRows.lua (cached for modules/Inspect.lua) | what an inspect reads |
| card | Gear | - | `capture.statistics` | bool | Read statistics when inspecting | 31 | Read a player's statistics when they are inspected, for the card's Statistics section: one player at a time, and never while the achievement window is open or another comparison is up. Default: on. Needs Inspect automatically. | true | - | disabledIf | host | modules/InspectStats.lua | what an inspect reads |
| card | Gear | - | `capture.reinspect` | number | Re-inspect delay (seconds) | 26 | How long to wait before inspecting the same player again automatically. A player whose level changed is inspected sooner. Default: 3600 seconds. Needs Inspect automatically. | 3600 | 300 / 86400 / 300 | disabledIf | host | settings/PageRows.lua (cached for modules/Inspect.lua) | what an inspect reads |
| hooks | Full card | - | `hooks.shiftClick` | bool | Shift-click a name in chat | 26 | Open the full card when you shift-click a player's name in chat with the chat box closed, and ask /who about them. Default: on. | true | - | - | host | modules/Hooks.lua | the ways into the full card |
| hooks | Full card | - | `hooks.chatMenu` | bool | Show Better Who on chat name menus | 34 | Show a Better Who entry on the menu a right-click on a player's name in chat opens. Default: on. | true | - | - | host | modules/Hooks.lua | the ways into the full card |
| hooks | Full card | - | `hooks.unitMenu` | bool | Show Better Who on unit menus | 29 | Show a Better Who entry on the right-click menus of unit frames: you, your target, your focus, your party and your raid. Default: on. | true | - | - | host | modules/Hooks.lua | the ways into the full card |
| hooks | Full card | - | `hooks.applicant` | bool | Show the applicant look-up button | 33 | Show a look-up button on each Group Finder applicant, which opens their full card. Default: on. | true | - | Retail only | host | modules/Hooks.lua | the ways into the full card |
| party | General | When a group ends | `party.enabled` | bool | Show the party summary | 22 | Show the players you grouped with when the run or the group ends, so you can rate, tag and note them. It opens once per group, and waits until you are out of combat. Default: on. | true | - | - | host | modules/PartyRun.lua | the party summary, its notice and the role tags |
| party | General | When a group ends | `party.show` | string Dropdown | Show as | 7 | Window opens the summary by itself. Small notice shows a short message that you click to open it. Default: Window. Needs Show the party summary. | window | - | disabledIf | host | modules/PartySummary.lua | the party summary, its notice and the role tags |
| party | General | For these groups | `party.dungeon` | bool | Dungeons | 8 | Show the summary after a dungeon. Default: on. Needs Show the party summary. | true | - | disabledIf | host | modules/PartyRun.lua | the party summary, its notice and the role tags |
| party | General | For these groups | `party.raid` | bool | Raids | 5 | Show the summary after a raid. Default: on. Needs Show the party summary. | true | - | disabledIf | host | modules/PartyRun.lua | the party summary, its notice and the role tags |
| party | General | For these groups | `party.world` | bool | Open-world parties | 18 | Show the summary after a group that stayed in the open world. Default: on. Needs Show the party summary. | true | - | disabledIf | host | modules/PartyRun.lua | the party summary, its notice and the role tags |
| party | General | For these groups | `party.battleground` | bool | Battlegrounds | 13 | Show the summary after a battleground. Default: on. Needs Show the party summary. | true | - | disabledIf | host | modules/PartyRun.lua | the party summary, its notice and the role tags |
| party | General | For these groups | `party.minMinutes` | number | Shortest group to ask about (minutes) | 37 | Groups that lasted less than this show no summary, and players who were with you for less are left off the list. 0 asks about every group. Default: 2 minutes. Needs Show the party summary. | 2 | 0 / 30 / 1 | disabledIf | host | modules/PartyRun.lua | the party summary, its notice and the role tags |
| party | General | Tags | `party.roleTags` | bool | Tag Tank, Healer and DPS | 24 | Tag each player with the role they had in the group. Only groups the summary asks about are tagged, and a tag you remove is not added again. Default: on. Needs Show the party summary. | true | - | disabledIf | host | modules/PartyRun.lua | the party summary, its notice and the role tags |
| tooltip | General | When to show | `tooltip.enabled` | bool | Show in unit tooltips | 21 | Show what Better Who has on a player in the game's tooltip when you point at them, as soon as there is something to show. Default: on. | true | - | - | host | modules/UnitTip.lua, modules/TipLines.lua | the unit tooltip |
| tooltip | General | When to show | `tooltip.combat` | bool | Show in combat | 14 | Show these lines while you are in combat too. Default: on. Needs Show in unit tooltips. | true | - | disabledIf | host | modules/UnitTip.lua, modules/TipLines.lua | the unit tooltip |
| tooltip | General | When to show | `tooltip.modifier` | string Dropdown | Only while holding | 18 | Show these lines only while you hold this key. No key shows them without holding anything. Default: No key. Needs Show in unit tooltips. | none | - | disabledIf | host | modules/UnitTip.lua, modules/TipLines.lua | the unit tooltip |
| tooltip | General | Lines, in the order they are shown | `tooltip.rating` | bool | Rating | 6 | Show the stars you gave them beside the title. Default: on. Needs Show in unit tooltips. | true | - | disabledIf | host | modules/UnitTip.lua, modules/TipLines.lua | the unit tooltip |
| tooltip | General | Lines, in the order they are shown | `tooltip.order` | map | Order of the lines | 18 | The order of the lines, changed by dragging them. Default: the order they come in. Needs Show in unit tooltips. | (empty) | - | skipRender, disabledIf | host | modules/UnitTip.lua, modules/TipLines.lua | the unit tooltip |
| tooltip | General | Lines, in the order they are shown | `tooltip.when` | map | When each line shows | 20 | Always, only while you hold Shift, or never. Default: as each line comes. Needs Show in unit tooltips. | (empty) | - | skipRender, disabledIf | host | modules/UnitTip.lua, modules/TipLines.lua | the unit tooltip |
| recruit | Message | - | `recruit.message` | string EditBox | Recruit message | 15 | What Whisper types into the chat box in the Guilds tab's No guild view. {name} stands for the player's name. Nothing is sent until you press Enter, and an empty message types the default. Default: Hi {name}! My guild is recruiting. Would you like an invite? | Hi {name}! My guild is recruiting. Would you like an invite? | - | wide | host | modules/Guilds.lua, modules/GuildsTab.lua | the recruit whisper |
| data | History | How long to keep | `global.retention.sightingsDays` | number | Keep sightings for (days) | 25 | How long each sighting is kept. Older sightings are deleted a few at a time; a shorter value asks first. Ratings, notes and tags are never deleted. Shared by every character. Default: 90 days. | 90 | 1 / 365 / 1 | - | host | modules/Store.lua | how much history is kept |
| data | History | How long to keep | `global.retention.perPerson` | number | Maximum sightings per person | 28 | The most sightings kept for one player; the oldest go first. A smaller value asks first. Shared by every character. Default: 50. | 50 | 5 / 500 / 5 | - | host | modules/Store.lua | how much history is kept |
| data | History | How long to keep | `global.retention.peopleDays` | number | Keep people for (days) | 22 | How long a player's summary (first seen, levels, guilds, groups with you, the last inspect) is kept after you last saw them. A player with a rating, a note or a tag you added, or one you marked Always keep, is always kept, and so is everyone the choices under Never delete name; a shorter value asks first. Shared by every character. Default: 365 days. | 365 | 30 / 1825 / 5 | - | host | modules/Store.lua | how much history is kept |
| data | History | Never delete | `global.retention.keep.grouped` | bool | Grouped with you | 16 | Never delete players you have been in a group with. Turning it off asks first if anyone would be deleted. Shared by every character. Default: on. | true | - | startsLine | host | modules/StoreKeep.lua | how much history is kept |
| data | History | Never delete | `global.retention.keep.groupedMin` | number | Groups it takes | 15 | How many groups with you it takes to be kept. A higher number asks first if anyone would be deleted. Shared by every character. Default: 1. Needs Grouped with you. | 1 | 1 / 50 / 1 | disabledIf | host | modules/StoreKeep.lua | how much history is kept |
| data | History | Never delete | `global.retention.keep.contact` | bool | In contact with you | 19 | Never delete players you had a whisper, an invite, a trade or a duel with, whoever began it. Turning it off asks first if anyone would be deleted. Shared by every character. Default: on. | true | - | startsLine | host | modules/StoreKeep.lua | how much history is kept |
| data | History | Never delete | `global.retention.keep.guild` | bool | In your guild | 13 | Never delete players last seen in the guild of any of your characters. A character's guild is known once you have logged in with it. Turning it off asks first if anyone would be deleted. Shared by every character. Default: off. | false | - | - | host | modules/StoreKeep.lua | how much history is kept |
| data | History | Never delete | `global.retention.keep.inspected` | bool | Inspected | 9 | Never delete players who were inspected. An inspect made only because they were nearby does not count. Turning it off asks first if anyone would be deleted. Shared by every character. Default: off. | false | - | startsLine | host | modules/StoreKeep.lua | how much history is kept |
| data | History | Never delete | `global.retention.keep.often` | bool | Seen often | 10 | Never delete players you have seen many times. Turning it off asks first if anyone would be deleted. Shared by every character. Default: off. | false | - | startsLine | host | modules/StoreKeep.lua | how much history is kept |
| data | History | Never delete | `global.retention.keep.oftenMin` | number | Times seen it takes | 19 | How many times you must have seen them. A higher number asks first if anyone would be deleted. Shared by every character. Default: 10. Needs Seen often. | 10 | 2 / 200 / 1 | disabledIf | host | modules/StoreKeep.lua | how much history is kept |

Every row's default agrees with `defaults/Profile.lua`. The Minimap button and the session rows have no AceDB default of their own: they read through a getter.

### Host tabs, hooks and buttons

| Page | What | Where | Kind |
|---|---|---|---|
| landing | Logo, tagline, slash commands | `settings/General.lua:12` | library |
| general | Reset position, Reset all settings | `settings/General.lua:81` | library |
| general | Skin and Keybindings tabs | `settings/General.lua:181` | library |
| capture | Never record tab: Add a zone, Add current zone, one line a zone with Remove | `settings/Pages.lua:85` | host widget |
| tooltip | The list of lines: drag to order, Always, With Shift or Never | `settings/TipLinesPage.lua` | host widget, the control of `tooltip.order` and `tooltip.when` |
| data | "21 of 1,510 people are kept", after *Never delete* | `settings/Pages.lua:179` | host text |
| data | Heading *Stored history*, the storage readout, Clean up capital nameplates, Purge history… | `settings/Pages.lua:217` | host widget |
| profiles | AceDBOptions | `settings/Profiles.lua` | library |

Each feature page has a Defaults button with its own tooltip. Capture's asks first because it empties the zone list; Data's asks first when it would delete history. No page depends on an optional library to be registered.

No control is drawn twice. `General` holds every setting that reaches more than one surface.

## Density

Rows a player sees at once on WoW Forever. The ceilings are 12 rows a section and 6 sections a tab (options-ui-§34).

| Page | Tab | Section | Rows |
|---|---|---|---|
| general | Master controls | - | 8 |
| general | Window | - | 4 |
| capture | General | - | 4 |
| search | General | - | 3 |
| card | Gear | - | 4 |
| hooks | Full card | - | 3 |
| party | General | When a group ends | 2 |
| party | General | For these groups | 5 |
| party | General | Tags | 1 |
| tooltip | General | When to show | 3 |
| tooltip | General | Lines, in the order they are shown | 1 |
| recruit | Message | - | 1 |
| data | History | How long to keep | 3 |
| data | History | Never delete | 7 |

The fullest section has 8 rows and the fullest tab 3 sections, so nothing is near a ceiling. The longest label has 37 characters, against a budget of 40.

## Elements

Read from the code at `b676f95`. `F` is a row of `docs/settings-panel.md` `## Fixed by design`; none of their triggers has fired. A dash is a gap.

| Element | Where | Value today | Kind | Reached by |
|---|---|---|---|---|
| Colors, fonts, borders and backgrounds of every window, card, list and chart | `core/UI.lua`, `modules/CardView.lua`, `modules/HistoryTab.lua` and the other tab files | the skin's tokens; class, item quality and star colors where they mean something | look | `T:` the library's tokens and `NS.SKIN_TOKENS`; `K:` the two `Kit.skinValues` rows |
| Strength of a wash, a star not given, an unlearned talent | `core/UI.lua:42`, `core/Stars.lua:18`, `modules/TalentWindow.lua:62`, `modules/SearchStart.lua:38`, `modules/ModelView.lua:20` | 0.16 and 0.3; 0.35; 0.45; 0.18; 0.5 | look | the color is `T:`; the strength is — |
| Better Who window: size, position, fold | `modules/Window.lua` | 1200 x 660, center | size and position | dragged and resized, stored; Reset position. Least size `F` |
| Better Who window: scale, opacity, lock | `modules/Window.lua:365` | 1, 100%, unlocked | size and position | `R:scale`, `R:alpha`, `R:locked` |
| Full card: scale and opacity | `modules/Popup.lua:128`, `modules/Popup.lua:189` | 1, 100% | size and position | `R:scale`, `R:alpha`, read when it opens |
| Full card: width | `core/Constants.lua:78` | 400, or 560 in two columns | size | — |
| Full card: where it opens | `modules/Popup.lua` header, *ITS PLACE* | the center for each person; a drop is not kept | position | — |
| Party summary window: scale, opacity, place | `modules/PartySummary.lua:324`, `modules/PartySummary.lua:445` | 1, 100%, center until dragged | size and position | `R:scale`, `R:alpha`; dragged, stored; Reset position. Size `F` |
| Party summary's small notice: scale | `modules/PartySummary.lua:396` | 1 | size | `R:scale` |
| Party summary's small notice: where it stands | `modules/PartySummary.lua:395` | top of the screen, 160 px down | position | — |
| Party summary's small notice: opacity | `modules/PartySummary.lua:395` | 100% whatever *Master opacity* says | opacity | — |
| Party summary's small notice: how long it stays | `modules/PartySummary.lua:53` | 15 seconds | knob | `F` |
| Windows over the cards (gear, statistics, talents, interactions, places) and Build | `modules/GearWindow.lua:40`, `modules/StatsWindow.lua:23`, `modules/TalentWindow.lua:23`, `modules/Interactions.lua:18`, `modules/Whereabouts.lua:14`, `core/Constants.lua:86` | 720 x 596, 1060 x 640, 760 x 480, 720 x 420, 720 x 420, 440 wide | size | `R:scale`, `R:alpha`; their own size is — |
| Column widths, row heights, spacing | the tab files, `modules/SplitPane.lua` | as drawn | geometry | `F` |
| Unit tooltip: which lines, their order, when, the stars | `modules/UnitTip.lua`, `modules/TipLines.lua` | see the rows | what shows, `hot` | `R:tooltip.*`, cached a person at a time and dropped on every route |
| Unit tooltip: star and icon size | `modules/UnitTip.lua:57` | 12 and 14 | geometry | — |
| Unit tooltip: header, gaps, key hint | the library's tooltip block | the library's | look | `L:TooltipBlock` |
| Launcher tooltip and menu | `core/LauncherSetup.lua` | the library's | what shows | `L:Launcher` |
| Fades of every window | `core/WidgetsSetup.lua` | on, 0.2 seconds | behavior | `R:general.fade`, `R:general.fadeIn`, `R:general.fadeOut` |
| Chat lines | `NS.Print` calls in `modules/` | an answer to something the player did, and the login reminder | output | the reminder is a choice on each saved search; the others are answers, `n/a` |

## Knobs

| Knob | Where | Value today | Reached by |
|---|---|---|---|
| Who is recorded, where, how often | `modules/Capture.lua`, `modules/Store.lua` | see the rows | `R:capture.*` |
| Reply timeout, and the shift-click's wait on it | `modules/WhoRunner.lua:79`, `modules/Hooks.lua:64` | 5 seconds, plus 2 | `R:search.replyTimeout` |
| The gap between two `/who`, the 50 rows a reply | `modules/WhoRunner.lua:76` | 5 seconds, 50 | `F` |
| Re-inspect delay | `modules/Inspect.lua:109` | 3600 seconds | `R:capture.reinspect` |
| Inspect and statistics pacing | `modules/Inspect.lua:106`, `modules/InspectStats.lua:43`, `modules/InspectWhen.lua:31` | as listed there | `F` |
| Kinds of group asked about, shortest group, role tags | `modules/PartyRun.lua:111` | see the rows | `R:party.*` |
| A summary waits for the end of a fight or a death | `modules/PartySummary.lua:485` | always | — |
| When a group counts as done | `modules/PartyRun.lua:70` | 60, 3 and 600 seconds | `F` |
| What *active*, *joined lately*, *usual zones* and *mostly at weekends* mean for a guild | `modules/Guilds.lua:58` | 7 days, 30 days, 3 zones, 40% | — |
| Rows in the Insights lists, and the days of the new players chart | `modules/Insights.lua:44` | 8, 10 and 14 days | — |
| Zones named under *Often in* on a card | `modules/CardData.lua:83` | 3 | — |
| Saved searches in view, names suggested, names kept for each change since the last run | `modules/SearchStart.lua:35`, `modules/SearchBuilder.lua:56`, `modules/Saved.lua:78` | 10, 8, 50 | — |
| Recent searches kept, *My level*'s span | `modules/Saved.lua:79`, `modules/SearchBuilder.lua:55` | 10, 5 levels | `F` |
| Retention and who is never deleted | `modules/Store.lua`, `modules/StoreKeep.lua` | see the rows | `R:global.retention.*` |
| Caps of the history, and entries kept a person | `modules/Store.lua:78`, `modules/StoreContacts.lua:28` | 150,000; 30,000; 500; 50; 50 | `F` |
| Reading your own character | `modules/Self.lua:36` | 2 seconds after an event, 10 between reads | — |
| Short waits that turn a burst of events into one pass, or a list reloaded while it is open | `modules/Groups.lua:37`, `modules/GuildsTab.lua:50`, `modules/HistoryTab.lua:62`, `modules/InsightsTab.lua:50`, `modules/ScanBar.lua:28`, `modules/StoreKeep.lua:37`, `modules/StoreSides.lua:23` | 1 to 15 seconds | — |
| Sounds | none | none | `n/a` |

## The renderer's rules, as read in the vendored files

- Tabs come from `group`, in the order the rows are declared; a page's host tabs come after them.
- A heading is drawn the first time a `subgroup` appears in a run of rows. A row without one draws none, and one that follows a headed row is reported as stray.
- `afterSubgroup` fires after the section's last row, `afterGroup` after the tab's last row. The Tooltip list and the Data tail hang on `afterGroup`, the count of kept people on `afterSubgroup`.
- `skipRender` rows stay in the slash list, the defaults and the resets.

## Baseline

`KA0S_KIT_CLIENT=forever lua tests/run.lua`: 1340 passed, 0 failed, 1 skipped. `luacheck`: 0 warnings, 0 errors in 199 files. `lua tests/perf.lua`: 45 budget checks, 0 over.
