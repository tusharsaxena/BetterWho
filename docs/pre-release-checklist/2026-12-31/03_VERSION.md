# BetterWho: version, 2026-12-31

Base 2.2.0. Level: minor. Proposed: **2.3.0**. The owner confirms it; no number of theirs is in the attempt file.

## What sets the level

- de914c2f94 RV-BW: re-vendor LibKa0s v1.148.0 and add Tool window scale
- b0541a65dd BW-SELF: keep your own character in the history, read as an inspected player
- 2f7fe7d1d2 BW-SELF: Better Who on your own frame's right-click menu
- 7d8e45fb6c BW-03: The cards tell what was not scanned from what is empty

83f62f5e64 also adds `BetterWho.API.v1.OpenCard` for other addons.

## Where this differs from the helper

- a47f29c9b4 was ranked minor. It changes the diagnostics report and code structure only, so it sets nothing.
- b0541a65dd, 2f7fe7d1d2 and 7d8e45fb6c were ranked patch. Each brings something new a player can use, so each is minor.

Nothing breaking was found, and the helper raised no flag. The new 90-day default is carried by schema step 11, which also changes a 30 the
player chose on purpose.

## Every commit since 2.2.0-release, as the helper ranked it

| Commit | Level | Subject | Reason |
|---|---|---|---|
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

Drafted by the version step from the 56 commits since the tag, and checked against the /humanize skill's patterns. Not the owner's words.

- Added your own character to the history. Right-click your own frame and pick Better Who to see your card<br>- Cards now say which parts of a player haven't been scanned yet, and show a Rescan button while that player is close by<br>- Sightings are now kept for 90 days by default, up from 30. If yours was set to 30, it changes to 90<br>- Added a Tool window scale setting, which resizes the export, simulator, skin picker and debug windows<br>- Fixed a very full history growing too large for the game to load

No perf sentence: the addon ships `tests/perf.lua`, and the trial battery ran it. Accepted answers that change what a player sees may add a line.
