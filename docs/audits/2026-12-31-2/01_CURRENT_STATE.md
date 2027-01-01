# Current state: Ka0s Better Who, 2026-12-31, second run

Fourth audit of this repo. IDs use the prefix `BW-`. The one new entry is BW-025.

## How the run was made

- **Kind:** addon (`profile=wow kind=addon`, a roster row, a root TOC), so the whole standard applies.
- **Why again:** the audit of this morning named standard v2.153.1, and the standard is now v2.154.0.
- **Tree:** `feat/2026-12-30-pre-release` at `1208ad4dfe05fc75790268bca2fb93cc68cd6a71`, clean when the audit began. Version 2.2.0, LibKa0s v1.152.0 (published), test-kit revision 84.
- **Standard:** v2.154.0 (2026-12-31). Source: network fetch with `curl` of `AUDIT.md`, `standards/STANDARDS.md`, `standards/ADDONS.md` and the 33 section files the index lists. The clean sibling `../WowAddonStandards` at `e0d5927ba4b214e60a2c6542a2f2ed0e1246ba60`, which is also the remote's head, has the same `AUDIT.md` and section files.
- **Roster row:** Clients `Forever`; launcher entries Enabled, Locked, Test mode, Sim mode, Show window; picker preview `test`; a Sim mode checkbox beside Test mode.
- **Depth:** every suite, count and grep below was run again on this tree, and the disabled state was measured again. The playbook, the text that v2.154.0 adds, and all code changed since the last audit were read in full. Code that did not change was not read line by line again: for it, the earlier readings against v2.153.1 stand, because v2.154.0 adds one rule (the save box) and changes no other.
- **Suites:** run on the real tree through `~/.claude/dev-copilot/bin/ka0s-bounded`. The probes ran in a scratch copy of HEAD.

## Decisions read first

- `docs/ARCHITECTURE.md` `## Documented deviations` has four rows. All four still hold and none is filed again: `slash-commands-§1` (2026-12-24), anti-patterns #63 for the gear picture's buttons (2026-12-27), `clients-§9` (2026-12-27) and `options-ui-§7` (2026-12-26). No trigger has fired.
- Issues (`gh issue list --state all --limit 200`): 11. Open: #7, #8 and #11, all Retail work. None is labeled `state:will-not-do`, so no decline lacks a register row.
- `docs/pre-release-checklist/attempt.json`: BW-018, BW-019, BW-020 and BW-022 are answered and carried out. Six other answers wait for their steps. One of them, `TOC:modules/Self.lua:load-order`, is a line of BW-025.

## What changed since the last audit

- LibKa0s v1.152.0. The save box is off the settings pages: *Add a zone* is AceGUI's own box again.
- The four accepted deviations were fixed, and two unused functions removed.
- The Hooks page became the Card page's first tab. Master scale and opacity reach every open window at once, and the party summary's small notice can be dragged.
- Your own card shows your skills as they are now, and reads you again each time it opens.
- New debug lines, more sample data, and a docs sync.

## Section by section

