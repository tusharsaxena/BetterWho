# Settings review proposal: Ka0s Better Who, 2026-12-30

## Target panel

No stored path moves. Every existing row keeps its value and its slash path.

| Page | Tab | Section | Rows | Change |
|---|---|---|---|---|
| General | Master controls | none | the eight composed rows, then the reset pair | sentences re-worded (D-3), applied at once everywhere (D-4) |
| General | Window, Skin, Keybindings | the library's | the library's | none (options-ui-§24, §20) |
| Capture | General | none | Record from /who, Record in the open world, In capital cities, Sighting cooldown (seconds) | none |
| Capture | Never record | none | the zone list | none |
| Search | General | none | Replace /who output, Open beside the Who list, Reply timeout (seconds) | none |
| Card | Opening the card, **new** | none | Shift-click a name in chat, Show Better Who on chat name menus, Show Better Who on unit menus | moved from the Hooks page (D-1) |
| Card | Inspecting, was Gear | none | Inspect automatically, Inspect nearby players, Read statistics when inspecting, Re-inspect delay (seconds) | renamed (D-2) |
| ~~Hooks~~ | | | | gone (D-1) |
| Party Summary | General | When a group ends, For these groups, Tags | as today | one label (D-6) |
| Tooltip | General | When to show | as today | none |
| Tooltip | General | What the tooltip shows, was Lines, in the order they are shown | Show rating, then the list of lines | renamed (D-7) |
| Recruit | Message | none | Recruit message | none |
| Data | History | How long to keep, Never delete, Stored history | as today | tooltips and one button (D-8) |
| Profiles | | | AceDBOptions | none (options-ui-§3) |

The sidebar goes from ten pages to nine, Profiles counted. The fullest section stays at 8 rows and the fullest tab at 3 sections.

## Decisions

### D-1: the Hooks page joins the Card page (`SETTINGS:move:hooks/Full card`)

Finding SL-1. Recommended: **do it**.

The three rows go to the Card page as its first tab, *Opening the card*, and the Hooks page goes. The Retail row moves with them and stays dead.

```
Card      [ Opening the card ] [ Inspecting ]
  [x] Shift-click a name in chat         [x] Show Better Who on chat name menus
  [x] Show Better Who on unit menus
```

Consequences: the Card page's Defaults now resets these rows too, and its tooltip says so. `/bwho list` shows them under the card heading. The paths stay `hooks.*`. Two smoke steps change their location (`docs/smoke-tests.md:1633` and `:2913`). If the answer is no, the page keeps its name and place, because a page called *Full Card* beside one called *Card* would be harder to tell apart.

### D-2: the *Gear* tab becomes *Inspecting* (`SETTINGS:words:card/Gear`)

Finding SL-2. Recommended: **fix**. Only the tab's name changes. It stands whatever D-1 gets.

### D-3: the words of *Master controls* (`SETTINGS:words:general/Master controls`)

Findings SR-1 and SR-2. Recommended: **fix**. The sentence the addon adds after the library's own becomes:

- *Master scale* and *Master opacity*: "Covers the Better Who window, the full card, the party summary and the windows opened from a card."
- *Reset position*: "The full card and the party summary go back to the center of the screen too."

Fallback: with D-4 or D-5 built, the notice is named as well.

### D-4: *Master scale* and *Master opacity* reach everything open, at once (`SETTINGS:gap:settings/General.lua:live-scale-and-opacity`)

Finding SC-2. Recommended: **build**.

| Field | |
|---|---|
| Element | The full card, the party summary, the windows over the cards and the small notice while they are open |
| Kind | no new row; the two existing rows' `onChange` |
| Default | 1 and 100%, as today, so nobody at the defaults sees a change |
| Hot path | no |
| Apply | live |
| Stored key | none |
| Test | With each window open, a write of `scale` and of `alpha` reaches its frame; a profile switch does too |
| Smoke | Open the full card, move *Master scale*: the card follows while the slider moves |
| Clients | WoW Forever |

