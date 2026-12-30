# Current state: Ka0s Better Who, 2026-12-30

Second audit of this repo. IDs use the prefix `BW-`. The audit of 2026-12-27 used BW-001 to BW-017; new entries start at BW-018.

## How the run was made

- **Kind:** addon (`profile=wow kind=addon`, a roster row, a root TOC), so the whole standard applies.
- **Tree:** `feat/2026-12-30-pre-release` at `54a16d8a71c497e186e9b83e3c183466bf3ed3b7`, clean when the audit began. Version 2.2.0, LibKa0s v1.150.0, test-kit revision 84.
- **Standard:** v2.153.1 (2026-12-30). Source: network fetch with `curl` of `AUDIT.md`, `standards/STANDARDS.md`, `standards/ADDONS.md` and the 33 section files the index lists. The sibling `../WowAddonStandards` at `2a41941c8c3a2b9353ee26bb52b428234448a5c8` was clean and equal to the remote `master`, and `diff -rq` against the fetched files was empty.
- **Roster row:** Clients `Forever`; launcher entries Enabled, Locked, Test mode, Sim mode, Show window; picker preview `test`; a Sim mode checkbox beside Test mode. The code matches it.
- **Suites:** run on the real tree through `~/.claude/dev-copilot/bin/ka0s-bounded`. The disabled-state probe ran in a scratch clone. Nothing in the repo changed except this folder and the attempt file.

## Decisions read first

- `docs/ARCHITECTURE.md` `## Documented deviations` has four rows. All four still hold and none is filed again: `slash-commands-§1` (`/bwho` when `/bw` is taken, 2026-12-24), anti-patterns #63 (the gear picture's buttons wear the game's art, 2026-12-27), `clients-§9` (the Retail code stays, marked dead, 2026-12-27) and `options-ui-§7` (a one-row *Tags* heading, 2026-12-26).
- Issues (`gh issue list --state all --limit 200`): 11. Open: #7, #8 and #11, all Retail work. None is labeled `state:will-not-do`, so no decline lacks a register row. #1, #2 and #3 are closed but still labeled `state:untriaged`.

## Section by section

| Area | What is there | Result |
|---|---|---|
| Layout, LOC cap | 199 authored Lua files; 11 at 1000 lines or more, none over 1500 (`modules/CardView.lua` 1419, `modules/Store.lua` 1417) | Compliant |
| TOC | Forever only (`## Interface: 16001`, load gating), own 128 px uncompressed 32-bit icon, 113 listed files with position notes | BW-020: one load-bearing line has no note |
| Libraries | Payload equal to tag v1.150.0 apart from undeclared icons, the sound art and the Forever data; test kit identical | Compliant |
| Shared subsystems | Debug console, options, slash, launcher, lifecycle, perf, schema, skin, sim, tooltip block, stepper and test kit all come from LibKa0s, each through a descriptor and a stub. No private copy of any of them | Compliant |
| Shared art | 24 icons declared, 24 shipped. No private copy of a shipped mark, face or texture | BW-019: two buttons draw a typed arrow |
| Game icon art | Every icon texture goes through `NS.SetIcon` | BW-018: one line of tooltip markup crops by hand |
| Disabled state | One latch, holds `disabled` and `perf`. Measured again for this audit, see `03_EVIDENCE.md` | Compliant |
| Slash surface while disabled | Reserved verbs, `config`, the bare slash and the schema CLI answer; feature verbs refuse on one line | Compliant |
| `tests/test_disabled.lua` | All ten steps, plus the timers, reads, windows and one-way hooks the last audit found missing | Compliant |
| Saved data | Schema version 11, stepped migrations, 90 days of sightings with the 30 to 90 step | Compliant |
| Settings panel | General, eight feature pages, Profiles; the fade and tool-scale rows; *Fixed by design* register present | Compliant where checked (see the limits below) |
| Windows, layering | Named strata and levels, one close wrapper, fade, Escape, short-brand titles | Compliant |
| Skinning | Registered owner; both kit gates declared, 14 switch surfaces | Compliant apart from BW-018 |
| Performance | 45 budget checks, 0 over; large data declared; large reads stepped and held in combat | Compliant |
| Complexity | 0 functions over CCN 15 (highest 15) | Compliant |
| Public API | `BetterWho.API.v1.OpenCard`, documented, false while the addon is off | Compliant |
| Localization | enUS only; the glyph guard runs in the suite | Compliant |
| Docs | Tier 1 complete, Tier 2 answered, map lists all 23 pages once, quirks block stamped v2.153.1, hub 268 lines | BW-021 stale lines; BW-016 plan names |
| README | H1 `# Better Who (Forever)`, linked badges, 1340 tests, Usage in task sections | Compliant |
| Debug coverage | `docs/debug-coverage/2026-12-28/`, tags and *Not traced on purpose* in `docs/debug.md` | Compliant |
| Re-vendor record | A bundle for every tag from v1.142.0 to v1.150.0 | Compliant |
| Packaging | No externals; dev files ignored | BW-022: an ignore line for a folder that does not exist |
| Line endings, lint | 0 stray files; canonical `.gitattributes`; luacheck 0/0 in 199 files | Compliant |

## The audit of 2026-12-27

| ID | State at this HEAD |
|---|---|
| BW-001, BW-002 | Closed: `modules/Reads.lua` over the library's stepper, `W.LoadingState` in `core/WidgetsSetup.lua` |
| BW-003, BW-004, BW-005 | Closed: no `C_Timer` call left in shipped code, `Compat.RemoveChatFilter`, the prune waits out combat (`modules/Capture.lua:330`) |
| BW-006 | Closed: cases 4b to 4f, 5b, 6b to 6d and 7c |
| BW-007 to BW-010 | Closed: budget scenarios, complexity, switch surfaces, layer names |
| BW-011, BW-012 | Closed: the `Large data` row and report line, the roster row |
| BW-013, BW-014 | The six places and the bare counts are corrected; other lines have gone stale since (BW-021) |
| BW-015, BW-017 | Closed: `tests/test_locale.lua:155`, `settings/Slash.lua:114` |
| BW-016 | Repeats with three newer plans |

## Checked and not filed

- `modules/ModelView.lua` draws Blizzard atlases: covered by the register's #63 row.
- `core/Stars.lua:86` writes `|T` markup on a 64 grid, but draws a Ka0s mark whole, which skinning-§11 keeps uncropped.
- `×` in "Grouped 3×", `·` and `•` are text, not marks a control draws.
- No `docs/settings/` bundle exists, so the coverage and wording passes have not started here. An uncovered element would be a review item, not a deviation.
- The newest automated-test bundle (`20261228-010019`) measured `5fe51c6`. A new one belongs to the release run.
- The `export` icon that nothing draws is already a question in `docs/pre-release-checklist/attempt.json` (`LIB:icons`).

## Not checked, or checked only in part

- **In the client:** nothing. Rendering, taint and the blank `Result:` lines in `docs/smoke-tests.md` are the owner's.
- **Settings wording (options-ui-§21 to §35):** the rows, defaults, tails and graying were read. The full glossary and coverage passes were not run.
- **Blizzard source:** the citations in `docs/taint.md` were not read again.

## For other repositories

- WowAddonStandards: `public-api`'s line "Ka0s-internal addons currently expose nothing" is no longer true, since Better Who publishes `BetterWho.API.v1`.
