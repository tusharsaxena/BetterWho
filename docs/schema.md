# Schema — Ka0s Better Who

`BetterWhoDB` (AceDB-3.0) and `BetterWhoPerfDB` (LibKa0s-Perf-1.0's captures). Every default lives in
`defaults/Profile.lua`; every write goes through `NS.SetByPath` (`settings/Schema.lua`).

## Profile

| Path | Default | Written by |
|---|---|---|
| `enabled` | `true` | the Enable row, `/bwho enable` and `/bwho disable`, the launcher's Enabled entry |
| `scale` | `1` | the Scale slider |
| `alpha` | `1` | the Opacity slider |
| `locked` | `false` | the Lock frame row, the lock mark, `/bwho lock` and `/bwho unlock`, the launcher |
| `general.fade`, `general.fadeIn`, `general.fadeOut` | `true`, `0.2`, `0.2` | the Window tab |
| `window.minimized` | `false` | the minimize mark (`modules/Window.lua`) |
| `skin.*` | the library's per-client default | the Skin tab and the first-run picker |

## Named non-setting state

- `profile.window.point` and `profile.window.size`: the drop point and size, no default (the window
  opens centered at `C.WINDOW`'s size). Owner and only writer: `modules/Window.lua` (a title-bar drag's
  end, a resize's end, Reset position).
- `NS.State.debug` and `NS.State.testMode`: session-only, never saved (`core/State.lua`).

## Global

| Path | Default | Notes |
|---|---|---|
| `schemaVersion` | `0` | raised by the migration runner to `NS.SCHEMA_VERSION` (1) |
| `minimap.hide` | `false` | LibDBIcon's own table; the Minimap button row shows it inverted (launcher-§3) |

## Migrations

`core/Database.lua` runs every step above the stored version, in order, once. Version 1 is a no-op
that stamps a fresh store. The sighting and history stores arrive with their own steps (BW-SIGHT).
