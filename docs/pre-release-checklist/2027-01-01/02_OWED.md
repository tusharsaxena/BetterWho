# BetterWho: owed before the release, 2027-01-01

## The owner, in game

39 smoke rows (B8), all new since 2.2.0 and blank. Run each or rule it, and write the result on its line.

- WINDOW-19, `docs/smoke-tests.md:246`: Look up your target, on yourself
- CARD-71, `docs/smoke-tests.md:999`: the + tag box: Save, Enter and the tones
- CARD-72, `docs/smoke-tests.md:1006`: one player in two cards at once, note and tag not saved yet
- CARD-73, `docs/smoke-tests.md:1013`: unsaved text follows its player, and goes with a reload
- CARD-74, `docs/smoke-tests.md:1020`: your skills on your own card, as they are now
- GLD-11, `docs/smoke-tests.md:1391`: the two Guilds buttons with their arrows
- PANEL-6, `docs/smoke-tests.md:1607`: the windows Tool window scale names
- PANEL-7, `docs/smoke-tests.md:1614`: Master scale and Master opacity on every open window
- PANEL-8, `docs/smoke-tests.md:1621`: the tooltips of Master scale, Master opacity and Reset position
- SETTINGS-35, `docs/smoke-tests.md:1868`: Add a zone is a plain settings box
- SETTINGS-36, `docs/smoke-tests.md:1875`: Recruit message is a plain settings box
- SETTINGS-37, `docs/smoke-tests.md:1882`: Recruit message follows a profile change
- SETTINGS-38, `docs/smoke-tests.md:1889`: the old Hooks rows on Card > Opening the card
- SETTINGS-39, `docs/smoke-tests.md:1896`: Shortest group says what 0 means
- SETTINGS-40, `docs/smoke-tests.md:1903`: the Tooltip page's second section and Show rating
- SETTINGS-41, `docs/smoke-tests.md:1910`: the words of Data > History
- TEST-25, `docs/smoke-tests.md:2089`: the date filters in test mode
- TEST-26, `docs/smoke-tests.md:2096`: the sample raid's tags and long note
- SIM-12, `docs/smoke-tests.md:2182`: the scan scenario played to its end
- PARTY-27, `docs/smoke-tests.md:2587`: no row for yourself in the party summary
- PARTY-28, `docs/smoke-tests.md:2594`: Close keeps unsaved text
- PARTY-29, `docs/smoke-tests.md:2601`: no row moves while the summary is open
- PARTY-30, `docs/smoke-tests.md:2608`: Escape, Enter and Save in the summary's boxes
- PARTY-31, `docs/smoke-tests.md:2615`: the footer counts people not saved yet
- PARTY-32, `docs/smoke-tests.md:2622`: unsaved boxes in every skin
- PARTY-33, `docs/smoke-tests.md:2629`: a note typed in test mode goes with it
- PARTY-34, `docs/smoke-tests.md:2636`: the small notice can be dragged
- INSPECT-33, `docs/smoke-tests.md:2869`: your own character on History and its card
- INSPECT-34, `docs/smoke-tests.md:2876`: your card follows a gear, enchant or talent change
- INSPECT-35, `docs/smoke-tests.md:2883`: Rescan and Forget player on yourself
- POPUP-20, `docs/smoke-tests.md:3062`: the full card keeps an unsaved note
- HOOKS-8, `docs/smoke-tests.md:3120`: Better Who on your own frame's menu
- HOOKS-9, `docs/smoke-tests.md:3127`: the card opened by another addon
- UNITTIP-26, `docs/smoke-tests.md:3404`: the block in your own tooltip
- DIAG-13, `docs/smoke-tests.md:3497`: the log on reads of your own character
- DIAG-14, `docs/smoke-tests.md:3504`: the log on inspects and refusals
- DIAG-15, `docs/smoke-tests.md:3511`: the log on a prune, and the history's size in the report
- DIAG-16, `docs/smoke-tests.md:3518`: unsaved text in the report
- DIAG-17, `docs/smoke-tests.md:3525`: the log on your own skills

One capture (B11): the unit tooltip's fill changed and has never been measured in game. Follow the steps of `/bwho perf` while you
point at players, then record it with `/dev-copilot:wow-perf-analysis`. You may waive it for this release instead, as you did for
2.2.0.

- `modules/UnitTip.lua`: `draw`, `gather` and `UnitTip.OnUnit`, which the game's tooltip runs for each player you point at (`modules/UnitTip.lua:548`). They now cover your own character, count hovers with no block, trace why there was none and draw the profession icons through the library.
- `core/CompatTooltip.lua`: `Compat.TooltipPlayer`, read by the same fill, no longer leaves your own character out.

## The owner, a decision

Confirm version 2.3.0 and its notes (03_VERSION.md). No question is open in the attempt file.

Warnings to read; none of them holds the release:

- W1: 12 older smoke rows are blank.
- CARD-2, `docs/smoke-tests.md:516`: write and remove a note and tags
- SETTINGS-1, `docs/smoke-tests.md:1630`: the settings sidebar
- TEST-10, `docs/smoke-tests.md:1984`: a note typed before test mode
- TEST-17, `docs/smoke-tests.md:2033`: the sample party summary
- PARTY-10, `docs/smoke-tests.md:2468`: rate, tag and note in a summary
- PARTY-11, `docs/smoke-tests.md:2475`: a note kept while you scroll
- PARTY-23, `docs/smoke-tests.md:2559`: a half-typed tag kept while you scroll
- PARTY-24, `docs/smoke-tests.md:2566`: a tag typed in a summary of two, and Escape
- PARTY-26, `docs/smoke-tests.md:2580`: the notice and test mode
- POPUP-7, `docs/smoke-tests.md:2971`: a note in the full card, and another player
- TIP-4, `docs/smoke-tests.md:3157`: every tooltip on the cards
- TIP-6, `docs/smoke-tests.md:3171`: every tooltip in the party summary
- W2: three open enhancements for Retail (#7, #8, #11).
- W3: the screenshots are older than the look.
- W6: BW-023 waits for a change in LibKa0s, which has no issue for it yet.

## A command

- W3: `/dev-copilot:wow-screenshot-showcase`, if you want new screenshots

## The bump

- B12: `/dev-copilot:bump-version 2.3.0`

## After the bump is merged and pushed

- B14: `/dev-copilot:wow-update-curseforge-project apply`, then `/dev-copilot:wow-release-checklist after-bump`
