# Smoke tests — Ka0s Better Who

The in-client checks the headless suite cannot make, run on **Retail** and on **WoW Forever** (the addon
ships on both). Run them after a clean `/reload`, with debug logging off unless a check says to turn it on.
Record each result on its check's `Result:` line (the date, the client and build, and pass or what you
saw); an agent never marks one passed. A check's `Client:` line names where it runs: **Both** means
once on each client, each client's result recorded; **Retail** or **WoW Forever** means that client alone.
A check whose steps change loses its result. IDs are stable: a new check takes the next free number in its
theme, and a retired number is never reused.

## Index

| ID range | Theme | Client | What it covers |
|---|---|---|---|
| INSTALL-1..6 | Install | Both | Load on both clients, the first-run skin picker, the upgrade of an older history |
| SLASH-1..3 | Slash | Both | `/bw`, `/bwho`, `/betterwho` and the `/bw` claim beside BigWigs |
| WINDOW-1..12 | Window | Both | Toggle, position, size, lock, fold, the key binding, the tabs and the two panes, docked beside the Who list |
| WAYS-1..3 | Ways in | Both | Every way into Better Who opens it, on both clients |
| SEARCH-1..10 | Search tab | Both | A search, past the 50 cap with Continue and Stop, the filters, the sort and grouping, the start page, recent searches, the narrow bar, a drag on the start page |
| BUILD-1..8 | Build window | Both | The form and the text it sends, the keys, the suggestions, My level, Save, the layers, a search deleted under it |
| CARD-1..14 | Character card | Both | The card's sections, the note and the tags, the actions, a never-seen player, gear slot states, a folded window, the Forget question and test mode, the talents on each client, the PvP figures, a title too long for the header, figures from an older inspect |
| HIST-1..12 | History tab | Both | Every sighting, the filters, grouping and the fold, Save / Reset / Clear, the row menu, Export, cut cells, class colors, the outline, the letter menus, an old saved view |
| INS-1..7 | Insights tab | Both | The tiles, the sections and the heatmap, the filter bar, Save / Reset / Clear, Export, wide and narrow, the shading, the tile captions |
| GLD-1..8 | Guilds tab | Both | The guild list, a guild's detail, /who all of, the recruiting view, Whisper and Guild invite, the reads in steps, nothing picked, the class mix |
| SAVED-1..13 | Saved searches | Both | Save, a run, what changed since the last run, Edit and Delete, the login reminder and the pin, a partial run, a stopped run, several terms, test mode, a short window, a pin on WoW Forever |
| LAUNCH-1..2 | Launcher | Both | The minimap button and its menu |
| PANEL-1..3 | Panel | Both | The landing page, General, the Minimap button row, Reset all settings |
| SETTINGS-1..14 | Feature pages | Both | Capture, Search, Card, Hooks, Recruit and Data: each row applied at once, the zone list, the Capture page's Defaults, a shorter retention, Purge history…, the readout, the Data page's Defaults |
| TEST-1..14 | Test mode | Both | Test mode, its end in combat, the sample world, actions on sample players, capture underneath, what that capture recorded, a note being typed as it ends, the search box and the filters after it |
| SIM-1..8 | Simulator | Both | The simulator's panel, the Sim mode row, the three scenarios, the refusals, a forgotten player, a stop on the start page |
| STATE-1..1 | State | Both | Disable and enable |
| COMBAT-1..1 | Combat | Both | The panel in combat |
| PROFILE-1..1 | Profile | Both | A profile switch |
| CAPTURE-1..5 | Capture | Both | Sightings from units and the group, secret values in an instance, a title and a guild rank with no inspect |
| GROUPS-1..2 | Groups | Both | Groups with you: entries opened and closed, loot other members receive |
| INSPECT-1..11 | Inspect | Both | The inspect cache: automatic inspects of the target and the group, combat, Blizzard's inspect window, items that load late, empty slots, the ranged slot, two in a row, the nearby inspects and what stops them |
| WHOHOOK-1..4 | /who hooks | Both | A typed `/who` in Better Who, *Replace /who output* off, Better Who beside the Who list opened by hand |
| POPUP-1..8 | Popup card | Both | A known player's popup, a stranger's, its place (center, drop, smaller screen, Reset position), the note, the inspect it asks for |
| HOOKS-1..4 | Popup hooks | Both | Shift-click a name in chat, the Better Who menu entry, Retail's applicant button, the switches off and the taint log |
| TIP-1..5 | Tooltips | Both | Every control of the window, the cards and the Build window answers a hover |
| DIAG-1..2 | Diagnostics | Both | The report and the perf workflow |
| DEGRADED-1..1 | Degraded | Both | A library-absent install |

## Before you start

- A Retail client and a WoW Forever client, each with only Ka0s Better Who enabled, on a character whose
  `BetterWhoDB` is deleted (a fresh install), unless a check says otherwise. SLASH-2 needs BigWigs.

## Install

### INSTALL-1

- **Client:** Retail
- **Do:** Retail: load with only Ka0s Better Who enabled.
- **Expect:** No Lua error; the addon is listed as Ka0s Better Who with its logo in the AddOns list; `/bwho version` prints 0.1.0.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### INSTALL-2

- **Client:** WoW Forever
- **Do:** WoW Forever: the same.
- **Expect:** As above, on the Forever client.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### INSTALL-3

- **Client:** Both
- **Do:** A fresh install (delete `BetterWhoDB`), log in.
- **Expect:** The skin picker opens once; closing it does not bring it back after `/reload`.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### INSTALL-4

- **Client:** Both
- **Do:** Upgrade a real older history. Log out, put a `BetterWho.lua` from a build before the redesign in SavedVariables (its `schemaVersion` is 3; one whose window was small and left on the Saved tab is best) and log in. `/dump BetterWhoDB.global.schemaVersion`, then `/bwho show`.
- **Expect:** No Lua error. The dump says 4. The window opens on Search with your saved searches listed, no smaller than 1280 x 740 (or the screen). History still holds the old sightings.
- **Result:**

### INSTALL-5

- **Client:** Both
- **Do:** Right after INSTALL-4, open the cards of two people from the old history: one with several rows in History, and one with none left (a player with a note or a tag).
- **Expect:** Each card shows a *seen* figure: at least the number of rows History has for the first, and at least 1× for the second if you ever saw them. The gear of an old inspect shows a question mark on slots it had no item for.
- **Result:**

### INSTALL-6

- **Client:** Both
- **Do:** After INSTALL-4, make the window clearly smaller with its corner grip, `/reload`, `/bwho show`.
- **Expect:** The window comes back at the smaller size: the raise happens once.
- **Result:**

## Slash

### SLASH-1

- **Client:** Both
- **Do:** Without BigWigs (or any addon using `/bw`): type `/bw`, `/bwho` and `/betterwho`.
- **Expect:** Each opens the settings panel; `/bw help` lists the commands with `/bw` in the header.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SLASH-2

- **Client:** Both
- **Do:** With BigWigs enabled: type `/bw`.
- **Expect:** BigWigs answers, not Better Who. `/bwho help` lists the commands with `/bwho` in the header.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SLASH-3

- **Client:** Both
- **Do:** After a `/reload`, `/bwho debug on`, then `/bwho debug`, in each of the two setups above.
- **Expect:** Without BigWigs the console's `[Init]` line reads `/bw claimed`; with BigWigs it says `/bw` is taken by another addon.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Window

### WINDOW-1

- **Client:** Both
- **Do:** `/bwho show`, then `/bwho hide`, then `/bwho toggle` twice.
- **Expect:** The window opens centered, closes, opens and closes. Escape closes it.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WINDOW-2

- **Client:** Both
- **Do:** Drag the title bar, `/reload`, `/bwho show`.
- **Expect:** The window opens where you left it.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WINDOW-3

- **Client:** Both
- **Do:** Click the lock mark; try to drag and resize; click it again.
- **Expect:** Locked: no drag, the resize grip hidden, the closed padlock. Unlocked: both work again.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WINDOW-4

- **Client:** Both
- **Do:** Click the minimize mark, then again.
- **Expect:** The window folds to its title bar and back; the fold survives `/reload`.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WINDOW-5

- **Client:** Both
- **Do:** Bind Toggle Better Who window in Keybindings and press it twice.
- **Expect:** The window opens and closes.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WINDOW-6

- **Client:** Both
- **Do:** `/bwho show`; click each tab in turn: Search, Guilds, History, Insights.
- **Expect:** Four tabs under the title bar in that order, no line under them. The clicked tab is marked and shows its own page. With nothing picked, the right pane is one centered line telling you what to pick; Insights has no right pane.
- **Result:**

