# Technical design: Ka0s Better Who, 2026-12-30

## BW-018: profession icons in the unit tooltip

- **Before:** `modules/UnitTip.lua:237` formats `|T<icon>:14:14:0:0:64:64:5:59:5:59|t`.
- **After:** `skills()` calls `NS.IconText(r.icon, ICON_SIZE)`, a wrapper in `core/WidgetsSetup.lua` over the library's `W.IconText`, which writes `0:0:100:100:8:92:8:92`. Without the library the wrapper answers `""`, and the line falls back to the profession's name, as it already does for one with no icon.
- **Test:** `tests/test_unittip.lua` checks that the markup of the professions line has the 100 grid, and that the degraded line has the name.

## BW-019: the two arrows on the Guilds tab

- **Before:** "‹ Guilds" and "/who all of <guild> ›" are text with a typed arrow.
- **After:** the back button shows the catalog's `chevron-left` before "Guilds", and the search button shows `chevron-right` after "/who all of <guild>". The buttons keep their size, place and tooltip.
- `NS.UI.Button`'s `icon` option replaces the words, so it needs an option for a mark beside them (`mark`, with its side). The mark follows the label's color through a skin switch. With no library, `NS.Icon` answers nil and the label stands alone.
- `chevron-left` joins the `LibKa0s icons:` line in `CLAUDE.md`, and its file is copied from tag v1.150.0. `chevron-right` is already declared.
- The two `enUS` keys lose the arrow; `docs/data-flow.md`, `docs/known-limitations.md` and `docs/smoke-tests.md` quote the old text. One new smoke row, with a blank Result.
- Alternative: keep the typed arrows and add a register row. The glyph guard already passes them as safe characters.

## BW-020: the StoreKeep note

- **Before:** `modules\StoreKeep.lua` has no comment.
- **After:** the comment its neighbors have: "LOAD-BEARING: after modules\Store.lua (Store.__parts) and core\BetterWho.lua (NS.FEATURE_EVENTS, NS.STAND_UP, NS.STAND_DOWN), all read at FILE SCOPE; NS.StoreKeep, who the clean-up never deletes, called by the prune and the purge at CALL time." The order does not move.

## BW-021: the stale doc lines

- `docs/ARCHITECTURE.md:16` and `docs/testing.md:14` say "the LibKa0s tag on `CLAUDE.md`'s provenance line", so a re-vendor cannot make them wrong again.
- The *Today* list gains `docs/test-sim/` and `docs/pre-release-checklist/`, and the list above it names the latter too.
- `docs/testing.md` gains a row each for `test_api` and `test_reads`.
- `docs/settings-panel.md:154` names `docs/settings/`.
- `docs/ARCHITECTURE.md`'s on-notice list is dated 2026-12-27 and is not wrong; the same pass can add `tests/test_history.lua` and a new date.

## BW-022: the `tools` line

- **Before:** `.pkgmeta:14` ignores `tools`.
- **After:** the line is gone. The package does not change.

## BW-016

Nothing to build. The next plan has a design file of the same topic, `docs/superpowers/specs/<date>-<topic>-design.md`.
