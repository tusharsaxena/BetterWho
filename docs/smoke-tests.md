# Smoke tests — Ka0s Better Who

The in-client checks the headless suite cannot make, run on **WoW Forever**, the one client the
addon ships on. Run them after a clean `/reload`, with debug logging off unless a check says to turn it on.
Record each result on its check's `Result:` line, the outcome first: `pass (owner, YYYY-MM-DD)`, `failed` with what you saw,
or `ruled passed (owner, YYYY-MM-DD)` for the owner's ruling without a run. An agent marks one passed only on the owner's word. A check's `Client:` line names where it runs: **WoW Forever**, but for INSTALL-1. Until 2026-12-27 the addon ran on Retail too, and
older results name both.
A check whose steps change loses its result. IDs are stable: a new check takes the next free number in its
theme, and a retired number is never reused.

## Index

| ID range | Theme | Client | What it covers |
|---|---|---|---|
| INSTALL-1..6 | Install | WoW Forever | Not listed on Retail, a load on WoW Forever, the first-run skin picker, the upgrade of an older history |
| SLASH-1..3 | Slash | WoW Forever | `/bw`, `/bwho`, `/betterwho` and the `/bw` claim beside BigWigs |
| WINDOW-1..20 | Window | WoW Forever | Toggle, position, size, lock, fold, the two key bindings, the tabs and the two panes, docked beside the Who list, a screen smaller than its least size, how the windows stack, a tab left while it reads |
| WAYS-1..3 | Ways in | WoW Forever | Every way into Better Who opens it |
| SEARCH-1..23 | Who tab | WoW Forever | A search, past the 50 cap with Continue and Stop, the filters, the sort and grouping, the start page, recent searches and their buttons, Clear, Seen and Info, the narrow bar, a drag on the start page, your stars in a row's tooltip, the countdown on Continue, a search that is not complete, your own guild from the guild list |
| BUILD-1..9 | Build window | WoW Forever | The form and the text it sends, the keys, the suggestions, My level, Save, the layers, a search deleted under it, the words that fill themselves in |
| CARD-1..75 | Character card | WoW Forever | The card's sections, the note and the tags, the actions, a never-seen player, gear slot states, a folded window, the Forget question and test mode, the talents on each client, the PvP figures, a title too long for the header, figures from an older inspect, Pop out, the windows behind See all and See talents, the stars, the figure boxes, the professions, Rescan, the bars beside their icons, the section lines, the statistics window's new figures and its size, the bosses beside their kills, the header that stays, See gear, See talents in the game's own window, what was not scanned and what is empty, the bar with Rescan, an alchemist's First Aid |
| HIST-1..21 | Search tab | WoW Forever | One row a player, the filters, grouping and the fold, Save / Reset / Clear, the row menu, Export, cut cells, class colors, the outline, the letter menus, an old saved view, the wide columns, Seen and Info, the picked row, the Rating column and filter (Insights' too), Today on a day the clocks change |
| INS-1..15 | Insights tab | WoW Forever | The tiles, the sections and the heatmap, the filter bar, Save / Reset / Clear, Export, wide and narrow, the heatmap's colors, the tile captions, the group, talent and new-player sections, the look of the tiles |
| GLD-1..11 | Guilds tab | WoW Forever | The guild list, a guild's detail, /who all of, the recruiting view, Whisper and Guild invite, the reads in steps, nothing picked, the class mix, Grouped and Usual zone, your own guild's /who all of, the arrows on two buttons |
| SAVED-1..22 | Saved searches | WoW Forever | Save, a run, what changed since the last run, Edit and Delete, the login reminder and the pin, a partial run, a stopped run, several terms, test mode, a short window, a pin and the rows' buttons on WoW Forever, a run that waits through test mode, the five default searches, a search on another character, no guild, ten rows |
| LAUNCH-1..2 | Launcher | WoW Forever | The minimap button and its menu |
| PANEL-1..8 | Panel | WoW Forever | The landing page, General, the Minimap button row, Reset all settings, Tool window scale, the default a composed row's tooltip says, the windows Tool window scale's tooltip names, Master scale and opacity on what is open |
| SETTINGS-1..41 | Feature pages | WoW Forever | Capture, Who, Card, Party Summary, Tooltip, Recruit and Data: each row applied at once, the zone list, the Capture page's Defaults, a shorter retention, Purge history…, the readout, the Data page's Defaults, nameplates in capital cities and their clean-up, the statistics switch, the party summary's rows and the Tooltip page's, the retention question answered, repeated, in combat and across a reload |
| TEST-1..26 | Test mode | WoW Forever | Test mode, its end in combat, the sample world, actions on sample players, capture underneath, what that capture recorded, a note being typed as it ends, the search box and the filters after it, the strip on the full card and the windows over the cards, the sample party summary and stars, a fight that ends it over a large history, an export of samples, sample players not seen for a month, tags of every tone and a long note |
| SIM-1..12 | Simulator | WoW Forever | The simulator's panel, the Sim mode row, the six scenarios, the refusals, a forgotten player, a stop on the start page, a taken name and the other faction |
| STATE-1..4 | State | WoW Forever | Disable and enable, its windows and reads stopped with it |
| COMBAT-1..7 | Combat | WoW Forever | The panel in combat, a large history opened, read and used in a fight, a small history that a fight does not hold |
| PROFILE-1..1 | Profile | WoW Forever | A profile switch |
| CAPTURE-1..10 | Capture | WoW Forever | Sightings from units and the group, secret values in an instance, a title and a guild rank with no inspect, what still counts in a capital city, what a zone never recorded keeps, players of the other faction, the history clean-up waiting out a fight |
| GROUPS-1..7 | Groups | WoW Forever | Groups with you: entries opened and closed, where each happened; contacts: whispers, invites, trades, duels, someone met by a whisper, secret names; the old loot gone |
| PARTY-1..34 | Party summary | WoW Forever | When it opens and when it does not, its rows, the notice, its place, `/bwho party`, the role tags, what is typed and not saved |
| INSPECT-1..35 | Inspect | WoW Forever | The inspect cache: automatic inspects of the target and the group, combat, Blizzard's inspect window, items that load late, empty slots, the ranged slot, two in a row, the nearby inspects and what stops them, the statistics read behind an inspect, the boss kills, members too far away, a ready check, a boss, a trade, a duel and a new level |
| WHOHOOK-1..5 | /who hooks | WoW Forever | A typed `/who` in Better Who, *Replace /who output* off, Better Who beside the Who list opened by hand, the chat filter gone with the addon |
| POPUP-1..20 | Full card | WoW Forever | A known player's full card, a stranger's, its place (center each time, in front, Reset position), the note, the inspect it asks for, one taller than the screen, its stars, its two columns, its way to the Search tab, a drag while it widens, the place each block keeps, every block in its place before an inspect, the header that stays |
| HOOKS-1..9 | Popup hooks | WoW Forever | Shift-click a name in chat, the Better Who menu entry, the switches off and the taint log, a real player opened in test mode or a simulation, the card opened by another addon |
| TIP-1..13 | Tooltips | WoW Forever | Every control of the window, the cards, the Build window and the party summary answers a hover, and how a tooltip reads |
| UNITTIP-1..26 | Unit tooltip | WoW Forever | What the game's tooltip adds about a player, new or known, lines that come while it is up, a tooltip skin, the key, Shift, combat, each line's choice and the order, the item level's color, the header, the hook on each client |
| DIAG-1..17 | Diagnostics | WoW Forever | The report and the perf workflow, the history's load line, what the debug console says of a session |
| DEGRADED-1..1 | Degraded | WoW Forever | A library-absent install |

## Before you start

- A WoW Forever client with only Ka0s Better Who enabled, and a Retail one for INSTALL-1, on a character whose
  `BetterWhoDB` is deleted (a fresh install), unless a check says otherwise. SLASH-2 needs BigWigs.

## Install

**INSTALL-1.**

- **Client:** Retail
- **Do:** With the addon in a Retail client's AddOns folder, open its AddOns list.
- **Expect:** Ka0s Better Who is not listed, not as out of date either.
- **Result:** ruled passed (owner, 2026-12-27)

**INSTALL-2.**

- **Client:** WoW Forever
- **Do:** Load with only Ka0s Better Who enabled.
- **Expect:** No Lua error; the addon is listed as Ka0s Better Who with its logo in the AddOns list; `/bwho version` prints 2.3.0.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**INSTALL-3.**

- **Client:** WoW Forever
- **Do:** A fresh install (delete `BetterWhoDB`), log in.
- **Expect:** The skin picker opens once; closing it does not bring it back after `/reload`.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**INSTALL-4.**

- **Client:** WoW Forever
- **Do:** Upgrade a real older history. Log out, put a `BetterWho.lua` from a build before the redesign in SavedVariables (its `schemaVersion` is 3; one whose window was small and left on the Saved tab is best) and log in. `/dump BetterWhoDB.global.schemaVersion`, then `/bwho show`.
- **Expect:** No Lua error. The dump says 7. The window opens on Who with your saved searches listed, no smaller than 1280 x 740 (or as large as the screen lets it be). The Search tab still holds the old sightings.
- **Result:** ruled passed (owner, 2026-12-27)

**INSTALL-5.**

- **Client:** WoW Forever
- **Do:** Right after INSTALL-4, open the cards of two people from the old history: one the Search tab lists, and one it no longer does (a player with a note or a tag).
- **Expect:** Each card shows a *seen* figure: the first one's is the number the Search tab has under Seen, and the second one's at least 1× if you ever saw them. The gear of an old inspect shows a question mark on slots it had no item for.
- **Result:** ruled passed (owner, 2026-12-27)

**INSTALL-6.**

- **Client:** WoW Forever
- **Do:** After INSTALL-4, make the window as small as it goes with its corner grip, `/reload`, `/bwho show`.
- **Expect:** The grip stops at 1200 x 660. The window comes back at that size: the raise to 1280 x 740 happens once.
- **Result:** ruled passed (owner, 2026-12-27)

## Slash

**SLASH-1.**

- **Client:** WoW Forever
- **Do:** Without BigWigs (or any addon using `/bw`): type `/bw`, `/bwho` and `/betterwho`.
- **Expect:** Each opens the settings panel; `/bw help` lists the commands with `/bw` in the header.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**SLASH-2.**

- **Client:** WoW Forever
- **Do:** With BigWigs enabled: type `/bw`.
- **Expect:** BigWigs answers, not Better Who. `/bwho help` lists the commands with `/bwho` in the header.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**SLASH-3.**

- **Client:** WoW Forever
- **Do:** After a `/reload`, `/bwho debug on`, then `/bwho debug`, in each of the two setups above.
- **Expect:** Without BigWigs the console's `[Init]` line reads `/bw claimed`; with BigWigs it says `/bw` is taken by another addon.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

## Window

**WINDOW-1.**

- **Client:** WoW Forever
- **Do:** `/bwho show`, then `/bwho hide`, then `/bwho toggle` twice.
- **Expect:** The window opens centered, closes, opens and closes. Escape closes it.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**WINDOW-2.**

- **Client:** WoW Forever
- **Do:** Drag the title bar, `/reload`, `/bwho show`.
- **Expect:** The window opens where you left it.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**WINDOW-3.**

- **Client:** WoW Forever
- **Do:** Click the lock mark; try to drag and resize; click it again.
- **Expect:** Locked: no drag, the resize grip hidden, the closed padlock. Unlocked: both work again.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**WINDOW-4.**

- **Client:** WoW Forever
- **Do:** Click the minimize mark, then again.
- **Expect:** The window folds to its title bar and back; the fold survives `/reload`.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**WINDOW-5.**

- **Client:** WoW Forever
- **Do:** Bind Toggle Better Who window in Keybindings and press it twice.
- **Expect:** The window opens and closes.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**WINDOW-6.**

- **Client:** WoW Forever
- **Do:** `/bwho show`; click each tab in turn: Who, Guilds, Search, Insights.
- **Expect:** Four tabs under the title bar in that order, no line under them. The clicked tab is marked and shows its own page. With nothing picked, the right pane is one centered line telling you what to pick; Insights has no right pane.
- **Result:** ruled passed (owner, 2026-12-27)

**WINDOW-7.**

- **Client:** WoW Forever
- **Do:** Click the Search tab, close the window, `/reload`, `/bwho show`; then type `/who` with any name.
- **Expect:** The window reopens on the Search tab; the typed `/who` switches it to Who.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**WINDOW-8.**

- **Client:** WoW Forever
- **Do:** On the Who tab drag the resize grip to make the window as narrow as it goes, then wide again, in both skins you use; fold and expand it. Then set *Master scale* as high as it goes, look again, and set it back.
- **Expect:** The window stops at 1200 wide, the list on the left and the card pane on the right with a rule between them. At the high scale the card pane narrows a little before the list does and never overlaps it. The fold hides the tabs and both panes, and the expand brings them back.
- **Result:** ruled passed (owner, 2026-12-27)

**WINDOW-9.**

- **Client:** WoW Forever
- **Do:** In test mode, click a player on Who, then click the Who tab again. Pick a guild on Guilds, go to Search, come back. Pick a player on the Search tab, then click Guilds.
- **Expect:** Each tab click clears the right pane to its pick line. No card, guild or saved search is left over from the tab before.
- **Result:** ruled passed (owner, 2026-12-27)

**WINDOW-10.**

- **Client:** WoW Forever
- **Do:** On a fresh profile (Profiles > new), `/bwho show` on a screen larger than that. Then set *Master scale* to 1.5 and reopen it.
- **Expect:** It opens at 1200 x 660, centered. At the larger scale it is still wholly on screen, cut to fit if it has to be.
- **Result:** ruled passed (owner, 2026-12-27)

**WINDOW-11.**

- **Client:** WoW Forever
- **Do:** With Better Who closed, open Blizzard's Who list by hand (the Looking For Group window's Who tab), once where 1200 of width is free on its right and once on a small screen or at a high *Master scale* where it is not. Close both each time, then `/bwho show`.
- **Expect:** With the room, Better Who opens beside the list, neither covers the other, and its right edge is on screen. Without it, Better Who opens at its own place at its usual width, wholly on screen. Opened alone afterwards it is where and as wide as before.
- **Result:** ruled passed (owner, 2026-12-27)

**WINDOW-12.**

- **Client:** WoW Forever
- **Do:** With Better Who docked beside the Who list, drag only its bottom edge taller by the corner grip, close both and `/bwho show`.
- **Expect:** The new height is kept, and the width is the usual one, not the docked one.
- **Result:** ruled passed (owner, 2026-12-27)

**WINDOW-13.**

- **Client:** WoW Forever
- **Do:** On a screen (or at a *Master scale*) with less room than 1200 x 660, open the window and pull its corner grip a little.
- **Expect:** The window fits the screen. The first pull moves it by as much as you pulled, with no jump to a larger size.
- **Result:** ruled passed (owner, 2026-12-27)

**WINDOW-14.**

- **Client:** WoW Forever
- **Do:** Fold and expand the window where it was dropped, then again docked beside the Who list.
- **Expect:** It folds to its title bar and comes back at the same size and place both times.
- **Result:** ruled passed (owner, 2026-12-27)

**WINDOW-15.**