Consequence: a player who already set *Master opacity* below 100% gets a see-through notice, which until now ignored it. The windows keep their place as they grow.

### D-5: the small notice can be dragged (`SETTINGS:gap:modules/PartySummary.lua:notice-place`)

Finding SC-1. Recommended: **build**.

| Field | |
|---|---|
| Element | The party summary's small notice |
| Kind | position, by dragging, as every other window here has it; no row |
| Default | today's place: top center, 160 px down |
| Scope | profile |
| Hot path | no |
| Apply | live |
| Stored key | new: `party.noticePoint`, with no default, written by `modules/PartySummary.lua` alone |
| Test | Without a stored place it stands where the library puts it; a drop is stored and used by the next one; Reset position clears it |
| Smoke | Set *Show as* to *Small notice*, let one come up in the simulator, drag it, and see the next one in the new place; Reset position brings it back |
| Clients | WoW Forever |
| Follow-ups | None: the simulator already plays a group to rate |

Consequences: *Reset position* covers the notice as well. *Lock frame* does not, because it is about the Better Who window. The notice is one large button, so the drag has to be passed on from that button to the library's toast without a drag counting as a click.

### D-6: *Shortest group* says what 0 means (`SETTINGS:words:party/General`)

Finding SR-3. Recommended: **fix**. *Shortest group to ask about (minutes)* becomes *Shortest group (minutes, 0 = any)*, 33 characters. The tooltip stays.

### D-7: the Tooltip page's second section (`SETTINGS:words:tooltip/General`)

Findings SL-3 and SR-4. Recommended: **fix**. The heading *Lines, in the order they are shown* becomes *What the tooltip shows*, and *Rating* becomes *Show rating*. The text over the list already says how to order the lines.

### D-8: the words of Data > History (`SETTINGS:words:data/History`)

Findings SR-5, SR-6 and SL-4. Recommended: **fix**.

- Each of the ten tooltips opens "Account-wide: shared by every profile." and loses "Shared by every character."
- *Clean up capital nameplates* becomes *Clean up capital nameplates…*.
- The heading *Stored history* is declared by a row, the note that explains the clean-up, and looks as it does today.

### D-9: the register (`SETTINGS:gap:docs/settings-panel.md:fixed-by-design`)

Finding SC-3. Recommended: **fixed**. The twelve rows below go on the register, and its last lines, which call it a draft, are replaced by this bundle's date. Nothing changes in game. The rows already there are kept: each has a reason and a trigger, and no trigger has fired.

## Fixed-by-design draft

