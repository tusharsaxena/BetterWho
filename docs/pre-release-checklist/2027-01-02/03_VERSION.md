# BetterWho: version, 2027-01-02

The level is as in the record of 2027-01-01. The notes now name the new tab names and the First Aid fix.

Base 2.2.0. Level: minor. Proposed: **2.3.0**. The owner confirms it; no number of theirs is in the attempt file.

## What sets the level

- b0541a65dd BW-SELF: keep your own character in the history, read as an inspected player
- 2f7fe7d1d2 BW-SELF: Better Who on your own frame's right-click menu
- 7d8e45fb6c BW-03: The cards tell what was not scanned from what is empty
- de914c2f94 RV-BW: re-vendor LibKa0s v1.148.0 and add Tool window scale
- 84d51c6027 SB-BW-03: the + tag line is an add box, and a new tag flashes green
- 5152d89173 SETTINGS D-5: the party summary's small notice can be dragged
- 83f62f5e64 CS-BWAPI: BetterWho.API.v1.OpenCard, the full card for other addons

## Where this differs from the helper

- 25e98358f3 was ranked minor for a new key in the addon's own list of statistics. It is a fix and no setting, so it sets nothing.
- a47f29c9b4 was ranked minor. It changes the diagnostics report and code structure only, so it sets nothing.
- d1d8f2c407 was ranked minor, but 9ca236f366 took its save box back, so it sets nothing.
- 9e97810416 was ranked minor. It reworks the tag line of 84d51c6027 and adds nothing of its own.
- b0541a65dd, 2f7fe7d1d2, 7d8e45fb6c, 5152d89173 and 83f62f5e64 were ranked patch. Each brings something new, so each is minor.

Nothing breaking was found, and the helper raised no flag. The new 90-day default is carried by schema step 11, which also changes a 30
the player chose on purpose.

## Every commit since 2.2.0-release, as the helper ranked it

