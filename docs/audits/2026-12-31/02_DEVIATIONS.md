# Deviations: Ka0s Better Who, 2026-12-31

Measured against standard v2.153.1. Grades are impact, not rule strength; each entry says whether the rule is a MUST.

## Tally

| Basis | High | Medium | Low | Info | Total | MUST failures |
|---|---|---|---|---|---|---|
| Headline: roots only | 0 | 0 | 5 | 1 | **6** | **5** |
| Including `derived from` dependents | 0 | 0 | 5 | 1 | **6** | **5** |

No entry depends on another, so both rows are the same. No MUST failure is graded Medium or higher. Two entries are new (BW-023, BW-024) and four repeat; the owner has already said yes to those four.

## Low, new

**BW-023. Two of the library's text boxes leave a timer the stand-down cannot cancel.** `slash-commands-§7` (MUST, *Every timer is canceled*). *Fix belongs to LibKa0s.*
Both arm `C_Timer.After`, which gives no handle to cancel:
- the save box, for the 2 seconds its text is green after a save (`libs/LibKa0s/WidgetsSaveBox.lua:221`), new with v1.151.0;
- the search box, for the 0.15 seconds after a key (`libs/LibKa0s/WidgetsSearchBox.lua:324`), on the History, Insights and Guilds filters. Earlier audits missed it.

Turning the addon off within that time leaves the timer armed. It runs once. In the probe it wrote, printed and showed nothing and armed nothing more. That is why this is Low, where BW-003 (eleven of the addon's own timers) was Medium.
The addon passes every option the boxes have and cannot reach the timer, so it has nothing to fix.
Fix: LibKa0s uses `C_Timer.NewTimer` in both and cancels when the box hides. Better Who then takes that tag and adds the case to `tests/test_disabled.lua`.

**BW-024. The README's *Player cards* part is over its word cap.** `documentation-§1` item 5 (MUST), anti-pattern #148.
It has 304 words; the cap is 300 (`README.md:115`). It had 290 at the last audit and grew with the save boxes. The whole Usage section is within its own cap, at 1308 of 1500.
Fix: tighten it. The one fact lost is that the full card opens in the middle of the screen.

## Low, repeated

**BW-018. The unit tooltip crops profession icons with a hand-written value.** `skinning-§11` (MUST), anti-pattern #140.
`modules/UnitTip.lua:237` writes `|T` markup on a 64 grid with `5:59`, which is 0.078 a side. The library's `IconText` gives the collection's 0.08. The difference is under a tenth of a pixel at 14 px.
Fix: build the markup with `LibKa0s-Widgets-1.0`'s `IconText`. *Accepted 2026-12-31, not carried out yet.*

**BW-019. Two buttons type an arrow where the shared catalog has the mark.** `library-stack-§8` (MUST, *The catalog is the vocabulary*), anti-pattern #63.
The recruiting view's back button reads "‹ Guilds" (`modules/GuildsTab.lua:871`), and a guild's search button ends in "›" (`modules/GuildsTab.lua:1187`). The catalog has `chevron-left` and `chevron-right`.
Fix: draw the marks beside the labels and take the arrows out of the two texts. *Accepted 2026-12-31, not carried out yet.*

**BW-020. One load-bearing TOC line has no note.** `toc-file-§5` (MUST).
`modules\StoreKeep.lua` (`BetterWho.toc:145`) reads `Store.__parts` at file scope, so it has to stay below `modules\Store.lua`. The nine other files that do the same say so in the TOC.
Fix: add the comment. *Accepted 2026-12-31, not carried out yet.*

## Info, repeated

**BW-022. `.pkgmeta` ignores a `tools` folder that does not exist.** `packaging`. Not a MUST failure.
`.pkgmeta:14` describes committed generators the repo has never had. It has no effect on the package.
Fix: delete the line. *Accepted 2026-12-31, not carried out yet.*