| Element | Where | Fixed value | Why | Re-open when | Ruled |
|---|---|---|---|---|---|
| Strength of a wash, a star not given, an unlearned talent | `core/UI.lua`, `core/Stars.lua`, `modules/TalentWindow.lua`, `modules/SearchStart.lua`, `modules/ModelView.lua` | 16% to 50% of the skin's color | The color is the skin's; the share only tells a state apart, and a wrong one would hide it | A player cannot tell the states apart in one of the skins | pending |
| The full card's width | `core/Constants.lua` `C.POPUP` | 400, or 560 in two columns | Complex window geometry (options-ui-§25); *Master scale* sizes the whole card | The card gains a compact mode | pending |
| Where the full card opens | `modules/Popup.lua` | The center of the screen for each person | A card is a quick look that comes up when a name is clicked, so it opens where the eyes are; a drop holds while that person is shown | A player asks for it to stay where it was dropped | pending |
| Size of the windows over the cards, and of Build | `modules/GearWindow.lua`, `modules/StatsWindow.lua`, `modules/TalentWindow.lua`, `modules/Interactions.lua`, `modules/Whereabouts.lua`, `C.BUILDER` | 720 x 596, 1060 x 640, 760 x 480, 720 x 420, 720 x 420, 440 wide | Complex window geometry (options-ui-§25): each is laid out for its size, and *Master scale* sizes it | One of them gains a list that needs more room | pending |
| Star and icon size in the unit tooltip | `modules/UnitTip.lua` `STAR_SIZE`, `ICON_SIZE` | 12 and 14 px | Tooltip geometry (options-ui-§25): they fit the game's own line height | The game lets a tooltip's text size be set | pending |
| The summary waits for the end of a fight or a death | `modules/PartySummary.lua` | Always | A window that takes clicks and typing would come up over a fight | A player asks to see it during a fight | pending |
| What *active*, *joined lately*, *usual zones* and *mostly at weekends* mean for a guild | `modules/Guilds.lua` | 7 days, 30 days, 3 zones, 40% of sightings | They define the words on the Guilds tab; with another number the same word would mean something else for each player | A player finds one of them misleading | pending |
| Rows in the Insights lists, and the days of the new players chart | `modules/Insights.lua` `TOP_N`, `GROUP_N`, `DAYS` | 8, 10 and 14 days | Complex window geometry (options-ui-§25); the History tab lists everyone | A player asks for longer lists | pending |
| Zones under *Often in* | `modules/CardData.lua` `USUAL_ZONES` | 3 | Complex window geometry (options-ui-§25): one line of a card; See all has every place | The card gains room | pending |
| Saved searches in view, names suggested, names kept for a change since the last run | `modules/SearchStart.lua` `SAVED_ROWS`, `modules/SearchBuilder.lua` `SUGGESTIONS`, `modules/Saved.lua` `DELTA_CAP` | 10, 8, 50 | The first two are window geometry, and the table scrolls; the third is a storage bound, and the count stays whole | A player asks for more | pending |
| Reading your own character | `modules/Self.lua` `DELAY`, `SPACING`, `STEP` | 2 seconds after an event, 10 seconds between reads, 40 figures a frame | Frame-budget values with no player meaning | The perf budgets change | pending |
| The short waits before a burst of events or an open list is handled | `modules/Groups.lua`, `modules/GuildsTab.lua`, `modules/HistoryTab.lua`, `modules/InsightsTab.lua`, `modules/ScanBar.lua`, `modules/StoreKeep.lua`, `modules/StoreSides.lua` | 1 to 15 seconds | Frame-budget values with no player meaning | A list is seen to lag behind | pending |

## Standards check

| Rule | Result |
|---|---|
| Landing page, General first, *Master controls* first and canonical (options-ui-§5, §15) | holds; *General visibility* is left out because the player opens the window |
| Keybindings, Skin and Window in their places (options-ui-§20, §24, skinning-§3) | holds |
| Tab strip, page-wide Defaults, tab not stored (options-ui-§13) | holds; the Card page's Defaults tooltip is rewritten with D-1 |
| Tabs of two lines at least (options-ui-§13) | holds; *Opening the card* has two lines on WoW Forever |
| Headings (options-ui-§7) | holds with D-8; the one-row *Tags* section is a recorded deviation |
| Density (options-ui-§34) | holds |
| Labels, units, locations, tails, glossary (options-ui-§21, §32, §33) | holds with D-3, D-6, D-7 and D-8 |
| Hot paths (options-ui-§29) | nothing new is read on one |

No decision needs a deviation.

## Trade-offs

- **A drag or two offset rows for the notice.** Every window of this addon is placed by dragging, so the notice is too.
- **How long the notice stays** is on the register (15 seconds, held while the pointer is on it). With a place to drag it to, it is less in the way, so it stays there.
- **One Card page or two pages.** Merging puts the ways in and the inspects under one Defaults button. All of them are cheap switches, so a reset loses nothing a player built.
- **Test churn.** `tests/test_settings.lua` pins the page list, and `PR.PAGES` and the Defaults tooltips move with D-1.

## Upstream items

None.