| Commit | Level | Subject | Reason |
|---|---|---|---|
| a4ce204a90 | none | Record automated tests 20270102-022221 for 2.3.0 | touches only paths .pkgmeta ignores |
| 59c2741ae2 | none | Test and sim data, the look of 2027-01-02: nothing left to fix | touches only paths .pkgmeta ignores |
| 54bf11941d | none | Debug coverage check of 2027-01-02: nothing to fix | touches only paths .pkgmeta ignores |
| 6694236531 | none | Docs sync: the module map names what takes the Alchemy out of First Aid | touches only paths .pkgmeta ignores |
| cccf7c54b1 | none | CARD-75 and WINDOW-20: passed in game by the owner | touches only paths .pkgmeta ignores |
| 73a59579fa | patch | Rename the Search tab to Who and the History tab to Search | player files changed: two names |
| 25e98358f3 | patch | An alchemist's First Aid no longer has the Alchemy skill in it (#13) | player files changed: a fix |
| 0b16397dd8 | none | Record release checklist 2027-01-02 | touches only paths .pkgmeta ignores |
| e85c87ef1a | none | Record release checklist 2027-01-01 | touches only paths .pkgmeta ignores |
| ff7a975817 | none | Smoke tests: the open release checks passed, the owner's word 2027-01-01 | touches only paths .pkgmeta ignores |
| 0c6e26bedd | none | Pre-release: the owner waives the in-game capture for this release, 2027-01-01 | touches only paths .pkgmeta ignores |
| 9fa9d0732d | none | Record release checklist 2027-01-01 | touches only paths .pkgmeta ignores |
| b1d689c102 | none | Record automated tests 20270101-111820 for 2.3.0 | touches only paths .pkgmeta ignores |
| 39b9dc251c | patch | Docs sync: a forgotten character of yours comes back when its card is opened, too | player files changed, nothing new named |
| adae4f879e | none | Test and sim data, the look of 2027-01-01: nothing to fix | touches only paths .pkgmeta ignores |
| c82f347477 | none | Debug coverage check of 2027-01-01: nothing to fix, and the last bundle is closed | touches only paths .pkgmeta ignores |
| 5e86386107 | patch | DC-1: say what the game's skill list gave for your own card | player files changed, nothing new named |
| c7861d7403 | none | SETTINGS D-1: the item level's color limits and two short lists join the fixed-by-design register | touches only paths .pkgmeta ignores |
| daf51ea54b | patch | BW-025: mark five TOC lines LOAD-BEARING that said Conventional | player files changed, nothing new named |
| 0a6c72159d | none | Pre-release: the owner's answers to the last list, 2027-01-01 | touches only paths .pkgmeta ignores |
| 6716889a24 | patch | Docs sync: your own card's read and skills, the store's other files, and two stale comments corrected | player files changed, nothing new named |
| 3a8301d8bf | none | Test and sim data, a second look of 2026-12-31: nothing new to show, one case made to check what it says | touches only paths .pkgmeta ignores |
| b856fe86e9 | none | Debug coverage check, second pass of 2026-12-31: both rows are in, one small one waits for a ruling | touches only paths .pkgmeta ignores |
| 3862707f25 | patch | DC-1 + DC-2: say when a note or a tag was not saved, and how many wait | player files changed, nothing new named |
| ff608c2893 | none | SETTINGS: a second pass of 2026-12-31, against v2.154.0 | touches only paths .pkgmeta ignores |
| 4265094f66 | none | SETTINGS D-1: the green of a new tag joins the fixed-by-design register | touches only paths .pkgmeta ignores |
| 3a13c828d4 | none | Tests: six more suites stand their clock at the date their data is from | touches only paths .pkgmeta ignores |
| 17d9c7a466 | patch | TOC:modules/Self.lua:load-order: say what modules\Self.lua reads as it loads | player files changed, nothing new named |
| ebc1ec96e7 | none | Standards audit of 2026-12-31 against v2.154.0 | touches only paths .pkgmeta ignores |
| 1208ad4dfe | none | Docs: the WoW Forever quirks catalog is stamped v2.154.0 | touches only paths .pkgmeta ignores |
| 4036effb3e | none | Tests: the guild suite stands its clock at the evening its data is dated from | touches only paths .pkgmeta ignores |
| ad452ee01d | none | Pre-release: the owner's answers to the second list, 2026-12-31 | touches only paths .pkgmeta ignores |
| 2fa0383669 | none | Smoke: CARD-70 passed, the owner's check of the note box on LibKa0s v1.152.0 | touches only paths .pkgmeta ignores |
| 9ca236f366 | patch | SB-SET: LibKa0s v1.152.0: the save box is off the settings pages, and keeps its bottom line on the cards | player files changed, nothing new named |
| d3f7fda846 | patch | Your own card shows your skills as they are now, and reads you each time it opens | player files changed, nothing new named |
| 74c46bdd37 | patch | README: who is kept, whose faction is recorded, the clean-up buttons and EllesmereUI's look | player files changed, nothing new named |
| 70483557e6 | none | Docs sync: seven feature pages, Show rating, and what a profile switch applies | touches only paths .pkgmeta ignores |
| 3757248d1a | patch | Test mode: a sample raid that scrolls the party summary, tags of every tone and a long note | player files changed, nothing new named |
| 3478d1374d | none | Debug coverage check of 2026-12-31: the ten rows are in, two small ones wait for rulings | touches only paths .pkgmeta ignores |
| 186f1e5ffe | none | DC-10: list the scan bar's look as not traced on purpose | touches only paths .pkgmeta ignores |
| 0071545cc7 | patch | DC-7 + DC-8: say what the prune took to make room, and how full the history is | player files changed, nothing new named |
| ea8f8c2b13 | patch | DC-4 + DC-5 + DC-6 + DC-9: name what a read got, and four refusals | player files changed, nothing new named |
| 95d8ecfc11 | patch | DC-1 + DC-2 + DC-3: say when and why your own character is read, or is not | player files changed, nothing new named |
| 6d156a89f7 | none | SETTINGS: the inventory of 2026-12-31 counts the pages right | touches only paths .pkgmeta ignores |
| e0dbfc7f78 | none | SETTINGS: close the review of 2026-12-30 and record the pass of 2026-12-31 | touches only paths .pkgmeta ignores |
| 0f50ee34d9 | none | SETTINGS D-8: re-pin the Data page's two draw ceilings | touches only paths .pkgmeta ignores |
| 58e7cdd628 | patch | SETTINGS D-8: the words of Data > History | player files changed, nothing new named |
| 5d060afc9f | patch | SETTINGS D-7: the Tooltip page's second section is What the tooltip shows | player files changed, nothing new named |
| d4517347b3 | patch | SETTINGS D-6: Shortest group says what 0 means | player files changed, nothing new named |
| 49d35714ad | patch | SETTINGS D-3: Master controls' tooltips name everything they reach | player files changed, nothing new named |
| bfd4e7dd85 | patch | SETTINGS D-2: the Card page's Gear tab is Inspecting | player files changed, nothing new named |
| 06139d5296 | none | SETTINGS D-9: twelve fixed values join the fixed-by-design register | touches only paths .pkgmeta ignores |
| 5152d89173 | patch | SETTINGS D-5: the party summary's small notice can be dragged | player files changed, nothing new named |
| 01c3908e5d | patch | SETTINGS D-4: Master scale and Master opacity reach every open window at once | player files changed, nothing new named |
| 2bec84556c | patch | SETTINGS D-1: the ways to open the full card move to the Card page | player files changed, nothing new named |
| 9581e0385a | none | Ask about the missing load-order note on Self.lua | touches only paths .pkgmeta ignores |
| 856373df8b | patch | DEAD:core/WidgetsSetup.lua:NS.FooterMetric: remove an unused function | player files changed, nothing new named |
| 567f95252f | patch | DEAD:core/SkinSetup.lua:NS.SkinPanelIgnored: remove an unused function | player files changed, nothing new named |
| d8a04b8c23 | none | BW-022: drop the ignore line for a tools folder that never existed | touches only paths .pkgmeta ignores |
| 062a506332 | patch | BW-019: draw the two Guilds arrows as catalog icons | player files changed, nothing new named |
| fd7787330c | patch | BW-018: crop the tooltip's profession icons as the library does | player files changed, nothing new named |
| d7f57ac6ac | patch | BW-020: note why StoreKeep.lua loads after Store.lua | player files changed, nothing new named |
| f6094145fd | none | Standards audit of 2026-12-31 against v2.153.1 | touches only paths .pkgmeta ignores |
| 913533c8a0 | none | Name the command that judges the release gate | touches only paths .pkgmeta ignores |
| 2d86409179 | patch | Drop the unused export icon from the LibKa0s icons line | player files changed, nothing new named |
| 76933a6d20 | none | SB-BW-REV: the perf ceilings of the windows that build save boxes | touches only paths .pkgmeta ignores |
| a374b1299f | none | SB-BW-REV: the smoke rows say what the save boxes do | touches only paths .pkgmeta ignores |
| 9e97810416 | minor | SB-BW-REV: a tag being typed is the same line on the card and in the summary, and only the new tag turns green | reads as something new a player can use |
| e80a224b45 | patch | SB-BW-06: the docs and smoke checks follow the save boxes | player files changed, nothing new named |
| d1d8f2c407 | minor | SB-BW-05: Add a zone is a save box, and a profile change drops unsaved text | reads as something new a player can use |
| 2042ae759d | patch | SB-BW-04: the party summary's footer says how many people are not saved yet | player files changed, nothing new named |
| 84d51c6027 | minor | SB-BW-03: the + tag line is an add box, and a new tag flashes green | reads as something new a player can use |
| 450941483d | patch | SB-BW-02: the note is a save box, its unsaved text kept by person | player files changed, nothing new named |
| 99e1e92be5 | patch | SB-BW-01: re-vendor LibKa0s v1.151.0 | reads as a fix, re-vendor or wording change |
| fd357a8faa | none | Pre-release: LibKa0s findings filed upstream | touches only paths .pkgmeta ignores |
| 391f30867d | none | Pre-release: the owner's answers of 2026-12-31 | touches only paths .pkgmeta ignores |
| 1c35b2669f | none | Record release checklist 2026-12-31 | touches only paths .pkgmeta ignores |
| 683019098a | patch | README: the simulator's scenarios, the History filters, the More menu and the tooltip's order as they are | player files changed, nothing new named |
| 1e6619d566 | none | Docs sync: the scenarios, the setting names, the suites and the stores as they are today | touches only paths .pkgmeta ignores |
| cf23244a84 | patch | Simulator and test mode: a start outside the capitals, the other faction, a taken name and players not seen for a month | player files changed, nothing new named |
| 189c4c2a2b | none | Debug coverage check of 2026-12-30: ten rows wait for rulings | touches only paths .pkgmeta ignores |
| 4a01396514 | none | Settings review of 2026-12-30: nine questions, no code changed | touches only paths .pkgmeta ignores |
| b676f952ac | none | Standards audit of 2026-12-30 against v2.153.1 | touches only paths .pkgmeta ignores |
| 54a16d8a71 | none | Refresh the standards reference to v2.153.1 | touches only paths .pkgmeta ignores |
| cca5714962 | none | Re-vendor LibKa0s v1.150.0 | touches only paths .pkgmeta ignores |
| b068d9834f | none | Tests: the simulator's cases let go of timers an earlier suite left behind | touches only paths .pkgmeta ignores |
| 3226ed3a21 | none | Smoke: the owner passed the 17 checks of the 90-day retention and the card's scan states | touches only paths .pkgmeta ignores |
| 2f54c3d7c9 | patch | BW-02: keep the history small enough for its file to load | player files changed, nothing new named |
| 3c76bdcf98 | patch | BW-03: No talent points is believed below level 10 only | player files changed, nothing new named |
| 65f21244de | patch | BW-05: README: the scan states inside the Usage section's words | player files changed, nothing new named |
| 8d10c3c565 | patch | BW-04: Docs, smoke rows and the design for the scan states | player files changed, nothing new named |
| 7d8e45fb6c | patch | BW-03: The cards tell what was not scanned from what is empty | player files changed, nothing new named |
| 83f62f5e64 | patch | CS-BWAPI: BetterWho.API.v1.OpenCard, the full card for other addons | player files changed, nothing new named |
| a34a15c4f6 | patch | BW-01: keep sightings for 90 days by default | player files changed, nothing new named |
| 2f7fe7d1d2 | patch | BW-SELF: Better Who on your own frame's right-click menu | player files changed, nothing new named |
| 000436c075 | patch | BW-SELF: Look up your target opens your own card when you target yourself | player files changed, nothing new named |
| 1f8f6dc3b1 | patch | BW-SELF: the trees of an inspect to store in a function of their own | player files changed, nothing new named |
| 6958e18129 | patch | BW-SELF: the review's seven findings on your own character | player files changed, nothing new named |
| b0541a65dd | patch | BW-SELF: keep your own character in the history, read as an inspected player | player files changed, nothing new named |
| 19c1371ad5 | patch | R2-BW: re-vendor LibKa0s v1.149.0 and name this addon's own tool windows | reads as a fix, re-vendor or wording change |
| 0bb61becfb | none | Smoke: the owner passed the 6 checks of the 2026-12-28 issue batch | touches only paths .pkgmeta ignores |
| caf6ed86ac | none | Perf: the nameplate burst holds its clock, so its figures no longer change from run to run | touches only paths .pkgmeta ignores |
| 7acceb9b0a | patch | BW-171-F: an open export writes the rows its strip speaks of | player files changed, nothing new named |
| 3cc7e80063 | patch | BW-171: mark sample exports | player files changed, nothing new named |
| 9426b4a238 | patch | BW-169: draw the heatmap through LibKa0s | player files changed, nothing new named |
| de914c2f94 | minor | RV-BW: re-vendor LibKa0s v1.148.0 and add Tool window scale | reads as something new a player can use |
| 3e88ecb597 | none | Record the owner's smoke passes for DIAG-4 to DIAG-12 | touches only paths .pkgmeta ignores |
| 513a7d2c09 | patch | Link the README's License, Standard and Tests badges (LibKa0s#174) | player files changed, nothing new named |
| d4cbee71c7 | patch | DC-20: a card button that reaches another player leaves their name out of the trace | player files changed, nothing new named |
| 5607348a71 | none | Debug coverage 2026-12-28 closed: the ledger, and the session measured again | touches only paths .pkgmeta ignores |
| a47f29c9b4 | minor | DC-21 + DC-13: the report's ceiling moves for its three new lines, and the inspects' ask is under the complexity bound | reads as something new a player can use |
| 7dd65b9f4a | patch | DC-3: a name the game hides is in no debug line | player files changed, nothing new named |
| 95d7c0ec08 | patch | DC-13: the two inspect functions under the release's complexity bound again | player files changed, nothing new named |
| 61356ce26b | patch | DC-3 + DC-11 + DC-12 + DC-17: a talk is one line, and the sample world is none | player files changed, nothing new named |
| 7ec95b142a | patch | DC-3 + DC-10 + DC-11 + DC-12 + DC-21 + DC-23: say what the player changed, build no text while logging is off, and complete the report | player files changed, nothing new named |
| d80e713fe1 | patch | DC-18 + DC-20: say what became of a typed /who and of each way in | player files changed, nothing new named |
| 3615c6023e | patch | DC-15 + DC-16 + DC-17: follow a group from its start to its summary, and say what became of a contact | player files changed, nothing new named |
| b4da54dadd | patch | DC-2 + DC-13 + DC-14 + DC-24: one line for a read, and why an inspect or its statistics did not come | player files changed, nothing new named |
| 57ef7feb39 | patch | DC-9 + DC-19: say what a read of the history found, and that a fight holds it | player files changed, nothing new named |
| b31e975f74 | patch | DC-8 + DC-22: say which window, tab and card opened, and what is refused while off | player files changed, nothing new named |
| 89e96bd044 | patch | DC-6 + DC-7: say what left the history, by the prune or by hand | player files changed, nothing new named |
| c3266a8242 | patch | DC-5: say who was recorded, and why somebody was not | player files changed, nothing new named |
| 82374b1051 | patch | DC-1 + DC-4: say what a /who search did, and write no query out for a line while logging is off | player files changed, nothing new named |
| fdfd60638e | none | Debug coverage check 2026-12-28: what the log cannot explain, with the rulings | touches only paths .pkgmeta ignores |

## Release notes

Drafted by the version step from the commits since the tag, with the /humanize pass run over them. Not the owner's words.

- Added your own character to the history, which now keeps sightings for 90 days instead of 30. If yours was set to 30, it changes to 90<br>- Renamed the Search tab to Who, and the History tab to Search<br>- Cards now say which parts of a player haven't been scanned yet, and show a Rescan button while that player is close by<br>- Notes and tags are now saved only when you press Enter or Save. Anything you haven't saved stays in the box until you log out<br>- Fixed alchemists showing too much First Aid, and a very full history growing too large for the game to load

No perf sentence: the perf suite ran in the release battery.