### WINDOW-7

- **Client:** Both
- **Do:** Click the History tab, close the window, `/reload`, `/bwho show`; then type `/who` with any name.
- **Expect:** The window reopens on History; the typed `/who` switches it to Search.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WINDOW-8

- **Client:** Both
- **Do:** On the Search tab drag the resize grip to make the window as narrow as it goes, then wide again, in both skins you use; fold and expand it.
- **Expect:** The list stays on the left and the card pane on the right with a rule between them; the card pane narrows a little before the list does and never overlaps it; the fold hides the tabs and both panes, and the expand brings them back.
- **Result:**

### WINDOW-9

- **Client:** Both
- **Do:** In test mode, click a player on Search, then click the Search tab again. Pick a guild on Guilds, go to History, come back. Pick a player on History, then click Guilds.
- **Expect:** Each tab click clears the right pane to its pick line. No card, guild or saved search is left over from the tab before.
- **Result:**

### WINDOW-10

- **Client:** Both
- **Do:** On a fresh profile (Profiles > new), `/bwho show` on a screen larger than 1280 x 740. Then set *Scale* to 1.5 and reopen it.
- **Expect:** It opens at 1280 x 740, centered. At the larger scale it is still wholly on screen, cut to fit if it has to be.
- **Result:**

### WINDOW-11

- **Client:** Both
- **Do:** Set the game to a 1365 x 768 window. With Better Who closed, open Blizzard's Who list by hand (Retail: Social > Who; WoW Forever: the Looking For Group window's Who tab). Close both, then `/bwho show`.
- **Expect:** Better Who opens beside the list, neither covers the other, and its right edge is on screen. Opened alone afterwards it has its usual width again.
- **Result:**

### WINDOW-12

- **Client:** Both
- **Do:** With Better Who docked beside the Who list, drag only its bottom edge taller by the corner grip, close both and `/bwho show`.
- **Expect:** The new height is kept, and the width is the usual one, not the docked one.
- **Result:**

## Ways in

### WAYS-1

- **Client:** Both
- **Do:** On each client, with the window closed each time, open Better Who by: `/bwho show`, `/betterwho show`, `/bw show` (only without BigWigs), the key binding, the minimap button's menu (Show window), a typed `/who 60`, and Blizzard's Who list opened by hand.
- **Expect:** No Lua error. Each one opens the same window: the slash verbs and the binding on the tab you left, a typed `/who` on the Search tab with the search running, the Who list with Better Who docked beside it. Left-clicking the minimap button opens the settings instead. `/bwho` alone opens the settings.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WAYS-2

- **Client:** Both
- **Do:** Open the popup card each way: shift-click a name in chat, right-click a chat name, right-click your target's frame, and on Retail a Group Finder applicant's magnifier. In the last one press **Open full card**.
- **Expect:** No Lua error. Every way in opens the same popup for that player. Open full card closes it and shows the full card in the Better Who window.
- **Result:**

### WAYS-3

- **Client:** Both
- **Do:** Click a saved search's login reminder link in chat. Then press a guild's **/who all of**. Then click the most seen tile on Insights.
- **Expect:** The link and **/who all of** each open the Search tab with that search running and its text in the box. The tile opens that player's card, on the History tab.
- **Result:**

## Search tab

### SEARCH-1

- **Client:** Both
- **Do:** Search tab: type a zone you are in (for example `z-"Orgrimmar"`) and press Enter. Click a row.
- **Expect:** The list fills with Name, Lvl, Race, Class (names and classes in class colors), Guild, Zone and a check mark under Known for people you saw before today. The footer reads "N people found"; nothing prints in chat. The row's click puts that person in the right pane.
- **Result:**

### SEARCH-2

- **Client:** Both
- **Do:** Search something that matches more than 50 people (`1-90` on Retail, `1-60` on WoW Forever). Go on with Continue, then with Enter in the box, then with the Search button.
- **Expect:** While a reply is awaited the line reads "Searching 1 of 3 · 50 found"; once it lands, "Search 2 of 3 is ready · 50 found so far". Each of the three sends the next part. A part that cannot be split says "50+ (could not split further)".
- **Result:**

### SEARCH-3

- **Client:** Both
- **Do:** After a search, open Filter and pick a level band, a class, a race, a zone, a guild and then
  No guild; then Clear filters.
- **Expect:** Each pick narrows the list at once and sends no `/who`; the footer reads "n of N people
  shown"; each submenu offers only what the results hold; No guild and a guild replace each other;
  Clear filters brings everyone back.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SEARCH-4

- **Client:** Both
- **Do:** Click each column header twice; pick Group by: Guild, Zone and Class; `/reload` and reopen.
- **Expect:** The sorted column shows an up or down arrow and turns round on the second click, ties in
  name order and blanks last; each group is headed with its name and count, the guildless last; the
  sort and the grouping survive the reload.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SEARCH-5

- **Client:** Both
- **Do:** During a search past the 50 cap, watch the buttons on the progress line, then press **Stop** half way. Do it once in each of two skins.
- **Expect:** Continue is green and shows only while a press would send something; Stop is red while the search runs; the label is readable on both. After Stop the line says "Stopped after i of n · N found", both are gone, and the people found stay.
- **Result:**

### SEARCH-6

- **Client:** Both
- **Do:** `/reload`, `/bwho show`, Search tab. Run a search, then clear the box and press Enter. Run another, then click the box's clear mark.
- **Expect:** The start page shows first: Saved searches over Recent. A search replaces it with its results; Enter on an empty box and the clear mark each bring it back, with the right pane cleared.
- **Result:**

### SEARCH-7

- **Client:** Both
- **Do:** Run three different searches, one of them twice, and one as a typed `/who`. Clear the box. Press **Run** on the oldest one under Recent.
- **Expect:** Recent lists each search once, in words, newest first, with how long ago. Run starts it, writes its text into the box and moves it to the top.
- **Result:**

### SEARCH-8

- **Client:** Both
- **Do:** Drag the window to its least width, then slowly wider, on the Search tab.
- **Expect:** At the least width the box and Search keep the first row and Build…, Save, Filter and Group sit on a second one; nothing overlaps or is cut. Wider, they all go back to one row.
- **Result:**

### SEARCH-9

- **Client:** Both
- **Do:** Start a search past the 50 cap and, while it runs, clear the box and press Enter; then press Stop and Enter again.
- **Expect:** While it runs the results stay on show. After Stop, Enter goes to the start page.
- **Result:**

### SEARCH-10

- **Client:** Both
- **Do:** On the start page, with several saved and recent searches, drag the resize grip about for a few seconds, wider, narrower, taller and shorter, then let go.
- **Expect:** Both tables follow the drag without a stutter, their headers and cells in line. After the release every row is there and the recent list is still under the saved one.
- **Result:**

## Build window

### BUILD-1

- **Client:** Both
- **Do:** On the Search tab press **Build…**. Fill in a guild, a class, a race and levels, watching *This sends*. Press **Search**.
- **Expect:** The window opens over a dimmed body, titled "Better Who · Build a search", with the close mark alone in its title bar. *This sends* rewrites itself on every key. Search closes it, the text is in the box and the search runs. No `ADDON_ACTION_BLOCKED` error.
- **Result:**

### BUILD-2

- **Client:** Both
- **Do:** In the Build window press Tab through every box, then Shift-Tab back. Type a level and press Enter.
- **Expect:** Tab goes Name, Guild, Zone, the two levels, Other words, and round again; Shift-Tab the other way. Enter searches, as the button does.
- **Result:**

### BUILD-3

- **Client:** Both
- **Do:** Open **Build…** and press Escape. Open it again, click into a box and press Escape. Then press Escape once more.
- **Expect:** Each Escape closes the Build window alone and leaves the Better Who window open. The last one closes the Better Who window.
- **Result:**

### BUILD-4

- **Client:** Both
- **Do:** In Guild type two letters of a guild you have seen. Pick one with the arrow keys and Enter. In Zone type part of a zone and press Tab without an arrow key.
- **Expect:** Names you have seen are suggested under the box, those starting with your letters first. Enter on a marked one fills it in and does not search. Tab keeps what you typed.
- **Result:**

### BUILD-5

- **Client:** Both
- **Do:** Press **My level** on a character under the cap, and on one at the cap. Then press **Clear**.
- **Expect:** The boxes take five levels either side of yours, never under 1 nor over the cap. Clear empties every field and the pickers read Any class and Any race.
- **Result:**

