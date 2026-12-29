# Decisions

Decided by Ka0sAddonsCommonTasks `docs/2026-12-29-ISSUE_BATCH_2/` (`03_SPEC.md` section 4), so nothing was asked again and
no decline is filed.

| Candidate | Decision |
|---|---|
| Scale tooltip | Adopted now |
| `debugEnabled` | Not used here: no verdict host |
| Charts `valueW` | Not used here: the run gives it to Loot History |
| ForeverDB reads | Not used here: `LibKa0s forever: no.` |

## The windows Tool window scale names

The library windows that take the scale are the ones that call `W.ApplyToolScale`. Which of them this addon opens:

| Key | Here | Evidence |
|---|---|---|
| `debugConsole` | yes | `core/DebugLogSetup.lua:101` builds it, `settings/Slash.lua:62` toggles it (`/bwho debug`) |
| `copy` | yes | The console's own Copy button (`libs/LibKa0s/DebugLog.lua`, `EnsureCopyWindow`), the card's copy window (`modules/Card.lua:75`) and the export's (`core/WidgetsSetup.lua:241`) |
| `export` | yes | `core/WidgetsSetup.lua:238` builds it; `modules/HistoryTab.lua:442` and `modules/InsightsTab.lua:229` open it |
| `simulator` | yes | `modules/Sim.lua:196` hands the step panel's fields to `LibKa0s-Sim-1.0`; the `sim` verb of `settings/Slash.lua` shows it (`/bwho sim`) |
| `performance` | yes | `core/PerfSetup.lua:28` builds it, `settings/Slash.lua:18` opens it (`/bwho perf`) |
| `icon` | no | No `LibKa0s-IconBrowser-1.0` in `core`, `modules` or `settings` |
| `skinPicker` | yes | `core/SkinSetup.lua:178` (`/bwho skin`), and the first run (`:170`) |

`masterScale = true`: Master controls compose a row labelled "Master scale" (path `scale`), read from the running schema.
