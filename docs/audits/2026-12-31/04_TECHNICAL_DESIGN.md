# Technical design: Ka0s Better Who, 2026-12-31

## BW-023: the library's text-box timers (LibKa0s)

- **Before:** `WidgetsSaveBox.lua` and `WidgetsSearchBox.lua` arm `C_Timer.After`. An earlier timer is made harmless by a mark or a number, never canceled.
- **After, in LibKa0s:** both keep a `C_Timer.NewTimer` handle, cancel it when it is replaced, and cancel it when the box is hidden. A search box that hides with a change waiting drops it, or runs it first; which one is the library's to decide, because a window that folds hides its box too.
- **Then here:** re-vendor, and add to `tests/test_disabled.lua` a case that types in a search box, saves a note, disables and finds no timer.
- Not in the addon: a private timer behind the search box is what standalone-windows (*Typing is debounced by the box*) advises against, and a `C_Timer` of our own under the library's would be a second copy of it.

## BW-024: the README's *Player cards*

- **Before:** 304 words.
- **After:** 296 words, by two edits in its last paragraph:
  - "for the same card in a window of its own in the middle of the screen, the full card" becomes "for the same card in its own window, the full card";
  - "You can drag it where you like. You can write your note right on it" becomes "Drag it where you like and write your note right on it".
- Any later addition to this part needs a cut beside it. The CurseForge description follows at the next sync.

## BW-018: profession icons in the unit tooltip

- **Before:** `modules/UnitTip.lua:237` formats `|T<icon>:14:14:0:0:64:64:5:59:5:59|t`.
- **After:** `skills()` calls `NS.IconText(r.icon, ICON_SIZE)`, a wrapper in `core/WidgetsSetup.lua` over the library's `W.IconText`. Without the library the wrapper answers `""`, and the line falls back to the profession's name.
- **Test:** `tests/test_unittip.lua` checks the markup's crop, and that the degraded line has the name.

## BW-019: the two arrows on the Guilds tab

- **Before:** "‹ Guilds" and "/who all of <guild> ›" are text with a typed arrow.
- **After:** the back button shows the catalog's `chevron-left` before "Guilds", and the search button shows `chevron-right` after "/who all of <guild>". The buttons keep their size, place and tooltip.
- `NS.UI.Button`'s `icon` option replaces the words, so it needs an option for a mark beside them. The mark follows the label's color through a skin switch. With no library the label stands alone.
- `chevron-left` joins the `LibKa0s icons:` line in `CLAUDE.md`, and its file is copied from tag **v1.151.0**. `chevron-right` is already declared.
- The two `enUS` keys lose the arrow, and the docs and smoke rows that quote them follow. One new smoke row, with a blank Result.

## BW-020: the StoreKeep note

- **Before:** `modules\StoreKeep.lua` has no comment.
- **After:** "LOAD-BEARING: after modules\Store.lua (Store.__parts) and core\BetterWho.lua (NS.FEATURE_EVENTS, NS.STAND_UP, NS.STAND_DOWN), all read at FILE SCOPE; NS.StoreKeep, who the clean-up never deletes, called by the prune and the purge at CALL time." The order does not move.

## BW-022: the `tools` line

- **Before:** `.pkgmeta:14` ignores `tools`.
- **After:** the line is gone. The package does not change.
