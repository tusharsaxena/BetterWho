# Deviations: Ka0s Better Who, 2026-12-31, second run

Measured against standard v2.154.0. Grades are impact, not rule strength; each entry says whether the rule is a MUST.

## Tally

| Basis | High | Medium | Low | Info | Total | MUST failures |
|---|---|---|---|---|---|---|
| Headline: roots only | 0 | 0 | 2 | 0 | **2** | **2** |
| Including `derived from` dependents | 0 | 0 | 2 | 0 | **2** | **2** |

Neither entry depends on the other, so both rows are the same. No MUST failure is graded Medium or higher. One entry is new (BW-025) and one repeats (BW-023).

## Low, new

**BW-025. Six TOC lines have no load-order note, or one that says the opposite.** `toc-file-§5` (MUST, *A line whose position is load-bearing carries a comment saying so*).
Each of these files is read, or reads another file of its own section, while the addon loads:

| TOC line | What the note says | What happens |
|---|---|---|
| `modules\Statistics.lua` (179) | Conventional, read by the cards at CALL time | `modules/CardSections.lua:55` reads it at load |
| `modules\HistoryView.lua` (294) | Conventional, read by both tabs at CALL time | `modules/HistoryTab.lua:56` and `modules/InsightsTab.lua:46` read it at load; only the History tab's own note says so |
| `modules\FilterBar.lua` (298) | Conventional, used by both tabs at CALL time | `modules/HistoryTab.lua:60` reads its height at load |
| `modules\Saved.lua` (320) | Conventional, though the same note names the call | It calls `modules\SearchTab.lua` at load (`modules/Saved.lua:758`) |
| `core\LauncherSetup.lua` (108) | Conventional | It reads `core\Constants.lua` at load; its own file header says LOAD-BEARING |
| `modules\Self.lua` (177) | No note | It appends to `NS.FEATURE_EVENTS` at load (`modules/Self.lua:306`) |

The order in the TOC is right, so nothing is broken. "Conventional" tells the next person a line is safe to move. Moving any of the first four providers or callers past its partner stops the addon from loading, which the audit tried on a copy.
Fix: correct the five notes and add the sixth. *The sixth, `modules\Self.lua`, was accepted on 2026-12-31 as `TOC:modules/Self.lua:load-order` and is not carried out yet.*

## Low, repeated

**BW-023. Two of the library's text boxes leave a timer the stand-down cannot cancel.** `slash-commands-§7` (MUST, *Every timer is canceled*). *Fix belongs to LibKa0s.*
Both arm `C_Timer.After`, which gives no handle to cancel:
- the save box, for the 2 seconds it is green after a save (`libs/LibKa0s/WidgetsSaveBox.lua:158`);
- the search box, for the 0.15 seconds after a key (`libs/LibKa0s/WidgetsSearchBox.lua:324`).

Turning the addon off within that time leaves the timer armed. It runs once, and in the probe it wrote, printed and armed nothing.
The addon cannot reach the timer, so it has nothing to fix.
Fix: LibKa0s uses `C_Timer.NewTimer` in both and cancels when the box hides. Better Who then takes that tag and adds the case to `tests/test_disabled.lua`.