### BUILD-6

- **Client:** Both
- **Do:** Fill in a guild, press **Save…**, change the suggested name and press **Save**.
- **Expect:** The first press adds a *Save as* box holding the search in words, and Save becomes the primary button. The second closes the window; the search is on the start page and its detail is in the right pane.
- **Result:**

### BUILD-7

- **Client:** Both
- **Do:** With the Build window open, drag the Better Who window, open the Class menu, then click a tab. Open it again and fold the window with the minimize mark.
- **Expect:** The Build window moves with the window and stays above it; the menu opens above both; clicks on the dimmed body do nothing. A tab click and the fold each close it.
- **Result:**

### BUILD-8

- **Client:** Both
- **Do:** Select a saved search and press **Delete**. With the question still up, press **Edit**, then answer Yes. Then type the first letters of a guild you have seen in a new Build window, pick it with Down and Enter, and wait a moment.
- **Expect:** The question stays above the Build window, and Yes closes that window with the search it was editing. The picked guild's list does not open again until you type.
- **Result:**

## Character card

### CARD-1

- **Client:** Both
- **Do:** Open the full card of a player you have grouped with and inspected. On Retail do it with Raider.IO loaded.
- **Expect:** From the top: the class mark, the name in class color, level, race and class, the guild and their rank; tags; four figures (seen, last seen, known for, item level); Gear; Talents; PvP; Whereabouts; Raider.IO (Retail only); With you; Your note; the buttons. A part with nothing to show is left out.
- **Result:**

### CARD-2

- **Client:** Both
- **Do:** Click the note line, type a note, press Enter; edit it again and press Escape; edit it once more and click elsewhere. Press **+ tag**, type `healer`, pick Good; add a second tag with Caution; click a tag and pick Remove. `/reload` and reopen the card.
- **Expect:** Enter saves, Escape puts the stored note back, clicking away saves. Each tag shows in its tone's color (green, amber); Remove takes one off. After the reload the note and the remaining tag are still there, and the player shows as Known in a search.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### CARD-3

- **Client:** Both
- **Do:** On an online player's full card press Whisper, Invite and Add friend. Open **More** and try Copy name, Inspect, Ignore, and Forget player (No, then Yes on a throwaway player).
- **Expect:** Whisper opens the chat box addressed to them, unsent. Copy name opens a box with the text selected. Inspect is offered only while they are in range and refreshes Gear. Forget asks first; Yes closes the card and they are gone from History.
- **Result:**

### CARD-4

- **Client:** Both
- **Do:** In test mode, on the Search tab, click *Samplefox*, the one player with no check mark under Known.
- **Expect:** No Lua error. The card is the short one: the name, "Never seen", the note and the buttons, with no figures and no gear.
- **Result:**

### CARD-5

- **Client:** Both
- **Do:** `/console taintLog 1`, `/reload`, press Whisper on a card, close the chat box, enter combat and `/target` a nearby name. Read `Logs\taint.log`.
- **Expect:** The `/target` works and the log names no BetterWho line ([taint.md](taint.md)).
- **Result:**

### CARD-6

- **Client:** Retail
- **Do:** With talents stored from an inspect, open that player's card and press **Copy** beside Talents, then **More** > Copy talent loadout. Import the string in your own talent window.
- **Expect:** Each opens a box with the same loadout string selected, and the game accepts it as that class's build.
- **Result:**

### CARD-7

- **Client:** Both
- **Do:** In test mode open the card of the sample player tagged *Friend*, and hover the gear slots. Then open the card of someone with a very long guild name (Sample Keepers of Embers).
- **Expect:** One slot is dim with dots and says it is not loaded yet, the bare ones are dim and say they are empty, the worn ones show the real item. Long names stay inside the card.
- **Result:**

### CARD-8

- **Client:** Both
- **Do:** Fold the Better Who window with the minimize mark. Open a player's popup from chat and press **Open full card**.
- **Expect:** The window unfolds with that player's card in the right pane, drawn whole, its list and tabs back.
- **Result:**

### CARD-9

- **Client:** Both
- **Do:** In test mode open a sample player's card, **More** > Forget player, and end test mode with the question still up. Then ask it for a real player and turn test mode on.
- **Expect:** The question goes away each time, and no one is forgotten.
- **Result:**

### CARD-10

- **Client:** Retail
- **Do:** Target a max-level player in range out of combat, wait five seconds and open their full card, then their popup. Hover each talent row and the popup's Talents line. If you can, inspect the same player in the game's window and compare.
- **Expect:** Talents is headed by the specialization and the hero tree. Under it are the class, the specialization and the hero tree, each with its points and a thin bar, the specialization with its icon. A row's tooltip reads like "Arms: 33 of the 80 points spent". The popup has the same heading on one line, with every tree in its tooltip. The points match the game's talent window.
- **Result:**

### CARD-11

- **Client:** WoW Forever
- **Do:** Target a player of level 10 or more in range out of combat, wait five seconds and open their full card, then their popup. Inspect the same player in the game's window and compare.
- **Expect:** Talents is headed by the split, like "31 / 20 / 0". Under it are the class's three trees with icon, points and bar. The popup has the split on one line. The numbers match the game's window, in its order (probe P-TALENTS). There is no Copy button.
- **Result:**

### CARD-12

- **Client:** Both
- **Do:** Open the full card of a player you have targeted in range out of combat, someone who plays PvP. Compare the PvP section with the PvP tab of the game's inspect window.
- **Expect:** Retail: honor level, lifetime kills and each rating they have, none at 0. WoW Forever: the rank with its title, like "5 · Sergeant", and lifetime kills. The figures match the game's window (probe P-PVP). The popup has no PvP lines.
- **Result:**

### CARD-13

- **Client:** Both
- **Do:** In test mode open the cards of *Samplehunter*, *Sampleblade*, *Mockflame*, *Samplemender* and *Mockshield*, at the window's usual width and at its least. Hover each header.
- **Expect:** At the usual width Sampleblade and Mockflame wear their titles, one before the name and one after, and Samplehunter's is too long, so the plain name shows. At the least width Sampleblade and Mockflame show the plain name too. At both widths a title shows whole or not at all and nothing runs over the edge. Samplemender has gear but no title, rank, talents, PvP or M+ tag. Each header's tooltip has the whole name with its title and the guild with its rank.
- **Result:**

### CARD-14

- **Client:** Both
- **Do:** With a player in range out of combat, press Inspect on their full card and wait until PvP shows figures. A few minutes later open the game's own inspect window on them, close it and look at the card again.
- **Expect:** After the first inspect only Gear says when it was inspected. After the second Gear's time is new, and PvP says "inspected" with the first one's age on its right. Talents has no time of its own, since the game's window gave them again. Pressing Inspect once more takes PvP's time away.
- **Result:**

## History tab

### HIST-1

- **Client:** Both
- **Do:** After some play, `/bwho show`, History tab. Click a row.
- **Expect:** One row per sighting, newest first: When (date and time), Player, Lvl, Race, Class, Guild, Zone with the sub-zone after it in a muted color, Source, Seen by. A level gained since the sighting before has a green up mark. The footer counts sightings, players and the database size. The click shows the card.
- **Result:**

### HIST-2

- **Client:** Both
- **Do:** Pick Date: Today, then each of Source, Zone, Class, Level, Guild (and No guild) and Seen by;
  type part of a name, a guild or a sub-zone in the search box.
- **Expect:** Each pick narrows the list and the footer's first number; each menu offers everything
  stored (not only what the other filters left); No guild and a guild replace each other; the search
  matches names, guilds, zones and sub-zones without regard to case.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### HIST-3

- **Client:** Both
- **Do:** Pick Group: Player, then Guild, Zone, Day and Source; click a group head twice; click a column
  header twice.
- **Expect:** Each group is headed with a summary: a player's reads "Name · N sightings · first <age> ago"
  and "41 to 60" when they leveled; others read "Label · N sightings · P players", the blank group last
  and days newest first. A head's click folds its rows away and the second brings them back. The sorted
  column shows its arrow and turns round.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### HIST-4

- **Client:** Both
- **Do:** Set a filter and Group: Player, press Save, `/reload`, reopen History. Change a filter, press
  Clear. Press Reset, `/reload`, reopen. In test mode (`/bwho test`) press Save.
- **Expect:** After the first reload the saved view is back; Clear returns to it; after Reset and the
  second reload the tab opens on every sighting, newest first, ungrouped. An unsaved change never
  survives a reload. In test mode Save says it is off and changes nothing.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### HIST-5

