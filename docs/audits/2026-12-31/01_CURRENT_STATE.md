# Current state: Ka0s Better Who, 2026-12-31

Third audit of this repo. IDs use the prefix `BW-`. New entries start at BW-023.

## How the run was made

- **Kind:** addon (`profile=wow kind=addon`, a roster row, a root TOC), so the whole standard applies.
- **Why again:** the audit of 2026-12-30 no longer held, because the save-box work (`99e1e92` to `76933a6`) changed code outside a chain.
- **Tree:** `feat/2026-12-30-pre-release` at `913533c8a0dba483c846e159a3561142782e4c96`, clean when the audit began. Version 2.2.0, LibKa0s v1.151.0 (a local tag, not pushed yet), test-kit revision 84.
- **Standard:** v2.153.1 (2026-12-30), the same version as the last audit. Source: network fetch with `curl` of `AUDIT.md`, `standards/STANDARDS.md`, `standards/ADDONS.md` and the 33 section files the index lists. The clean sibling `../WowAddonStandards` at `2a41941c8c3a2b9353ee26bb52b428234448a5c8` has the same 33 section files.
- **Roster row:** Clients `Forever`; launcher entries Enabled, Locked, Test mode, Sim mode, Show window; picker preview `test`; a Sim mode checkbox beside Test mode.
- **Depth:** every suite, count and grep below was run again on this tree, and the disabled state was measured again. All code changed since the last audit was read in full. Code that did not change was not read line by line again; for it, the reading of 2026-12-30 against the same standard version stands.
- **Suites:** run on the real tree through `~/.claude/dev-copilot/bin/ka0s-bounded`. The disabled-state probe ran in a scratch copy of HEAD.

## Decisions read first

- `docs/ARCHITECTURE.md` `## Documented deviations` has four rows. All four still hold and none is filed again: `slash-commands-§1` (2026-12-24), anti-patterns #63 for the gear picture's buttons (2026-12-27), `clients-§9` (2026-12-27) and `options-ui-§7` (2026-12-26).
- Issues (`gh issue list --state all --limit 200`): 11. Open: #7, #8 and #11, all Retail work. None is labeled `state:will-not-do`, so no decline lacks a register row. #1, #2 and #3 are closed but still labeled `state:untriaged`.
- `docs/pre-release-checklist/attempt.json`: the owner said yes to BW-018, BW-019, BW-020 and BW-022 on 2026-12-31. The `fixes` step has not carried them out yet, so they are still open here.

## What changed since the last audit

- The note, the line that adds a tag, and *Add a zone* are save boxes from LibKa0s v1.151.0 (`core/WidgetsSetup.lua`, `modules/CardView.lua`, `modules/Card.lua`, `settings/Pages.lua`). Unsaved text lives in the new `modules/Drafts.lua`, in session memory only.
- The simulator and test mode have more cases. The README and the live docs were synced. `export` left the icons line.

## Section by section

