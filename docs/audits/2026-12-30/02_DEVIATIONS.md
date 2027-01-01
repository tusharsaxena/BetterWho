# Deviations: Ka0s Better Who, 2026-12-30

Measured against standard v2.153.1. Grades are impact, not rule strength; each entry says whether the rule is a MUST.

## Tally

| Basis | High | Medium | Low | Info | Total | MUST failures |
|---|---|---|---|---|---|---|
| Headline: roots only | 0 | 0 | 4 | 2 | **6** | **4** |
| Including `derived from` dependents | 0 | 0 | 4 | 2 | **6** | **4** |

No entry depends on another, so both rows are the same. No MUST failure is graded Medium or higher.

## Low

**BW-018. The unit tooltip crops profession icons with a hand-written value.** `skinning-§11` (MUST), anti-pattern #140.
`modules/UnitTip.lua:237` writes `|T` markup on a 64 grid with `5:59`, which is 0.078 a side. The rule names this exact form; the library's `IconText` gives the collection's 0.08. The difference is under a tenth of a pixel at 14 px.
Fix: build the markup with `LibKa0s-Widgets-1.0`'s `IconText`.

**BW-019. Two buttons type an arrow where the shared catalog has the mark.** `library-stack-§8` (MUST, *The catalog is the vocabulary*), anti-pattern #63.
The recruiting view's back button reads "‹ Guilds" (`modules/GuildsTab.lua:871`), and a guild's search button ends in "›" (`modules/GuildsTab.lua:1187`). The catalog has `chevron-left` and `chevron-right`. The other arrows in this window are catalog marks.
Fix: draw the marks beside the labels and take the arrows out of the two texts.

**BW-020. One load-bearing TOC line has no note.** `toc-file-§5` (MUST).
`modules\StoreKeep.lua` (`BetterWho.toc:145`) reads `Store.__parts` at file scope, so it has to stay below `modules\Store.lua`. The nine other files that do the same say so in the TOC. This one says it only in its own header.
Fix: add the comment.

**BW-021. Live docs have fallen behind.** `documentation-§5` (MUST). One finding, four places:
- `docs/ARCHITECTURE.md:16` and `docs/testing.md:14` say LibKa0s v1.147.0. The vendored tag is v1.150.0.
- `docs/ARCHITECTURE.md:248-252` lists the frozen stores this repo has. It leaves out `docs/test-sim/` and `docs/pre-release-checklist/`.
- `docs/testing.md`'s suite table has no row for `test_api` or `test_reads`.
- `docs/settings-panel.md:154` names `docs/settings-coverage/`, a store replaced by `docs/settings/` in standard v2.151.0.

Fix: one docs pass. In the first case, point at `CLAUDE.md`'s provenance line instead of repeating the number.

## Info

**BW-016. Three newer plans have no matching design file.** `documentation-§3` (SHOULD). *Repeats from 2026-12-27.*
`2026-12-27-feedback-4`, `-5` and `-6` were written after the last audit's tree and have mockups but no `-design.md`. Files in that store are never renamed, so there is nothing to change now; from here on they are history.
Fix: the next plan follows the shape.

**BW-022. `.pkgmeta` ignores a `tools` folder that does not exist.** `packaging`.
`.pkgmeta:14` describes committed generators the repo has never had. The rule asks for the line only where the folder exists. It has no effect on the package. The last audit saw it and did not file it; the playbook's check (c) prints it as a false claim, so it is recorded here. Not a MUST failure.
Fix: delete the line.