- **Client:** Both
- **Do:** Right-click a row: try Open card, Whisper, Delete sighting and Forget player (answer No). Press
  Export, pick Current view and CSV, then All data and TSV.
- **Expect:** Open card shows the card; Whisper opens the chat box with the whisper ready and sends
  nothing; Delete sighting removes that one row and the footer's total drops by one; Forget player asks
  first. Export opens the export window over Better Who and its copy window holds the rows on show (or
  every sighting for All data) with a header line: Date, Time, Player, Level, Level up, Race, Class,
  Guild, Zone, Sub-zone, Source, Seen by.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### HIST-6

- **Client:** Both
- **Do:** At the default window size, read down the History columns with your own data.
- **Expect:** Dates, names (on WoW Forever, "First Surname"), levels, races and classes are not cut. Only a long guild or zone may end in dots.
- **Result:**

### HIST-7

- **Client:** Both
- **Do:** Make the window narrow, then hover a row with a cut guild or zone, and a row with nothing cut.
- **Expect:** The tooltip has the player's name in class color, the full date, and each cut cell in full. A row with nothing cut lists no cells.
- **Result:**

### HIST-8

- **Client:** Both
- **Do:** In each of two skins (`/bwho skin`, a dark and a light one), look at names in Search, Guilds, History and a guild's members, and open the Class and Seen by menus.
- **Expect:** Player names, classes and your own characters are in class colors everywhere, and readable in both skins. A character of yours that has not logged in since the update is plain.
- **Result:**

### HIST-9

- **Client:** Both
- **Do:** On History pick a Class and a Date; look at the buttons in two skins; then **Clear**.
- **Expect:** The two buttons in force have an outline and lettering in the accent color, the Class one naming the class in its color. The others stay plain. Clear takes the outlines off.
- **Result:**

### HIST-10

- **Client:** Both
- **Do:** In test mode open History's Zone menu, then its Guild menu, and pick a guild inside a letter group. Open the menu again.
- **Expect:** Both open as letter groups ("D–F"), not one long list. The group holding your pick and the pick itself are ticked. Any and No guild stay on top.
- **Result:**

### HIST-11

- **Client:** Both
- **Do:** Drag the window so the Guild button is near the right edge of the screen, open the Guild menu and walk into its groups. Do the same near the bottom edge.
- **Expect:** Every level of the menu is wholly on screen and can be clicked.
- **Result:**

### HIST-12

- **Client:** Both
- **Do:** On a build before the redesign, sort History by Sub-zone, press Save and log out. Update, log in and open History.
- **Expect:** No Lua error. The saved view opens sorted by Zone, its filters kept. (A view sorted by Date or Time opens sorted by When.)
- **Result:**

## Insights tab

### INS-1

- **Client:** Both
- **Do:** At the default window size, open Insights after some play. Hover a tile and a heatmap cell.
- **Expect:** No right pane. Eight tiles in one row, Players by class beside Players by level, the heatmap across the width under them, Top zones beside Top guilds, then By source. A cell names its day, hour and count. Opening the tab never hitches.
- **Result:**

### INS-2

- **Client:** Both
- **Do:** Pick Date: Last 7 days, then a Source, a Zone, a Class, a Level, a Guild and a Seen by; type part of
  a name in the search box. Switch to History and back.
- **Expect:** Every tile, section and the heatmap follow each pick, and the footer's first number with them;
  the menus offer everything stored. The History tab keeps its own filters: a pick on Insights never moves
  History's, and the other way round. There is no Group menu on Insights.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### INS-3

- **Client:** Both
- **Do:** Set a filter on Insights, press Save, `/reload`, reopen. Change a filter, press Clear. Press Reset, `/reload`, reopen. Click the most seen tile.
- **Expect:** After the first reload the saved filter is back; Clear returns to it; after Reset every figure covers every sighting. The tile opens that player's card on the History tab.
- **Result:**

### INS-4

- **Client:** Both
- **Do:** Press Export, pick Current view and CSV. Then pick a Class nobody you saw plays. Switch skins
  (`/bwho skin`) with the tab open.
- **Expect:** The copy window holds a Section, Label, Value header and one line per tile, per section bar
  and per heatmap cell with sightings. With the unseen class the pane says "No sighting matches the
  filters." and draws no figure. After the skin switch the tiles, bars and heatmap take the new skin's
  colors.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### INS-5

- **Client:** Both
- **Do:** On Insights drag the window to its least width, scroll to the bottom, then widen it.
- **Expect:** Narrow: the tiles go four to a row and the charts one under the other, nothing overlapping. Widened, the two columns come back and the page is not left scrolled past its end.
- **Result:**

### INS-6

- **Client:** Both
- **Do:** In test mode on Insights, look at the heatmap, then switch skins with `/bwho skin` and look again. Close the picker.
- **Expect:** Evenings are bright, daytime is dim and the small hours are nearly bare, in several shades. After each switch the shades are still there in the new skin's color, never one flat block.
- **Result:**

### INS-7

- **Client:** Both
- **Do:** On Insights drag the window slowly narrower and stop just before the tiles go from one row to two.
- **Expect:** Under each of the eight tiles the caption is whole, on a second line where it needs one, and touches neither its figure nor the next tile.
- **Result:**

## Guilds tab

### GLD-1

- **Client:** Both
- **Do:** After some play (a few `/who` searches, a walk through a capital), `/bwho show`, Guilds tab. Click
  each column header twice; pick Seen: Any time, then Last 7 days; type part of a guild's name in the filter.
- **Expect:** "No guild (recruit)" on top, then every guild seen with Seen, Lvl <cap>, Active 7 d and Last
  seen ("now", "2 h", "3 d"); the footer reads "N guilds · P players". A header click sorts by that column
  and a second turns it round (arrow on the header). The Seen window narrows every count and drops a guild
  nobody was seen in; the filter narrows the list and No guild stays on top. Opening the tab never hitches.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### GLD-2

