# UX redesign: implementation plan

**Goal:** build `../specs/2026-12-26-ux-redesign-design.md`, looking like its mockups page.
**Resume:** read the ledger, `git log --oneline origin/master..`, then start the first row not `done`.
Work happens in `GIT/#Worktrees/ux/<repo>` on `feat/2026-12-26-ux-redesign`; a lane's own worktree is
`GIT/#Worktrees/ux-<lane>/BetterWho`, merged back here and removed.

## Global constraints

- Gate per commit, the three run at the same time: `lua tests/run.lua`, `KA0S_KIT_CLIENT=forever lua
  tests/run.lua`, `luacheck .`, each through `~/.claude/dev-copilot/bin/ka0s-bounded`: 0 failed, 0/0.
- Test first. No `.lua` over 1500 lines. Strings through `L[...]` and `locales/enUS.lua`. Player
  colors through `NS.Compat.ClassColor`; no glyph the skin fonts lack in a label (the popup's arrow was one).
- Never edit `libs/` or `tests/_kit/`. Never bump the version. Never touch the main checkouts.
- New smoke rows keep their Result blank.

## Interfaces fixed here

- `NS.Tip.Attach(frame, text, title)` (`core/Tip.lua`): `text` a string or `fn(frame) -> string|nil`
  (nil shows none); HookScript, placed through LibKa0s-Tooltip-1.0, plain GameTooltip without it.
- `NS.UI.Button(parent, width, label, onClick, opts)` (`core/UI.lua`), opts `{ height, primary,
  tone = "good"|"bad", tip, tipTitle }`; `b.text` the label. `NS.UI.Checkbox(parent, label, onClick,
  opts)`: a box and its label, no backdrop, `:SetChecked(on)`.
- `NS.UI.PickText(host, text)`: the centered muted line of an empty right pane.
- `NS.Store.SeenCount(key) -> number` (lifetime, `person.seen`); `NS.Store.CharClass(name) -> token|nil`
  (`global.charClass[name]`, stamped for the player's own character at login).
- `person.inspect.slots = { [slot] = "item"|"empty"|"pending" }` beside `items`;
  `NS.Inspect.GEAR_SLOTS` (the sixteen, in card order).
- `NS.CardData.Build(key)` gains `stats = { seen, last, known, ilvl }` and `gear.slots`, `gear.loaded`.
- `NS.CardView.BuildHeader/PaintHeader, BuildStats/PaintStats, BuildGear/PaintGear` (`modules/CardView.lua`),
  used by `Card` and `Popup`; each Paint answers the height it used.
- `NS.LetterMenu.Rows(options, toRow) -> rows` (`modules/LetterMenu.lua`), `options` `{ value, label }`.
- `NS.SearchBuilder.Open({ spec, name, savedId })`, `.Close()` (`modules/SearchBuilder.lua`).
- `NS.Saved.Recent() -> { { text, t } }`, newest first, at most 10, in `global.recentSearches`.
- `MainWindow.RegisterTab` spec gains `wide = true` (no right pane) and `pick` (the right pane's text).
- Schema step 4 (`core/Database.lua`): backfill `person.seen`, raise a small stored window size once,
  a stored tab `saved` becomes `search`.

## Review focus

- A person stored before step 4, and one whose sightings were all pruned: a count of at least 1.
- A dropped popup whose saved place is off a now smaller screen: it opens on screen.
- An inspect target who leaves during the retries: what was read is kept, nothing raises.
- A guild name starting with a digit, a symbol or a non-ASCII letter: it is in some menu group.
- A saved search run from the start page while another is in flight: today's refusal or replace rule holds.

## Ledger

| Id | Task | Files | Status | Commit |
|---|---|---|---|---|
| F1 | Tip, UI helpers; no tab line; size; right pane clears on tab switch; `wide`, `pick` | core/Tip.lua, core/UI.lua, core/Constants.lua, modules/MainWindow.lua, SplitPane.lua, Window.lua | done | 842a1e7 |
| F2 | Lifetime count, character classes, schema step 4 | modules/Store.lua, core/Database.lua, defaults/Profile.lua | done | dd2ac3a |
| F3 | Inspect retries, slot states, incomplete reads | modules/Inspect.lua, core/Compat.lua | done | b58b3c5 |
| S1 | The standard's rule; Combat Trail and Bank Ledger lines | the three sibling repos | done | CT f5a860a, BL abf5de9, Std 9181c68 |
| F4 | Review fixes: partial reads, extra slots, kept item level; WoW Forever's ranged slot is a gear slot there | modules/Store.lua, Inspect.lua | done | 919d8af |
| F5 | Docked opening fits beside the Who list; Character Ledger's tab line | modules/Window.lua, CharacterLedger | done | a4584b2, 10b5caa, CL 0f5ba46 |
| C1 | CardView, the full card, the popup and its place | modules/CardView.lua, Card.lua, CardData.lua, Popup.lua | done | 681e381, 07db900, edafeb5 |
| H1 | LetterMenu, class colors, filter outline, History columns | modules/LetterMenu.lua, FilterBar.lua, HistoryTab.lua | done | 64b71b8, 7d55b19, 8c08ffa |
| H2 | Insights full width, tiles, two columns, heatmap shading | modules/InsightsTab.lua, Heatmap.lua | done | 9413fbe, 255d78e |
| Q1 | Build modal | modules/SearchBuilder.lua | done | 93028bb, 781ec71 |
| Q2 | Start page, recent searches, saved detail in Search, no Saved tab, Continue and Stop | modules/SearchTab.lua, SavedTab.lua, Saved.lua | done | 6acb2e2, cc7fb12 |
| G1 | Guilds pick text, buttons through NS.UI | modules/GuildsTab.lua | done | 942bc91 |
| T1 | Tooltip sweep over every control, with a case that fails on a bare one | all tabs | done | 3e9032a..d8a68e7 |
| D1 | Test mode data, docs, smoke rows, test-cases.md, README | docs/, modules/TestData.lua | done | df6ceaa..340ea54, 030b381 |
| R1 | Whole-branch review and fixes | | done | 846a32d, 5012986, d94e806, 3ea0356 and later |
| X1 | Titles, guild rank, faction, M+ rating, talent points, PvP; nearby inspects | core/Compat.lua, modules/Capture.lua, Store.lua, StoreInspect.lua, Inspect.lua, settings | done | cc35196, f2a0776, d545086, 38bc39e; review 198a431, f752bd8, fb9fa1c |
| X2 | Title and rank in the header, Talents and PvP sections, the popup line | modules/CardData.lua, CardView.lua, Card.lua, Popup.lua | done | 0d68b73, 2b44d6a |
| X3 | Merge, test mode data, docs, smoke rows, probes, review | modules/TestData.lua, docs/ | done | f13bf40, 44138f7, d42ec4b, 3388a6f; review a303e39 |
| M1 | Merge, delete branches and worktrees (merged on the owner's word 2026-12-26; the in-game checks are still owed in docs/smoke-tests.md) | | done | the merge commit |