- **Client:** WoW Forever
- **Do:** In General > Keybindings (or the game's own Keybindings) bind *Look up your target*. Press it with another player targeted, with a creature targeted, with nothing targeted, and in combat with a player targeted. Then `/bwho disable` and press it again.
- **Expect:** It has no key at first. On a player the full card opens and their gear follows a moment later, in combat only after the fight. With no player targeted one chat line says to target another player first. Disabled, one line says so. No Lua error.
- **Result:** ruled passed (owner, 2026-12-27)

**WINDOW-16.**

- **Client:** WoW Forever
- **Do:** Open the Better Who window, pop a player's card out, and from the popup open See gear, then Statistics, Interactions and Whereabouts, and in a fight or in test mode See talents. Open `/bwho party` after a group. Drag each over the others.
- **Expect:** The full card is over the Better Who window and the party summary, each of the five windows is over the full card, and in the talents window every talent icon and its rank is drawn over its tree's panel.
- **Result:** ruled passed (owner, 2026-12-27)

**WINDOW-17.**

- **Client:** WoW Forever
- **Do:** With a large history, open Search and switch to Who before the rows show, then come back. Do it again with Alt-Z, and with closing and reopening the window. Then open the Search tab in a fight, switch to Who, end the fight and come back.
- **Expect:** Each time the read goes on and the rows show. The tab never stays on "Reading your sightings...".
- **Result:** ruled passed (owner, 2026-12-27)

**WINDOW-18.**

- **Client:** WoW Forever
- **Do:** With a large history, /reload and open Search, Insights and Guilds in turn, then click No guild and a very big guild. Repeat with the window at its smallest size.
- **Expect:** "Reading your sightings..." shows near the top of the list, the figures or the right pane, wrapped inside it, and goes when the rows show. It never overlaps rows or the "Pick a guild" words.
- **Result:** ruled passed (owner, 2026-12-27)

**WINDOW-19.**

- **Client:** WoW Forever
- **Do:** Target yourself and press *Look up your target*. Close the card, use Forget player on yourself and press it again. Press it once more in a fight.
- **Expect:** Your own card opens each time, with no chat line. After Forget player your gear and talents are back on it a moment later. In the fight the card opens and the new read waits for its end.
- **Result:** pass (the owner's word, 2027-01-01)

**WINDOW-20.**

- **Client:** WoW Forever
- **Do:** `/bwho show` and read the four tabs. Open a player's full card from a guild and press the button beside Whisper that opens the window. Open the settings and read the pages.
- **Expect:** The tabs are Who, Guilds, Search and Insights: the `/who` search is on Who, and everyone you have seen on Search. The card's button says *Open in Search* and opens that player there. The settings page between Capture and Card is Who. The tab you left the window on is the one it opens on.
- **Result:** pass (the owner's word, 2027-01-02)

## Ways in

**WAYS-1.**

- **Client:** WoW Forever
- **Do:** On each client, with the window closed each time, open Better Who by: `/bwho show`, `/betterwho show`, `/bw show` (only without BigWigs), the key binding, the minimap button's menu (Show window), a typed `/who 60`, and Blizzard's Who list opened by hand.
- **Expect:** No Lua error. Each one opens the same window: the slash verbs and the binding on the tab you left, a typed `/who` on the Who tab with the search running, the Who list with Better Who docked beside it where the screen has the room. Left-clicking the minimap button opens the settings instead. `/bwho` alone opens the settings.
- **Result:** ruled passed (owner, 2026-12-27)

**WAYS-2.**

- **Client:** WoW Forever
- **Do:** Open the full card each way: shift-click a name in chat, right-click a chat name, right-click your target's frame. In the last one press **Open in Search**.
- **Expect:** No Lua error. Every way in opens the same full card for that player. Open in Search closes it and shows that player's card on the Search tab.
- **Result:** ruled passed (owner, 2026-12-27)

**WAYS-3.**

- **Client:** WoW Forever
- **Do:** Click a saved search's login reminder link in chat. Then press a guild's **/who all of**. Then click the most seen tile on Insights.
- **Expect:** The link and **/who all of** each open the Who tab with that search running and its text in the box. The tile opens that player's card, on the Search tab.
- **Result:** ruled passed (owner, 2026-12-27)

## Who tab

**SEARCH-1.**

- **Client:** WoW Forever
- **Do:** Who tab: type a zone you are in (for example `z-"Orgrimmar"`) and press Enter. Click a row.
- **Expect:** The list fills with Name, Lvl, Race, Class (names and classes in class colors), Guild, Zone, Seen and Info. The footer reads "N people found"; nothing prints in chat. The row's click puts that person in the right pane.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-2.**

- **Client:** WoW Forever
- **Do:** Search something that matches more than 50 people (`1-60`). Go on with Continue, then with Enter in the box, then with the Search button.
- **Expect:** While a reply is awaited the line reads "Searching 1 of 3 · 50 found"; once it lands, "50 found so far · more to find". Each of the three sends the next part once Continue has counted down. A part that cannot be split says "50+ (could not split further)".
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-3.**

- **Client:** WoW Forever
- **Do:** After a search, open Filter and pick a level band, a class, a race, a zone, a guild and then
  No guild; then Clear filters.
- **Expect:** Each pick narrows the list at once and sends no `/who`; the footer reads "n of N people
  shown"; each submenu offers only what the results hold; No guild and a guild replace each other;
  Clear filters brings everyone back.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**SEARCH-4.**

- **Client:** WoW Forever
- **Do:** Click each column header twice; pick Group by: Guild, Zone and Class; `/reload` and reopen.
- **Expect:** The sorted column shows an up or down arrow and turns round on the second click, ties in name order and blanks last. Seen starts with the most seen and Info with the newest inspect. Each group is headed with its name and count, the guildless last; the sort and the grouping survive the reload.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-5.**

- **Client:** WoW Forever
- **Do:** During a search past the 50 cap, watch the buttons on the progress line and hover each, then press **Stop** half way. Do it in each skin you use, EllesmereUI's too if you have it.
- **Expect:** Continue is a see-through green and Stop a see-through red, each with a colored edge, stronger under the mouse, the label readable, "Continue in 5 s" too. Continue shows only while a part is next, Stop while the search runs. After Stop the line says the search is not complete and which levels are missing, both are gone, and the people found stay.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-6.**

- **Client:** WoW Forever
- **Do:** `/reload`, `/bwho show`, Who tab. Run a search, then clear the box and press Enter. Run another, then click the box's clear mark.
- **Expect:** The start page shows first: Saved searches over Recent, each under a colored band with its count, with the same columns and rows. With none saved or none recent, that part has a line of its own. A search replaces the page with its results; Enter on an empty box and the clear mark each bring it back, with the right pane cleared.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-7.**

- **Client:** WoW Forever
- **Do:** Run three different searches, one of them twice, and one as a typed `/who`. Clear the box. Press **Run** on the oldest one under Recent.
- **Expect:** Recent lists each search once, in words, newest first, with how long ago and how many it found (with a + when you stopped it). Run starts it at once, writes its text into the box and moves it to the top.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-8.**

- **Client:** WoW Forever
- **Do:** On the Who tab set *Master scale* as high as it goes, so the window is cut to the screen (or use a small screen). Set it back.
- **Expect:** Cut narrow, the box and Search keep the first row and the other buttons sit on a second one; nothing overlaps or is cut. At the usual size they are all on one row.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-9.**

- **Client:** WoW Forever
- **Do:** Start a search past the 50 cap and, while it runs, clear the box and press Enter; then press Stop and Enter again.
- **Expect:** While it runs the results stay on show. After Stop, Enter goes to the start page.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-10.**

- **Client:** WoW Forever
- **Do:** On the start page, with several saved and recent searches, drag the resize grip about for a few seconds, wider, narrower, taller and shorter, then let go.
- **Expect:** Both tables follow the drag without a stutter, their headers and cells in line. After the release every row is there and the recent list is still under the saved one.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-11.**

- **Client:** WoW Forever
- **Do:** Search a zone with long and short names in it, then one with only short names.
- **Expect:** The Name column is as wide as the longest name on the list and no wider; Guild and Zone take the rest. Nothing overlaps.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-12.**

- **Client:** WoW Forever
- **Do:** Search for people you have never met. Run the same search again. Inspect one of them and look at the list again; hover their row.
- **Expect:** The first time Seen says *new* in green for them and the footer's right side reads "N new to you". The second time they show 1× or more. The inspected one has an eye under Info, and the tooltip says when and what is known.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-13.**

- **Client:** WoW Forever
- **Do:** After a search open Filter: pick a Times seen, then Inspected and Not inspected, then Clear filters.
- **Expect:** Each narrows the list at once and sends no `/who`. *New to you* leaves only the rows that say *new*.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-14.**

- **Client:** WoW Forever
- **Do:** Start a search past the 50 cap and press **Clear** while Continue is offered. Start another and press **Clear** while it still waits for the reply.
- **Expect:** Each time the search stops, the box is empty, the filters are gone and the start page shows, the stopped search first under Recent. The late reply brings no results back. With nothing left to clear the button is grayed.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-15.**

- **Client:** WoW Forever
- **Do:** On the start page, under Recent: press **Save** on a row, then its remove mark. Press **Clear all**, answer No, then again and Yes.
- **Expect:** Save opens the Build window with the search filled in, asking for a name. The mark takes that one row away at once. Clear all asks; No keeps the list and Yes empties it. The saved searches stay.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-16.**

- **Client:** WoW Forever
- **Do:** Rate a player who comes up in a search, then hover their row. Rate someone with no guild and hover their row in Guilds > No guild.
- **Expect:** Each tooltip has a line "Your rating" with as many stars as you gave.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-17.**

- **Client:** WoW Forever
- **Do:** Search something with more than 50 people. Watch the button after the reply, press it and Enter while it counts, then press it at 0.
- **Expect:** "Continue in 5 s" counts down once a second, grayed; pressing it or Enter sends nothing. At 0 it turns green and reads Continue, and by itself it sends nothing. The press is answered. No `ADDON_ACTION_BLOCKED` error.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-18.**

- **Client:** WoW Forever
- **Do:** Run a small search, and within 2 seconds search something else. Then do the same with a typed `/who`.
- **Expect:** The second search shows as "Ready to search" with Continue counting down, and its text in the box. Continue at 0 sends it and it is answered.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-19.**

- **Client:** WoW Forever
- **Do:** Search another large guild, for example `g-"<guild>"`, to the end. Do it again and press **Stop** after the second part.
- **Expect:** The first cut falls where the people are, not at the middle level, and a full level is split by race. The finished search says nothing about missing parts. The stopped one says "Not complete", how many it found and which levels are missing, and hovering the line shows it whole.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-20.**

- **Client:** WoW Forever
- **Do:** Start a search that needs Continue. While it counts down switch to Search and back, then press **Clear**; start another and shut the window with it counting, then open it again.
- **Expect:** The figure is right each time you come back. After Clear the start page shows and nothing counts. No Lua error.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-21.**

- **Client:** WoW Forever
- **Do:** In a guild, search it by its full name: `g-"<your guild>"`. Then the same with levels, for example `g-"<your guild>" 60`. Compare with the guild window.
- **Expect:** "n found · everyone online in your guild" within a moment, with no Continue, also past 50. The names, levels and zones match the guild window, and Race is filled for players you have seen. With levels only those show. Your guild window still shows or hides offline members as before. Each player has a new sighting on the Search tab.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-22.**

- **Client:** WoW Forever
- **Do:** Search part of your guild's name. Then `g-"<your guild>" z-"<a zone>"`.
- **Expect:** Each is a normal `/who`: no line about your guild.
- **Result:** ruled passed (owner, 2026-12-27)

**SEARCH-23.**

- **Client:** WoW Forever
- **Do:** In combat in a dungeon or raid, search your own guild by its full name.
- **Expect:** Either the members show, or after the reply timeout the line says your guild's list did not come and the button offers **Use /who**, which works. No Lua error.
- **Result:** ruled passed (owner, 2026-12-27)

## Build window

**BUILD-1.**

- **Client:** WoW Forever
- **Do:** On the Who tab press **Build…**. Fill in a guild, a class, a race and levels, watching *This sends*. Press **Search**.
- **Expect:** The window opens over a dimmed body, titled "Better Who · Build a search", with the close mark alone in its title bar. *This sends* rewrites itself on every key. Search closes it, the text is in the box and the search runs. No `ADDON_ACTION_BLOCKED` error.
- **Result:** ruled passed (owner, 2026-12-27)

**BUILD-2.**

- **Client:** WoW Forever
- **Do:** In the Build window press Tab through every box, then Shift-Tab back. Type a level and press Enter.
- **Expect:** Tab goes Name, Guild, Zone, the two levels, Other words, and round again; Shift-Tab the other way. Enter searches, as the button does.
- **Result:** ruled passed (owner, 2026-12-27)

**BUILD-3.**

- **Client:** WoW Forever
- **Do:** Open **Build…** and press Escape. Open it again, click into a box and press Escape. Then press Escape once more.
- **Expect:** Each Escape closes the Build window alone and leaves the Better Who window open. The last one closes the Better Who window.
- **Result:** ruled passed (owner, 2026-12-27)

**BUILD-4.**

- **Client:** WoW Forever
- **Do:** In Guild type two letters of a guild you have seen. Pick one with the arrow keys and Enter. In Zone type part of a zone and press Tab without an arrow key.
- **Expect:** Names you have seen are suggested under the box, those starting with your letters first. Enter on a marked one fills it in and does not search. Tab keeps what you typed.
- **Result:** ruled passed (owner, 2026-12-27)

**BUILD-5.**

- **Client:** WoW Forever
- **Do:** Press **My level** on a character under the cap, and on one at the cap. Then press **Clear**.
- **Expect:** The boxes take five levels either side of yours, never under 1 nor over the cap. Clear empties every field and the pickers read Any class and Any race.
- **Result:** ruled passed (owner, 2026-12-27)

**BUILD-6.**

- **Client:** WoW Forever
- **Do:** Fill in a guild, press **Save…**, change the suggested name and press **Save**.
- **Expect:** The first press adds a *Save as* box holding the search in words, and Save becomes the primary button. The second closes the window; the search is on the start page and its detail is in the right pane.
- **Result:** ruled passed (owner, 2026-12-27)

**BUILD-7.**

- **Client:** WoW Forever
- **Do:** With the Build window open, drag the Better Who window, open the Class menu, then click a tab. Open it again and fold the window with the minimize mark.
- **Expect:** The Build window moves with the window and stays above it; the menu opens above both; clicks on the dimmed body do nothing. A tab click and the fold each close it.
- **Result:** ruled passed (owner, 2026-12-27)

**BUILD-8.**

- **Client:** WoW Forever
- **Do:** Select a saved search and press **Delete**. With the question still up, press **Edit**, then answer Yes. Then type the first letters of a guild you have seen in a new Build window, pick it with Down and Enter, and wait a moment.
- **Expect:** The question stays above the Build window, and Yes closes that window with the search it was editing. The picked guild's list does not open again until you type.
- **Result:** ruled passed (owner, 2026-12-27)

**BUILD-9.**

- **Client:** WoW Forever
- **Do:** In the Build window type `$myguild$` under Guild, pick **My class** in the Class menu and type `$mylevel-3$` and `$mylevel+3$` in the two Level boxes. Then change Guild to `$myguld$`, and then Level to `abc`.
- **Expect:** The line under the form shows your own guild, class and levels, and all of what you typed fits in the Level boxes. The wrong word is said to be no word Better Who fills in, and `abc` to be no level; Search and Save are grayed while either stands.
- **Result:** ruled passed (owner, 2026-12-27)

## Character card

**CARD-1.**

- **Client:** WoW Forever
- **Do:** Open the window card of a player you have grouped with and inspected.
- **Expect:** From the top: the class mark, the name in class color, level, race and class, the guild and their rank, the stars; tags; four figures (seen, last seen, known for, item level); Gear; Talents; Professions; Statistics; PvE; PvP; Whereabouts; Interactions; Your note; the buttons. A part with nothing to show says whether it was not scanned yet or is empty; Interactions says so when there are none.
- **Result:** pass (owner, 2026-12-30)

**CARD-2.**

- **Client:** WoW Forever
- **Do:** Click the note line, type a note, press Enter; edit it again and press Escape; edit it once more, click elsewhere, then press **Save**. Press **+ tag**, pick Good, type `healer` and press Enter; add a second tag with Caution and its Save button; click a tag and pick Remove. `/reload` and reopen the card.
- **Expect:** Enter saves, Escape puts the stored note back, clicking away saves nothing and leaves the text in the box with its Save button. Each tag shows in its tone's color (green, amber); Remove takes one off. After the reload the note and the remaining tag are still there, and a search that finds the player shows a number under Seen, not *new*.
- **Result:**

**CARD-3.**

- **Client:** WoW Forever
- **Do:** On an online player's window card press Whisper, Invite and Add friend. Open **More** and try Copy name, Inspect, Ignore, and Forget player (No, then Yes on a throwaway player).
- **Expect:** Whisper opens the chat box addressed to them, unsent. Copy name opens a box with the text selected. Inspect is offered only while they are in range and refreshes Gear. Forget asks first; Yes closes the card and they are gone from the Search tab.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-4.**

- **Client:** WoW Forever
- **Do:** In test mode, on the Who tab, click *Samplefox*, the one player with *new* under Seen.
- **Expect:** No Lua error. The card is the short one: the name, "Never seen", the note and the buttons, with no figures and no gear.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-5.**

- **Client:** WoW Forever
- **Do:** `/console taintLog 1`, `/reload`, press Whisper on a card, close the chat box, enter combat and `/target` a nearby name. Read `Logs\taint.log`.
- **Expect:** The `/target` works and the log names no BetterWho line ([taint.md](taint.md)).
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-6.**

- **Client:** WoW Forever
- **Do:** Nothing: retired 2026-12-27 with the Retail client.
- **Expect:** Nothing.
- **Result:** retired (2026-12-27, with the Retail client)

**CARD-7.**

- **Client:** WoW Forever
- **Do:** In test mode open the card of the sample player tagged *Friend*, and hover the gear slots. Then open the card of someone with a very long guild name (Sample Keepers of Embers).
- **Expect:** One slot is dim with dots and says it is not loaded yet, the bare ones are dim and say they are empty, the worn ones show the real item. Long names stay inside the card.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-8.**

- **Client:** WoW Forever
- **Do:** Fold the Better Who window with the minimize mark. Open a player's full card from chat and press **Open in Search**.
- **Expect:** The window unfolds with that player's card in the right pane, drawn whole, its list and tabs back.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-9.**

- **Client:** WoW Forever
- **Do:** In test mode open a sample player's card, **More** > Forget player, and end test mode with the question still up. Then ask it for a real player and turn test mode on.
- **Expect:** The question goes away each time, and no one is forgotten.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-10.**

- **Client:** WoW Forever
- **Do:** Nothing: retired 2026-12-27 with the Retail client.
- **Expect:** Nothing.
- **Result:** retired (2026-12-27, with the Retail client)

**CARD-11.**

- **Client:** WoW Forever
- **Do:** Target a player of level 10 or more in range out of combat, wait five seconds and open their window card, then their full card. Inspect the same player in the game's window and compare.
- **Expect:** The line under the name ends with the split, like "Level 60 Orc Hunter (31/0/20)", a tree with no points as 0. Talents has the class's three trees with icon, points and bar, and no line over them. The full card has the same section. The numbers match the game's window, in its order. **Copy** is there only when the client gave a loadout string (probe P-LOADOUT).
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-12.**

- **Client:** WoW Forever
- **Do:** Open the window card of a player you have targeted in range out of combat, someone who plays PvP. Compare the PvP section with the PvP tab of the game's inspect window.
- **Expect:** The rank with its title, like "5 · Sergeant", and lifetime kills. Both: battlegrounds won / played, from the statistics; honorable kills are there once, as Lifetime kills. The figures match the game's window (probe P-PVP). The full card has the same lines.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-13.**

- **Client:** WoW Forever
- **Do:** In test mode open the cards of *Samplehunter*, *Sampleblade*, *Mockflame*, *Samplemender* and *Mockshield* in the window at its usual size, then at the highest *Master scale*, where it is cut to the screen. Hover each header.
- **Expect:** A title shows whole, before or after the name, or not at all: where it does not fit, the plain name shows. Nothing runs over the edge at either size. Samplemender has gear but no title, rank, talents, PvP or M+ tag. Each header's tooltip has the whole name with its title and the guild with its rank.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-14.**

- **Client:** WoW Forever
- **Do:** With a player in range out of combat, press Inspect on their window card and wait until PvP shows figures. A few minutes later open the game's own inspect window on them, close it and look at the card again.
- **Expect:** After the first inspect only Gear says when it was inspected. After the second Gear's time is new, and PvP says "inspected" with the first one's age on its right. Talents has no time of its own, since the game's window gave them again. Pressing Inspect once more takes PvP's time away.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-15.**

- **Client:** WoW Forever
- **Do:** In both skins open the cards of a player with a guild and one without, on the window card and the full card. Look at the class mark and the name.
- **Expect:** The mark's top edge is level with the top of the name's capital letters, in all of them.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-16.**

- **Client:** WoW Forever
- **Do:** Press the mark in the window card's top right corner.
- **Expect:** The full card opens for the same player. The full card has no such mark, and both stay in use.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-17.**

- **Client:** WoW Forever
- **Do:** Open the window card and the full card of a player you have inspected and grouped with. Compare them from top to bottom.
- **Expect:** The same sections with the same figures: one under the other in the window card, two abreast in the full card. Only the window card has **+ tag**, and only the full card has a line for Whereabouts with none known.
- **Result:** pass (owner, 2026-12-30)

**CARD-18.**

- **Client:** WoW Forever
- **Do:** On the card of someone you have grouped with and whispered, press **See all** beside Interactions. Try All, Groups, Contact and Seen; hover a line that is cut short.
- **Expect:** "Better Who · Interactions with <name>" opens over the card. Newest first, each line has the date and time, what it was, the details and where, with the sub-zone, or a dash. Groups, whispers, invites, trades and duels are under All. Seen has the sightings with how you saw them, and All has none of those. The count beside the filters follows the choice.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-19.**

- **Client:** WoW Forever
- **Do:** Inspect a player whose talents you can also see in the game's own window, and press **See talents** in a fight, which opens Better Who's own.
- **Expect:** Each tree stands beside the others with its talents where the game's window has them, rank over most ranks, the ones not taken dimmed, and each talent's own tooltip. The ranks match. All inside the window (probe P-NODES).
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-20.**

- **Client:** WoW Forever
- **Do:** With the Better Who window showing a card and a full card open beside it: press **See all** on the window's card and close the full card, then close the window. Open both again, press **See all** on the full card and close the window, then close the full card. Last, press **See gear** on the window's card and fold the window.
- **Expect:** Each window over the cards closes with the window its card is in, and stays when the other one closes. Folding the Better Who window closes the gear.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-21.**

- **Client:** WoW Forever
- **Do:** Open See talents for a player last inspected before this version. Then inspect them and look again, in a fight, so that Better Who's own window opens. Have them change talents within the same specialization, inspect them again and look once more.
- **Expect:** At first each tree has its points and one line says the talents are read at the next inspect. After the inspect the talents are there, in the open window too. After the change the new talents show, or that line, never the old ones under the new date.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-22.**

- **Client:** WoW Forever
- **Do:** On the card of an inspected player press **See all** beside Statistics.
- **Expect:** The card has total gold acquired, quests completed, total kills and creatures killed. The window has three columns. Left: Character and Professions, drawn as on the card with icon, skill and, on WoW Forever, rank and bar. Middle: Combat (the two kill counts) and PvP. Right: Dungeons and raids and the boss kills, a place's bosses together. A column with nothing is left out and the others are wider. WoW Forever: a section each for 5-player dungeons, 20-player and 40-player raids, "No kills known" in one with none, and 10-player raids only with a kill; the highest dungeon first, Upper Blackrock Spire before Lower. A long list scrolls with the wheel, and the foot says when they were inspected.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-23.**

- **Client:** WoW Forever
- **Do:** Open the Better Who window, a full card, and from the full card **See all**. Press Escape three times. Then open See gear, See all of another section, and the Build window in turn.
- **Expect:** The first Escape closes the See all window alone; the next ones close what is under it. Opening one of these windows closes the one before.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-24.**

- **Client:** WoW Forever
- **Do:** With `/console taintLog 1` on, in combat: open each of the three windows from a card, drag it, and close it by its mark and by Escape. `/reload` and open one again.
- **Expect:** No Lua error and no blocked-action error, and `Logs\taint.log` names no BetterWho line. A dragged window opens where you left it until the reload, then in the center.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-25.**

- **Client:** WoW Forever
- **Do:** Open each of the three windows and switch skins with `/bwho skin`.
- **Expect:** The open window takes the new skin at once, every line readable.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-26.**

- **Client:** WoW Forever
- **Do:** `/reload`. Without opening the Better Who window, shift-click a name in chat, press **See all** on the full card, then open the window with the minimap button. Press **See all** on the full card again, then Escape.
- **Expect:** Opening the window for the first time closes the See all window. The Escape closes the See all window alone; the full card and the Better Who window stay.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-27.**

- **Client:** WoW Forever
- **Do:** Open the window card of a player with no stars. Move the pointer along the stars under the name, then click the fourth. `/reload` and open the card again. Click the fourth star again.
- **Expect:** The stars light up under the pointer. Four turn to the accent color at once and are there after the reload. The second click clears them.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-28.**

- **Client:** WoW Forever
- **Do:** At the least window size open the cards of a player with a guild, one with none, and one with a long title.
- **Expect:** The stars sit under the last line of text, clear of the tags. The class mark's top is still level with the name's capitals.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-29.**

- **Client:** WoW Forever
- **Do:** With a rated player's card and Search open, switch skins with `/bwho skin`.
- **Expect:** The stars on the card and in the list take the new skin's accent color.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-30.**

- **Client:** WoW Forever
- **Do:** On the card of a player you have seen in several places, press **See all** beside Whereabouts. Do the same on the full card. See them once more with the window open.
- **Expect:** "Better Who · Whereabouts of <name>" lists every kept sighting, newest first: the time, the zone, the sub-zone or a dash, how you saw them, and the level where it changed. The foot says how many are kept and since when, and follows the new one. No section link has a line under it; each changes color under the mouse.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-31.**

- **Client:** WoW Forever
- **Do:** Open the card of a player inspected after a dungeon run, then the full card of the same player. Hover each row of **PvE**. Press **See all** beside Statistics. Then open the card of a low-level player with no dungeon.
- **Expect:** PvE stands between Statistics and PvP on the window card, and over PvP beside Professions on the full card. WoW Forever: 5-player, 20-player raid and 40-player raid boss kills, 0 too, for the low-level player as well; a hover gives the dungeons or raids entered and the most killed bosses, and for the raids that only The Wild King or Onyxia is counted. PvE itself has no See all; the one beside Statistics opens the statistics window. No label is cut, in the window at its least width either.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-32.**

- **Client:** WoW Forever
- **Do:** Look at the four boxes under the tags on a card and at the three of a saved search with a last run, next to a figure box of Ka0s Loot History's Farm Session. Switch through the skins.
- **Expect:** Each box has a muted label on top and a larger white figure under it, both centered, on the skin's card. Only the new players' figure is green. Label and figure do not touch, in any skin.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-33.**

- **Client:** WoW Forever
- **Do:** Open the card and the full card of an inspected player with professions, and of one with none. Hover each row. Do it once with the window at its least width.
- **Expect:** Professions has a row for each profession learned and none for the others, the two crafts first: the game's own icon with no frame around it and the name. On WoW Forever the rank stands after the name in gray, the skill reads like 135 / 300, and the bar runs under both in one piece, with no cuts. The hover says a craft they gave up may still be listed. With no profession the section is left out of the window card, and the full card says none are known.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-34.**

- **Client:** WoW Forever
- **Do:** Target a player up close, open their window card and press Rescan. Press it with nobody targeted, with them far away, and in combat.
- **Expect:** Up close, chat says they are being rescanned, and changed gear, talents and statistics show within seconds even when the last inspect was a moment ago. With nobody targeted or too far away, chat says to target them up close. In combat it says it waits for the end of the fight, and it does.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-35.**

- **Client:** WoW Forever
- **Do:** Look closely at the talents and, on WoW Forever, the professions of an inspected player on the window card, the full card and the statistics window. Switch through the skins, then set the window's scale to 80% and to 120%.
- **Expect:** The top of the capitals is level with the top of the icon and the bar's foot with the icon's foot. The bar is thin, close under the words, in one piece, and every bar is equally high.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-36.**

- **Client:** WoW Forever
- **Do:** Compare the lines under the section titles on the window card, the full card, the statistics window and a guild's detail. Drag the full card about, scroll the window card, and change the window's scale and the game's UI scale (after the UI scale, close and open the windows).
- **Expect:** Every line is exactly one screen pixel high, all the time. None is thicker than another and none disappears.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-37.**

- **Client:** WoW Forever
- **Do:** Inspect a level 60 player who plays battlegrounds, open **See all** beside Statistics and compare it with the game's own comparison of statistics with that player. Do the same with a low-level player who never entered a battleground.
- **Expect:** Under Professions stand Reputation (Exalted, Revered or higher, Honored or higher, each with a bar, "20 factions met" on its heading line, and one line for Alliance or Horde factions at Exalted, the player's own side), Gear (epic items worn, acquired and looted, legendary items acquired) and Collection (mounts, vanity pets). Under PvP stand Duels and Battlegrounds: all of them, Warsong Gulch, Arathi Basin, Alterac Valley and Darkspear Islands, each with won, lost and the percentage, a green bar for the share won, and a smaller line for flags, bases or towers. Every figure is the game's. The low-level player has every battleground with 0 won and 0 lost, an empty bar and no percentage. No label is cut and nothing overlaps. Neither card shows any of these new figures.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-38.**

- **Client:** WoW Forever
- **Do:** Open the statistics window at the default *Master scale*, then with *Master scale* as high as it goes, then on a small screen (or a small game window). Scroll with the wheel and drag it. In test mode open it for several sample players, and switch the skin with it open.
- **Expect:** The window is always whole on the screen, drawn smaller where it would not fit, and the wheel reaches its last line. Among the sample players on WoW Forever one has figures that read "not known", and some have never played Darkspear Islands. The bars and gray words take the new skin's colors at once.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-39.**

- **Client:** WoW Forever
- **Do:** Open the statistics window, the window card and the full card of someone with boss kills and battlegrounds.
- **Expect:** In the window each heading of boss kills reads like "21 bosses · 57 kills", numbers white and words gray, with nothing on one with no kill. On both cards a boss kill line reads like "57 · 21 bosses", a 0 alone. The bars of duels and battlegrounds have the color of the professions' and reputation's bars, in every skin.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-40.**

- **Client:** WoW Forever
- **Do:** In a short Better Who window open the card of a player with a lot on it, and scroll it with the wheel, once with the mouse over the colored header.
- **Expect:** The header with the name, the guild, the stars and Pop out stands still and the rest scrolls under it, cut cleanly at its edge, with the bar on the right starting below it. Nothing shows through the header.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-41.**

- **Client:** WoW Forever
- **Do:** Press **See gear** on the card of an inspected player who is not near, on both cards. Then on one who is your target, and clear the target with the window open. Hover some items, the header's figures and the picture. Hide the game's interface (Alt-Z) and show it again.
- **Expect:** Under a header with their name in the class color and the item level, what is missing and the age, every slot has its place with its item's name in its quality's color, its level and its enchant or "Not enchanted", nothing over anything else; an item not loaded yet fills in after a moment. Away: your own character in their items alone, none of yours, with "Shown on your character" under it. Near: the player as they look, who stays on the picture once the target is cleared. Each item has the game's tooltip. The picture is still there after Alt-Z (probe P-MODEL).
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-42.**

- **Client:** WoW Forever
- **Do:** With `/console taintLog 1`, open and close **See gear** in a fight, with an action bar in use, then fight on.
- **Expect:** The window opens and closes, no "action blocked" message shows, the action bars work, and `Logs\taint.log` names no BetterWho line for them.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-43.**

- **Client:** WoW Forever
- **Do:** With `/console taintLog 1` and after a `/reload`, inspect a player, let them go, and click **See talents** on their card. Close the game's window, then fight for a while with every action bar in use. Do it again from the full card.
- **Expect:** The game's talent window opens in front of the card with that player's build. In the fight no "action blocked" message shows and every action bar button works (probe P-TALENTLINK).
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-44.**

- **Client:** WoW Forever
- **Do:** With a card open whose **See talents** opens the game's window, look at the link and hover it, scroll the card until it is half under the header, and shift-click it with a chat box open. Then start a fight, press it, and end the fight.
- **Expect:** It has the color, the place and the hover of **See gear**, and a tooltip that names the game's window, never an error or an empty box. It is cut with the card and cannot be clicked where it is hidden. Shift puts a link in the chat box. In the fight it opens Better Who's own window, and after the fight the game's again.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-45.**

- **Client:** WoW Forever
- **Do:** Turn test mode on and go through the sample people on the window card and on the full card. Hover the item level.
- **Expect:** The item level has a color from gray over white, green, yellow and orange to red, and "+4 over you", "4 under you" or "same as you" under it, with the other figures level beside it. The tooltip says how many you inspected at that level and how many of them are lower. With your own item level not known the boxes are as low as before.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-46.**

- **Client:** WoW Forever
- **Do:** In test mode look at the gear of several sample people on both cards, in the lightest and the darkest skin. Hover the heading, a marked slot and a marked item.
- **Expect:** An empty slot has a red dashed edge, even on all four sides; an item that could be enchanted and is not has a round orange dot with a dark rim at its bottom right, never a square. The heading reads like "1 empty · 3 not enchanted" in orange beside See gear, and fits the narrow card. Its tooltip names the slots and when they were inspected. See gear names the same slots.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-47.**

- **Client:** WoW Forever
- **Do:** Inspect players under the level cap (60 on WoW Forever) and at it, one with a two-handed weapon, one with all their gear enchanted.
- **Expect:** Under the cap no item has a dot. The empty off hand beside a two-handed weapon has no red edge. The one with everything has the heading as before, "inspected 1 min ago". The dots match the items' own tooltips. The tooltip of an item with a dot ends on "Not enchanted", and still does on the first hover of an item the game had to load.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-48.**

- **Client:** WoW Forever
- **Do:** Open the cards of a player whose guild you met others of, of one who changed guild since you first met, and of one who left theirs.
- **Expect:** After the guild stands "12 members met", muted. Under Guilds stands the present guild, or "No guild", and under it "left Sample Marauders 5 d ago", muted; the tooltip has every guild. A long guild name is cut and the header's tooltip has all of it.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-49.**

- **Client:** WoW Forever
- **Do:** With a card open enter a dungeon whose bosses the game counts (the Deadmines) with someone inspected, then leave it. Do it once with the full card open.
- **Expect:** Inside, PvE starts with a line like "The Deadmines, this dungeon" and "5 of 8 bosses"; outside it is gone, both without opening the card again. Nothing else on the card moves out of its place and no error shows.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-50.**

- **Client:** WoW Forever
- **Do:** Open the cards of someone you have known for days, grouped with and whispered, and of someone met a minute ago.
- **Expect:** Over the interactions stands one line like "Known for 12 d · grouped 2× · whispered"; for the new one there is none and no empty room for it.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-51.**

- **Client:** WoW Forever
- **Do:** After a `/reload` open the card of an inspected player at once and watch the item level.
- **Expect:** It is white for a moment and takes its color by itself, without a flicker of the rest.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-52.**

- **Client:** WoW Forever
- **Do:** Open the card of a player nothing keeps, press More and pick Always keep. Hover the lock beside the stars. Give them stars and hover it again. Then pick Always keep once more and take the stars off.
- **Expect:** A small lock shows beside the stars as soon as one thing keeps them, in the skin's color and level with the stars. Its tooltip says "Kept: marked Always keep", then a list with "rated" first. The menu row is ticked while the mark is on. With nothing left the lock goes.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-53.**

- **Client:** WoW Forever
- **Do:** In the Search tab right-click a player, pick Always keep, and right-click again. Open their full card.
- **Expect:** The row stands above Forget player and is ticked the second time. The full card has the lock too.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-54.**

- **Client:** WoW Forever
- **Do:** With `/console taintLog 1`, open the full card, a **See all** window and then **See talents**. Press Escape a few times. Then fight with every action bar in use.
- **Expect:** Better Who's windows stay open beside the game's talent window. Escape closes the talent window first, then ours one by one. No "action blocked" message shows and the bars work.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-55.**

- **Client:** WoW Forever
- **Do:** Open **See gear** on someone once 20 or more players of that level are inspected, and wait some seconds. Hover an item.
- **Expect:** Each slot's level takes a color from gray to red, and the item's tooltip ends on a line like "This slot: higher than 80% of the 25 you inspected at level 60". With fewer inspected every level is white.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-56.**

- **Client:** WoW Forever
- **Do:** Open the full card of a player with much on it, and one with little.
- **Expect:** Gear stands across the top, then talents beside professions, statistics beside PvE, whereabouts beside PvP. Blocks in a row are about as tall, with no large gap.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-57.**

- **Client:** WoW Forever
- **Do:** Turn *Always keep* on in the card's More menu and open the menu again.
- **Expect:** The row starts where the others do, with a tick after its words.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-58.**

- **Client:** WoW Forever
- **Do:** Press **See gear** on an inspected player of another race who is far away, then on one in range; let that one walk off, shut the window and open it again.
- **Expect:** Far away: your own character in their items, with "Shown on your character" under it, nothing white. In range: the player, who stays on the picture as they leave and when the window opens again.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-59.**

- **Client:** WoW Forever
- **Do:** On the gear window's picture drag with the left button, drag with the right one, turn the wheel, and press each button under it, which look like the ones of the character window. Then *Reset view*, and open another player's gear.
- **Expect:** It turns, moves and comes nearer, by the mouse and by the buttons, and never jumps or keeps moving once let go. Reset view puts it back, and another player starts at the usual view.
- **Result:** ruled passed (owner, 2026-12-27)

**CARD-60.**

- **Client:** WoW Forever
- **Do:** Target someone up close who was last inspected by an older version, or whose card shows gear with dots, and click them on the Search tab, so their card opens on the right.
- **Expect:** A bar under the header says "Scan incomplete" and "Not read:" with what is missing, such as "2 gear slots, professions, statistics, PvE". It has a **Rescan** button on its right. Each part not read says "Not scanned yet" in the warning color. The bar's box, words and button fit the skin in use.
- **Result:** pass (owner, 2026-12-30)

**CARD-61.**

- **Client:** WoW Forever
- **Do:** With such a card open and the player still your target, walk away until they are out of inspect range, then walk back. Touch nothing else.
- **Expect:** Out of range the button goes and the line ends "Target them up close to rescan." Back in range the button returns, each within about a second. Nothing under the bar jumps.
- **Result:** pass (owner, 2026-12-30)

**CARD-62.**

- **Client:** WoW Forever
- **Do:** Press **Rescan** on the bar, and watch the bar until it is over.
- **Expect:** At once it says "Scanning…" and what it is reading, with no button. The parts fill as the reads land, and the bar goes when nothing is missing. If something stays missing, "Scan incomplete" and the button come back.
- **Result:** pass (owner, 2026-12-30)

**CARD-63.**

- **Client:** WoW Forever
- **Do:** Inspect a low-level player with no talent point, no profession, no boss kill and no PvP, and wait for the statistics.
- **Expect:** No bar. In gray: "No talent points spent", "No professions learned", "No boss kills" and "No PvP yet". Statistics shows their few figures. The same after `/reload`.
- **Result:** pass (owner, 2026-12-30)

**CARD-64.**

- **Client:** WoW Forever
- **Do:** From the Search tab open the card of someone seen and never inspected who is not near. Do the same for a player who is on record only by a name you shift-clicked.
- **Expect:** The bar says "Not scanned yet" and "Gear, talents, professions, statistics and PvP are unknown. Target them up close to rescan." Every part says "Not scanned yet". The one with no record has the bar and no parts.
- **Result:** pass (owner, 2026-12-30)

**CARD-65.**

- **Client:** WoW Forever
- **Do:** Untick Card > *Read statistics when inspecting*. Open the card of a player never inspected, then inspect one up close. Tick it again and open the second card once more.
- **Expect:** Off: Professions, Statistics and PvE say "Statistics are turned off" in gray and the bar never names them; after the inspect there is no bar. On again: the three say "Not scanned yet" and the bar is back.
- **Result:** pass (owner, 2026-12-30)

**CARD-66.**

- **Client:** WoW Forever
- **Do:** Open your own character's card, in a city and in a fight. Log in to a character Better Who has not read yet and open its card within the first seconds.
- **Expect:** No "Target them" on your own card. While you are being read the bar says "Scanning…", then it goes. **Rescan** needs no target.
- **Result:** pass (owner, 2026-12-30)

**CARD-67.**

- **Client:** WoW Forever
- **Do:** With a card that has the bar and its button open, get into a fight, and stay in it for ten seconds with that player near.
- **Expect:** The button goes and the line ends "You can rescan them after the fight." No blocked action message. After the fight the button is back by itself.
- **Result:** pass (owner, 2026-12-30)

**CARD-68.**

- **Client:** WoW Forever
- **Do:** In a group or a city, open the card of a player of the other faction you once recorded, if you have one.
- **Expect:** The bar says "Players of the other faction cannot be inspected.", with no button.
- **Result:** pass (owner, 2026-12-30)

**CARD-69.**

- **Client:** WoW Forever
- **Do:** `/bwho test`, and open the cards of the sample players from the Search tab, a low-level one among them. Then `/bwho sim start scan` and let it play.
- **Expect:** Test mode: one card names a gear slot and has **Rescan**, which prints one line and asks nobody; one names everything but the gear; one says "Not scanned yet"; the level 6 one has no bar and says what is empty. The simulation: not scanned and too far away, then incomplete, then read in full, then a new character with nothing to show.
- **Result:** pass (owner, 2026-12-30)

**CARD-70.**

- **Client:** WoW Forever
- **Do:** On the window card click the note, type, and look at the box. Press **Save**. Type again and click elsewhere. Then click into the box and press Escape.
- **Expect:** While the text is not saved the box has its unsaved look and a Save button, clicked away or not. Save stores it: the edge is green for two seconds, and a check mark and "Saved" stay on the button. Escape puts the stored note back and leaves the box.
- **Result:** pass (owner, 2026-12-31)

**CARD-71.**

- **Client:** WoW Forever
- **Do:** Press **+ tag**, type a word, and click elsewhere. Pick another tone, then press the box's Save button. Add a second tag with Enter. Then, in a party summary (`/bwho party`), add tags to one person until a "+N" shows, and one more.
- **Expect:** Nothing is added until Save or Enter. The words stay when the tone changes. The new tag is green for about two seconds and then takes its tone's color; one cut off in the summary lights the "+N" instead.
- **Result:** pass (the owner's word, 2027-01-01)

**CARD-72.**

- **Client:** WoW Forever
- **Do:** Open the same player in the window card and in the full card. Type a note in one without saving, then save it there. Then have the window card on someone listed in an open party summary. Press **+ tag** on the card, type a word, change its tone, and press **Save** in the summary's row.
- **Expect:** The other card shows the same note as you type, not saved, and saved as soon as you save. The tag's line opens in both places with the same word and tone, both shut at Save, and the tag has the tone you picked.
- **Result:** pass (the owner's word, 2027-01-01)

**CARD-73.**

- **Client:** WoW Forever
- **Do:** Type a note and a tag without saving and click another player in the list, then come back. Then type once more and `/reload`.
- **Expect:** The second player's boxes are their own. Back on the first, both texts are there, not saved. After the reload the unsaved text is gone and the stored note is as it was.
- **Result:** pass (the owner's word, 2027-01-01)

**CARD-74.**

- **Client:** WoW Forever
- **Do:** Note your skill in a profession on your own card, close the card, raise the skill (Fishing is quickest) and open the card again. Do it with the full card and with your card on the Search tab. Then fold the header over that profession in the game's skill window, raise it once more and open the card again.
- **Expect:** Each time the card shows the skill the game shows, within a moment of opening and with no `/reload`. A profession never learned is not listed.
- **Result:** pass (the owner's word, 2027-01-01)

**CARD-75.**

- **Client:** WoW Forever
- **Do:** On an alchemist with First Aid, log in and open your own card. Compare First Aid and Alchemy with the game's skill window, then hover your own character. On the **Search** tab, open the card of another alchemist who was inspected before this build, then inspect an alchemist near you and open that card.
- **Expect:** Your First Aid and Alchemy are the skill window's figures, on the card and in the tooltip. No alchemist's First Aid is over 300, on an older record or a new one. An alchemist who never learned First Aid has no First Aid row.
- **Result:** pass (the owner's word, 2027-01-02)

## Search tab

**HIST-1.**

- **Client:** WoW Forever
- **Do:** After some play, `/bwho show`, Search tab. Click a row.
- **Expect:** Each player once, last seen first: Last seen (date and time), Player, Lvl, Race, Class, Guild, Zone with the sub-zone after it in a muted color, Rating, Seen, Info. A level gained since the sighting before has a green up mark. The footer counts players, then sightings, and the database size. The click shows the card.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-2.**

- **Client:** WoW Forever
- **Do:** Pick Date: Today, then each of Source, Zone, Class, Level, Guild (and No guild) and Seen by;
  type part of a name, a guild or a sub-zone in the search box.
- **Expect:** Each pick narrows the list and the footer's first number; each menu offers everything
  stored (not only what the other filters left); No guild and a guild replace each other; the search
  matches names, guilds, zones and sub-zones without regard to case.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**HIST-3.**

- **Client:** WoW Forever
- **Do:** Pick Group: Guild, then Zone, Day and Source; click a group head twice; click a column header twice.
- **Expect:** There is no Group by player. No player is listed twice. Each head reads "Label · N players · M sightings", the blank group last and days newest first. A head's click folds its rows away and the second brings them back. The sorted column shows its arrow and turns round.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-4.**

- **Client:** WoW Forever
- **Do:** Set a filter and Group: Guild, press Save, `/reload`, reopen the Search tab. Change a filter, press
  Clear. Press Reset, `/reload`, reopen. In test mode (`/bwho test`) press Save.
- **Expect:** After the first reload the saved view is back; Clear returns to it; after Reset and the
  second reload the tab opens on everyone, last seen first, ungrouped. An unsaved change never
  survives a reload. In test mode Save says it is off and changes nothing.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-5.**

- **Client:** WoW Forever
- **Do:** Right-click a row: try Open card, Whisper and Forget player (answer No). Press Export, pick Current view and CSV, then All data and TSV.
- **Expect:** Open card shows the card; Whisper opens the chat box with the whisper ready and sends nothing; Forget player asks first. Export opens the export window over Better Who and its copy window holds one line for each player on show (or for everyone with All data) under a header line, with Rating (1 to 5, empty for none), Seen and Inspected among the columns.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-6.**

- **Client:** WoW Forever
- **Do:** At the default window size, read down the Search columns with your own data.
- **Expect:** Dates, names (on WoW Forever, "First Surname"), levels, races and classes are not cut. Only a long guild or zone, or the sub-zone after it, may end in dots.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-7.**

- **Client:** WoW Forever
- **Do:** Hover a row with a cut guild or zone, and a row with nothing cut.
- **Expect:** The tooltip has the player's name in class color, the full date, each cut cell in full, and at the usual size how and by which character they were seen. For an inspected player it also says when, and what is known. A row with nothing cut lists no cut cells.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-8.**

- **Client:** WoW Forever
- **Do:** In each of two skins (`/bwho skin`, a dark and a light one), look at names in Who, Guilds, Search and a guild's members, and open the Class and Seen by menus.
- **Expect:** Player names, classes and your own characters are in class colors everywhere, and readable in both skins. A character of yours that has not logged in since the update is plain.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-9.**

- **Client:** WoW Forever
- **Do:** On the Search tab pick a Class and a Date; look at the buttons in two skins; then **Clear**.
- **Expect:** The two buttons in force have an outline and lettering in the accent color, the Class one naming the class in its color. The others stay plain. Clear takes the outlines off.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-10.**

- **Client:** WoW Forever
- **Do:** In test mode open the Search tab's Zone menu, then its Guild menu, and pick a guild inside a letter group. Open the menu again.
- **Expect:** Both open as letter groups ("D–F"), not one long list. The group holding your pick and the pick itself are ticked. Any and No guild stay on top.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-11.**

- **Client:** WoW Forever
- **Do:** Drag the window so the Guild button is near the right edge of the screen, open the Guild menu and walk into its groups. Do the same near the bottom edge.
- **Expect:** Every level of the menu is wholly on screen and can be clicked.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-12.**

- **Client:** WoW Forever
- **Do:** On a build before the redesign, sort Search by Sub-zone, press Save and log out. Update, log in and open the Search tab.
- **Expect:** No Lua error. The saved view opens sorted by Zone, its filters kept. (A view sorted by Date or Time opens sorted by Last seen; one grouped by Player opens ungrouped.)
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-13.**

- **Client:** WoW Forever
- **Do:** In the search box type a zone where you have seen the same player several times.
- **Expect:** The player is listed once, at their newest sighting in that zone, with their level then.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-14.**

- **Client:** WoW Forever
- **Do:** Widen the window slowly from its least size to the width of the screen.
- **Expect:** At 1200 there is no Source and no Seen by column. When there is room for both they come together, with even gaps and no cut header.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-15.**

- **Client:** WoW Forever
- **Do:** With Search open, inspect someone on the list. Click the Info header twice, then Seen twice.
- **Expect:** A few seconds later their row has an eye under Info. The first click puts the newest inspects, and then the most seen, first; the second turns it round.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-16.**

- **Client:** WoW Forever
- **Do:** Pick Times seen: 5 or more and Inspected. Save, `/reload`, and press Reset.
- **Expect:** Both buttons are outlined and the list has only such players. The view is back after the reload; Reset clears it.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-17.**

- **Client:** WoW Forever
- **Do:** Pick a player, then scroll, sort and group the list. Look at Who and Guilds with a row picked too, in both skins.
- **Expect:** The picked row alone has a black ground with an outline in the accent color, one screen pixel on all four sides, its class color still readable. It stays one pixel at another *Master scale* (General) and wherever the row stands. A group head never has it.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-18.**

- **Client:** WoW Forever
- **Do:** Right-click a player seen more than once and pick **Delete the sighting of** them.
- **Expect:** The player stays, now at the sighting before that one. The footer's sightings drop by one.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-19.**

- **Client:** WoW Forever
- **Do:** With a few players rated, look at the Search tab at its least size (1200 x 660). Click the Rating header twice. Then widen the window.
- **Expect:** Rating stands before Seen and five stars are not cut. The first click puts the most stars first, the second the fewest; players with none are last both times. When the window is wider the sub-zone shows after the zone again.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-20.**

- **Client:** WoW Forever
- **Do:** On the Search tab pick each choice of the Rating menu, press Save, then change it and press **Clear**. Do the same on Insights.
- **Expect:** Each choice narrows the list, or the figures: 5 stars, 4 and up down to 1 and up, and Not rated. The button is outlined, and Clear brings the saved choice back. Note whether the button's words are cut.
- **Result:** ruled passed (owner, 2026-12-27)

**HIST-21.**

- **Client:** WoW Forever
- **Do:** On a day the clocks change in your time zone, open the Search tab and set the date filter to Today. Look at people seen shortly before and shortly after midnight, and at the New to you tag on someone first met after midnight.
- **Expect:** Today starts at midnight: nobody last seen only the evening before is listed, and nobody seen in the first hour is missing. Someone first met after midnight is still New to you.
- **Result:** ruled passed (owner, 2026-12-27)

## Insights tab

**INS-1.**

- **Client:** WoW Forever
- **Do:** At the default window size, open Insights after some play. Hover a tile and a heatmap cell.
- **Expect:** No right pane. Eight tiles in one row, the heatmap across the width under them, then class, level and source side by side, most grouped players and guilds, top zones and guilds, race and talents, and new players per day beside sightings by your character. The headings of a row line up. A cell names its day, hour and count. Opening the tab never hitches.
- **Result:** ruled passed (owner, 2026-12-27)

**INS-2.**

- **Client:** WoW Forever
- **Do:** Pick Date: Last 7 days, then a Source, a Zone, a Class, a Level, a Guild and a Seen by; type part of
  a name in the search box. Switch to Search and back.
- **Expect:** Every tile, section and the heatmap follow each pick, and the footer's first number with them;
  the menus offer everything stored. The Search tab keeps its own filters: a pick on Insights never moves
  Search's, and the other way round. There is no Group menu on Insights.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**INS-3.**

- **Client:** WoW Forever
- **Do:** Set a filter on Insights, press Save, `/reload`, reopen. Change a filter, press Clear. Press Reset, `/reload`, reopen. Click the most seen tile, go back, and click a bar under Most grouped players.
- **Expect:** After the first reload the saved filter is back; Clear returns to it; after Reset every figure covers every sighting. The tile and the bar each open that player's card on the Search tab.
- **Result:** ruled passed (owner, 2026-12-27)

**INS-4.**

- **Client:** WoW Forever
- **Do:** Press Export, pick Current view and CSV. Then pick a Class nobody you saw plays. Switch skins
  (`/bwho skin`) with the tab open.
- **Expect:** The copy window holds a Section, Label, Value header and one line per tile, per section bar
  and per heatmap cell with sightings. With the unseen class the pane says "No sighting matches the
  filters." and draws no figure. After the skin switch the tiles, bars and heatmap take the new skin's
  colors.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**INS-5.**

- **Client:** WoW Forever
- **Do:** On Insights set *Master scale* as high as it goes, so the window is cut to the screen (or use a small screen). Scroll to the bottom, then set it back.
- **Expect:** Cut under 900 wide, the tiles go four to a row and the charts one under the other, nothing overlapping. At the usual size the columns come back and the page is not left scrolled past its end.
- **Result:** ruled passed (owner, 2026-12-27)

**INS-6.**

- **Client:** WoW Forever
- **Do:** In test mode on Insights, look at the heatmap, then switch skins with `/bwho skin` and look again. Close the picker.
- **Expect:** Quiet hours are green, the middle yellow and the busiest red; an hour with nothing is nearly bare. "Fewer" and "More" stand at the two ends of a small legend at the heading's right, clear of the heading. After each switch the colors are still told apart.
- **Result:** ruled passed (owner, 2026-12-27)

**INS-7.**

- **Client:** WoW Forever
- **Do:** At the window's least size (1200 x 660), look at the eight tiles, then at the highest *Master scale*.
- **Expect:** Under each of the eight tiles the caption is whole, on a second line where it needs one, and touches neither its figure nor the next tile.
- **Result:** ruled passed (owner, 2026-12-27)

**INS-8.**

- **Client:** WoW Forever
- **Do:** Hover a green, a yellow, a red and an empty cell of the heatmap.
- **Expect:** Each has a readable tooltip with the day, the hour and the count.
- **Result:** ruled passed (owner, 2026-12-27)

**INS-9.**

- **Client:** WoW Forever
- **Do:** Look at the bar charts, then change a filter so their order changes. Do it in both skins.
- **Expect:** The labels are readable, and white but for the names of grouped players and of your own characters, which have their class colors. A class's and a talent tree's (or spec's) bar has its class color, each level band and each source a color of its own that stays with it when the order changes, zones and guilds one color each chart.
- **Result:** ruled passed (owner, 2026-12-27)

**INS-10.**

- **Client:** WoW Forever
- **Do:** Set a Class you have neither grouped with nor inspected.
- **Expect:** The group and talent sections keep their heading over one muted line. Nothing moves out of line.
- **Result:** ruled passed (owner, 2026-12-27)

**INS-11.**

- **Client:** WoW Forever
- **Do:** With several inspected players, read the talents section.
- **Expect:** WoW Forever: "Most played talent trees (inspected)" with names like "Frost (Mage)".
- **Result:** ruled passed (owner, 2026-12-27)

**INS-12.**

- **Client:** WoW Forever
- **Do:** Hover the columns of New players per day, then read Sightings by your character after playing two characters.
- **Expect:** Fourteen columns, today at the right, each hover with its date and count, the date labels readable. Each of your characters is named in its class color.
- **Result:** ruled passed (owner, 2026-12-27)

**INS-13.**

- **Client:** WoW Forever
- **Do:** Open Insights beside Loot History's Farm Session panel, then switch skins with `/bwho skin`. Narrow the window as far as it goes.
- **Expect:** Every tile has its small gray caption on top and its larger white figure under it, centered, on the same card as the Farm Session boxes. The tiles are the size they were, a caption that wraps stays clear of its figure, and all of it follows the skin.
- **Result:** ruled passed (owner, 2026-12-27)

**INS-14.**

- **Client:** WoW Forever
- **Do:** Open Insights with plenty of history (or test mode), wide and then as narrow as it goes. Change the skin and the window's scale.
- **Expect:** In every section the bars start a small gap after the longest name and end a small gap before the numbers, and all bars of a section start and end level. No text is over a bar and no name or number is newly cut.
- **Result:** ruled passed (owner, 2026-12-27)

**INS-15.**

- **Client:** WoW Forever
- **Do:** Open Insights with plenty of history, wide and then narrow. Hover a cell, a day and an hour. Switch the skin.
- **Expect:** The heatmap looks as it did: same size, colors, legend and words. The hovers name themselves and their counts. The map recolors at once. (BW-169, LibKa0s#169)
- **Result:** pass (owner-marked 2026-12-29)

## Guilds tab

**GLD-1.**

- **Client:** WoW Forever
- **Do:** After some play (a few `/who` searches, a walk through a capital), `/bwho show`, Guilds tab. Click
  each column header twice; pick Seen: Any time, then Last 7 days; type part of a guild's name in the filter.
- **Expect:** "No guild (recruit)" on top, then every guild seen with Seen, Lvl <cap>, Active 7 d,
  Grouped, Usual zone and Last seen ("now", "2 h", "3 d"); the footer reads "N guilds · P players". A header click sorts by that column
  and a second turns it round (arrow on the header). The Seen window narrows every count and drops a guild
  nobody was seen in; the filter narrows the list and No guild stays on top. Opening the tab never hitches.
- **Result:** ruled passed (owner, 2026-12-27)

**GLD-2.**

- **Client:** WoW Forever
- **Do:** Click a guild's row. Then click a member in its Members seen list, and click the guild's row again.
- **Expect:** The right pane shows "<Guild>", "N members seen · first seen ... ago", a class mix bar in class
  colors, Levels ("<cap>: n · <cap-10> to <cap-1>: n · under <cap-10>: n"), Usually in (up to three zones),
  Online most ("20:00 to 23:00", ", weekends" when they are), Grew ("+n joined, -n left in the last 30
  days") and the members, most recently seen first. A member's click shows their card; the guild's row
  brings the detail back.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**GLD-3.**

- **Client:** WoW Forever
- **Do:** On a guild's detail, press **/who all of <Guild>**. On a large guild, press Continue until it ends.
- **Expect:** The window switches to Who with `g-"<Guild>"` in the box and the search running; past 50 it
  splits like any search (Continue, the progress line). Nothing is sent without the click. On both clients, no
  `ADDON_ACTION_BLOCKED` error for `SendWho()` (owner report 2026-12-25, on Forever).
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**GLD-4.**

- **Client:** WoW Forever
- **Do:** Click No guild. Try each menu: Level, Class (tick two classes, then Any), Seen, Contacted; type part of
  a name. Press **Guilds**, beside the search box.
- **Expect:** The recruiting view lists the unguilded players (Name, Lvl, Class, Seen ×, Last seen, Where, Last
  guild such as "Hordemar (left 3 d ago)" or "never guilded", Your note), most recently seen first, with the
  footer "n of N unguilded players match". Each menu narrows the list; the Class menu stays open while you
  tick and its label names the classes. The right pane shows No guild's figures. **Guilds** goes back to the
  list.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**GLD-5.**

- **Client:** WoW Forever
- **Do:** In the recruiting view press **Whisper** on a player (on Forever, one whose name has a space). Press
  Escape in the chat box. Then, as a member whose rank may invite and as one whose rank may not, look at the
  rows; press **Invite** on one (probe P-GUILD). Set Contacted: Show.
- **Expect:** Whisper opens the chat box as a whisper to that player's whole name with the recruit message
  typed in ("Hi <name>! My guild is recruiting...") and sends nothing; the player drops out of the list
  (contacted). Invite shows only for a rank that may invite, sends the guild invite, and drops the player
  too. Contacted: Show brings both back.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**GLD-6.**

- **Client:** WoW Forever
- **Do:** With a large history (a few weeks of play in busy cities), open the Guilds tab, click
  **No guild**, then change the Level and Class filters a few times. Click a big guild in the list too.
- **Expect:** No freeze or stutter on any click (BetterWho#2). The recruiting view shows "Reading your
  sightings..." for a moment the first time, then its rows; after that a filter change keeps the old rows
  on show until the new ones land. The right pane's detail fills a moment later.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**GLD-7.**

- **Client:** WoW Forever
- **Do:** Open the Guilds tab with no guild picked. Pick one, click another tab, and come back.
- **Expect:** The right side is only "Pick a guild to see who you have seen in it.", with no headings or lines. After coming back it is that again, on the guild list.
- **Result:** ruled passed (owner, 2026-12-27)

**GLD-8.**

- **Client:** WoW Forever
- **Do:** Pick a guild with members of several classes and move the mouse along the Class mix bar.
- **Expect:** Each color names its class with "n of N members seen (x%)". The names under the bar are in the same class colors.
- **Result:** ruled passed (owner, 2026-12-27)

**GLD-9.**

- **Client:** WoW Forever
- **Do:** Click the Grouped and the Usual zone headers twice each. Then widen the window to the width of the screen.
- **Expect:** Each sorts and turns round. At the least size normal guild and zone names are not cut. Wider, Guild and Usual zone stop growing and the counts spread out.
- **Result:** ruled passed (owner, 2026-12-27)

**GLD-10.**

- **Client:** WoW Forever
- **Do:** On the Guilds tab pick your own guild and press **/who all of <Guild>**.
- **Expect:** The Who tab opens and shows everyone online in your guild at once, with no Continue. No `ADDON_ACTION_BLOCKED` error.
- **Result:** ruled passed (owner, 2026-12-27)

**GLD-11.**

- **Client:** WoW Forever
- **Do:** Click No guild and look at the **Guilds** button beside the search box. Press it, pick a guild and look at **/who all of <Guild>**. Rest the mouse on each button. Then do the same in another skin.
- **Expect:** **Guilds** has an arrow pointing left before the word, **/who all of <Guild>** one pointing right at its right edge. Each arrow is an icon in the color of the words, under the mouse too, and covers none of them. Both buttons are as large as before.
- **Result:** pass (the owner's word, 2027-01-01)

## Saved searches

**SAVED-1.**

- **Client:** WoW Forever
- **Do:** Search `g-"<a guild you can see>"`, set a Class filter, then press **Save** beside the box. Give it a name and press **Save**.
- **Expect:** The Build window opens asking for a name, filled with the search in words. The saved search's detail shows on the right and says "filtered: <class>". Cleared back to the start page, it is listed with Last run "never", and the footer counts it.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-2.**

- **Client:** WoW Forever
- **Do:** In test mode select *Guild check*, press **Edit**, add a class and press **Save…**, then **Save**. Press **Run now**.
- **Expect:** Edit opens "Better Who · Edit a saved search" with the guild filled in. After the save the detail reads the new search and "Not run yet.", since a changed search forgets its last run. Run now is green and starts it.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-3.**

- **Client:** WoW Forever
- **Do:** Run the same saved search twice, some minutes apart. Clear the box and click its row.
- **Expect:** Found shows the count with the new ones in green ("143 +4 new"). The detail shows three figures (new, not online, leveled up), a hover names the players, and the new names are listed in class colors; a click on one opens the card.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-4.**

- **Client:** WoW Forever
- **Do:** Select a saved search, press **Edit**, change only the name and save. Press **Delete**, answer No, then again and answer Yes.
- **Expect:** The new name shows and the last run is kept. No keeps the search; Yes removes it and the right pane goes back to its pick line.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-5.**

- **Client:** WoW Forever
- **Do:** On a saved search tick **Remind me on login** and **Pin to the Filter menu**. `/reload`, wait a moment, then click the chat line's link. Open **Filter**.
- **Expect:** One chat line for the search after the login and no `/who` until the click. The click opens Search with it running. The pinned search heads the Filter menu and runs on a click. The two options are plain checkboxes, with no box round the line.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-6.**

- **Client:** WoW Forever
- **Do:** On a busy realm save a search such as `60` where one level, class and race is still over fifty. Run it to the end twice and look at its detail.
- **Expect:** Found reads "50+", and the detail says it was a partial run and compares nothing: no figures and no names.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-7.**

- **Client:** WoW Forever
- **Do:** Note a real saved search's Last run. In test mode run a sample saved search, turn test mode off before it ends, press Continue until it finishes, and clear the box.
- **Expect:** Your own search's Last run, Found and figures are as they were.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-8.**

- **Client:** WoW Forever
- **Do:** Save a search with several terms: type `60 c-Priest + 60 c-Druid` in the box, press Save, name it. Select it and press **Edit**; add a third term; Save.
- **Expect:** The first Save asks only for the name and shows the terms as text in one Searches box, and so does Edit. All the terms are kept, and Run now goes through them one Continue at a time.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-9.**

- **Client:** WoW Forever
- **Do:** Stop a saved search half way, then clear the box and look at its row.
- **Expect:** Last run and Found are those of the run before: a stopped run changes nothing.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-10.**

- **Client:** WoW Forever
- **Do:** In test mode select *Guild check*, then drag the window to its least height, and look again at the highest *Master scale*.
- **Expect:** The new names shrink to a list that scrolls when there is no room for all, and Remind me on login and Pin to the Filter menu stay inside the pane.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-11.**

- **Client:** WoW Forever
- **Do:** Save a search with a Zone filter and run it. Have a friend it found move to another zone, and run it again.
- **Expect:** The player who moved is not counted as not online.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-12.**

- **Client:** WoW Forever
- **Do:** Save a search on one character, then log in on another and open the Who tab.
- **Expect:** The same saved and recent searches are there.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-13.**

- **Client:** WoW Forever
- **Do:** On the Who tab open **Filter** and click a saved search pinned to it (SAVED-5).
- **Expect:** The search runs and the menu closes. No "blocked from an action" message and no `ADDON_ACTION_BLOCKED` error.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-14.**

- **Client:** WoW Forever
- **Do:** On a saved search's row press Edit and close the window. Press the row's remove mark, answer No, then again and Yes.
- **Expect:** Edit opens the Build window on that search. The mark asks first; No keeps the search and Yes removes it, and the right pane does not show it any more.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-15.**

- **Client:** WoW Forever
- **Do:** Press **Run** on a saved row and on a recent row, with a search past the 50 cap among them, and go on with **Continue**.
- **Expect:** Each press sends its `/who`. No "blocked from an action" message and no `ADDON_ACTION_BLOCKED` error.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-16.**

- **Client:** WoW Forever
- **Do:** Save a search that needs more than one query (one that shows Continue). Run it, and while Continue is waiting turn test mode on, then off again. Press Continue until the search is done, then select the saved search on the Who tab's start page.
- **Expect:** Last run says it was just now and Found has the number of players it found. On a second or later run, the new, not online now and leveled-up figures are there too.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-17.**

- **Client:** WoW Forever
- **Do:** Log in with a `BetterWhoDB` that holds a few saved searches from the version before, note their order and names, and open the Who tab. Delete *My zone* and `/reload`. Do it on a fresh install too.
- **Expect:** Your own searches are first, as they were, and *My guild*, *My zone*, *No guild, in my zone*, *Around my level* and *No guild, around my level* follow. The deleted one does not come back. A fresh install lists the five.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-18.**

- **Client:** WoW Forever
- **Do:** Press **Run** on each of the five default searches, with **Continue** to the end.
- **Expect:** *My guild* lists everyone online in your guild at once; *My zone* and *Around my level* find players in your zone and within three levels of yours; the two *No guild* ones show only players without a guild.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-19.**

- **Client:** WoW Forever
- **Do:** Run *My guild* and *My zone* on one character. Log in on another, in another guild and zone, and look at the two rows and their detail before and after running them again.
- **Expect:** What it finds names the guild and the zone of the character you are on. Before the run Found is "-" and the detail names what the last run searched for. The run is a first run: nobody is new or not online.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-20.**

- **Client:** WoW Forever
- **Do:** On a character with no guild, hover **Run** on *My guild*. Type `g-"$myguild$"` in the search box and press Enter, then `$nope$`. Join a guild, or go to another zone, with the start page on show.
- **Expect:** Run is grayed and its tooltip says why. Each typed one prints a chat line and searches for nothing. The rows follow the new guild or zone within a moment.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-21.**

- **Client:** WoW Forever
- **Do:** Make the window as small as it goes, with ten saved searches and ten recent ones; do it in test mode too, which has ten saved searches.
- **Expect:** All ten saved searches show with no scroll bar, and at least nine recent ones under them, which scroll.
- **Result:** ruled passed (owner, 2026-12-27)

**SAVED-22.**

- **Client:** WoW Forever
- **Do:** Type `z-"$myzone$" $mylevel-3$-$mylevel+3$` in the search box, run it, press **Save**, name it, and select it on the start page. Press **Edit**, change only the name and save.
- **Expect:** The box keeps the words, Recent has your zone and levels in their place, and the saved search finds them again wherever you are. The new name keeps the last run.
- **Result:** ruled passed (owner, 2026-12-27)

## Launcher

**LAUNCH-1.**

- **Client:** WoW Forever
- **Do:** Left-click the minimap button.
- **Expect:** The settings panel opens.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**LAUNCH-2.**

- **Client:** WoW Forever
- **Do:** Right-click it.
- **Expect:** A menu: Enabled, Locked, Test mode, Sim mode, Show window. Each entry does what the matching command does.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

## Panel

**PANEL-1.**

- **Client:** WoW Forever
- **Do:** Open the settings panel.
- **Expect:** The landing page shows the logo, the tagline and the slash commands; General has Master controls, Window, Skin and Keybindings; Profiles is last.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**PANEL-2.**

- **Client:** WoW Forever
- **Do:** Untick Minimap button, `/reload`.
- **Expect:** The minimap button stays hidden; ticking it brings it back.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**PANEL-3.**

- **Client:** WoW Forever
- **Do:** Drag the window and the full card somewhere, change *Master scale*, then press Reset all settings and accept.
- **Expect:** Every General setting is back to its default and both windows, closed and reopened, are in the center; the minimap button is untouched.
- **Result:** ruled passed (owner, 2026-12-27)

**PANEL-4.**

- **Client:** WoW Forever
- **Do:** General > Window: set *Tool window scale* to 1.5 with the debug console open (`/bwho debug`). Open the copy window (the console's **Copy**), the simulation panel (`/bwho sim`), the perf panel (`/bwho perf`), the skin picker (`/bwho skin`) and, from the Search tab, the export dialog. Fold the console. Set the row back to 1.
- **Expect:** The console grows around its own center. All the others are larger, and each opens where it did before. The Better Who window and the full card do not change size. The folded console's title bar stays put. At 1 every open one returns to its size. (RV-BW, LibKa0s#167)
- **Result:** pass (owner-marked 2026-12-29)

**PANEL-5.**

- **Client:** WoW Forever
- **Do:** Hover three rows the library composes: Master controls > *Master scale* and *Master opacity*, and Window > *Fade-in duration (s)*.
- **Expect:** Each tooltip gives the default once ("Default: 1.", "Default: 100%." and "Default: 0.2 seconds."), and before any "Needs ..." line. (RV-BW, LibKa0s#168)
- **Result:** pass (owner-marked 2026-12-29)

**PANEL-6.**

- **Client:** WoW Forever
- **Do:** General > Window: hover *Tool window scale*. Then open each window it names: `/bwho debug`, the console's **Copy**, Export on the Search tab, `/bwho sim`, `/bwho perf` and `/bwho skin`.
- **Expect:** "Scales this addon's debug console, copy, export, simulator, performance and skin picker windows. Separate from Master scale.", then "Default: 1." No icon window is named, and each of the six opens. No Lua error. (R2-BW, LibKa0s#179)
- **Result:** pass (the owner's word, 2027-01-01)

**PANEL-7.**

- **Client:** WoW Forever
- **Do:** Open a full card and drag it aside, open See gear from it, and open `/bwho party`. Beside them, move *Master scale* down and up on General, then *Master opacity*. Set Party Summary > *Show as* to Small notice, end a group and move both sliders while the notice is up. Put them back to 1 and 100%.
- **Expect:** Everything open follows while the slider moves, the notice too. The dragged card keeps its top left corner in place. Its text and buttons stay inside it. Back at 1 and 100%, all of it looks as before.
- **Result:** pass (the owner's word, 2027-01-01)

**PANEL-8.**

- **Client:** WoW Forever
- **Do:** General > Master controls: hover *Master scale*, *Master opacity* and *Reset position*.
- **Expect:** The first two say that they cover the Better Who window, the full card, the party summary and its small notice, and the windows opened from a card. The third says that the full card and the party summary go back to the center, and the small notice to the top.
- **Result:** pass (the owner's word, 2027-01-01)

## Feature pages

**SETTINGS-1.**

- **Client:** WoW Forever
- **Do:** Open the settings panel and walk the sidebar.
- **Expect:** The pages run General, Capture, Who, Card, Party Summary, Tooltip, Recruit, Data, Profiles. Each page has its tab strip: Capture General and Never record; Who General; Card Opening the card (without *Show the applicant look-up button*) and Inspecting; Party Summary General, with When a group ends, For these groups and Tags; Tooltip General, with When to show and What the tooltip shows (on WoW Forever without *Raider.IO score*); Recruit Message; Data History. Every row's tooltip names its default. No Lua error.
- **Result:**

**SETTINGS-2.**

- **Client:** WoW Forever
- **Do:** Capture > General: untick *Record from /who*, run a search, then `/bwho diagnostics`. Tick it again.
- **Expect:** The search still lists its results, but the `capture` line counts them as `off`, and the Search tab gains no `/who` sightings while it is off.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**SETTINGS-3.**

- **Client:** WoW Forever
- **Do:** With *In capital cities* at its default, *Only players you look up* (Capture > General), stand in Stormwind City (Orgrimmar on the Horde) near other players you have not met, target two of them and sweep the mouse over a crowd for a minute, then open the Search tab. Now look three others up: shift-click a name in chat, right-click a unit > Better Who, and `/who` a name. Inspect a fourth by hand. Look at the Search tab again.
- **Expect:** Neither the two targets nor anyone under the mouse is added or inspected. The three you looked up and the one you inspected are.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-4.**

- **Client:** WoW Forever
- **Do:** Capture > Never record: type the zone you are in and press Enter, then press *Add current zone*; then press *Remove* on the entry.
- **Expect:** Enter adds the zone once; *Add current zone* says it is already on the list; while it is listed no sighting is recorded in that zone; *Remove* takes it off and recording resumes.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**SETTINGS-5.**

- **Client:** WoW Forever
- **Do:** Add a zone to Never record, set *Sighting cooldown* to 600 and *In capital cities* to *Everyone*, then press the Capture page's **Defaults**; press No, then press it again and press Yes.
- **Expect:** The first press asks, naming the Never record list; No changes nothing; Yes empties the list, puts the cooldown back to 3600 and *In capital cities* to *Only players you look up*.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-6.**

- **Client:** WoW Forever
- **Do:** Who > General: untick *Replace /who output* and type `/who 60`; tick it again and type `/who 60`. Then untick *Open beside the Who list* and open Blizzard's Who list by hand.
- **Expect:** Off, Blizzard's own /who runs (its list or its chat lines); on, the search runs in Better Who. With *Open beside the Who list* off, Better Who does not open beside the Who list.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**SETTINGS-7.**

- **Client:** WoW Forever
- **Do:** Who > General: set *Reply timeout* to 2 and untick *Replace /who output*. Type `/who 60`, then press Search on the Who tab within a second, so the server leaves the second query unanswered.
- **Expect:** About 2 seconds after the unanswered query the chat says no reply came, the line says the search is not complete, and the button reads "Try again in 3 s", then "Try again". Put both settings back.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-8.**

- **Client:** WoW Forever
- **Do:** Card > Inspecting: untick *Inspect automatically*, target another player out of combat and open their window card from Who or Search; then press **More** > Inspect. Untick Capture > *Record in the open world* and look at the Inspecting tab again.
- **Expect:** No automatic inspect while it is off (Gear stays as it was), but Inspect still fills it. *Inspect nearby players*, *Read statistics when inspecting* and *Re-inspect delay* are grayed while Inspect automatically is off, and all four while Record in the open world is off.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-9.**

- **Client:** WoW Forever
- **Do:** Card > Opening the card: untick each row in turn and try its way in (shift-click a name in chat; right-click a name in chat; right-click your target's frame).
- **Expect:** Each way in stops while its row is off (no full card, no Better Who menu entry, no look-up button) and comes back when it is ticked, with no `/reload`.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**SETTINGS-10.**

- **Client:** WoW Forever
- **Do:** Recruit > Message: type `Hey {name}, want a guild?` and press Enter, then press Whisper on a player in the Guilds tab's No guild view. Clear the message and press Whisper again.
- **Expect:** The chat box opens with your text, the player's name in place of `{name}`, unsent; with the message empty it types the default.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**SETTINGS-11.**

- **Client:** WoW Forever
- **Do:** Data > History: drag *Keep sightings for* from 30 to 7 and press No; drag it to 7 again and press Yes. Drag it back to 30.
- **Expect:** A shorter value asks first, naming the row and the value; No puts 30 back; Yes keeps 7 and the Search tab loses sightings older than a week within a few seconds. Raising it back asks nothing.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**SETTINGS-12.**

- **Client:** WoW Forever
- **Do:** Data > History: read the readout under *Stored history*; the clean-up's button stands between it and *Purge history…*, then press *Purge history…*, press No, press it again and press Yes (out of combat). Look at the Who tab's start page. Try the button once in combat.
- **Expect:** The readout shows people, sightings and the database size. The question names the contacts among what goes, and says the recent searches go and the saved ones stay. No changes nothing; Yes empties the Search tab and the Recent list, the readout drops to the people with stars, a note, a tag of your own or the *Always keep* mark, and those are still on their cards; the saved searches are still listed. In combat the panel's combat lock refuses the press and nothing is purged.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-13.**

- **Client:** WoW Forever
- **Do:** Data > History: set *Keep sightings for* to 180, then press the Data page's **Defaults**; press No, then press it again and press Yes. Then set *Keep people for* to 30 (Yes) and press **Defaults** again.
- **Expect:** The first press asks, saying history past the default limits is deleted; No changes nothing; Yes puts the three rows back to 90, 365 and 50 and sightings older than 90 days leave the Search tab within a few seconds. The last press only raises *Keep people for*, so it asks nothing and puts 365 back.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**SETTINGS-14.**

- **Client:** WoW Forever
- **Do:** On one character, set Data > *Keep sightings for* to 45. Log in on another character (or switch profile in Profiles) and open Data > History. Then press Profiles' reset and look again.
- **Expect:** Both characters and both profiles show 45: the retention is shared by every character, and a profile reset leaves it at 45. Each row's tooltip says it is shared by every profile. After the update from an older build, the rows show the longest value any of your profiles had.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**SETTINGS-15.**

- **Client:** WoW Forever
- **Do:** Set Capture > General > *In capital cities* to *Everyone but nameplates* and stand in a capital city with nameplates on for a minute, then open the Search tab. Target a player there and mouse over another. Set it to *Everyone*, walk through the crowd and look again. Put it back.
- **Expect:** At first no new row has that city from a nameplate; the two you pointed at are added. With *Everyone*, the crowd is recorded. Outside the capitals nameplates count either way.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-16.**

- **Client:** WoW Forever
- **Do:** Data > History, with nameplate sightings from a capital in your history (SETTINGS-15 leaves some): press **Clean up capital nameplates…**, answer No, press it again and answer Yes. Press it a third time.
- **Expect:** After a moment a question names the sightings and the players. No changes nothing. Yes prints how many went and the readout drops; players with stars, a note, a tag of your own, a group, an inspect or a contacted mark stay. The third press says there is nothing to clean up and asks nothing.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-17.**

- **Client:** WoW Forever
- **Do:** Press **Clean up capital nameplates…** in combat, and in test mode. Then press it out of combat, enter combat with the question up, and answer Yes.
- **Expect:** One line refuses each time, and nothing is removed.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-18.**

- **Client:** WoW Forever
- **Do:** With a large history (a few weeks in busy cities), accept the clean-up and keep moving while it works.
- **Expect:** No hitch. The numbers print a little later.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-19.**

- **Client:** WoW Forever
- **Do:** Card > Inspecting: untick *Read statistics when inspecting*, target a player not inspected in the last hour, wait ten seconds and read `/bwho diagnostics`. Tick it and target another.
- **Expect:** Unticked, `statistics asked` does not grow and the card has gear and no Statistics. Ticked, it grows by one.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-20.**

- **Client:** WoW Forever
- **Do:** Party Summary: untick *Show the party summary*, then tick it.
- **Expect:** Every other row on the page grays at once, and comes back.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-21.**

- **Client:** WoW Forever
- **Do:** Party Summary: untick *Open-world parties*. Group in the open world for more than two minutes and leave. Tick it and do it again.
- **Expect:** Nothing opens the first time, and `/bwho party` does not show that group. The summary opens the second time.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-22.**

- **Client:** WoW Forever
- **Do:** Change several rows on Party Summary and on Tooltip and press each page's **Defaults**. Change them again and press Reset all settings. Then change them on one profile, switch to another and back.
- **Expect:** Each reset puts the defaults back, and each profile keeps its own values.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-23.**

- **Client:** WoW Forever
- **Do:** Type `/bwho set tooltip.modifier alt`, `/bwho set tooltip.modifier sideways` and `/bwho set party.minMinutes 99`. Set both back afterwards.
- **Expect:** The first applies, the second is refused, and the third never goes past 30.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-24.**

- **Client:** WoW Forever
- **Do:** On a profile from an older build with *Record in capital cities* unticked, and one with only *Ignore nameplates in capital cities* unticked, log in with this build and look at Capture > General on each.
- **Expect:** *In capital cities* reads *Only players you look up* on the first and *Everyone* on the second. A profile where neither was changed reads *Only players you look up*. Its tooltip says what still works in a city. It is grayed while *Record in the open world* is off.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-25.**

- **Client:** WoW Forever
- **Do:** Data > History: lower Keep people for from 365 to 30 and leave the question up. Lower Maximum sightings per person from 50 to 10. Press No. Do both again and press Yes.
- **Expect:** When the second question appears, Keep people for goes back to 365 on the page. No puts Maximum sightings per person back to 50. Yes keeps 10, with Keep people for still at 365.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-26.**

- **Client:** WoW Forever
- **Do:** Data > History: lower Keep sightings for from 30 to 20, leave the question up, lower it to 10 and press No. Do it again and press Yes.
- **Expect:** The second question names 10. No puts 30 back, not 20, and the slider shows 30. Yes keeps 10.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-27.**

- **Client:** WoW Forever
- **Do:** Data > History: lower Keep people for from 365 to 30 and, with the question still up, type /reload. Open the page again. Then turn the addon off with /bwho disable, repeat, and turn it back on.
- **Expect:** Keep people for is 365 after each reload, and no player is missing from the Search tab.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-28.**

- **Client:** WoW Forever
- **Do:** Data > History: lower Keep people for from 365 to 30, leave the question up, attack a training dummy and press Yes. Leave combat and open the page.
- **Expect:** The combat notice prints once, the dialog closes and Keep people for is 365.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-29.**

- **Client:** WoW Forever
- **Do:** Data > History: with every limit at its default, lower Keep people for from 365 to 30, leave the question up and press the page's Defaults. Lower it again and, with the question up, type /bwho disable. Then type /bwho enable.
- **Expect:** Both times the question closes by itself and Keep people for is 365.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-30.**

- **Client:** WoW Forever
- **Do:** Data > History: read the page from the top. Hover each row under Never delete, turn Seen often on and off, and turn Grouped with you off and on.
- **Expect:** The headings are How long to keep, Never delete and Stored history. Every row says its default. Groups it takes and Times seen it takes are gray while their rule is off. The line under the rows says how many people are kept, such as "21 of 1,510 people are kept", and changes with each rule.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-31.**

- **Client:** WoW Forever
- **Do:** With players in your history you grouped with more than 30 days ago, set Keep people for to 30 and answer Yes. Turn Grouped with you off and press No. Turn it off again and press Yes, then wait ten seconds and open the Search tab.
- **Expect:** The question says how many players would be deleted. No turns the row back on. After Yes those players are gone, unless a rating, a note, a tag, the Always keep mark or another rule keeps them.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-32.**

- **Client:** WoW Forever
- **Do:** Mark a player Always keep. Data > History > Purge history…: look at the question, tick its box, press No, and press the button again. Press Yes with the box not ticked. Then once more with it ticked.
- **Expect:** The box and its words stand inside the dialog, between the question and the buttons, and nothing overlaps. It is not ticked when the question comes back. The first Yes leaves the marked player with the mark and no history; the second leaves nobody. No other addon's or game's question shows the box after.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-33.**

- **Client:** WoW Forever
- **Do:** Turn In your guild on with a character in a guild, and look at a guild member's card. Log in with a character in another guild and look at a member of each guild. Leave a guild with a character, wait ten seconds and look again.
- **Expect:** The lock says "in your guild" for the members of both guilds, and for the guild you left only while another of your characters is in it.
- **Result:** ruled passed (owner, 2026-12-27)

**SETTINGS-34.**

- **Client:** WoW Forever
- **Do:** Log in with *Keep sightings for* never changed, or left at 30, and open Data > History, then look at the Search tab's footer. Set *Keep sightings for* to 14 (Yes), `/reload` and look again. Set it to 30, `/reload` and look once more. Put it back.
- **Expect:** The row reads 90 on the first look and the footer says "kept 90 days". 14 is still 14 after the reload, and 30 is still 30.
- **Result:** pass (owner, 2026-12-30)

**SETTINGS-35.**

- **Client:** WoW Forever
- **Do:** On Capture > Never record type a zone in *Add a zone* and press Enter. Type another and press the box's **Okay** button. Type the first one again and press Enter.
- **Expect:** It is a plain settings box: no Save button and no colored edge. Both zones are in the list. The repeat prints that it is already on the list and adds nothing.
- **Result:** pass (the owner's word, 2027-01-01)

**SETTINGS-36.**

- **Client:** WoW Forever
- **Do:** On Recruit type in *Recruit message* and press Enter. Type again and press the box's **Okay** button. Then tick *Ignore settings panel* and look at the box again.
- **Expect:** It is a plain settings box: no Save button and no colored edge, and with *Ignore settings panel* ticked it has the game's own look. Both ways store the message, and it is there after `/reload`.
- **Result:** pass (the owner's word, 2027-01-01)

**SETTINGS-37.**

- **Client:** WoW Forever
- **Do:** Store a *Recruit message*, then change to another profile. Do it again with a copy and with a reset.
- **Expect:** Each time the box shows the message of the profile you are on now.
- **Result:** pass (the owner's word, 2027-01-01)

**SETTINGS-38.**

- **Client:** WoW Forever
- **Do:** Before the update untick *Show Better Who on unit menus* on the old Hooks page. After it open Card > Opening the card. Tick the row again and untick *Shift-click a name in chat*, then press the page's **Defaults**.
- **Expect:** There is no Hooks page. The first row is still unticked after the update. The page opens on this tab, its three rows on two lines. **Defaults** ticks all three, and its tooltip names the ways to open the full card.
- **Result:** pass (the owner's word, 2027-01-01)

**SETTINGS-39.**

- **Client:** WoW Forever
- **Do:** Open Party Summary and read the slider under *For these groups*, then hover it.
- **Expect:** It reads **Shortest group (minutes, 0 = any)** on one line and stands where you left it. The tooltip still says that 0 asks about every group.
- **Result:** pass (the owner's word, 2027-01-01)

**SETTINGS-40.**

- **Client:** WoW Forever
- **Do:** Open Tooltip and read its second section. Untick *Show rating*, point at a player you gave stars, and tick it again.
- **Expect:** The heading is **What the tooltip shows**, over *Show rating* and the list of lines. The stars beside the title go and come back.
- **Result:** pass (the owner's word, 2027-01-01)

**SETTINGS-41.**

- **Client:** WoW Forever
- **Do:** Open Data > History and hover the ten rows. Read *Stored history* from its heading down.
- **Expect:** Each tooltip opens with "Account-wide: shared by every profile." Under *Stored history* come the note on the clean-up in small dim text, the readout, **Clean up capital nameplates…** and **Purge history…**, with the same gaps as the rest of the page.
- **Result:** pass (the owner's word, 2027-01-01)

## Test mode

**TEST-1.**

- **Client:** WoW Forever
- **Do:** `/bwho test`, then `/bwho test`.
- **Expect:** The window opens with the amber test strip under its title bar, then closes with test mode off.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**TEST-2.**

- **Client:** WoW Forever
- **Do:** Turn test mode on, enter combat.
- **Expect:** Test mode ends and the window it opened closes, with one chat line.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**TEST-3.**

- **Client:** WoW Forever
- **Do:** Turn test mode on and visit every tab: Who, Guilds (and No guild), Search, Insights. Click a few people.
- **Expect:** Only sample players (names starting Sample or Mock): a sample search, three saved and several recent ones, sample guilds with one very long name, a recruit marked contacted, level-ups, filled figures. Cards show titles, guild ranks, gear, talents, professions and PvP figures as this client has them (20-player and 40-player raid boss kills), Deadmines runs, whispers and trades, a note and tags. "Seen by" shows Sampleself, never your character.
- **Result:** ruled passed (owner, 2026-12-27)

**TEST-4.**

- **Client:** WoW Forever
- **Do:** In test mode, on a sample player's card press Whisper and Invite; in the No guild view press Whisper. Write a note on a sample player. Turn test mode off.
- **Expect:** Each action prints one line saying a sample player is not real, and nothing is sent. With test mode off the window shows your own history again, with no sample player and no note left behind.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**TEST-5.**

- **Client:** WoW Forever
- **Do:** In test mode, target or mouse over a few real players (or run a real `/who`), then turn test mode off.
- **Expect:** Those players are in your history: what Better Who saw while test mode was on was still recorded.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**TEST-6.**

- **Client:** WoW Forever
- **Do:** In a city, turn test mode on, then target a real guilded player you have never seen (or `/who` their
  name). Turn test mode off and open their card and the Search tab.
- **Expect:** Their sighting shows the zone and the guild you saw them in, and "seen by" names your character,
  never a sample zone, guild or name, and never a blank zone.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**TEST-7.**

- **Client:** WoW Forever
- **Do:** Turn test mode on, open a sample player's window card and start typing a note. Without pressing Enter, end test mode with `/bw test`.
- **Expect:** The card closes with the sample world. No sample player and no note is left in your history, and no Lua error.
- **Result:** ruled passed (owner, 2026-12-27)

**TEST-8.**

- **Client:** WoW Forever
- **Do:** Turn test mode on, open a sample player's window card and start typing a note. Without pressing Enter, get into combat.
- **Expect:** Test mode ends with the fight and the card closes. After it, no sample player is in your history.
- **Result:** ruled passed (owner, 2026-12-27)

**TEST-9.**

- **Client:** WoW Forever
- **Do:** Turn test mode on, open a sample player's window card and start typing a note. Without pressing Enter, untick Enable Ka0s Better Who in the settings. Tick it again.
- **Expect:** The window closes with the addon. Enabled again, no sample player and no note is in your history.
- **Result:** ruled passed (owner, 2026-12-27)

**TEST-10.**

- **Client:** WoW Forever
- **Do:** With test mode off, open a real player's full card, type a note without pressing Enter, and tick Test mode in the minimap button's menu. Turn it off again.
- **Expect:** The note is still in the real player's box, not saved, and Enter saves it. Nothing typed in test mode is on them afterwards.
- **Result:**

**TEST-11.**

- **Client:** WoW Forever
- **Do:** With no search run, type half a search in the box (do not press Enter). Turn test mode on and off again.
- **Expect:** In test mode the box shows the sample search. Afterwards your own text is back in it.
- **Result:** ruled passed (owner, 2026-12-27)

**TEST-12.**

- **Client:** WoW Forever
- **Do:** Run a real search and set a Class filter. Turn test mode on, set another filter there, and turn it off.
- **Expect:** The sample search starts with no filter. Afterwards your own results are back, narrowed by your own filter.
- **Result:** ruled passed (owner, 2026-12-27)

**TEST-13.**

- **Client:** WoW Forever
- **Do:** Run a real search, then type half of another in the box without sending it. Turn test mode on and off again.
- **Expect:** In test mode the box shows the sample search. Afterwards your own results are back and your half-typed text is in the box.
- **Result:** ruled passed (owner, 2026-12-27)

**TEST-14.**

- **Client:** WoW Forever
- **Do:** Turn test mode on, click into the search box and press the Search button without changing the text.
- **Expect:** A real search runs, and the box keeps the text that was searched, while it runs and after the reply.
- **Result:** ruled passed (owner, 2026-12-27)

**TEST-15.**

- **Client:** WoW Forever
- **Do:** In test mode press **Pop out** on a sample player's card, then on the full card **See all** beside Whereabouts, Interactions and Statistics, **See gear** and **See talents**. Right-click the strip of the last one and choose **End test**. Do the same with the full card's strip.
- **Expect:** The full card and each of the five windows have the amber test strip right under the title bar, its words readable, nothing under it cut off. Its menu opens over the window. End test ends test mode and closes the windows that showed sample players.
- **Result:** ruled passed (owner, 2026-12-27)

**TEST-16.**

- **Client:** WoW Forever
- **Do:** Open the full card of a real player you have seen (shift-click). Turn test mode on with `/bwho test`, then off.
- **Expect:** While test mode is on the full card has the test strip and the player reads as never seen. Off again, the strip is gone and the player's own figures are back.
- **Result:** ruled passed (owner, 2026-12-27)

**TEST-17.**

- **Client:** WoW Forever
- **Do:** `/bwho test`, then `/bwho party`. Turn test mode off.
- **Expect:** The summary of a raid in Barrow Deeps, with the test strip under its title bar. Four sample players show at once and the footer says "4 of 9 shown, scroll for more"; the wheel brings the other five. It closes with test mode.
- **Result:**

**TEST-18.**

- **Client:** WoW Forever
- **Do:** In test mode look at the Rating column of Search and open the card of a player with five stars.
- **Expect:** Players with five, four and one star, and many with none. The card has a Tank tag in the info color beside the other tags.
- **Result:** ruled passed (owner, 2026-12-27)

**TEST-19.**

- **Client:** WoW Forever
- **Do:** With a large history of your own, turn test mode on, open Search and get into a fight. Do the same on Insights and Guilds.
- **Expect:** Test mode ends and the sample players leave the tab at once, with the paused words in their place. Your own history shows after the fight.
- **Result:** ruled passed (owner, 2026-12-27)

**TEST-20.**

- **Client:** WoW Forever
- **Do:** Turn on test mode on the Who tab.
- **Expect:** The line over the sample results says "Not complete" and names some levels that got no answer.
- **Result:** ruled passed (owner, 2026-12-27)

**TEST-21.**

- **Client:** WoW Forever
- **Do:** Turn on test mode and open sample players' cards from the Search tab, among them the one with four stars.
- **Expect:** One has a lock whose tooltip gives several reasons, "marked Always keep" among them, and some have no lock.
- **Result:** ruled passed (owner, 2026-12-27)

**TEST-22.**

- **Client:** WoW Forever
- **Do:** Turn test mode on and open Export from the Search tab, then from Insights. Turn test mode off with the dialog open. Then open Export in a simulation (`/bwho sim`).
- **Expect:** An amber strip under the title says the rows are samples, and no row is covered. When test mode goes off the strip goes and the dialog shrinks back. In a simulation the strip is cyan. (BW-171, LibKa0s#171)
- **Result:** pass (owner-marked 2026-12-29)

**TEST-23.**

- **Client:** WoW Forever
- **Do:** Export while test mode is on. Turn test mode off while the copy window is open, then copy its text somewhere.
- **Expect:** The copy window carries the same strip, and it stays when test mode goes off, because its text is still samples. The copied text holds no such line. (BW-171, LibKa0s#171)
- **Result:** pass (owner-marked 2026-12-29)

**TEST-24.**

- **Client:** WoW Forever
- **Do:** Close the window. `/bwho test`, open Export from Insights and leave the dialog open. Click the Search tab, turn test mode off, and export the Current view from that dialog.
- **Expect:** The strip is gone, and the copied figures are of your own history, not the sample players. (BW-171, LibKa0s#171)
- **Result:** pass (owner-marked 2026-12-29)

**TEST-25.**

- **Client:** WoW Forever
- **Do:** Turn on test mode, open Search and set the date filter to Last 30 days, then back to Any time. On Guilds, open Mock Brigade and set Seen to Last 30 days, then Last 90 days.
- **Expect:** The player count goes down a little with Last 30 days and comes back with Any time. Mock Brigade has one member more with Last 90 days.
- **Result:** pass (the owner's word, 2027-01-01)

**TEST-26.**

- **Client:** WoW Forever
- **Do:** Turn on test mode and open the sample summary with `/bwho party`. Scroll to the player with one star and point at the "+N" behind their tags. Click their name and look at the tags and the note on the full card.
- **Expect:** In the summary the tags end in a "+N" whose tooltip names the rest, and none is cut or drawn over the button. The full card shows them all: "Stood in fire" and "Pulls before the tank" in the Caution color, "Rolled on everything" in the Bad color, "Always online" in the Good color and the role in the info color. The note is longer than its box and stays inside it in both places.
- **Result:** pass (the owner's word, 2027-01-01)

## Simulator

**SIM-1.**

- **Client:** WoW Forever
- **Do:** `/bwho sim`.
- **Expect:** The sim panel opens listing the scenarios who, guild, world, group, party and scan; `/bwho sim stop` says nothing is running.
- **Result:** pass (owner, 2026-12-30)

**SIM-2.**

- **Client:** WoW Forever
- **Do:** Tick Sim mode in Master controls, then untick it.
- **Expect:** The sim panel opens and closes.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**SIM-3.**

- **Client:** WoW Forever
- **Do:** Solo, out of combat, outside: `/bwho sim start who` and let it play.
- **Expect:** The window opens with the cyan sim strip. The Who tab shows a search for every level, then Continue steps for the parts it was split into, and ends with sixty sample players. Nothing is sent to the server. After `/bwho sim stop` the Who tab is back on your own start page and Search shows only your own history.
- **Result:** ruled passed (owner, 2026-12-27)

**SIM-4.**

- **Client:** WoW Forever
- **Do:** `/bwho sim start world` and let it play; watch the Search tab.
- **Expect:** The steps' details read 12 new, then 8 new and 6 deduped, then the target, who asks for a duel, the mouseover, whom you invite (nobody is really asked), one level-up (marked on the Search tab), the same player in another guild, and six in another zone. Then one of the town's players is inspected and a sample of the game's tooltip shows them with Better Who's gear line, though they were just met. The last step shows the tooltip of the one who leveled up. The duel and the invite are on those two players' cards. After `/bwho sim stop` none of them is in your history.
- **Result:** owner reported pass (2026-12-28)

**SIM-5.**

- **Client:** WoW Forever
- **Do:** `/bwho sim start group` and let it play; open a member's card.
- **Expect:** Four members get a group entry named The Deadmines, the tank's card shows Gear after the inspect step, the tank's Interactions show the invite you got, the healer shows one talk with a whisper each way and the mage one trade, and every entry closes when the group breaks up. The last step shows a sample of the game's tooltip over the window with the tank and Better Who's lines, gone when the simulation stops. After the stop none of it is in your history. Try Purge history… during the run: it refuses with one line.
- **Result:** owner reported pass (2026-12-28)

**SIM-6.**

- **Client:** WoW Forever
- **Do:** Try `/bwho sim start world` in a group, in an instance, in combat and with test mode on; with a session running, try `/bwho test`.
- **Expect:** Each start refuses with its own line; test mode refuses while the session runs.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**SIM-7.**

- **Client:** WoW Forever
- **Do:** `/bwho sim start world` and let it play. Take a name from the Search tab and type `/run print("\124Hplayer:NAME\124h[NAME]\124h")` with it. Shift-click the printed name, then **More** > Forget player, Yes. With the full card still open, `/bwho sim stop`.
- **Expect:** The full card opens for the simulated player and closes with the simulation. They are not in your history.
- **Result:** ruled passed (owner, 2026-12-27)

**SIM-8.**

- **Client:** WoW Forever
- **Do:** `/bwho sim start who`, press Stop, clear the box and press Enter, so the start page shows. `/bwho sim stop`.
- **Expect:** Your own saved and recent searches take the page's place at once, with an empty box and the right pane on its pick line. No Lua error.
- **Result:** ruled passed (owner, 2026-12-27)

**SIM-9.**

- **Client:** WoW Forever
- **Do:** `/bwho sim start who`, open a simulated player's card, press **Pop out** and then **See all** on the full card.
- **Expect:** The full card and the See all window have the cyan sim strip under the title bar. After `/bwho sim stop` both are closed.
- **Result:** ruled passed (owner, 2026-12-27)

**SIM-10.**

- **Client:** WoW Forever
- **Do:** `/bwho sim start party` and let it play to the end. Wait a few seconds, then `/bwho sim stop`.
- **Expect:** The summary opens by itself a few seconds after the last step, with the sim strip, The Deadmines and about 72 minutes. It closes with the simulation, and none of its players is in your history.
- **Result:** ruled passed (owner, 2026-12-27)

**SIM-11.**

- **Client:** WoW Forever
- **Do:** `/bwho sim start guild` and let it play.
- **Expect:** A sample guild shows whole after the second step. Then another guild finds 50, Continue counts down, the next part gets no answer, and the search ends with "Not complete" and the levels missing. After `/bwho sim stop` a search of your own is sent at once.
- **Result:** ruled passed (owner, 2026-12-27)

**SIM-12.**

- **Client:** WoW Forever
- **Do:** `/bwho sim start scan` and let it play to the end. Watch the full card and the panel's details.
- **Expect:** The first target counts as one new sighting. After the new character, whose Statistics say "Nothing counted yet", another character with the first target's name comes: the card says "Not scanned yet" and shows none of the gear read before. The last card, of a player of the other faction, says "Players of the other faction cannot be inspected." with no button, and that player is not on the simulation's Search tab.
- **Result:** pass (the owner's word, 2027-01-01)

## State

**STATE-1.**

- **Client:** WoW Forever
- **Do:** `/bwho disable`, then try `/bwho show` and the key binding; `/bwho enable`.
- **Expect:** Disabled: the window closes, each feature verb and the key refuse on one line. Enabled: everything works again.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**STATE-2.**

- **Client:** WoW Forever
- **Do:** Open a player's card, More > Copy name. With the copy window up, `/bwho disable`. `/bwho enable`, open the Search tab, Export, press Export so the text window shows, then `/bwho disable` again.
- **Expect:** Each time every Better Who window goes at once: the main window, the export window and the window with the text to copy. None comes back by itself after `/bwho enable`.
- **Result:** ruled passed (owner, 2026-12-27)

**STATE-3.**

- **Client:** WoW Forever
- **Do:** Somewhere with other players about, and in a capital with Capture > In capital cities at Everyone, open Guilds, then `/bwho disable` and `/bwho enable`, open the window on Guilds again and leave it open while new players are seen. Do the same on Search and Insights. On the Who tab's start page, resize the window after the off and on.
- **Expect:** The lists and figures take in the new sightings within a few seconds, as before turning it off. The start page's two tables follow the window's size while it is dragged.
- **Result:** ruled passed (owner, 2026-12-27)

**STATE-4.**

- **Client:** WoW Forever
- **Do:** With a large history, open Search and turn the addon off before the rows show. Turn it on and open the tab again. Do the same during a fight, and on Insights and Guilds.
- **Expect:** No error, and nothing happens while it is off. After it is on again the tab reads and shows its rows.
- **Result:** ruled passed (owner, 2026-12-27)

## Combat

**COMBAT-1.**

- **Client:** WoW Forever
- **Do:** In combat, open the settings panel and press Reset all settings.
- **Expect:** The panel refuses with one gray notice and resets nothing.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**COMBAT-2.**

- **Client:** WoW Forever
- **Do:** With a large history (more than 400 people), get into a fight. Open the window on the Search tab, then Insights, then Guilds. Stay in the fight for half a minute, then end it with the window open.
- **Expect:** Each tab says "Paused while you are in combat." and what shows when the fight ends ("Your history shows...", "Your figures show...", "Your guilds show..."), and the footer says it is paused. When the fight ends the words change to "Reading your sightings..." and the rows, figures or guilds follow. No error.
- **Result:** ruled passed (owner, 2026-12-27)

**COMBAT-3.**

- **Client:** WoW Forever
- **Do:** With a large history, /reload, open Search and get into a fight before the rows show (a very large history makes this easier). End the fight. Do the same on Insights and Guilds.
- **Expect:** The words change to the paused ones as the fight starts and back when it ends, and the read then finishes.
- **Result:** ruled passed (owner, 2026-12-27)

**COMBAT-4.**

- **Client:** WoW Forever
- **Do:** With a large history, open Search and wait for the rows. In a fight, sort by Level, group by Guild, fold a group, delete one sighting from the row menu and forget a player. Then change a filter. End the fight.
- **Expect:** The rows stay on show. The sort, grouping and fold work, the deleted sighting and the forgotten player go at once. The filter change shows the paused words, and its rows come after the fight.
- **Result:** ruled passed (owner, 2026-12-27)

**COMBAT-5.**

- **Client:** WoW Forever
- **Do:** With a large history, open Guilds and wait for the list. In a fight, sort by Name twice, click a small guild, then click No guild. End the fight. Then, with No guild's list on show, get into a fight and whisper a player from it with the Whisper button.
- **Expect:** The list sorts both ways. The small guild's detail opens. No guild says that the players without a guild show when the fight ends, and they do. The whispered player leaves the list during the fight.
- **Result:** ruled passed (owner, 2026-12-27)

**COMBAT-6.**

- **Client:** WoW Forever
- **Do:** In a fight, open a player's card, open the full card, hover a known player, run a /who from the Who tab, and export Search as Current view and as All data, once with the rows on show and once while the tab is paused.
- **Expect:** All of them work as out of combat. The export of a paused tab holds the players the filters on show ask for.
- **Result:** ruled passed (owner, 2026-12-27)

**COMBAT-7.**

- **Client:** WoW Forever
- **Do:** With a history of 200 to 400 people, open the Search tab in a fight. Delete a sighting from the row menu, forget a player, then change a filter. Open Insights and Guilds.
- **Expect:** Nothing says it is paused. The deleted and forgotten rows go at once, the filter works, and both tabs show their figures during the fight.
- **Result:** ruled passed (owner, 2026-12-27)

## Profile

**PROFILE-1.**

- **Client:** WoW Forever
- **Do:** Create a second profile with a different scale, switch between the two.
- **Expect:** The window's scale follows each profile.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

## Capture

**CAPTURE-1.**

- **Client:** WoW Forever
- **Do:** On each client, in the open world near other players: `/bwho diagnostics`, note the `capture` line, then target another player, mouse over a second and walk past a few with nameplates shown. `/bwho diagnostics` again.
- **Expect:** No Lua error. The `capture` line's `seen` and `new` have grown; targeting or mousing over the same player again inside the hour adds to `deduped`, not `new`; targeting a creature changes nothing.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**CAPTURE-2.**

- **Client:** WoW Forever
- **Do:** On each client, join a group with at least one other player nearby, wait two seconds, `/bwho diagnostics`.
- **Expect:** No Lua error; `new` (or `deduped`) has grown by the members in sight.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**CAPTURE-3.**

- **Client:** WoW Forever
- **Do:** Enter a dungeon with a group, fight a few packs with nameplates shown, then `/bwho diagnostics`.
- **Expect:** No Lua error and no secret-value error at any point; `skipped` may grow (secret names inside the instance are skipped), and the window and the game stay smooth while many plates appear.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**CAPTURE-4.**

- **Client:** WoW Forever
- **Do:** Untick Card > *Inspect nearby players*. Outside a capital city, with nameplates on, walk past a player who wears a title, without targeting them. Open their card from the Search tab. Target one with a title too, then one without.
- **Expect:** The card's name wears the title as the game writes it, before or after the name, and there is no gear and no talents: nobody was inspected. The one without a title has the plain name (probe P-TITLE on WoW Forever). Tick the setting again.
- **Result:** ruled passed (owner, 2026-12-27)

**CAPTURE-5.**

- **Client:** WoW Forever
- **Do:** Open the card of a guilded player you have just seen on a nameplate outside a capital city, and hover the header. Then `/who` someone you have never seen and open their card.
- **Expect:** The guild line reads like "<Night Watch> · Officer" and matches the rank in the game's own tooltip or guild list. A player of the other faction has the faction named in the header's tooltip. The one from `/who` has the guild and no rank.
- **Result:** ruled passed (owner, 2026-12-27)

**CAPTURE-6.**

- **Client:** WoW Forever
- **Do:** With *In capital cities* at its default, in a capital city join a group, inspect a player by hand, and run a `/who` for the city.
- **Expect:** The inspected player and the /who rows are on the Search tab. The members are on their cards as grouped with you, and are inspected.
- **Result:** ruled passed (owner, 2026-12-27)

**CAPTURE-7.**

- **Client:** WoW Forever
- **Do:** Add the zone you stand in to Capture > *Never record* and read the text above the list. With a player you have never met: press *Look up your target* on them, let them whisper you, trade with you and ask you for a duel. Then inspect a player you already know from their card. Look at the Search tab, `/reload`, and look again. Join a group with the first player, then take the zone off the list.
- **Expect:** The full card shows the stranger's gear, talents and statistics a moment later. They are in no list, and after the `/reload` their card is the never-seen one, with no whisper, trade or duel. The known player's gear is up to date. Once grouped the first player is in the history with that group. The text said all of this.
- **Result:** ruled passed (owner, 2026-12-27)

**CAPTURE-8.**

- **Client:** WoW Forever
- **Do:** Near players of the other faction, let their nameplates show, point at one and target one.
- **Expect:** None of them is on the Search tab, and `other faction` in `/bwho diagnostics` grows. The one in your group is recorded.
- **Result:** ruled passed (owner, 2026-12-27)

**CAPTURE-9.**

- **Client:** WoW Forever
- **Do:** With players of the other faction in your history from before this version, log in on the character that met them and wait a minute out of combat. Look for their races on the Search tab.
- **Expect:** They are gone with their sightings. One with a note, a rating, a tag of yours, a group, an inspect or a contact is still there, and so is everyone of your own faction.
- **Result:** ruled passed (owner, 2026-12-27)

**CAPTURE-10.**

- **Client:** WoW Forever
- **Do:** With a history that has sightings older than Data > History's Keep sightings for, get into combat, `/reload` during the fight and stay in combat for at least 20 seconds. Then leave combat and wait half a minute.
- **Expect:** No stutter from Better Who during the fight and no Lua error. After the fight the old sightings are gone from the Search tab.
- **Result:** ruled passed (owner, 2026-12-27)

## Groups

**GROUPS-1.**

- **Client:** WoW Forever
- **Do:** On each client, join a group with two other players, wait two seconds, `/bwho diagnostics`; `/reload`, `/bwho diagnostics`; then have one member leave and, after a minute, leave the group yourself. `/bwho diagnostics` once more.
- **Expect:** No Lua error. The `groups` line's `open` is the number of other members after joining and again after the reload (the reload continues the same entries), drops by one when the member leaves, and reads 0 once you are alone. (The card's *Grouped N×* tag and Interactions show these entries; probe P-INSTANCE.)
- **Result:** ruled passed (owner, 2026-12-27)

**GROUPS-2.**

- **Client:** WoW Forever
- **Do:** With a second player: whisper each other three times within a minute, invite each other, open a trade, ask each other to a duel from the menu. Whisper a Battle.net friend. `/bwho diagnostics`, then open the player's card.
- **Expect:** No Lua error. The `groups` line's `contacts` has grown. The card's Interactions list one whisper line with the count each way, the invites and the duels each with who asked, and the trade, each with the right time and place, all on one player. Nothing of what you wrote is anywhere, and the Battle.net friend has no line (probe P-CONTACT).
- **Result:** ruled passed (owner, 2026-12-27)

**GROUPS-3.**

- **Client:** WoW Forever
- **Do:** Form a group in a city and enter a dungeon together. Open a member's card and Interactions' See all.
- **Expect:** The group's line names the dungeon and the sub-zone.
- **Result:** ruled passed (owner, 2026-12-27)

**GROUPS-4.**

- **Client:** WoW Forever
- **Do:** Have a player you have never met whisper you, then open their card from the chat.
- **Expect:** The card knows their race and class, says nothing of having seen them, and shows the whisper under Interactions. Seen in the See all window is empty and says so. Target them: from now on they count as seen once.
- **Result:** ruled passed (owner, 2026-12-27)

**GROUPS-5.**

- **Client:** WoW Forever
- **Do:** Inside a boss fight or a keystone, have a group member whisper you, and whisper back. `/bwho diagnostics`.
- **Expect:** No Lua error and no secret-value error. A whisper whose name is secret there is not kept; the ones outside are.
- **Result:** ruled passed (owner, 2026-12-27)

**GROUPS-6.**

- **Client:** WoW Forever
- **Do:** With a history from the version before, that has groups with loot, log in. Open the card of someone who had looted. `/bwho diagnostics`.
- **Expect:** No Lua error. The groups are all there, no item is listed anywhere, and the stored schema is at least 5.
- **Result:** ruled passed (owner, 2026-12-27)

**GROUPS-7.**

- **Client:** WoW Forever
- **Do:** Type `/duel` and the name of a nearby player you already know, in lower case. Open their card.
- **Expect:** The duel is under Interactions, and the name reads as it did before.
- **Result:** ruled passed (owner, 2026-12-27)

## Party summary

**PARTY-1.**

- **Client:** WoW Forever
- **Do:** Finish a dungeon with a group, kill the last boss, walk out together and stay out for a minute without leaving the group.
- **Expect:** The party summary opens once, by itself: the dungeon, when you started, how long you were together and how many players. Leaving the group afterwards opens nothing more.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-2.**

- **Client:** WoW Forever
- **Do:** In a dungeon kill a boss, die to a later one, release and run back in.
- **Expect:** No summary opens on the way.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-3.**

- **Client:** WoW Forever
- **Do:** Group up in the open world, stay together for more than two minutes and leave. Then do it again and leave within two minutes.
- **Expect:** The first time the summary opens a few seconds later, headed by the zone and Open world. The second time nothing opens.
- **Seen so far:** 2026-12-27, WoW Forever: the first half, after 28 minutes in Mount Hyjal (owner). The second half is not run.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-4.**

- **Client:** WoW Forever
- **Do:** Leave a group of more than two minutes while you are in combat.
- **Expect:** Nothing opens in combat. The summary opens when combat ends.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-5.**

- **Client:** WoW Forever
- **Do:** In a dungeon kill a boss, `/reload`, then leave the dungeon and the group.
- **Expect:** The summary opens once, with the start time from before the reload.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-6.**

- **Client:** WoW Forever
- **Do:** Log out in a group. Come back more than ten minutes later, no longer in it.
- **Expect:** No summary opens.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-7.**

- **Client:** WoW Forever
- **Do:** Finish one dungeon, then a different one with the same group.
- **Expect:** Each gets its own summary, with its own place and start.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-8.**

- **Client:** WoW Forever
- **Do:** Play a battleground to its end, then a second one.
- **Expect:** One summary for each, with the players of your side in that match.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-9.**

- **Client:** WoW Forever
- **Do:** Finish a dungeon from the group finder, and a keystone.
- **Expect:** The summary opens as soon as the run is complete and you are out of combat (probe P-RUNDONE).
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-10.**

- **Client:** WoW Forever
- **Do:** In a summary give stars, add a tag, take it off, add another, and type a note. Press Enter in the note, then **Close**. Open that player's card.
- **Expect:** No row moved while you did it. The stars, the last tag and the note are on the card.
- **Result:**

**PARTY-11.**

- **Client:** WoW Forever
- **Do:** In a summary of more than four people type a note, scroll down and back, and read the cards of the people you passed. Then save the note.
- **Expect:** The note is in the box of the person it was typed for, not saved, and of nobody else. The list and its bar move smoothly. The footer says "1 not saved yet", and how many are shown once the note is saved.
- **Result:**

**PARTY-12.**

- **Client:** WoW Forever
- **Do:** In a summary click a name. Press Escape until nothing is open.
- **Expect:** The full card opens above the summary. Escape closes both.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-13.**

- **Client:** WoW Forever
- **Do:** Set Party Summary > *Show as* to Small notice. End a group and click the notice. End another and leave the notice alone. Set it back to Window.
- **Expect:** A notice says **Rate your group** with the place and the players. The click opens the summary. Left alone, the notice goes after 15 seconds.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-14.**

- **Client:** WoW Forever
- **Do:** Drag the summary, close it, and type `/bwho party`. With it open, press **Reset position** in General.
- **Expect:** It opens where you dropped it, and goes back to the center at once.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-15.**

- **Client:** WoW Forever
- **Do:** After logging in, before any group has ended, type `/bwho party`.
- **Expect:** One chat line says there is no party summary yet, and nothing opens.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-16.**

- **Client:** WoW Forever
- **Do:** Group with players whose role you know: with roles set if the client has them, else with a Mage, Warlock, Hunter or Rogue. After the summary hover the role tag, remove it, and group with that player again.
- **Expect:** Each has one Tank, Healer or DPS tag. Its tooltip says it came from the role they had. The removed one does not come back (probes P-ROLE and P-TREES).
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-17.**

- **Client:** WoW Forever
- **Do:** Look closely at a summary with long names, long guilds and several tags on one player, in each skin you use.
- **Expect:** Nothing overlaps or runs over an edge. Tags that do not fit become a chip like "+2" whose tooltip names them.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-18.**

- **Client:** WoW Forever
- **Do:** Log out in a dungeon group after a boss kill. Within ten minutes log in on another character, wait ten seconds, then log back in on the first and leave the group.
- **Expect:** Nothing opens on the other character. On the first the summary opens once, with the start from before the logout.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-19.**

- **Client:** WoW Forever
- **Do:** Queue for a battleground with a friend as a party. Play it to the end, stay grouped, and leave the party some minutes later.
- **Expect:** Nothing opens as you enter. One summary opens for the match, with your side. One opens as the party ends, with the friend alone and the party's own start.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-20.**

- **Client:** WoW Forever
- **Do:** In a dungeon kill a boss, step out for more than a minute, go back in and finish it.
- **Expect:** The summary opens once, a minute after you stepped out.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-21.**

- **Client:** WoW Forever
- **Do:** After a dungeon's summary invite someone new, stay grouped for more than two minutes, and leave the group.
- **Expect:** A second summary opens with the new player alone.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-22.**

- **Client:** WoW Forever
- **Do:** In a dungeon kill a boss, die, release, take the spirit healer outside and walk back in within a minute.
- **Expect:** No summary opens on the way.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-23.**

- **Client:** WoW Forever
- **Do:** In a summary of more than four people press **+ tag** on the second row and type a word. Turn the wheel one notch down, one more, then back up. Press **Close** without pressing Enter and open that player's window card.
- **Expect:** The word is on their row each time it is in view. After Close it is on their card in the open tag line, not saved, and no tag was added.
- **Result:**

**PARTY-24.**

- **Client:** WoW Forever
- **Do:** Type a tag in a summary of two people, click the other row's note box and press Escape until the window closes. Then open the summary again with `/bwho party`, press **+ tag**, type and press Escape in the box.
- **Expect:** The first tag's words are in their row again, not saved, and no tag was added. The second one is dropped and the window stays.
- **Result:**

**PARTY-25.**

- **Client:** WoW Forever
- **Do:** Log in, group up for more than two minutes and open someone's interactions window from their card. Leave the group and wait for the summary. Press Escape twice.
- **Expect:** The interactions window stays open as the summary opens. The first Escape closes it, the second the summary.
- **Result:** ruled passed (owner, 2026-12-27)

**PARTY-26.**

- **Client:** WoW Forever
- **Do:** With *Show as* on Small notice, end a group and turn test mode on while the notice is up. Then set Window, leave a summary open with a word in a note box and end another group.
- **Expect:** The notice goes with the start of test mode. The second summary opens only once the first is closed, and the note is on that person's card, not saved.
- **Result:**

**PARTY-27.**

- **Client:** WoW Forever
- **Do:** Finish a dungeon or leave a group of two minutes or more, and wait for the summary.
- **Expect:** A row for each of the others and none for you.
- **Result:** pass (the owner's word, 2027-01-01)

**PARTY-28.**

- **Client:** WoW Forever
- **Do:** In a summary type a note for one person and a tag for another, and save neither. Press **Close**, then `/bwho party`.
- **Expect:** Close's tooltip says the unsaved text is kept. Both texts are in their rows again, still not saved, and neither player has a new note or tag.
- **Result:** pass (the owner's word, 2027-01-01)

**PARTY-29.**

- **Client:** WoW Forever
- **Do:** In a summary type a note for the first person without saving, and give them stars. Type half a word for the second. Press **Close** and `/bwho party`.
- **Expect:** No row moves while the window is open. Reopened, the rated person is below the unrated ones, and each text moved with its person.
- **Result:** pass (the owner's word, 2027-01-01)

**PARTY-30.**

- **Client:** WoW Forever
- **Do:** Type in a note box and press Escape; type again and press Enter; type once more and press **Save**. Do the same in a **+ tag** line.
- **Expect:** Escape puts the stored note back, or drops the tag, and the window stays open. Enter and Save store it. The keys work the same in both boxes.
- **Result:** pass (the owner's word, 2027-01-01)

**PARTY-31.**

- **Client:** WoW Forever
- **Do:** In a summary of more than four people type a note and a tag for one, a note for another, and scroll both out of view. Save one, then the rest.
- **Expect:** The footer says "2 not saved yet" in the warning color, counting people and not boxes, in view or not. It goes down with each person finished and goes away at none.
- **Result:** pass (the owner's word, 2027-01-01)

**PARTY-32.**

- **Client:** WoW Forever
- **Do:** With a note typed and not saved in a summary, change the skin in the settings, through each one.
- **Expect:** The boxes, their Save buttons and the footer's count take the new skin's colors and can be read in each. The text stays, not saved.
- **Result:** pass (the owner's word, 2027-01-01)

**PARTY-33.**

- **Client:** WoW Forever
- **Do:** `/bwho test`, open the sample summary with `/bwho party`, type a note without saving and end test mode. Start test mode again.
- **Expect:** The sample person's box is empty of it, and nothing was stored on anyone.
- **Result:** pass (the owner's word, 2027-01-01)

**PARTY-34.**

- **Client:** WoW Forever
- **Do:** Set Party Summary > *Show as* to Small notice and end a group. Drag the notice by its text to a corner and let go. End another group, then press **Reset position** on General while the notice is up. Click it.
- **Expect:** The first notice comes at the top center, as always. The drag moves it and does not open the summary. The next one comes where you dropped it. **Reset position** puts it back at the top center, and the click opens the summary.
- **Result:** pass (the owner's word, 2027-01-01)

## Inspect

**INSPECT-1.**

- **Client:** WoW Forever
- **Do:** Untick Card > *Inspect nearby players*. On each client, out of combat, target another player in range, wait five seconds, `/bwho diagnostics`; target a second player, then the first again at once; `/bwho diagnostics`. Join a group of three or more, wait ten seconds, `/bwho diagnostics`.
- **Expect:** No Lua error. The `inspect` line's `sent` and `stored` grow by one for the first target (probe P-INSPECT), by one more for the second, and not for the first again (an hour has not passed). In the group, `sent` grows by one per member in range, at least two seconds apart, and `queued` reads 0 once they are done. Tick the setting again.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-2.**

- **Client:** WoW Forever
- **Do:** Target a player and start a fight before the inspect is sent (or target one in combat); `/bwho diagnostics` in combat and again after it. Then open Blizzard's inspect window on a player (right-click > Inspect) and target another player while it is open.
- **Expect:** No Lua error and no secret-value error. Nothing is sent in combat (`sent` does not grow until combat ends); a second or so after the fight the player you still target is asked for. With Blizzard's inspect window open, Better Who sends nothing and the window keeps its player; the player it shows is stored too (`stored` grows).
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-3.**

- **Client:** WoW Forever
- **Do:** Right after logging in near other players, target one in range whom you have not inspected and open their full card from the target frame's menu. Watch Gear for about four seconds.
- **Expect:** Gear appears within a second or two. While items are still loading the heading says "12 of 16 slots" and those slots are dim with dots; they fill in by themselves. Once all are read the heading is only how long ago.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-4.**

- **Client:** WoW Forever
- **Do:** Inspect a player with an empty slot (no neck, or a two-hander and no off hand). Hover that slot and a worn one.
- **Expect:** The empty slot is dim, its tooltip names it and says it is empty, and it is not counted as not loaded. The worn one has an edge in its quality's color and the item's own tooltip.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-5.**

- **Client:** WoW Forever
- **Do:** Inspect a hunter, or anyone with a ranged weapon or a wand, and count the gear slots.
- **Expect:** WoW Forever: seventeen slots, the last one Ranged, with the weapon in it.It does not show a shirt or a tabard.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-6.**

- **Client:** WoW Forever
- **Do:** Target a player and open their full card from the unit menu, then lose them at once (run out of range, or have them log off) while slots are still dim with dots.
- **Expect:** No Lua error. What was read stays on the card.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-7.**

- **Client:** WoW Forever
- **Do:** Out of combat, target one player in range and at once another, of a different honor level or rank. Wait ten seconds and open both cards. Do it again with another addon that inspects (or the game's inspect window) in between.
- **Expect:** Each card's PvP figures and talents are that player's own, never the other's. With something else inspecting in between a card may lack PvP figures, but it never shows someone else's.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-8.**

- **Client:** WoW Forever
- **Do:** Stand still in a crowded place outside the capitals with nameplates on, out of combat, for three minutes, targeting nobody. `/bwho diagnostics` at the start and the end. Open the cards of a few players near you. Then do the same in a capital city.
- **Expect:** No Lua error, no stutter, no sound and no window opens. The `nearby inspects` line's `sent` grows by about one every ten seconds and `noted` never passes 8. Some of the players near you now have gear and talents. In the capital nobody nearby is inspected, also nobody already in your history, so it does not grow.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-9.**

- **Client:** WoW Forever
- **Do:** In the first of those crowds untick Card > *Inspect nearby players*, wait a minute and read `/bwho diagnostics` twice. Target someone. Tick it again.
- **Expect:** `sent` on the `nearby inspects` line stops growing at once. The target is still inspected. Ticked again, it goes on as more nameplates appear.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-10.**

- **Client:** WoW Forever
- **Do:** With players around, start a fight and read `/bwho diagnostics` in it and after it. Then add the zone you are in to Capture > *Never record*, wait a minute with nameplates appearing, and read it again. Take the zone off the list.
- **Expect:** No nearby inspect is sent in combat, and they go on after it. None is sent in the listed zone.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-11.**

- **Client:** WoW Forever
- **Do:** In a crowd, inspect a player in the game's window and keep it open for a minute: look at the gear, the PvP tab, and open their talents from it. Close it.
- **Expect:** The window keeps showing the player you picked, its gear, figures and talents never change to someone else's and never go blank, and nothing is sent while it is open. Nearby inspects go on after you close it.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-12.**

- **Client:** WoW Forever
- **Do:** `/bwho diagnostics`, then out of combat target a nearby player not inspected in the last hour, open their card and wait ten seconds. `/bwho diagnostics` again.
- **Expect:** Gear comes first, then the talents, then Statistics, by themselves. The `statistics` line's `asked` and `stored` each grew by one, `timeouts` did not (probe P-STATS).
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-13.**

- **Client:** WoW Forever
- **Do:** Compare a card's gold, kills, battlegrounds and boss kills with the game's own comparison of statistics with that player.
- **Expect:** The same figures, gold to the gold piece (probe P-GOLD). A figure the game shows as "--" is not on the card.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-14.**

- **Client:** WoW Forever
- **Do:** Open the achievement window (on WoW Forever its statistics window too) and target a new player. Wait ten seconds, read `/bwho diagnostics`, close the window and read it again.
- **Expect:** The window's page and selection do not move and `asked` does not grow while it is open. It grows within a few seconds of closing it.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-15.**

- **Client:** WoW Forever
- **Do:** Target player B and at once open the game's own achievement comparison with player A.
- **Expect:** A's figures stay on the screen, and B's card never shows A's.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-16.**

- **Client:** WoW Forever
- **Do:** Open and close the achievement window once, let Better Who inspect someone, and open it again.
- **Expect:** It opens as always, with no Lua error.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-17.**

- **Client:** WoW Forever
- **Do:** Target a player and enter combat at once. After the fight stay near them for a few seconds.
- **Expect:** No Lua error, and nothing is asked for in combat. The statistics come after it while the player is still there.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-18.**

- **Client:** WoW Forever
- **Do:** After an update of the game or on a fresh history, inspect players of several classes one after the other in a crowded place, with no other addon inspecting.
- **Expect:** No hitch, the first of each class included. Each card has its PvP section, the first of each class too, where that player has PvP figures.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-19.**

- **Client:** WoW Forever
- **Do:** In a capital city, inspect a player from their card and press **Forget** there within two seconds. Wait ten seconds beside them without targeting them, then look for them on the Search tab and with `/who`. Do the same with another player and Data > *Purge history…*.
- **Expect:** Neither player comes back by themselves: no card, no statistics, not known in the search results. Inspected again, they are stored as new.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-20.**

- **Client:** WoW Forever
- **Do:** Group with a player who is far away and has not been inspected in the last hour, `/bwho diagnostics`, then meet up and stay within a few steps for a minute without targeting them. `/bwho diagnostics` again.
- **Expect:** The `inspect looks` line reads `waiting=true` while they are far away. Within a minute of meeting, their gear is on their card. Once every member is read it reads `waiting=false` and `looks` stops growing.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-21.**

- **Client:** WoW Forever
- **Do:** With members not inspected in the last hour, or *Re-inspect delay* at 300 and five minutes gone, start a ready check. Do it again by finishing a fight, then by killing a dungeon boss.
- **Expect:** Each time the members in range are inspected one after the other, out of combat only. Someone inspected within the delay is not asked again.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-22.**

- **Client:** WoW Forever
- **Do:** Untick Card > *Inspect nearby players*. Without targeting them, let a player you have not inspected trade with you, and another ask you for a duel. Tick it again.
- **Expect:** Each one's gear is on their card a few seconds later (probe P-WHEN).
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-23.**

- **Client:** WoW Forever
- **Do:** Inspect a friend who is about to level, let them gain the level within the hour, and target them again out of combat.
- **Expect:** They are inspected again at once: the card's gear reads a few seconds old.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-24.**

- **Client:** WoW Forever
- **Do:** In a raid in a capital city, with nameplates on, move about for some minutes, then press Inspect on the card of someone near you.
- **Expect:** No stutter. The one you asked for by hand is read next, before the members still waiting.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-25.**

- **Client:** WoW Forever
- **Do:** Inspect a player you know has killed dungeon bosses, then read `/bwho diagnostics`.
- **Expect:** The `boss kills in the last statistics` line gives how many figures came of those asked for. On WoW Forever write the numbers down (probe P-BOSSKILLS). With 0 the card still looks right: on WoW Forever each boss kill line reads 0 and its hover says the game may not have shown them.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-26.**

- **Client:** WoW Forever
- **Do:** With a history from before this version, target someone whose statistics were read less than *Re-inspect delay* ago. Wait ten seconds, look at their card, then target them again and read `/bwho diagnostics`.
- **Expect:** Their boss kills arrive without waiting the delay out. The second time `asked` does not grow.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-27.**

- **Client:** WoW Forever
- **Do:** In a raid most of whose members were inspected within the hour and never had their statistics read (tick *Read statistics when inspecting* once they are inspected), have a ready check called. Straight after it press Inspect on the card of a player outside the raid. Wait five minutes and read `/bwho diagnostics`.
- **Expect:** The player from outside gets their Statistics within seconds. Within the five minutes every member near you has theirs, or gave no answer. `asked` then stops growing until the next ready check or fight.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-28.**

- **Client:** WoW Forever
- **Do:** Group with one player near you and one who is offline or in another zone, and stand still for ten minutes. Read `/bwho diagnostics` at the start and at the end.
- **Expect:** `requested` and the statistics' `asked` grow by a handful at most, also when an item of the near one never loads.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-29.**

- **Client:** WoW Forever
- **Do:** In a group with one player near you and one far away, wait until the near one has gear on their card, then **More** > Forget player on them. Stand still for two minutes without pointing at them or targeting them, and look for them on the Search tab. Then target them and press Inspect on their card.
- **Expect:** They stay gone for the two minutes. The inspect by hand brings their gear back.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-30.**

- **Client:** WoW Forever
- **Do:** Join a raid and, while its members are still being inspected, untick Card > *Inspect automatically*. Read `/bwho diagnostics` twice, a minute apart. Tick it again.
- **Expect:** `sent` does not grow between the two.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-31.**

- **Client:** WoW Forever
- **Do:** With Lua errors on, open your achievement window and close it. Then inspect several players and wait a few seconds after each. Afterwards right-click a player and choose Compare Achievements.
- **Expect:** No Lua error naming Blizzard_AchievementUI, and the players' statistics are on their cards. The comparison window fills with that player's points and achievements as always.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-32.**

- **Client:** WoW Forever
- **Do:** With a history from before this version, open the statistics window of a player whose statistics were read then. Target them up close, wait ten seconds with the window open, and then target them again and read `/bwho diagnostics`.
- **Expect:** At first Reputation, Gear, Collection and the single battlegrounds read "not known", not 0, and a hover says to inspect them again; their gold, kills, duels, all battlegrounds and boss kills are there as before, also on the card. After the new read the figures fill in by themselves. The second time `asked` does not grow.
- **Result:** ruled passed (owner, 2026-12-27)

**INSPECT-33.**

- **Client:** WoW Forever
- **Do:** Log in, wait a few seconds out of combat and find yourself on the Search tab. Open your card, then See gear, See talents and See all under Statistics.
- **Expect:** You are listed with the source Inspect. The gear, the item level, the talent split, each talent, the PvP rank with its lifetime kills and the statistics are the ones your own character, talent and statistics windows show. The gear window draws you, without "Shown on your character".
- **Result:** pass (the owner's word, 2027-01-01)

**INSPECT-34.**

- **Client:** WoW Forever
- **Do:** With your card open, change a piece of gear. After ten seconds or more, enchant one or change a talent and apply it. Then place a talent point without applying it. Swap an item during a fight and leave the fight.
- **Expect:** Each change is on the card within about ten seconds with nothing pressed. The point that is not applied changes nothing. The swap made in the fight shows a moment after it ends.
- **Result:** pass (the owner's word, 2027-01-01)

**INSPECT-35.**

- **Client:** WoW Forever
- **Do:** On your card press Rescan, then More > Forget player and Yes. Change a piece of gear, wait fifteen seconds and look for yourself on the Search tab. `/reload` and look again.
- **Expect:** Rescan says "Rescanning" and your name, with no target needed. Forgotten, you stay out until the reload, and then you are back.
- **Result:** pass (the owner's word, 2027-01-01)

## /who hooks

**WHOHOOK-1.**

- **Client:** WoW Forever
- **Do:** On each client, with *Replace /who output* on (the default), type `/who 1-10`, then `/who` alone, then `/who n-"<a name you can see>"`.
- **Expect:** No Lua error. Each line opens Better Who; Blizzard's Who list does not open (the Looking For Group window) and no `/who` result line or "players total" line prints in chat (probes P-WHO4, P-WHO9). `/who` alone searches your zone and the levels around yours. `/bwho diagnostics` shows the people found recorded (the capture counters grow).
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**WHOHOOK-2.**

- **Client:** WoW Forever
- **Do:** On each client, untick Who > General > *Replace /who output*, then type `/who 1-10`. Tick it again afterwards.
- **Expect:** No Lua error. The `/who` goes to the game as without Better Who: its Who list opens with the results (or a small reply prints in chat), and Better Who opens beside the list (WHOHOOK-3). The results are still recorded. Then type a bare `/who`: the Who list opens with the default search (your zone and the levels around yours). With `/console taintLog 1` on, `Logs\taint.log` names no BetterWho line for either.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**WHOHOOK-3.**

- **Client:** WoW Forever
- **Do:** With Better Who closed, open Blizzard's Who list by hand (the Looking For Group window's Who tab) and search there; drag Better Who somewhere, close both, reopen Better Who with `/bwho show`. Then open the Who list again with Better Who already open.
- **Expect:** No Lua error. Better Who opens docked to the right of the Who list's window, or at its own place where less than 1200 of width is free there; the list fills with its own search, and the people it finds are recorded. After the drag Better Who reopens where it was dropped; with Better Who already open, opening the list does not move it. `/console taintLog 1` and a `/reload` leave no BetterWho line in `Logs\taint.log` (probe P-WHO9).
- **Result:** ruled passed (owner, 2026-12-27)

**WHOHOOK-4.**

- **Client:** WoW Forever
- **Do:** On each client, run a search in Better Who and let it finish. Turn *Replace /who output* off (Who > General), close Better Who and type `/who 1-5`. Then open Blizzard's Who list by hand and search there.
- **Expect:** After Better Who's search, the typed `/who` behaves as it does with no addon: its result lines print in chat (or Blizzard's own window opens, as the client does without Better Who); Better Who's search no longer routes it to the list (BetterWho#1). The Who list opened by hand still fills with its own search.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**WHOHOOK-5.**

- **Client:** WoW Forever
- **Do:** With Replace /who output on, search in Better Who for a rare name so the reply is small. Then `/bwho disable` and type `/who` with an exact name that gives one result. Then `/bwho enable` and search in Better Who again.
- **Expect:** No Lua error. While Better Who is on, its own searches print no /who lines in chat. While it is off, the typed /who shows its result as the game does by itself (the Who list or chat lines), nothing swallowed. After enabling, Better Who's searches are quiet again.
- **Result:** ruled passed (owner, 2026-12-27)

## Full card

**POPUP-1.**

- **Client:** WoW Forever
- **Do:** Shift-click in chat the name of a player you have inspected and given a note.
- **Expect:** No Lua error. A small "Better Who" window opens in the center of the screen with settings and close in its title bar. It shows the same sections as the window card, with no **+ tag**; then **Open in Search**, Whisper, Invite, Rescan and More.
- **Result:** pass (owner, 2026-12-30)

**POPUP-2.**

- **Client:** WoW Forever
- **Do:** Shift-click the name of someone you have never seen who is offline (an old chat line). Then do it for an online player you have never seen.
- **Expect:** Offline: the name, "No /who result; never seen", the note and the buttons but Invite. Online: the same at first, then level, race, class and guild within a second or two without reopening.
- **Result:** ruled passed (owner, 2026-12-27)

**POPUP-3.**

- **Client:** WoW Forever
- **Do:** Drag the full card by its title bar and shift-click another name. Drag it again, close it with Escape and shift-click a name.
- **Expect:** Each card opens in the center of the screen, wherever the last one was dragged.
- **Result:** ruled passed (owner, 2026-12-27)

**POPUP-4.**

- **Client:** WoW Forever
- **Do:** With the full card open, shift-click a second name. Then press its settings mark.
- **Expect:** The second player takes over the same full card where it stands, one popup on screen. The settings mark opens Better Who's settings.
- **Result:** ruled passed (owner, 2026-12-27)

**POPUP-5.**

- **Client:** WoW Forever
- **Do:** With the game's Settings, the character window, the bags and the world map windowed open, shift-click a name. Click the Settings window so that it covers the card, then shift-click the same name.
- **Expect:** The card opens in front of all of them, and comes back to the front the second time without moving.
- **Result:** ruled passed (owner, 2026-12-27)

**POPUP-6.**

- **Client:** WoW Forever
- **Do:** With the full card open and dragged somewhere odd and the Better Who window too, open General and press **Reset position**.
- **Expect:** Both go back to the center at once.
- **Result:** ruled passed (owner, 2026-12-27)

**POPUP-7.**

- **Client:** WoW Forever
- **Do:** In the full card type a note and press Enter. Change it and press Escape. Change it again and shift-click another name. Go back to the first player.
- **Expect:** Enter saves and Escape puts the saved note back. The last change is still in the first player's box, not saved, and never on the second.
- **Result:**

**POPUP-8.**

- **Client:** WoW Forever
- **Do:** Out of combat, right-click a player in range > Better Who, someone whose last inspect is old or missing. Read Gear's age. Then open the full card of the same player when they are far away.
- **Expect:** In range: Gear is read again within a few seconds and says it was just inspected. Far away: the last known gear with its age, and no error.
- **Result:** ruled passed (owner, 2026-12-27)

**POPUP-9.**

- **Client:** WoW Forever
- **Do:** On a small screen (or at a high *Master scale*) open the full card of a player with every section. Turn the wheel over it, drag it, close it and open it again.
- **Expect:** It is no taller than the screen. The wheel scrolls to the last button and a thin mark shows where you are. It opens in the center, at the top of the card.
- **Result:** ruled passed (owner, 2026-12-27)

**POPUP-10.**

- **Client:** WoW Forever
- **Do:** Pop a card out and give stars on the full card, with the window card still open. Then do it on the full card of someone you have never seen.
- **Expect:** Both cards show the same stars at once. The stranger keeps theirs after a `/reload`.
- **Result:** ruled passed (owner, 2026-12-27)

**POPUP-11.**

- **Client:** WoW Forever
- **Do:** Open a player's full card and press Rescan while they are your target up close.
- **Expect:** Rescan stands before More, on the same line as the other buttons. The figures are read again.
- **Result:** ruled passed (owner, 2026-12-27)

**POPUP-12.**

- **Client:** WoW Forever
- **Do:** Open the full card of a player you have inspected, with professions and statistics. Then shift-click the name of someone you have never seen.
- **Expect:** The first is wide: the gear on one line, then Talents beside Statistics, Professions beside PvE with PvP under it, and Whereabouts beside Interactions, both parts of a row starting on the same line, with the note and the buttons across the bottom. Nothing overlaps or is cut. The second is one narrow column and widens by itself when the `/who` reply lands.
- **Result:** ruled passed (owner, 2026-12-27)

**POPUP-13.**

- **Client:** WoW Forever
- **Do:** Close the full card. Shift-click someone never seen, and drag the narrow card to the right edge of the screen before the `/who` reply lands (or use a name that is not found and is then seen in the world).
- **Expect:** As it widens it moves left so that all of it is on the screen. Closed and opened again on someone else, it opens in the center.
- **Result:** ruled passed (owner, 2026-12-27)

**POPUP-14.**

- **Client:** WoW Forever
- **Do:** Open the Better Who window on Who, then on Guilds, then on Insights. Each time open a full card from chat and press Open in Search.
- **Expect:** The full card closes and the window shows that player on the Search tab each time.
- **Result:** ruled passed (owner, 2026-12-27)

**POPUP-15.**

- **Client:** WoW Forever
- **Do:** Shift-click someone never seen and start dragging the narrow card at once. Keep the button down until the `/who` reply lands, then let go.
- **Expect:** The card widens under the cursor and does not jump back to its old place. It stays where you let go, all of it on the screen.
- **Result:** ruled passed (owner, 2026-12-27)

**POPUP-16.**

- **Client:** WoW Forever
- **Do:** With the full card open and left where it is, look at three players you have inspected: one with everything known, one with a single profession, one low level with no talents. Then at someone with more professions than five, a craft given up among them, if you have one.
- **Expect:** Talents, Statistics, Professions, PvE, PvP, Whereabouts and Interactions stand the same way under the gear for all three. A part that was read and is empty says so in gray, such as "No talent points spent", with no link beside it. More professions than five push Whereabouts and Interactions down together, and nothing overlaps.
- **Result:** pass (owner, 2026-12-30)

**POPUP-17.**

- **Client:** WoW Forever
- **Do:** Open the full card of a player you have seen but never inspected, standing out of reach. Then of a player up close whom you have never inspected.
- **Expect:** Both have every part in its place from the start, each with "Not scanned yet" in the warning color, under a bar that says the same. When the inspect of the second lands the parts fill where they stand, and the card does not move.
- **Result:** pass (owner, 2026-12-30)

**POPUP-18.**

- **Client:** WoW Forever
- **Do:** On a small screen, or with a high *Master scale*, open the full card of a player with more to show than fits, and scroll it. Then of one that fits.
- **Expect:** The header stands still at the top and the rest scrolls under it to the last button. The card that fits has no scroll bar and does not move under the wheel.
- **Result:** ruled passed (owner, 2026-12-27)

**POPUP-19.**

- **Client:** WoW Forever
- **Do:** Click the guild's name in the header of the full card, then of the window card and of the gear window.
- **Expect:** The name lights up under the mouse. The window shows the Guilds tab with that guild open on the right and marked in the list, scrolled to it (also with other words in the filter box, or a guild last seen before the period), and the full card and the gear window are shut.
- **Result:** ruled passed (owner, 2026-12-27)

**POPUP-20.**

- **Client:** WoW Forever
- **Do:** In the full card type a note without saving, close the card, and shift-click the same name. Press **Save**.
- **Expect:** The text is there again, not saved. Save stores it, and the Search tab's card shows it.
- **Result:** pass (the owner's word, 2027-01-01)

## Popup hooks

**HOOKS-1.**

- **Client:** WoW Forever
- **Do:** On each client, with the chat edit box closed, shift-click a player's name in chat (someone you have seen, then someone offline you have never seen). Then open the edit box (press Enter) and shift-click a name again.
- **Expect:** No Lua error. With the edit box closed each click opens the full card, and only the game's own `/who` for that name is sent (one "1 player total" at most, never two; probe P-SHIFT). For an online player, `/bwho diagnostics` afterwards shows the capture count up by one whether the reply printed in chat or filled the Who list (try once with Blizzard's Who list closed since login, once after opening and closing it). With the edit box open the name goes into the edit box and Better Who stays shut.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**HOOKS-2.**

- **Client:** WoW Forever
- **Do:** On each client, right-click: a player's name in chat, a guild member's name in guild chat, your target (a player in range), a party member's frame, a raid member's frame, an enemy player, an NPC target and your own frame.
- **Expect:** No Lua error. Every menu on another player ends with a divider and a **Better Who** entry that opens the full card; on an inspectable unit `/bwho diagnostics` then shows the inspect counters grow. The NPC's menu carries no entry (probe P-MENU2); your own does since 2026-12-30 (HOOKS-8).
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**HOOKS-3.**

- **Client:** WoW Forever
- **Do:** Nothing: retired 2026-12-27 with the Retail client.
- **Expect:** Nothing.
- **Result:** retired (2026-12-27, with the Retail client)

**HOOKS-4.**

- **Client:** WoW Forever
- **Do:** On each client, untick the four rows of Card > Opening the card (on WoW Forever there are three), then repeat HOOKS-1..3. Tick them again afterwards. Finally `/console taintLog 1`, `/reload`, use each hook once, open and close the Group Finder and a few unit menus, and read `Logs\taint.log`.
- **Expect:** No Lua error. With the switches off, shift-click behaves as without Better Who, the menus carry no entry and the applicant rows no button. With them back on, the taint log names no BetterWho line.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**HOOKS-5.**

- **Client:** WoW Forever
- **Do:** Turn test mode on. Shift-click in chat the name of a real player you have a history with. Turn it on again and use **Better Who** on their menu.
- **Expect:** Test mode ends each time and the full card shows their real card, never "Never seen".
- **Result:** ruled passed (owner, 2026-12-27)

**HOOKS-6.**

- **Client:** WoW Forever
- **Do:** `/bwho sim start world`, and while it plays shift-click a real player's name in chat.
- **Expect:** The simulation stops and the full card shows the player's real card. None of its sample players is in your history.
- **Result:** ruled passed (owner, 2026-12-27)

**HOOKS-7.**

- **Client:** WoW Forever
- **Do:** Target a real player and `/bwho sim start world`. Press *Look up your target* at once. Start it again, let it play past *Target a player*, and press the key again.
- **Expect:** Each time the simulation stops and the full card shows the player you really have targeted, never a sample one.
- **Result:** ruled passed (owner, 2026-12-27)

**HOOKS-8.**

- **Client:** WoW Forever
- **Do:** Right-click your own frame and pick **Better Who**. Then target yourself, right-click the target frame and pick it again. Afterwards use *Set Focus* and *Target Marker Icon* from the same menu. Last, untick Card > *Show Better Who on unit menus* and right-click your frame.
- **Expect:** The menu ends with a divider and **Better Who**, as on any other player. It opens your own card with your gear and talents. The game's own entries still work with no blocked-action message. With the setting off the entry is gone.
- **Result:** pass (the owner's word, 2027-01-01)

**HOOKS-9.**

- **Client:** WoW Forever
- **Do:** Type `/run print(BetterWho.API.v1.OpenCard("Name"))` with the name of a player you have met, then one nobody has. Disable Better Who (`/bwho disable`) and type the first again. Enable it. With Ka0s Chat Sorter loaded, press *Better Who* on one of its ads.
- **Expect:** The first two print `true` and open the full card, the second saying the player was never seen. Disabled, it prints `false` and nothing opens. The ad's button opens the card of the player who wrote it.
- **Result:** pass (the owner's word, 2027-01-01)

## Tooltips

**TIP-1.**

- **Client:** WoW Forever
- **Do:** Hover the title bar's marks, the four tabs, and every button and column head of the Who tab, the start page's headings and each row's buttons included.
- **Expect:** Each answers with a tooltip that says what it does, never covering it or running off the screen: beside the window for a column head, above the control for the rest.
- **Result:** ruled passed (owner, 2026-12-27)

**TIP-2.**

- **Client:** WoW Forever
- **Do:** Hover every control of the Search and Insights bars and the Search tab's column heads.
- **Expect:** Each has a tooltip, a column head's beside the window. The menu buttons' tooltips carry their full words when the button cuts them, and one whose filter is on says so.
- **Result:** ruled passed (owner, 2026-12-27)

**TIP-3.**

- **Client:** WoW Forever
- **Do:** Hover every control on the Guilds tab, a guild's detail, and the recruiting view.
- **Expect:** Each has a tooltip, the detail's lines (Levels, Usually in, Online most, Grew) included.
- **Result:** ruled passed (owner, 2026-12-27)

**TIP-4.**

- **Client:** WoW Forever
- **Do:** Hover everything on a window card and on the full card: tags, figures, gear, talents, statistics, Whereabouts, Interactions, the links, Pop out, the note and its Save button, the buttons. Then hover everything in the windows See gear, See talents (in a fight) and See all open.
- **Expect:** Each has a tooltip. A tag's says where it comes from, a figure's what it counts, a cut line's shows it whole.
- **Result:**

**TIP-5.**

- **Client:** WoW Forever
- **Do:** Hover every field and button of the Build window, then the Search bar's grayed Save with the box empty and nothing searched.
- **Expect:** Each has a tooltip, the grayed Save too.
- **Result:** ruled passed (owner, 2026-12-27)

**TIP-6.**

- **Client:** WoW Forever
- **Do:** Hover everything in the party summary: a name, the stars, each tag, **+ tag** and its line, the note, both Save buttons, and Close with and without a note typed and not saved.
- **Expect:** Each has a tooltip, never running off the screen.
- **Result:**

**TIP-7.**

- **Client:** WoW Forever
- **Do:** Hover rows of Search, Guilds and the Who results, among them a player who gained a level, one you rated and one with a long guild or zone name.
- **Expect:** The name on top in its class color. Each fact on its own line with a bullet and a gold label. The source, a gained level and the rating each have their own color. What a click does is last, apart and gray. No bullet shows as an empty box, and a value that takes two lines goes on under its own words.
- **Result:** ruled passed (owner, 2026-12-27)

**TIP-8.**

- **Client:** WoW Forever
- **Do:** On a card hover the header, a tag of each kind, an empty gear slot, the talents, the statistics (a battleground and a boss kill line too) and the figures.
- **Expect:** Where there is more than one fact, a bulleted line each with a gold label. Won is green and lost red. A tooltip that is one sentence has no bullet.
- **Result:** ruled passed (owner, 2026-12-27)

**TIP-9.**

- **Client:** WoW Forever
- **Do:** On Insights hover a bar of each chart, a square of the heatmap, the busiest hour and the most seen player.
- **Expect:** Its name on top and what is counted under it with a bullet (players, sightings or groups). A class and a player wear the class color.
- **Result:** ruled passed (owner, 2026-12-27)

**TIP-10.**

- **Client:** WoW Forever
- **Do:** Hover a Search row, switch the skin in Ka0s settings, and hover it again. Do it with EllesmereUI's skin too if you have it.
- **Expect:** The labels, values and the gray last line take the new skin's colors at once, and all of them are easy to read.
- **Result:** ruled passed (owner, 2026-12-27)

**TIP-11.**

- **Client:** WoW Forever
- **Do:** On Who, run a search and point at a result, the progress line and both ends of the footer. Then Search, a row in a wide and in a narrow window, and each row of its right-click menu.
- **Expect:** Each says what it is. A row's tooltip has every fact, the same in both widths. Menu tooltips stand beside the menu and never cover it.
- **Result:** ruled passed (owner, 2026-12-27)

**TIP-12.**

- **Client:** WoW Forever
- **Do:** Guilds, point at a guild, its detail's name, members and classes. Insights, point at each tile, a day, an hour, Fewer and More, and scroll with the pointer on one.
- **Expect:** Each says what it counts, and the page still scrolls.
- **Result:** ruled passed (owner, 2026-12-27)

**TIP-13.**

- **Client:** WoW Forever
- **Do:** On both cards and in the statistics, talents and gear windows point at every figure, heading note and age. `/bwho party` and point at each header figure.
- **Expect:** None is without a tooltip, and clicks on names and links still work.
- **Result:** ruled passed (owner, 2026-12-27)

## Unit tooltip

**UNITTIP-1.**

- **Client:** WoW Forever
- **Do:** Point at a player you have rated, tagged, noted, grouped with and inspected.
- **Expect:** Under the game's lines and a thin line: Better Who in gold and a little larger, the stars on its right. Then the class icon with the class and talents in the class's color, the item level on the right, the tags in their colors, the note, *Last seen* and *Grouped*, and boss kills and PvP under small gold headings. No bullets.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-2.**

- **Client:** WoW Forever
- **Do:** With the default settings, point at a player you have never met and keep the mouse there for ten seconds.
- **Expect:** No Better Who lines at first. Once the inspect has landed their item level and talents appear, without moving the mouse. Never a "Last seen".
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-3.**

- **Client:** WoW Forever
- **Do:** Point at someone you last saw on another day.
- **Expect:** *Last seen* gives that place and how long ago it was.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-4.**

- **Client:** WoW Forever
- **Do:** Hover the same known player in the world, on a party or raid frame and on a nameplate, a few seconds each.
- **Expect:** The lines are there once each time, never doubled, and do not flicker.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-5.**

- **Client:** WoW Forever
- **Do:** Type `/console taintLog 1` and `/reload`. Set Tooltip > *Only while holding* to Shift, with no other reload. Point at a known player and press and let go of Shift, out of combat and in combat. Read `Logs\taint.log`, then set it back to No key.
- **Expect:** The lines come and go with the key. No Lua error, no blocked action, and no BetterWho line in the log.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-6.**

- **Client:** WoW Forever
- **Do:** Untick Tooltip > *Show in combat* and point at a known player in combat, then after it.
- **Expect:** No lines in combat. They are back when it ends.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-7.**

- **Client:** WoW Forever
- **Do:** On Tooltip, set each line to Never in turn while you check a well-known player, then all of them, and untick *Show rating*.
- **Expect:** Only that line goes each time and its row in the list is dimmed. With none left the Better Who header goes too.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-8.**

- **Client:** WoW Forever
- **Do:** With `/console taintLog 1` on, hover group members and enemy players in a dungeon or raid in combat for a minute. Then read `/bwho diagnostics` and `Logs\taint.log`.
- **Expect:** No Lua error and no BetterWho line in the log. The `unit tooltip` line counts the lines drawn and the hidden names (`secret`).
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-9.**

- **Client:** WoW Forever
- **Do:** Nothing: retired 2026-12-27 with the Retail client.
- **Expect:** Nothing.
- **Result:** retired (2026-12-27, with the Retail client)

**UNITTIP-10.**

- **Client:** WoW Forever
- **Do:** `/bwho disable`, point at a known player, then `/bwho enable` and point again.
- **Expect:** No lines while it is off. They are back after.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-11.**

- **Client:** WoW Forever
- **Do:** `/bwho diagnostics`, on each client.
- **Expect:** The `unit tooltip` line says `hook=postcall` or `hook=script`. Write down which one WoW Forever says (probe P-TIP).
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-12.**

- **Client:** WoW Forever
- **Do:** Stand beside a stranger for ten minutes and point at them now and then, with nameplates on. `/reload` and point again. Then lose sight of them for more than five minutes, come back and point.
- **Expect:** Whatever lines there are, no *Last seen* while you stand together, nor after the reload. After the break *Last seen* gives how long they were out of sight.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-13.**

- **Client:** WoW Forever
- **Do:** Rate and note a character of your own from another account or a friend's, have them delete it and make a new one with the same name, and point at it.
- **Expect:** No stars and no note in the tooltip. The card still shows both. After a new rating the tooltip shows them.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-14.**

- **Client:** WoW Forever
- **Do:** Type `/console taintLog 1` and `/reload`. Point at a player you never inspected and hold the mouse there until the lines come; do it on the player, on a party frame, and moving the mouse off just before they come. Then fight something and read `Logs\taint.log`.
- **Expect:** The lines join the tooltip, which grows to fit them. A tooltip you left fades out as usual and does not stay up. No Lua error, no blocked action, no BetterWho line in the log.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-15.**

- **Client:** WoW Forever
- **Do:** With EllesmereUI's tooltip on (or another tooltip skin), point at known and new players, and hold the mouse still for ten seconds.
- **Expect:** The Better Who lines are there once, readable in that skin, and stay while the skin adds its own lines (its item level, for one). Lines that find the skin's under them come at the next hover.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-16.**

- **Client:** WoW Forever
- **Do:** On Tooltip, drag lines up and down by their handles, one of them the whole way, and point at a well-known player after each. Click Defaults.
- **Expect:** The list follows the drag, and the tooltip has the new order at the next hover. A PvE or PvP line moved away from its group has its heading over it again. Defaults puts back the order and every choice.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-17.**

- **Client:** WoW Forever
- **Do:** Point at a well-known player and hold Shift, then let go. Set *Only while holding* to Ctrl and try Ctrl, Shift and both. Set it to Shift and try Shift.
- **Expect:** *Hold Shift for N more* names as many lines as Shift then adds. With Ctrl set, Ctrl shows the block and both keys all of it. With Shift set, Shift shows all of it at once.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-18.**

- **Client:** WoW Forever
- **Do:** With more than 20 players of one level inspected, point at a weakly and a well geared one, and at one of a level you inspected few of.
- **Expect:** The item level is gray or white for the weak one, orange or red for the strong one, and white for the last. The first hover after login may be white until the counts are there.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-19.**

- **Client:** WoW Forever
- **Do:** Set every line to Always. Point at someone inspected at the level cap with an empty slot or an item with no enchant, at someone of a guild you met others of, at someone who switched guilds, and at someone in a dungeon with you.
- **Expect:** Each line says what the card and the item tooltips say. A slot that takes no enchant is not counted. *Bosses in this dungeon* is there only where the game counts them.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-20.**

- **Client:** WoW Forever
- **Do:** Before updating, untick Note and Gear and talents under Tooltip > *Lines* and set *Only while holding* to Alt. Update and log in.
- **Expect:** *Your note* and *Class, talents and item level* are at Never, the other lines as they come, and the key is still Alt.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-21.**

- **Client:** WoW Forever
- **Do:** With Loot History and Search Master on, compare their tooltip headers with Better Who's. Do it with EllesmereUI's tooltip too, and after a skin switch.
- **Expect:** The same thin line, title size and gold in all three. Our stars keep the size of the lines.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-22.**

- **Client:** WoW Forever
- **Do:** Point at a player with every line turned on, one with boss kills of 5, 10, 20 and 40 players.
- **Expect:** The headings are General, PvE, PvP and Social in that order, and in PvE dungeon bosses over raid bosses, then the sizes turned on. Labels are clearly gray beside their values.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-23.**

- **Client:** WoW Forever
- **Do:** Under Tooltip > *Lines* drag a line within its section, then try to drag it into another.
- **Expect:** It moves within the section and never leaves it. The list looks like Consumable Master's: a handle and a box a row.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-24.**

- **Client:** WoW Forever
- **Do:** Point at an inspected player with boss kills and professions. Then turn on *20-player raid bosses* under Tooltip > *Lines*.
- **Expect:** PvE has "Dungeon bosses" and one "Raid bosses" over every size. Under *Primary professions* stands *Secondary professions* with Cooking, Fishing and First Aid. The size turned on has a line of its own as well.
- **Result:** ruled passed (owner, 2026-12-27)

**UNITTIP-25.**

- **Client:** WoW Forever
- **Do:** Point at a known player with something waiting for Shift, then at one with only a rating. Compare with Loot History's and Search Master's tooltips.
- **Expect:** A small gap under "Better Who" and the same one over "Hold Shift for N more", as in the other two; that line is a little smaller than the rest. Under a header with stars alone there is nothing. Never a whole blank line and never two gaps in a row.
- **Result:** owner reported pass (2026-12-28)

**UNITTIP-26.**

- **Client:** WoW Forever
- **Do:** Point at your own player frame and at your own character. Set every line under Tooltip > *Lines* to Always and point again.
- **Expect:** The Better Who block stands under your tooltip with your item level, talents, PvP and boss kills. Nothing says when you last saw or grouped with yourself, how you compare with yourself or how many of your guild you met.
- **Result:** pass (the owner's word, 2027-01-01)

## Diagnostics

**DIAG-1.**

- **Client:** WoW Forever
- **Do:** `/bwho diagnostics`.
- **Expect:** The debug console opens on the report: identity, settings, state, integrations, skin, rejected; no section says it raised.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**DIAG-2.**

- **Client:** WoW Forever
- **Do:** `/bwho perf`, start a capture, `/bwho show`, `/bwho perf finish`.
- **Expect:** During the capture `/bwho show` answers "Not available during a performance capture."; the report lists `windowRender` once the window is opened outside it.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001

**DIAG-3.**

- **Client:** WoW Forever
- **Do:** Log in with a history of some size, then `/bwho diagnostics`. Turn the addon off with `/bwho disable`, run `/bwho diagnostics` again, then turn it back on.
- **Expect:** Both reports have a line `history load: moment=loading screen; <ms> ms +<MB> MB (Store.Warm, <n> people)` in the identity part, with real figures and about as many people as the history holds. No section says it raised.
- **Result:** ruled passed (owner, 2026-12-27)

**DIAG-4.**

- **Client:** WoW Forever
- **Do:** `/bwho debug on`. Run a `/who` from the Who tab that passes the 50 cap, press **Continue** once and **Stop**. Type `/who` with a name, then search for nothing. Look somebody up in Blizzard's own Who list.
- **Expect:** The console has a line for each search started, each query sent, each reply with its rows and its split, the end, and the reason for the one that did not start. The typed `/who` says that it was taken over. The reply to Blizzard's list is "no search of ours".
- **Result:** pass (owner, 2026-12-28)

**DIAG-5.**

- **Client:** WoW Forever
- **Do:** `/bwho debug on`, then `/bwho debug` to see the console. Walk through a crowded capital for a minute, target three players of your own faction and one of the other, and target the last of them again.
- **Expect:** Each target has one line that names them and says whether they were recorded, and one targeted a second time is "seen here lately". The crowd adds no line per nameplate: at most one for each reason players are left out.
- **Result:** pass (owner, 2026-12-28)

**DIAG-6.**

- **Client:** WoW Forever
- **Do:** `/bwho debug on`. Forget a player from their card, delete one sighting in the Search tab, and press *Purge history…* under Data while test mode is on. Stay logged in until the clean-up after login has run.
- **Expect:** One line for the player, one for the sighting, one that says why the purge was refused, and one "prune over" with how many players and sightings it removed.
- **Result:** pass (owner, 2026-12-28)

**DIAG-7.**

- **Client:** WoW Forever
- **Do:** `/bwho debug on`. Open the window, go through its tabs, open a card, its full card and See gear, and close the window. Then `/bwho disable` and click the minimap button.
- **Expect:** One line for each of these, with the tab's or the player's name, and "window closed" at the end. After the disable a line says that the click was refused while disabled.
- **Result:** pass (owner, 2026-12-28)

**DIAG-8.**

- **Client:** WoW Forever
- **Do:** `/bwho debug on`. Open the Search tab and filter it by a name, go into a fight with the window open, change the filter, and leave the fight.
- **Expect:** One line with how many players and sightings the filter found, one as the fight starts and one as it ends. With a large history the first says that large reads are held, and one line says that the read waits. Nothing is repeated while the window stays open.
- **Result:** pass (owner, 2026-12-28)

**DIAG-9.**

- **Client:** WoW Forever
- **Do:** `/bwho debug on`. Target a player of your faction in range, wait for their inspect, and target them again. Open their card and press Rescan. Open the client's own inspect window on somebody else and press Rescan again.
- **Expect:** Each inspect has a line as it is sent and one line as its read ends, with how many tries it took, then one for the statistics. The second target says "fresh". While the client's window is open one line says that the queue waits, not one a second.
- **Result:** pass (owner, 2026-12-28)

**DIAG-10.**

- **Client:** WoW Forever
- **Do:** `/bwho debug on`. Join a group, run a dungeon to its end and let its party summary open. Leave the group. Whisper somebody, be whispered, and trade with somebody.
- **Expect:** Lines for who joined and left as counts, the run started, the dungeon entered, each boss, its completion and the summary, with what it waited for if it waited. One line for the first whisper each way and for the trade that says kept or why not, with no name and no word of it.
- **Result:** pass (owner, 2026-12-28)

**DIAG-11.**

- **Client:** WoW Forever
- **Do:** `/bwho debug on`. Type `/who` and a level. Shift-click a name in chat, once with no chat box open and once while typing. Press the *Look up your target* key with nobody targeted, then with a player targeted. Press Whisper on a card.
- **Expect:** The typed line was taken over. The first shift-click opens the card and the second says that it was left to the game because a chat box is open. The key says that no player was targeted, then whom it looked up. The button has a line with done=true.
- **Result:** pass (owner, 2026-12-28)

**DIAG-12.**

- **Client:** WoW Forever
- **Do:** `/bwho debug on`. Give a player stars, a tag and a note on their card. Save a search and run it twice. Hover a player with the tooltip block switched off, then on. Run `/bwho diagnostics` while a `/who` search waits for Continue, then `/bwho disable` and try to open the window.
- **Expect:** A line for the stars, the tag and the note with none of your words in it. The saved search is named by its number. One line says that the tooltip block is switched off, however many players you hover. The report has a line for the search, with how many of its queries were sent.
- **Result:** pass (owner, 2026-12-28)

**DIAG-13.**

- **Client:** WoW Forever
- **Do:** `/bwho debug on`. Take a piece of gear off and put it back on, out of a fight and then in one. Play on for ten minutes with fights, loot and skill-ups. Then forget yourself from your own card, change a piece of gear again and run `/bwho diagnostics`.
- **Expect:** `[Inspect]` says that your own character was read, that it waits in the fight, and that it was read after it. Between two fights that line does not repeat, however often gear and skills change. After the Forget it says that you are not read until the next login, and the report has `own character reading=false waiting=false forgotten=true`.
- **Result:** pass (the owner's word, 2027-01-01)

**DIAG-14.**

- **Client:** WoW Forever
- **Do:** `/bwho debug on`. Inspect a player of level 10 or more with Rescan on their card, and one below level 10. Search `/who` for your own name. With Ka0s Chat Sorter, press its *Better Who* button on a player, then `/bwho disable`, press it again and `/bwho enable`.
- **Expect:** The line of each inspect's end says `talents=read` or `talents=none spent` and `pvp=true` when their card shows the same, and `no answer` when the card says that they were not scanned. The `/who` has "who not recorded: your own character". The button has a line each time; the second says that the card was refused, stood down.
- **Result:** pass (the owner's word, 2027-01-01)

**DIAG-15.**

- **Client:** WoW Forever
- **Do:** `/bwho debug on` right after a login, with your own history of some size. Wait a minute out of a fight, then run `/bwho diagnostics`.
- **Expect:** One "prune over" says how many players and sightings it removed and how many of each to make room. The report has `history people=`, about as many as the `history load` line says, with the sightings and the constants of 200000 that the prune counted.
- **Result:** pass (the owner's word, 2027-01-01)

**DIAG-16.**

- **Client:** WoW Forever
- **Do:** `/bwho debug on`. On a player's card type a note and do not save it, then press **+ tag** and type a tag without adding it. Run `/bwho diagnostics`. Save both and run it again.
- **Expect:** The first report has `typed and not saved: notes=1 tags=1`, the second `notes=0 tags=0`. Each save has its `[Store]` line. The words of the note and of the tag are nowhere in the console.
- **Result:** pass (the owner's word, 2027-01-01)

**DIAG-17.**

- **Client:** WoW Forever
- **Do:** On a character with a profession, `/bwho debug on` right after a login. Raise the profession by a point or more, then open your own card. Fold the professions' header in the game's own skill window, close your card and open it again.
- **Expect:** "read your own character" ends in `skills=` with how many lines the game's skill list gave and at least `1 over the statistics`, and your card shows the profession as the skill window does. With the header folded the first figure is smaller, and the card shows the same skill. It never says `no list`.
- **Result:** pass (the owner's word, 2027-01-01)

## Degraded

**DEGRADED-1.**

- **Client:** WoW Forever
- **Do:** Rename `libs/LibKa0s` and log in.
- **Expect:** One chat line says LibKa0s did not load; `/bwho show` still opens a plain window; `/bwho enable` and `/bwho disable` still answer. Put the folder back.
- **Result:** ruled passed (owner, 2026-12-25), Retail 120107 + Forever 16001