| Area | What is there | Result |
|---|---|---|
| Layout, LOC cap | 202 authored Lua files; 11 at 1000 lines or more, none over 1500 (`modules/CardView.lua` 1438, `modules/Store.lua` 1417) | Compliant |
| TOC | Forever only (`## Interface: 16001`, load gating), own 128 px uncompressed 32-bit icon, 114 listed files; the new `modules\Drafts.lua` has its note | BW-020 |
| Libraries | Payload equal to tag v1.151.0 apart from undeclared icons, the sound art and the Forever data; test kit identical | Compliant |
| Shared subsystems | Debug console, options, slash, launcher, lifecycle, perf, schema, skin, sim, tooltip block, stepper, save box and test kit all come from LibKa0s, each through a descriptor and a stub. No private copy of any of them | Compliant |
| Degradation stubs | The surface-parity suite passes. The Options stub answers the three new save-box members; with no library `NS.MakeSaveBox` gives a plain box that Enter stores | Compliant |
| Shared art | 23 icons declared, 23 shipped. No private copy of a shipped mark, face or texture | BW-019 |
| Game icon art | Every icon texture goes through `NS.SetIcon`; one line of tooltip markup does not | BW-018 |
| Disabled state | One latch, holds `disabled` and `perf`. No registration, window or saved write of the addon's survives | BW-023: two library text boxes leave a one-shot timer |
| Slash surface while disabled | Reserved verbs, `config`, the bare slash and the schema CLI answer; feature verbs refuse on one line | Compliant |
| `tests/test_disabled.lua` | All ten steps, plus cases 4b to 4f, 5b, 6b to 6d, 7b and 7c | Compliant; it does not type in a text box (BW-023) |
| Saved data | Schema version 11, not raised since the last audit and with no new saved key | Compliant |
| Settings panel | *Add a zone* is a save box; the rest as on 2026-12-30. The settings review's nine questions are answered and wait to be built | Compliant where checked |
| Windows, skinning | The new tag's green is drawn from the skin token `sem.good`. Both kit gates pass; 14 switch surfaces | Compliant apart from BW-018 |
| Performance | 45 budget checks, 0 over | Compliant |
| Complexity | 0 functions over CCN 15 (highest 15) | Compliant |
| Localization | enUS only; the glyph guard runs in the suite | Compliant |
| Docs | Tier 1 complete, Tier 2 answered, every page mapped once, quirks block stamped v2.153.1, hub 269 lines | Compliant; BW-021 is closed |
| README | H1 `# Better Who (Forever)`, linked badges, 1368 tests, Usage in task sections, 1308 words | BW-024: one part is over its word cap |
| Debug coverage | `docs/debug-coverage/2026-12-30/`, its rows answered and waiting to be built | Not filed again here |
| Re-vendor record | A bundle for each of the 10 tags vendored since the store opened | Compliant |
| Release record | One release, `2.2.0-release` at `541fc99`: battery `20261228-010019` naming 2.2.0, the check record, the sample-data section, no blank smoke result | Compliant |
| Packaging | No externals; dev files ignored | BW-022 |
| Line endings, lint | 0 stray files; canonical `.gitattributes`; luacheck 0/0 in 202 files; no top-level ignore | Compliant |

## The audit of 2026-12-30

| ID | State at this HEAD |
|---|---|
| BW-018, BW-019, BW-020, BW-022 | Open, unchanged. Accepted by the owner, not carried out yet |
| BW-021 | Closed by `1e6619d`: the two version numbers, the list of frozen stores, the suite table and the settings store's name are right |
| BW-016 | Closed as history: an earlier audit reported those plans, and no plan was added since |

## Checked and not filed

- **"options-ui-§36" and *Typed text is saved on Enter or Save*.** `core/BetterWho.lua:198`, `settings/Pages.lua:47` and `core/WidgetsSetup.lua:137` cite rules that standard v2.153.1 does not have. They come with v2.154.0, which is written but not published. Publishing it settles the three.
- **"+ tag"** is a word with a plus typed before it, as in "+2 new" elsewhere, not a mark that stands for the control.
- `modules/ModelView.lua` draws Blizzard atlases: covered by the register's #63 row.
- `core/Stars.lua:86` writes `|T` markup on a 64 grid, but draws a Ka0s mark whole, which skinning-§11 keeps uncropped.
- `core/Tip.lua:261` and `modules/CardView.lua:434` anchor a tooltip at a corner or on top only when LibKa0s is absent. `modules/Hooks.lua:233` is Retail code that never runs.
- The complexity record is 81 commits behind HEAD. A new one belongs to this run's battery. Two of its notes have been overtaken: `modules/CardView.lua` was to lose its gear block before it grew again and is now 1438 lines, and `modules/Store.lua` was to be split before 1400 and is 1417. Both are under the cap.

## Not checked, or checked only in part

- **In the client:** nothing. Rendering, taint and the 16 new smoke rows are the owner's.
- **Blizzard source:** the citations in `docs/taint.md` were not read again; the hooks did not change.
- **Settings wording and coverage:** covered by the review in `docs/settings/2026-12-30/`, not repeated.

## For other repositories

- **LibKa0s:** BW-023. v1.151.0 is not pushed yet, so the save box could still be corrected before it goes out.
- **WowAddonStandards:** publish v2.154.0. `public-api`'s line "Ka0s-internal addons currently expose nothing" is no longer true, since Better Who publishes `BetterWho.API.v1`.