| Area | What is there | Result |
|---|---|---|
| Layout, LOC cap | 203 authored Lua files; 11 at 1000 lines or more, none over 1500 (`modules/Store.lua` 1439, `modules/CardView.lua` 1438) | Compliant |
| TOC | Forever only (`## Interface: 16001`, load gating), own 128 px uncompressed 32-bit icon | BW-025: six lines without a true load-order note |
| Libraries | Payload equal to tag v1.152.0 apart from undeclared icons, the sound art and the Forever data; test kit identical | Compliant |
| Shared subsystems | Debug console, options, slash, launcher, lifecycle, perf, schema, skin, sim, tooltip block, stepper, toast, save box and test kit all come from LibKa0s, each through a descriptor and a stub. No private copy of any of them | Compliant |
| Save boxes (new rule) | Two in the addon's windows, the note and the "+ tag" line, both `W.SaveBox`; none on a settings page | Compliant; the evidence file has the walk |
| Degradation stubs | The surface-parity suite passes; the Options stub dropped the three members v1.152.0 dropped | Compliant |
| Shared art | 24 icons declared, 24 shipped. No private copy of a shipped mark, face or texture, and no typed arrow, glyph or atlas where the catalog has a mark | Compliant; BW-019 is closed |
| Game icon art | Every icon goes through `NS.SetIcon` or the library's `IconText` | Compliant; BW-018 is closed |
| Disabled state | One latch, holds `disabled` and `perf`. No registration, window or saved write of the addon's survives | BW-023: two library text boxes leave a one-shot timer |
| Slash surface while disabled | Reserved verbs, `config`, the bare slash and the schema CLI answer; feature verbs refuse on one line | Compliant |
| `tests/test_disabled.lua` | All ten steps, plus cases 4b to 4f, 5b, 6b to 6d, 7b and 7c | Compliant; it does not type in a text box (BW-023) |
| Saved data | One new key, `profile.party.noticePoint`: where the notice was dropped, written by `modules/PartySummary.lua` alone and named in the hub and in `docs/schema.md` | Compliant |
| Settings panel | Seven feature pages; the settings review of this date has one answered question left | Compliant where checked |
| Windows, skinning | Both kit gates pass; 14 switch surfaces | Compliant |
| Performance | 45 budget checks, 0 over | Compliant |
| Complexity | 0 functions over CCN 15 (highest 15) | Compliant |
| Localization | enUS only; every key the code uses is declared | Compliant |
| Docs | Tier 1 complete, Tier 2 answered, every page mapped once, quirks block equal to v2.154.0, hub 269 lines | Compliant |
| README | H1 `# Better Who (Forever)`, linked badges, 1390 tests, Usage in task sections, 1368 words, no part over 300 | Compliant; BW-024 is closed |
| Re-vendor record | A bundle for each of the 11 tags vendored since the store opened | Compliant |
| Release record | One release, `2.2.0-release` at `541fc99`, checked by the last audit; no release since | Compliant |
| Packaging | No externals; dev files ignored; no line for a missing folder | Compliant; BW-022 is closed |
| Line endings, lint | 0 stray files; luacheck 0/0 in 203 files; no top-level ignore | Compliant |

## The last audit's entries

| ID | State at this HEAD |
|---|---|
| BW-018 | Closed by `fd77873`: the icons use the library's crop |
| BW-019 | Closed by `062a506`: `chevron-left` and `chevron-right` are drawn beside the words |
| BW-020 | Closed by `d7f57ac`: `modules\StoreKeep.lua` has its note |
| BW-022 | Closed by `d8a04b8`: the `tools` line is gone |
| BW-023 | Open. LibKa0s v1.152.0 still arms both timers with `C_Timer.After` |
| BW-024 | Closed: the README's *Player cards* has 298 words |

## Checked and not filed

- `core/BetterWho.lua` no longer cites `options-ui-§36`, and the save-box rule the last audit found cited early is now published.
- `modules/ModelView.lua` draws Blizzard atlases: covered by the register's #63 row.
- `core/Stars.lua:86` writes `|T` markup on a 64 grid, but draws a Ka0s mark whole, which `skinning-§11` keeps uncropped.
- "+ tag" opens the line its box is on. It is not a second Add button beside the box.
- Five locale keys look unused to a grep of `L["..."]`; `modules/WhoQuery.lua:176` and `modules/SearchTab.lua:357` reach them.
- The complexity record is 115 commits behind HEAD. A new one belongs to this release's battery.
- Two comments still describe an older state (`BetterWho.toc:352`, `modules/MainWindow.lua:29`). The owner has already said yes to both.
- Issues #1, #2 and #3 are closed but still labeled `state:untriaged`.

## Not checked, or checked only in part

- **In the client:** nothing. Rendering, taint and the smoke rows are the owner's.
- **Blizzard source:** the citations in `docs/taint.md` were not read again; the hooks did not change.
- **Settings wording and coverage:** covered by the review in `docs/settings/2026-12-31/`, not repeated.

## For other repositories

- **LibKa0s:** BW-023. No issue is open for it there.
