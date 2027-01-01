# BetterWho: owed before the release, 2026-12-31

## The owner, in game

Eleven smoke rows (B8), all new since 2.2.0 and blank. Run each or rule it, and write the result on its line.

- WINDOW-19, `docs/smoke-tests.md:246`: Look up your target, on yourself
- PANEL-6, `docs/smoke-tests.md:1565`: the windows Tool window scale names
- TEST-25, `docs/smoke-tests.md:1984`: the date filters in test mode
- SIM-12, `docs/smoke-tests.md:2070`: the scan scenario played to its end
- PARTY-27, `docs/smoke-tests.md:2475`: no row for yourself in the party summary
- INSPECT-33, `docs/smoke-tests.md:2708`: your own character on History and its card
- INSPECT-34, `docs/smoke-tests.md:2715`: your card follows a gear, enchant or talent change
- INSPECT-35, `docs/smoke-tests.md:2722`: Rescan and Forget player on yourself
- HOOKS-8, `docs/smoke-tests.md:2952`: Better Who on your own frame's menu
- HOOKS-9, `docs/smoke-tests.md:2959`: the card opened by another addon
- UNITTIP-26, `docs/smoke-tests.md:3236`: the block in your own tooltip

One capture (B11): the unit tooltip's fill (`modules/UnitTip.lua:547`, `core/CompatTooltip.lua`) changed and has never been
measured in game. Follow the steps of `/bwho perf` while you point at players, then record it with
`/dev-copilot:wow-perf-analysis`. You may waive it for this release instead, as you did for 2.2.0.

## The owner, a decision

Confirm version 2.3.0 (03_VERSION.md).

These two block the release by themselves, and the battery waits for them:

- `LIB:icons` (CLAUDE.md:58): Drop `export` from the `LibKa0s icons:` line, since nothing in the addon or the library draws that icon? Recommended: Yes, drop it. It is one unused texture, so leaving it in does no harm either.
- `DEBUG:unsafe:modules/Self.lua:step` (modules/Self.lua:195): Count the pending gear slots of your own character only while debug logging is on (DC-1, blocks the release)? Recommended: Yes. A debug line must do no work while logging is off, and it is a one-line guard.

These change files, so the verdict stays blocked until each is answered; `leave` is an answer:

- `STD:docs/testing.md:evaluated by bump-version` (docs/testing.md:117): Name /dev-copilot:wow-automated-tests as the command that judges the release gate, in docs/testing.md and docs/automated-tests/README.md? Recommended: Yes. Standard v2.151.0 moved the judging to the pre-release run (automated-tests-§3). The gate itself does not change.
- `BW-018` (modules/UnitTip.lua:237): Crop the profession icons in the unit tooltip with the library's own value (05_EXECUTION_PLAN.md row 2, skinning-§11 MUST, Low)? Recommended: Yes. It is one line plus a small wrapper.
- `BW-019` (modules/GuildsTab.lua:871): Replace the typed arrows on the Guilds tab's back button and guild search button with the shared arrow icons (05_EXECUTION_PLAN.md row 3, library-stack-§8 MUST, Low)? Recommended: Yes. The window's other arrows are already these icons. If you prefer the text, record it under Documented deviations instead.
- `BW-020` (BetterWho.toc:145): Add the missing load-order comment above modules\StoreKeep.lua in the TOC (05_EXECUTION_PLAN.md row 1, toc-file-§5 MUST, Low)? Recommended: Yes. It is a comment only.
- `BW-022` (.pkgmeta:14): Remove the tools line from .pkgmeta, since the repo has no tools folder (05_EXECUTION_PLAN.md row 4, packaging, Info)? Recommended: Yes. It is harmless either way.
- `SETTINGS:move:hooks/Full card` (settings/Pages.lua:244): Move the Hooks page's rows to the Card page as a tab named Opening the card, and drop the Hooks page? Recommended: Yes. A player looks for these under Card, and that page has room.
- `SETTINGS:words:card/Gear` (settings/PageRows.lua:486): Rename the Card page's Gear tab to Inspecting? Recommended: Yes. It says what the rows do.
- `SETTINGS:words:general/Master controls` (settings/General.lua:71): Correct the tooltips of Master scale, Master opacity and Reset position? Recommended: Yes. Words only.
- `SETTINGS:gap:settings/General.lua:live-scale-and-opacity` (settings/General.lua:88): Apply Master scale and Master opacity at once to every open window of the addon, and opacity to the party notice too? Recommended: Yes. The two settings say they cover the whole addon.
- `SETTINGS:gap:modules/PartySummary.lua:notice-place` (modules/PartySummary.lua:395): Let the player drag the party summary's small notice to another place? Recommended: Yes. Every other window here can be moved.
- `SETTINGS:words:party/General` (settings/PageRows.lua:612): Rename Shortest group to ask about (minutes) to Shortest group (minutes, 0 = any)? Recommended: Yes. The standard asks for the special value in the label.
- `SETTINGS:words:tooltip/General` (settings/PageRows.lua:636): On the Tooltip page, rename the heading Lines, in the order they are shown to What the tooltip shows, and Rating to Show rating? Recommended: Yes. Words only.
- `SETTINGS:words:data/History` (settings/PageRows.lua:657): Correct the words on Data > History? Recommended: Yes. Words only.
- `SETTINGS:gap:docs/settings-panel.md:fixed-by-design` (docs/settings-panel.md:154): Record twelve fixed values as fixed by design, and drop the note that calls that list a draft? Recommended: Yes. If you want one of them as a setting, name it.
- `DEBUG:noise:modules/Self.lua:step` (modules/Self.lua:195): Write the line about your own character's read only when it changes (DC-2)? Recommended: Yes. Every gear or skill event can bring another copy, up to one in 10 seconds.
- `DEBUG:missing:modules/Self.lua:held` (modules/Self.lua:71): Say in the log why your own character was not read or listed, and add its state to the diagnostics report (DC-3)? Recommended: Yes. Without it, "I am not in my own history" cannot be explained.
- `DEBUG:missing:modules/Inspect.lua:traceRead` (modules/Inspect.lua:417): Say in an inspect's line whether the talents and the PvP figures came (DC-4)? Recommended: Yes. The card now says what was not scanned, and the log cannot say why.
- `DEBUG:missing:modules/Capture.lua:FromWho` (modules/Capture.lua:224): Give your own row in a /who answer its real reason in the log (DC-5)? Recommended: Yes. The line that is there now is wrong.
- `DEBUG:missing:modules/API.lua:OpenCard` (modules/API.lua:28): Write a line when another addon asks for a card and is refused (DC-6)? Recommended: Yes. Chat Sorter's button uses it, and a click that does nothing leaves no trace.
- `DEBUG:missing:modules/Store.lua:Prune` (modules/Store.lua:1339): Say in the prune's line how many went to make room, apart from those that were too old (DC-7)? Recommended: Yes. It answers why a history shrinks that is set to keep 90 days.
- `DEBUG:missing:diagnostics:history size` (modules/Diagnostics.lua:37): Add the history's size and how full its file is to the diagnostics report (DC-8)? Recommended: Yes. A file past the limit does not load, so a report should show how near it is. The prune has the figures already.
- `DEBUG:missing:modules/Reads.lua:SameWorld` (modules/Reads.lua:50): Write a line when an export is refused because test mode or a simulation started or ended (DC-9)? Recommended: Yes. It is a refusal, and the log should name its reason.
- `DEBUG:missing:modules/ScanBar.lua:Look` (modules/ScanBar.lua:82): List the scan bar's look, once a second, among the flows left untraced on purpose (DC-10)? Recommended: Yes, leave it untraced. The bar shows its own state on the card.
- `DEAD:core/SkinSetup.lua:NS.SkinPanelIgnored` (core/SkinSetup.lua:58): Delete the function NS.SkinPanelIgnored, which nothing calls? Recommended: Yes. The last two release checklists listed it too.
- `DEAD:core/WidgetsSetup.lua:NS.FooterMetric` (core/WidgetsSetup.lua:266): Delete the function NS.FooterMetric, which nothing calls? Recommended: Yes. The last two release checklists listed it too.
- `README:Never delete rules` (README.md:190 (settings/PageRows.lua:674, modules/Card.lua:234)): Say in How Better Who works who the clean-up never deletes? Recommended: Yes. The page now reads as if a group mate were deleted after a year.
- `README:own faction only` (README.md:180 (modules/Capture.lua:29)): Say in How Better Who works that only your own faction is recorded? Recommended: Yes. It answers why a player you targeted is missing from History.
- `README:purge and capital clean-up` (README.md:161 (settings/Pages.lua:225)): Mention the Data page's two clean-up buttons under History and Insights? Recommended: Yes. It fits the word budget, and both buttons are otherwise found only by opening the page.
- `README:EllesmereUI look` (README.md:166 (core/SkinSetup.lua:24)): Mention under Skins and test mode that Better Who can take EllesmereUI's look? Recommended: Yes. Other Ka0s READMEs, such as Bank Ledger's, say it.

This one holds nothing back:

- `DEBUG:unsafe:LibKa0s/Stepper.lua:log` (libs/LibKa0s/Stepper.lua:238): Report on LibKa0s that its Stepper builds its timing text even while debug logging is off? Recommended: Yes. The cost is tiny, but it runs in every addon that reads in steps.

Warnings to read: three open enhancements for Retail (#7, #8, #11); screenshots older than the look (W3); four Low deviations (W6);
nine small debug rows (W7).

## A command

- B4 and B15: `/dev-copilot:wow-automated-tests release=2.3.0 commit`, once the two questions above are settled
- B13: `/dev-copilot:wow-apply-fixes` for the two unused functions (`core/SkinSetup.lua:58`, `core/WidgetsSetup.lua:266`) and `/dev-copilot:sync-docs` for `docs/testing.md:117`, as you rule
- B16: `/dev-copilot:wow-readme apply`, for the README questions you accept
- B18: `/dev-copilot:wow-debug-coverage fix`, for `DEBUG:unsafe:modules/Self.lua:step` and any other debug row you accept
- W3: `/dev-copilot:wow-screenshot-showcase`, if you want new screenshots

`/dev-copilot:wow-pre-release BetterWho` runs all but the last.

## The bump

- B12: `/dev-copilot:bump-version 2.3.0`

## After the bump is merged and pushed

- B14: `/dev-copilot:wow-update-curseforge-project apply`, then `/dev-copilot:wow-release-checklist after-bump`