- **Client:** Both
- **Do:** Click a guild's row. Then click a member in its Members seen list, and click the guild's row again.
- **Expect:** The right pane shows "<Guild>", "N members seen · first seen ... ago", a class mix bar in class
  colors, Levels ("<cap>: n · <cap-10> to <cap-1>: n · under <cap-10>: n"), Usually in (up to three zones),
  Online most ("20:00 to 23:00", ", weekends" when they are), Grew ("+n joined, -n left in the last 30
  days") and the members, most recently seen first. A member's click shows their card; the guild's row
  brings the detail back.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### GLD-3

- **Client:** Both
- **Do:** On a guild's detail, press **/who all of <Guild> ›**. On a large guild, press Continue until it ends.
- **Expect:** The window switches to Search with `g-"<Guild>"` in the box and the search running; past 50 it
  splits like any search (Continue, the progress line). Nothing is sent without the click. On both clients, no
  `ADDON_ACTION_BLOCKED` error for `SendWho()` (owner report 2026-12-25, on Forever).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### GLD-4

- **Client:** Both
- **Do:** Click No guild. Try each menu: Level, Class (tick two classes, then Any), Seen, Contacted; type part of
  a name. Press "‹ Guilds".
- **Expect:** The recruiting view lists the unguilded players (Name, Lvl, Class, Seen ×, Last seen, Where, Last
  guild such as "Hordemar (left 3 d ago)" or "never guilded", Your note), most recently seen first, with the
  footer "n of N unguilded players match". Each menu narrows the list; the Class menu stays open while you
  tick and its label names the classes. The right pane shows No guild's figures. "‹ Guilds" goes back to the
  list.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### GLD-5

- **Client:** Both
- **Do:** In the recruiting view press **Whisper** on a player (on Forever, one whose name has a space). Press
  Escape in the chat box. Then, as a member whose rank may invite and as one whose rank may not, look at the
  rows; press **Invite** on one (probe P-GUILD). Set Contacted: Show.
- **Expect:** Whisper opens the chat box as a whisper to that player's whole name with the recruit message
  typed in ("Hi <name>! My guild is recruiting...") and sends nothing; the player drops out of the list
  (contacted). Invite shows only for a rank that may invite, sends the guild invite, and drops the player
  too. Contacted: Show brings both back.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### GLD-6

- **Client:** Both
- **Do:** With a large history (a few weeks of play in busy cities), open the Guilds tab, click
  **No guild**, then change the Level and Class filters a few times. Click a big guild in the list too.
- **Expect:** No freeze or stutter on any click (BetterWho#2). The recruiting view shows "Reading your
  sightings..." for a moment the first time, then its rows; after that a filter change keeps the old rows
  on show until the new ones land. The right pane's detail fills a moment later.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### GLD-7

- **Client:** Both
- **Do:** Open the Guilds tab with no guild picked. Pick one, click another tab, and come back.
- **Expect:** The right side is only "Pick a guild to see who you have seen in it.", with no headings or lines. After coming back it is that again, on the guild list.
- **Result:**

### GLD-8

- **Client:** Both
- **Do:** Pick a guild with members of several classes and move the mouse along the Class mix bar.
- **Expect:** Each color names its class with "n of N members seen (x%)". The names under the bar are in the same class colors.
- **Result:**

## Saved searches

### SAVED-1

- **Client:** Both
- **Do:** Search `g-"<a guild you can see>"`, set a Class filter, then press **Save** beside the box. Give it a name and press **Save**.
- **Expect:** The Build window opens asking for a name, filled with the search in words. The saved search's detail shows on the right and says "filtered: <class>". Cleared back to the start page, it is listed with Last run "never", and the footer counts it.
- **Result:**

### SAVED-2

- **Client:** Both
- **Do:** In test mode select *Guild check*, press **Edit**, add a class and press **Save…**, then **Save**. Press **Run now**.
- **Expect:** Edit opens "Better Who · Edit a saved search" with the guild filled in. After the save the detail reads the new search and "Not run yet.", since a changed search forgets its last run. Run now is green and starts it.
- **Result:**

### SAVED-3

- **Client:** Both
- **Do:** Run the same saved search twice, some minutes apart. Clear the box and click its row.
- **Expect:** Found shows the count with the new ones in green ("143 +4 new"). The detail shows three figures (new, not online, leveled up), a hover names the players, and the new names are listed in class colors; a click on one opens the card.
- **Result:**

### SAVED-4

- **Client:** Both
- **Do:** Select a saved search, press **Edit**, change only the name and save. Press **Delete**, answer No, then again and answer Yes.
- **Expect:** The new name shows and the last run is kept. No keeps the search; Yes removes it and the right pane goes back to its pick line.
- **Result:**

### SAVED-5

- **Client:** Both
- **Do:** On a saved search tick **Remind me on login** and **Pin to the Filter menu**. `/reload`, wait a moment, then click the chat line's link. Open **Filter**.
- **Expect:** One chat line for the search after the login and no `/who` until the click. The click opens Search with it running. The pinned search heads the Filter menu and runs on a click. The two options are plain checkboxes, with no box round the line.
- **Result:**

### SAVED-6

- **Client:** Both
- **Do:** On a busy realm save a search such as `60` where one level, class and race is still over fifty. Run it to the end twice and look at its detail.
- **Expect:** Found reads "50+", and the detail says it was a partial run and compares nothing: no figures and no names.
- **Result:**

### SAVED-7

- **Client:** Both
- **Do:** Note a real saved search's Last run. In test mode run a sample saved search, turn test mode off before it ends, press Continue until it finishes, and clear the box.
- **Expect:** Your own search's Last run, Found and figures are as they were.
- **Result:**

### SAVED-8

- **Client:** Both
- **Do:** Save a search with several terms: type `60 c-Priest + 60 c-Druid` in the box, press Save, name it. Select it and press **Edit**; add a third term; Save.
- **Expect:** The first Save asks only for the name and shows the terms as text in one Searches box, and so does Edit. All the terms are kept, and Run now goes through them one Continue at a time.
- **Result:**

### SAVED-9

- **Client:** Both
- **Do:** Stop a saved search half way, then clear the box and look at its row.
- **Expect:** Last run and Found are those of the run before: a stopped run changes nothing.
- **Result:**

### SAVED-10

- **Client:** Both
- **Do:** In test mode select *Guild check*, then drag the window to its least height.
- **Expect:** The new names shrink to a short list that scrolls, and Remind me on login and Pin to the Filter menu stay inside the pane.
- **Result:**

### SAVED-11

- **Client:** Both
- **Do:** Save a search with a Zone filter and run it. Have a friend it found move to another zone, and run it again.
- **Expect:** The player who moved is not counted as not online.
- **Result:**

### SAVED-12

- **Client:** Both
- **Do:** Save a search on one character, then log in on another and open the Search tab.
- **Expect:** The same saved and recent searches are there.
- **Result:**

### SAVED-13

- **Client:** WoW Forever
- **Do:** On the Search tab open **Filter** and click a saved search pinned to it (SAVED-5).
- **Expect:** The search runs and the menu closes. No "blocked from an action" message and no `ADDON_ACTION_BLOCKED` error.
- **Result:**

## Launcher

### LAUNCH-1

- **Client:** Both
- **Do:** Left-click the minimap button.
- **Expect:** The settings panel opens.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### LAUNCH-2

- **Client:** Both
- **Do:** Right-click it.
- **Expect:** A menu: Enabled, Locked, Test mode, Sim mode, Show window. Each entry does what the matching command does.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Panel

### PANEL-1

- **Client:** Both
- **Do:** Open the settings panel.
- **Expect:** The landing page shows the logo, the tagline and the slash commands; General has Master controls, Window, Skin and Keybindings; Profiles is last.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### PANEL-2

- **Client:** Both
- **Do:** Untick Minimap button, `/reload`.
- **Expect:** The minimap button stays hidden; ticking it brings it back.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### PANEL-3

- **Client:** Both
- **Do:** Drag the window and the popup somewhere, change *Scale*, then press Reset all settings and accept.
- **Expect:** Every General setting is back to its default and both windows, closed and reopened, are in the center; the minimap button is untouched.
- **Result:**

## Feature pages

### SETTINGS-1

- **Client:** Both
- **Do:** Open the settings panel and walk the sidebar.
- **Expect:** The pages run General, Capture, Search, Card, Hooks, Recruit, Data, Profiles. Each page has its tab strip: Capture General and Never record; Search General; Card Gear; Hooks Popup card (on WoW Forever without *Show the applicant look-up button*); Recruit Message; Data History. Every row's tooltip ends with its default. No Lua error.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-2

- **Client:** Both
- **Do:** Capture > General: untick *Record from /who*, run a search, then `/bwho diagnostics`. Tick it again.
- **Expect:** The search still lists its results, but the `capture` line counts them as `off`, and the History tab gains no `/who` sightings while it is off.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-3

- **Client:** Both
- **Do:** Capture > General: untick *Record in capital cities*, walk around Stormwind City (Orgrimmar on the Horde) near other players, then open the History tab. Tick it again.
- **Expect:** No new sightings in the city while it is off; new ones once it is back on.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-4

- **Client:** Both
- **Do:** Capture > Never record: type the zone you are in and press Enter, then press *Add current zone*; then press *Remove* on the entry.
- **Expect:** Enter adds the zone once; *Add current zone* says it is already on the list; while it is listed no sighting is recorded in that zone; *Remove* takes it off and recording resumes.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-5

- **Client:** Both
- **Do:** Add a zone to Never record and set *Sighting cooldown* to 600, then press the Capture page's **Defaults**; press No, then press it again and press Yes.
- **Expect:** The first press asks, naming the Never record list; No changes nothing; Yes empties the list and puts the cooldown back to 3600.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-6

- **Client:** Both
- **Do:** Search > General: untick *Replace /who output* and type `/who 60`; tick it again and type `/who 60`. Then untick *Open beside the Who list* and open Blizzard's Who list by hand.
- **Expect:** Off, Blizzard's own /who runs (its list or its chat lines); on, the search runs in Better Who. With *Open beside the Who list* off, Better Who does not open beside the Who list.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-7

- **Client:** Both
- **Do:** Search > General: set *Reply timeout* to 2, then press Search twice quickly so the server throttles the second query.
- **Expect:** About 2 seconds after the throttled query the chat says no reply came and Continue is offered again. Set it back to 5.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-8

- **Client:** Both
- **Do:** Card > Gear: untick *Inspect automatically*, target another player out of combat and open their full card from Search or History; then press **More** > Inspect. Untick Capture > *Record in the open world* and look at the Gear tab again.
- **Expect:** No automatic inspect while it is off (Gear stays as it was), but Inspect still fills it. *Inspect nearby players* and *Re-inspect delay* are grayed while Inspect automatically is off, and all three while Record in the open world is off.
- **Result:**

### SETTINGS-9

- **Client:** Both
- **Do:** Hooks > Popup card: untick each row in turn and try its way in (shift-click a name in chat; right-click a name in chat; right-click your target's frame; on Retail, list a group and look at an applicant).
- **Expect:** Each way in stops while its row is off (no popup card, no Better Who menu entry, no look-up button) and comes back when it is ticked, with no `/reload`.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-10

- **Client:** Both
- **Do:** Recruit > Message: type `Hey {name}, want a guild?` and press Enter, then press Whisper on a player in the Guilds tab's No guild view. Clear the message and press Whisper again.
- **Expect:** The chat box opens with your text, the player's name in place of `{name}`, unsent; with the message empty it types the default.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-11

- **Client:** Both
- **Do:** Data > History: drag *Keep sightings for* from 30 to 7 and press No; drag it to 7 again and press Yes. Drag it back to 30.
- **Expect:** A shorter value asks first, naming the row and the value; No puts 30 back; Yes keeps 7 and the History tab loses sightings older than a week within a few seconds. Raising it back asks nothing.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-12

- **Client:** Both
- **Do:** Data > History: read the readout under the three rows, then press *Purge history…*, press No, press it again and press Yes (out of combat). Look at the Search tab's start page. Try the button once in combat.
- **Expect:** The readout shows people, sightings and the database size. The question says the recent searches go and the saved ones stay. No changes nothing; Yes empties the History tab and the Recent list, the readout drops to the people with a note or a tag, and their notes and tags are still on their cards; the saved searches are still listed. In combat the panel's combat lock refuses the press and nothing is purged.
- **Result:**

### SETTINGS-13

- **Client:** Both
- **Do:** Data > History: set *Keep sightings for* to 90 (press Yes if asked), then press the Data page's **Defaults**; press No, then press it again and press Yes. Then set *Keep people for* to 30 (Yes) and press **Defaults** again.
- **Expect:** The first press asks, saying history past the default limits is deleted; No changes nothing; Yes puts the three rows back to 30, 365 and 50 and sightings older than 30 days leave the History tab within a few seconds. The last press only raises *Keep people for*, so it asks nothing and puts 365 back.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SETTINGS-14

- **Client:** Both
- **Do:** On one character, set Data > *Keep sightings for* to 45. Log in on another character (or switch profile in Profiles) and open Data > History. Then press Profiles' reset and look again.
- **Expect:** Both characters and both profiles show 45: the retention is shared by every character, and a profile reset leaves it at 45. Each row's tooltip says it is shared by every character. After the update from an older build, the rows show the longest value any of your profiles had.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Test mode

### TEST-1

- **Client:** Both
- **Do:** `/bwho test`, then `/bwho test`.
- **Expect:** The window opens with the amber test strip under its title bar, then closes with test mode off.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### TEST-2

- **Client:** Both
- **Do:** Turn test mode on, enter combat.
- **Expect:** Test mode ends and the window it opened closes, with one chat line.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### TEST-3

- **Client:** Both
- **Do:** Turn test mode on and visit every tab: Search, Guilds (and No guild), History, Insights. Click a few people.
- **Expect:** Only sample players (names starting Sample or Mock): a sample search, three saved and several recent ones, sample guilds with one very long name, a recruit marked contacted, level-ups, filled figures. Cards show titles, guild ranks, gear, talents and PvP figures as this client has them (Retail: an M+ tag too), a Deadmines run with loot, a note and tags. "Seen by" shows Sampleself, never your character.
- **Result:**

### TEST-4

- **Client:** Both
- **Do:** In test mode, on a sample player's card press Whisper and Invite; in the No guild view press Whisper. Write a note on a sample player. Turn test mode off.
- **Expect:** Each action prints one line saying a sample player is not real, and nothing is sent. With test mode off the window shows your own history again, with no sample player and no note left behind.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### TEST-5

- **Client:** Both
- **Do:** In test mode, target or mouse over a few real players (or run a real `/who`), then turn test mode off.
- **Expect:** Those players are in your history: what Better Who saw while test mode was on was still recorded.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### TEST-6

- **Client:** Both
- **Do:** In a city, turn test mode on, then target a real guilded player you have never seen (or `/who` their
  name). Turn test mode off and open their card and the History tab.
- **Expect:** Their sighting shows the zone and the guild you saw them in, and "seen by" names your character,
  never a sample zone, guild or name, and never a blank zone.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### TEST-7

- **Client:** Both
- **Do:** Turn test mode on, open a sample player's full card and start typing a note. Without pressing Enter, end test mode with `/bw test`.
- **Expect:** The card closes with the sample world. No sample player and no note is left in your history, and no Lua error.
- **Result:**

### TEST-8

- **Client:** Both
- **Do:** Turn test mode on, open a sample player's full card and start typing a note. Without pressing Enter, get into combat.
- **Expect:** Test mode ends with the fight and the card closes. After it, no sample player is in your history.
- **Result:**

### TEST-9

- **Client:** Both
- **Do:** Turn test mode on, open a sample player's full card and start typing a note. Without pressing Enter, untick Enable Ka0s Better Who in the settings. Tick it again.
- **Expect:** The window closes with the addon. Enabled again, no sample player and no note is in your history.
- **Result:**

### TEST-10

- **Client:** Both
- **Do:** With test mode off, open a real player's popup, type a note without pressing Enter, and tick Test mode in the minimap button's menu. Turn it off again.
- **Expect:** The note is saved on the real player. Nothing typed in test mode is on them afterwards.
- **Result:**

### TEST-11

- **Client:** Both
- **Do:** With no search run, type half a search in the box (do not press Enter). Turn test mode on and off again.
- **Expect:** In test mode the box shows the sample search. Afterwards your own text is back in it.
- **Result:**

### TEST-12

- **Client:** Both
- **Do:** Run a real search and set a Class filter. Turn test mode on, set another filter there, and turn it off.
- **Expect:** The sample search starts with no filter. Afterwards your own results are back, narrowed by your own filter.
- **Result:**

### TEST-13

- **Client:** Both
- **Do:** Run a real search, then type half of another in the box without sending it. Turn test mode on and off again.
- **Expect:** In test mode the box shows the sample search. Afterwards your own results are back and your half-typed text is in the box.
- **Result:**

### TEST-14

- **Client:** Both
- **Do:** Turn test mode on, click into the search box and press the Search button without changing the text.
- **Expect:** A real search runs, and the box keeps the text that was searched, while it runs and after the reply.
- **Result:**

## Simulator

### SIM-1

- **Client:** Both
- **Do:** `/bwho sim`.
- **Expect:** The sim panel opens listing the scenarios who, world and group; `/bwho sim stop` says nothing is running.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SIM-2

- **Client:** Both
- **Do:** Tick Sim mode in Master controls, then untick it.
- **Expect:** The sim panel opens and closes.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SIM-3

- **Client:** Both
- **Do:** Solo, out of combat, outside: `/bwho sim start who` and let it play.
- **Expect:** The window opens with the cyan sim strip. The Search tab shows a search for every level, then Continue steps for the parts it was split into, and ends with sixty sample players. Nothing is sent to the server. After `/bwho sim stop` the Search tab is back on your own start page and History shows only your own history.
- **Result:**

### SIM-4

- **Client:** Both
- **Do:** `/bwho sim start world` and let it play; watch the History tab.
- **Expect:** The steps' details read 12 new, then 8 new and 6 deduped, then the target, the mouseover, one level-up (marked in History) and six in Ironforge. After `/bwho sim stop` none of them is in your history.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SIM-5

- **Client:** Both
- **Do:** `/bwho sim start group` and let it play; open a member's card.
- **Expect:** Four members get a group entry named The Deadmines, the tank's card shows Gear after the inspect step, the healer and the mage each show one item looted, and every entry closes at the last step. After the stop none of it is in your history. Try Purge history… during the run: it refuses with one line.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SIM-6

- **Client:** Both
- **Do:** Try `/bwho sim start world` in a group, in an instance, in combat and with test mode on; with a session running, try `/bwho test`.
- **Expect:** Each start refuses with its own line; test mode refuses while the session runs.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### SIM-7

- **Client:** Both
- **Do:** `/bwho sim start world` and let it play. Take a name from the History tab and type `/run print("\124Hplayer:NAME\124h[NAME]\124h")` with it. Shift-click the printed name, then **More** > Forget player, Yes. With the popup still open, `/bwho sim stop`.
- **Expect:** The popup opens for the simulated player and closes with the simulation. They are not in your history.
- **Result:**

### SIM-8

- **Client:** Both
- **Do:** `/bwho sim start who`, press Stop, clear the box and press Enter, so the start page shows. `/bwho sim stop`.
- **Expect:** Your own saved and recent searches take the page's place at once, with an empty box and the right pane on its pick line. No Lua error.
- **Result:**

## State

### STATE-1

- **Client:** Both
- **Do:** `/bwho disable`, then try `/bwho show` and the key binding; `/bwho enable`.
- **Expect:** Disabled: the window closes, each feature verb and the key refuse on one line. Enabled: everything works again.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Combat

### COMBAT-1

- **Client:** Both
- **Do:** In combat, open the settings panel and press Reset all settings.
- **Expect:** The panel refuses with one gray notice and resets nothing.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Profile

### PROFILE-1

- **Client:** Both
- **Do:** Create a second profile with a different scale, switch between the two.
- **Expect:** The window's scale follows each profile.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Capture

### CAPTURE-1

- **Client:** Both
- **Do:** On each client, in the open world near other players: `/bwho diagnostics`, note the `capture` line, then target another player, mouse over a second and walk past a few with nameplates shown. `/bwho diagnostics` again.
- **Expect:** No Lua error. The `capture` line's `seen` and `new` have grown; targeting or mousing over the same player again inside the hour adds to `deduped`, not `new`; targeting a creature changes nothing.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### CAPTURE-2

- **Client:** Both
- **Do:** On each client, join a group with at least one other player nearby, wait two seconds, `/bwho diagnostics`.
- **Expect:** No Lua error; `new` (or `deduped`) has grown by the members in sight.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### CAPTURE-3

- **Client:** Retail
- **Do:** Retail: enter a dungeon with a group, fight a few packs with nameplates shown, then `/bwho diagnostics`.
- **Expect:** No Lua error and no secret-value error at any point; `skipped` may grow (secret names inside the instance are skipped), and the window and the game stay smooth while many plates appear.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### CAPTURE-4

- **Client:** Both
- **Do:** Untick Card > *Inspect nearby players*. With nameplates on, walk past a player who wears a title, without targeting them. Open their card from History. Target one with a title too, then one without.
- **Expect:** The card's name wears the title as the game writes it, before or after the name, and there is no gear and no talents: nobody was inspected. The one without a title has the plain name (probe P-TITLE on WoW Forever). Tick the setting again.
- **Result:**

### CAPTURE-5

- **Client:** Both
- **Do:** Open the card of a guilded player you have just seen on a nameplate, and hover the header. Then `/who` someone you have never seen and open their card.
- **Expect:** The guild line reads like "<Night Watch> · Officer" and matches the rank in the game's own tooltip or guild list. A player of the other faction has the faction named in the header's tooltip. The one from `/who` has the guild and no rank.
- **Result:**

## Groups

### GROUPS-1

- **Client:** Both
- **Do:** On each client, join a group with two other players, wait two seconds, `/bwho diagnostics`; `/reload`, `/bwho diagnostics`; then have one member leave and, after a minute, leave the group yourself. `/bwho diagnostics` once more.
- **Expect:** No Lua error. The `groups` line's `open` is the number of other members after joining and again after the reload (the reload continues the same entries), drops by one when the member leaves, and reads 0 once you are alone. (The card's *Grouped N×* tag and With you show these entries; probe P-INSTANCE.)
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### GROUPS-2

- **Client:** Both
- **Do:** On each client, in a group, run a dungeon or kill a few creatures until another member loots an item, and loot one yourself. `/bwho diagnostics`. Retail: also inside a dungeon, with secret values in play.
- **Expect:** No Lua error and no secret-value error. The `groups` line's `lootLines` has grown, and `loot` grew by the other members' items only: your own loot is never counted (probe P-LOOT).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Inspect

### INSPECT-1

- **Client:** Both
- **Do:** Untick Card > *Inspect nearby players*. On each client, out of combat, target another player in range, wait five seconds, `/bwho diagnostics`; target a second player, then the first again at once; `/bwho diagnostics`. Join a group of three or more, wait ten seconds, `/bwho diagnostics`.
- **Expect:** No Lua error. The `inspect` line's `sent` and `stored` grow by one for the first target (probe P-INSPECT), by one more for the second, and not for the first again (an hour has not passed). In the group, `sent` grows by one per member in range, at least two seconds apart, and `queued` reads 0 once they are done. Tick the setting again.
- **Result:**

### INSPECT-2

- **Client:** Retail
- **Do:** On Retail, target a player and start a fight before the inspect is sent (or target one in combat); `/bwho diagnostics` in combat and again after it. Then open Blizzard's inspect window on a player (right-click > Inspect) and target another player while it is open.
- **Expect:** No Lua error and no secret-value error. Nothing is sent in combat (`sent` does not grow until combat ends, and an automatic request made in combat is not sent at all). With Blizzard's inspect window open, Better Who sends nothing and the window keeps its player; the player it shows is stored too (`stored` grows).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### INSPECT-3

- **Client:** Both
- **Do:** Right after logging in near other players, target one in range whom you have not inspected and open their popup from the target frame's menu. Watch Gear for about four seconds.
- **Expect:** Gear appears within a second or two. While items are still loading the heading says "12 of 16 slots" and those slots are dim with dots; they fill in by themselves. Once all are read the heading is only how long ago.
- **Result:**

### INSPECT-4

- **Client:** Both
- **Do:** Inspect a player with an empty slot (no neck, or a two-hander and no off hand). Hover that slot and a worn one.
- **Expect:** The empty slot is dim, its tooltip names it and says it is empty, and it is not counted as not loaded. The worn one has an edge in its quality's color and the item's own tooltip.
- **Result:**

### INSPECT-5

- **Client:** Both
- **Do:** Inspect a hunter, or anyone with a ranged weapon or a wand, and count the gear slots.
- **Expect:** WoW Forever: seventeen slots, the last one Ranged, with the weapon in it. Retail: sixteen, and no Ranged slot. Neither shows a shirt or a tabard.
- **Result:**

### INSPECT-6

- **Client:** Both
- **Do:** Target a player and open their popup from the unit menu, then lose them at once (run out of range, or have them log off) while slots are still dim with dots.
- **Expect:** No Lua error. What was read stays on the card.
- **Result:**

### INSPECT-7

- **Client:** Both
- **Do:** Out of combat, target one player in range and at once another, of a different honor level or rank. Wait ten seconds and open both cards. Do it again with another addon that inspects (or the game's inspect window) in between.
- **Expect:** Each card's PvP figures and talents are that player's own, never the other's. With something else inspecting in between a card may lack PvP figures, but it never shows someone else's.
- **Result:**

### INSPECT-8

- **Client:** Both
- **Do:** Stand still in a crowded city with nameplates on, out of combat, for three minutes, targeting nobody. `/bwho diagnostics` at the start and the end. Open the cards of a few players near you.
- **Expect:** No Lua error, no stutter, no sound and no window opens. The `nearby inspects` line's `sent` grows by about one every ten seconds and `noted` never passes 8. Some of the players near you now have gear and talents.
- **Result:**

### INSPECT-9

- **Client:** Both
- **Do:** In the same crowd untick Card > *Inspect nearby players*, wait a minute and read `/bwho diagnostics` twice. Target someone. Tick it again.
- **Expect:** `sent` on the `nearby inspects` line stops growing at once. The target is still inspected. Ticked again, it goes on as more nameplates appear.
- **Result:**

### INSPECT-10

- **Client:** Both
- **Do:** With players around, start a fight and read `/bwho diagnostics` in it and after it. Then add the zone you are in to Capture > *Never record*, wait a minute with nameplates appearing, and read it again. Take the zone off the list.
- **Expect:** No nearby inspect is sent in combat, and they go on after it. None is sent in the listed zone.
- **Result:**

### INSPECT-11

- **Client:** Both
- **Do:** In a crowd, inspect a player in the game's window and keep it open for a minute: look at the gear, the PvP tab, and open their talents from it. Close it.
- **Expect:** The window keeps showing the player you picked, its gear, figures and talents never change to someone else's and never go blank, and nothing is sent while it is open. Nearby inspects go on after you close it.
- **Result:**

## /who hooks

### WHOHOOK-1

- **Client:** Both
- **Do:** On each client, with *Replace /who output* on (the default), type `/who 1-10`, then `/who` alone, then `/who n-"<a name you can see>"`.
- **Expect:** No Lua error. Each line opens Better Who; Blizzard's Who list does not open (Retail: the Social window; WoW Forever: the Looking For Group window) and no `/who` result line or "players total" line prints in chat (probes P-WHO4, P-WHO9). `/who` alone searches your zone and the levels around yours. `/bwho diagnostics` shows the people found recorded (the capture counters grow).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WHOHOOK-2

- **Client:** Both
- **Do:** On each client, untick Search > General > *Replace /who output*, then type `/who 1-10`. Tick it again afterwards.
- **Expect:** No Lua error. The `/who` goes to the game as without Better Who: its Who list opens with the results (or a small reply prints in chat), and Better Who opens beside the list (WHOHOOK-3). The results are still recorded. Then type a bare `/who`: the Who list opens with the default search (your zone and the levels around yours). With `/console taintLog 1` on, `Logs\taint.log` names no BetterWho line for either.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WHOHOOK-3

- **Client:** Both
- **Do:** On each client, with Better Who closed, open Blizzard's Who list by hand (Retail: Social > Who; WoW Forever: the Looking For Group window's Who tab) and search there; drag Better Who somewhere, close both, reopen Better Who with `/bwho show`. Then open the Who list again with Better Who already open.
- **Expect:** No Lua error. Better Who opens docked to the right of the Who list's window; the list fills with its own search, and the people it finds are recorded. After the drag Better Who reopens where it was dropped; with Better Who already open, opening the list does not move it. `/console taintLog 1` and a `/reload` leave no BetterWho line in `Logs\taint.log` (probe P-WHO9).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### WHOHOOK-4

- **Client:** Both
- **Do:** On each client, run a search in Better Who and let it finish. Turn *Replace /who output* off (Search > General), close Better Who and type `/who 1-5`. Then open Blizzard's Who list by hand and search there.
- **Expect:** After Better Who's search, the typed `/who` behaves as it does with no addon: its result lines print in chat (or Blizzard's own window opens, as the client does without Better Who); Better Who's search no longer routes it to the list (BetterWho#1). The Who list opened by hand still fills with its own search.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Popup card

### POPUP-1

- **Client:** Both
- **Do:** Shift-click in chat the name of a player you have inspected and given a note.
- **Expect:** No Lua error. A small "Better Who" window opens in the center of the screen with settings and close in its title bar. It shows the class mark and name, level, race, class, guild, tags, the four figures, gear, talents, whereabouts and the note, then **Open full card**, Whisper, Invite and More. It reads like the full card.
- **Result:**

### POPUP-2

- **Client:** Both
- **Do:** Shift-click the name of someone you have never seen who is offline (an old chat line). Then do it for an online player you have never seen.
- **Expect:** Offline: the name, "No /who result; never seen", the note and the buttons but Invite. Online: the same at first, then level, race, class and guild within a second or two without reopening.
- **Result:**

### POPUP-3

- **Client:** Both
- **Do:** Drag the popup by its title bar and close it with Escape. Shift-click a name. `/reload` and shift-click again.
- **Expect:** It opens where you dropped it both times.
- **Result:**

### POPUP-4

- **Client:** Both
- **Do:** With the popup open, shift-click a second name. Then press its settings mark.
- **Expect:** The second player takes over the same popup where it stands, one popup on screen. The settings mark opens Better Who's settings.
- **Result:**

### POPUP-5

- **Client:** Both
- **Do:** Drag the popup to the far right and bottom of the screen and close it. Make the game window much smaller (or raise the UI scale), `/reload`, and open it.
- **Expect:** It opens wholly on screen, its title bar in reach.
- **Result:**

### POPUP-6

- **Client:** Both
- **Do:** With the popup dropped somewhere odd and the Better Who window too, open General and press **Reset position**. Close and reopen both.
- **Expect:** Both go back to the center, an open popup at once.
- **Result:**

### POPUP-7

- **Client:** Both
- **Do:** In the popup type a note and press Enter. Change it and press Escape. Change it again and shift-click another name. Go back to the first player.
- **Expect:** Enter saves and Escape puts the saved note back. The last change was saved on the first player, not on the second.
- **Result:**

### POPUP-8

- **Client:** Both
- **Do:** Out of combat, right-click a player in range > Better Who, someone whose last inspect is old or missing. Read Gear's age. Then open the popup of the same player when they are far away.
- **Expect:** In range: Gear is read again within a few seconds and says it was just inspected. Far away: the last known gear with its age, and no error.
- **Result:**

## Popup hooks

### HOOKS-1

- **Client:** Both
- **Do:** On each client, with the chat edit box closed, shift-click a player's name in chat (someone you have seen, then someone offline you have never seen). Then open the edit box (press Enter) and shift-click a name again.
- **Expect:** No Lua error. With the edit box closed each click opens the popup card, and only the game's own `/who` for that name is sent (one "1 player total" at most, never two; probe P-SHIFT). For an online player, `/bwho diagnostics` afterwards shows the capture count up by one whether the reply printed in chat or filled the Who list (try once with Blizzard's Who list closed since login, once after opening and closing it). With the edit box open the name goes into the edit box and Better Who stays shut.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### HOOKS-2

