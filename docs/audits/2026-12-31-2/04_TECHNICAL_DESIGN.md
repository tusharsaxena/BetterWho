# Technical design: Ka0s Better Who, 2026-12-31, second run

## BW-025: the six TOC notes

Comments only, in `BetterWho.toc`. No line moves, and nothing a player sees changes.

| Line | Before | After |
|---|---|---|
| `core\LauncherSetup.lua` | "Conventional: builds the launcher object at load; Register() runs from OnEnable." | "LOAD-BEARING: after core\Constants.lua (NS.Constants, the brand and the logo), read at FILE SCOPE; Register() runs from OnEnable." |
| `modules\Statistics.lua` | "Conventional: [...] read by the cards at CALL time." | "LOAD-BEARING: NS.Statistics, what is drawn of someone's statistics; modules\CardSections.lua reads its NONE_TIP at FILE SCOPE, the cards the rest at CALL time." |
| `modules\HistoryView.lua` | "Conventional: [...] at CALL time" | "LOAD-BEARING: NS.HistoryView, the History tab's model (views, matcher, gather), a file-scope upvalue of modules\HistoryTab.lua and modules\InsightsTab.lua; it reads modules\Store.lua and modules\CardData.lua at CALL time." |
| `modules\FilterBar.lua` | "Conventional: [...] at CALL time." | "LOAD-BEARING: NS.FilterBar, the History and Insights tabs' filter bar; modules\HistoryTab.lua reads its BAR_H at FILE SCOPE, both build and paint it at CALL time." |
| `modules\Saved.lua` | "Conventional: NS.Saved, the saved searches; it calls [...]" | "LOAD-BEARING: after modules\SearchTab.lua, whose AddMenuSource it calls at FILE SCOPE (the pin); NS.Saved, the saved searches; [...]" with the rest unchanged |
| `modules\Self.lua` | No note | "LOAD-BEARING: after core\BetterWho.lua (NS.addon, NS.FEATURE_EVENTS, NS.STAND_UP, NS.STAND_DOWN), which it appends its event rows and steps to at FILE SCOPE; NS.Self, the player's own character." Already accepted |

`tests/_kit/test_toc_paths.lua` checks that each path named in a note exists.

## BW-023: the library's text-box timers (LibKa0s)

- **Before:** `WidgetsSaveBox.lua` and `WidgetsSearchBox.lua` arm `C_Timer.After`. An earlier timer is made harmless by a mark or a number, never canceled.
- **After, in LibKa0s:** both keep a `C_Timer.NewTimer` handle, cancel it when it is replaced, and cancel it when the box is hidden. A search box that hides with a change waiting drops it, or runs it first; which one is the library's to decide, because a window that folds hides its box too.
- **Then here:** re-vendor, and add to `tests/test_disabled.lua` a case that types in a search box, saves a note, disables and finds no timer.
