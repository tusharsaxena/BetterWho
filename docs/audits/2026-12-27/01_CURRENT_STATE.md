# Current state: Ka0s Better Who, 2026-12-27

First audit of this repo. IDs use the prefix `BW-` followed by three digits.

## How the run was made

- **Kind:** addon (`profile=wow kind=addon`, a root TOC with `## Interface: 120107, 16001`), so the whole standard applies.
- **Tree:** `master` at `a8852d06213d9cb6128778eac60b29b1c96de98c`, clean when the audit began. Version 0.1.0, no release tag, 253 commits.
- **Standard:** v2.144.0 (2026-12-26). Source: network fetch with `curl` of `AUDIT.md`, `standards/STANDARDS.md`, `standards/ADDONS.md` and the 33 section files. The sibling checkout `../WowAddonStandards` at `a369c5c8ff9aa209743f986618eef441bb624c43` was clean, equal to `origin/master`, and `diff -rq` against the fetched files was empty.
- **Suites:** run in clones of HEAD under the session scratchpad, through `~/.claude/dev-copilot/bin/ka0s-bounded`. Two extra probe suites ran in a second scratch clone. Nothing in the repo was changed except this folder. The line-ending count was taken on the real working tree.
- **Left alone:** `docs/reviews/2026-12-27/` (a code review running at the same time), the player's saved data and the game folder.

## Decisions read first

- `docs/ARCHITECTURE.md` `## Documented deviations` holds two rows, both still valid and neither filed again: `slash-commands-§1` (primary verb `/bwho` when `/bw` is taken, 2026-12-24) and `options-ui-§7` (a one-row *Tags* heading, 2026-12-26).
- Issues: 8 in all (`gh issue list --state all`). #7 and #8 are open enhancements. None carries `state:will-not-do`, so no decline is missing a register row. #1, #2 and #3 are closed but still labeled `state:untriaged`.

## Section by section

| Area | What is there | Result |
|---|---|---|
| Layout, LOC cap | `core/`, `modules/`, `settings/`, `defaults/`, `locales/`; no authored file over 1500 lines; six between 1000 and 1500 | Compliant |
| TOC | Both interface numbers, standard field, position notes on load-bearing lines, own 128 px uncompressed 32-bit icon | Compliant |
| Libraries | LibKa0s v1.143.0, the tag on the `CLAUDE.md` provenance line. Payload and test kit match that tag | Compliant |
| Shared subsystems | Debug console, options, slash, launcher, lifecycle, perf, schema, skin and test kit come from LibKa0s, each through a descriptor and a stub | Compliant; the stepper and the loading state are not adopted (BW-001, BW-002) |
| Shared art | 23 icons declared, 23 shipped. No private copy of a shipped mark or font. Every close control goes through `NS.MakeCloseButton` | Compliant |
| Disabled state | One latch with the `disabled` and `perf` holds. Events, messages, AceTimers and frames come down. Two things survive | BW-003, BW-004, BW-006 |
| Slash surface while disabled | Reserved verbs, `config`, the bare slash and the schema CLI keep answering; feature verbs refuse on one line. `lock` and `unlock` ship | Compliant |
| Saved data | `BetterWhoDB`, schema version 6, stepped migrations, one write seam plus named owners in `docs/schema.md` | Compliant |
| Settings panel | General, eight feature pages, Profiles; all 38 schema rows of the feature pages state a default | Compliant where checked (see the limits below) |
| Windows | Main window, popup card, party summary, search builder, four windows over the cards. Bare names, marks, fade, Escape, no line under the tabs | Compliant; BW-010 on the layers table |
| Skinning | Registered owner, both kit gates declared, no typed color rows. Figure boxes use the plain Card | BW-009 on coverage |
| Performance | Harness wired, 26 budget checks, 0 over on both clients | BW-001, BW-005, BW-007, BW-011 |
| Clients | One codebase, detection in `core/Compat.lua`, both kit profiles green | BW-012 (no roster row) |
| Localization | enUS only, 960 keys, every display character safe under the kit's guard | BW-015 (guard not called by the suite) |
| Docs | Tier 1 complete, Tier 2 all answered, map complete, hub 225 lines, both quirks blocks whole | BW-013, BW-014, BW-016 |
| README | H1, badges, order, bug section, Usage 1073 words with no sub-section over 246 | Compliant |
| Line endings, lint, packaging | 0 stray files; `.gitattributes` equals the client-bound canonical body; luacheck 0/0 in 158 files; no externals | Compliant |

## Checked and not filed

- A missing lock verb would be a declined MAY. This addon ships both.
- `modules/Hooks.lua` `showTooltip` opens the applicant button's tooltip with `ANCHOR_RIGHT`. The button sits on a Blizzard frame, which standalone-windows' *Tooltip placement* does not list among what it binds.
- `SetFontObject("GameFontHighlightSmall")` in `GuildsTab`, `SearchTab`, `SearchBuilder` and `FilterBar` runs only when the library's search box is missing. In `CardView` the skin's edit box paints over it.
- The quirks blocks are stamped v2.142.0. Their text equals the v2.144.0 catalogs, so only the stamp is behind.
- `.pkgmeta` ignores a `tools` folder that does not exist. It is harmless.
- No `docs/settings-coverage/` or `docs/settings-review/` bundle exists, so those passes have not run. Uncovered elements would be coverage items, not deviations.

## Not checked, or checked only in part

- **In the client:** nothing. Rendering, layering, taint logs, fades and the 262 blank `Result:` lines in `docs/smoke-tests.md` are the owner's.
- **Settings content (options-ui-§21 to §35):** row text, defaults and combat refusals were read. The full vocabulary and coverage passes were not.
- **Blizzard hook reads (events-frames-taint-§9, §10):** the chat filter, the achievement comparison and the applicant painter were read in `wow-ui-source` at `1b7e710`. The other hooks rest on the citations in `docs/taint.md`, which were not all re-read. Whether `ChatFrameUtil.SendTell` taints the chat box is open, as the repo says itself.
- **Roster columns:** launcher entries, picker preview and sim checkbox could not be compared, because the addon has no roster row.
- **Complexity:** measured, but `lizard` is blind in two test files (3 functions), so the figures undercount slightly.