- **Client:** Both
- **Do:** On each client, right-click: a player's name in chat, a guild member's name in guild chat, your target (a player in range), a party member's frame, a raid member's frame, an enemy player, an NPC target and your own frame.
- **Expect:** No Lua error. Every menu on another player ends with a divider and a **Better Who** entry that opens the popup card; on an inspectable unit `/bwho diagnostics` then shows the inspect counters grow. The NPC's menu and your own carry no entry (probe P-MENU2).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### HOOKS-3

- **Client:** Both
- **Do:** On Retail, list a group in the Group Finder and wait for applicants; hover, then click the magnifier beside an applicant's name. On WoW Forever, open the group finder's applicant list if it has one.
- **Expect:** No Lua error. Retail: each applicant member shows the magnifier, its tooltip says "Look up in Better Who", and a click opens the popup card for that member. WoW Forever: no button (owner).
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### HOOKS-4

- **Client:** Both
- **Do:** On each client, untick the four rows of Hooks > Popup card (on WoW Forever there are three), then repeat HOOKS-1..3. Tick them again afterwards. Finally `/console taintLog 1`, `/reload`, use each hook once, open and close the Group Finder and a few unit menus, and read `Logs\taint.log`.
- **Expect:** No Lua error. With the switches off, shift-click behaves as without Better Who, the menus carry no entry and the applicant rows no button. With them back on, the taint log names no BetterWho line.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Tooltips

### TIP-1

- **Client:** Both
- **Do:** Hover the title bar's marks, the four tabs, and every button and column head of the Search tab, the start page's headings and Run buttons included.
- **Expect:** Each answers with a tooltip that says what it does, never covering it or running off the screen: beside the window for a column head, above the control for the rest.
- **Result:**

### TIP-2

- **Client:** Both
- **Do:** Hover every control of the History and Insights bars and History's column heads.
- **Expect:** Each has a tooltip, a column head's beside the window. The menu buttons' tooltips carry their full words when the button cuts them.
- **Result:**

### TIP-3

- **Client:** Both
- **Do:** Hover every control on the Guilds tab, a guild's detail, and the recruiting view.
- **Expect:** Each has a tooltip, the detail's lines (Levels, Usually in, Online most, Grew) included.
- **Result:**

### TIP-4

- **Client:** Both
- **Do:** Hover everything on a full card and on the popup: tags, figures, gear, Whereabouts, the note, the buttons.
- **Expect:** Each has a tooltip. A tag's says where it comes from, a figure's what it counts, a cut line's shows it whole.
- **Result:**

### TIP-5

- **Client:** Both
- **Do:** Hover every field and button of the Build window, then the Search bar's grayed Save with the box empty and nothing searched.
- **Expect:** Each has a tooltip, the grayed Save too.
- **Result:**

## Diagnostics

### DIAG-1

- **Client:** Both
- **Do:** `/bwho diagnostics`.
- **Expect:** The debug console opens on the report: identity, settings, state, integrations, skin, rejected; no section says it raised.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

### DIAG-2

- **Client:** Both
- **Do:** `/bwho perf`, start a capture, `/bwho show`, `/bwho perf finish`.
- **Expect:** During the capture `/bwho show` answers "Not available during a performance capture."; the report lists `windowRender` once the window is opened outside it.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).

## Degraded

### DEGRADED-1

- **Client:** Both
- **Do:** Rename `libs/LibKa0s` and log in.
- **Expect:** One chat line says LibKa0s did not load; `/bwho show` still opens a plain window; `/bwho enable` and `/bwho disable` still answer. Put the folder back.
- **Result:** 2026-12-25, Retail 120107 + Forever 16001: passed (owner ruling).
