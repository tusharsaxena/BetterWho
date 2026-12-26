# Slash dispatch — Ka0s Better Who

`/bwho` and `/betterwho` reach one LibKa0s-Slash-1.0 dispatcher over `NS.COMMANDS`
(`settings/Slash.lua`). `/bw` reaches it too when nothing else holds `/bw` at login (see below). The
bare command opens the settings panel. The dispatcher's own refusals are `[Cmd]` lines in the debug
console.

| Verb | Handler | While disabled |
|---|---|---|
| `help` | the library's help | answers |
| `config` | `NS.OpenOptionsPanel` | answers |
| `skin` | `NS.RunSkinVerb` | refused (one line) |
| `show` / `hide` / `toggle` | `NS.MainWindow.Open` / `NS.Window.Hide` / `NS.MainWindow.Toggle` | refused |
| `party` | `NS.PartySummary.Reopen` | refused |
| `lock` / `unlock` | `NS.SetByPath("locked", ...)` then the stored echo | refused |
| `test` | `NS.ToggleTestMode` | refused |
| `sim` | `NS.Sim:RunVerb` (the library's verb tree: status, scenarios, `stop`) | refused |
| `enable` / `disable` | `NS.SetByPath("enabled", ...)` then the echo | answers |
| `list` / `get` / `set` / `reset` | the library's schema CLI | answers |
| `resetall` | the confirmation popup, then the profile reset | answers |
| `debug` | `DebugVerb` (`diagnostics`, `on`, `off`), else the console toggle | answers |
| `diagnostics` | `NS.DebugLog:RunDiagnostics` | answers |
| `perf` | `NS.Perf.OnCommand` | answers |
| `version` | the library's version line | answers |

Under the `perf` hold alone, a feature verb answers "Not available during a performance capture."
(slash-commands-§7). On a library-absent load the host's minimal router answers, and `enable` /
`disable` still write through the schema's `writeThrough` list.

## The /bw claim

The owner's ruling (2026-12-24): `/bw`, `/bwho` and `/betterwho`. BigWigs has used `/bw` for years
and most raiders run it, so `/bw` is taken only when it is free. `NS.ClaimBW` runs from `OnEnable`
(PLAYER_LOGIN), after every addon's files have loaded:

- `NS.IsSlashClaimed("/bw")` looks for any `SLASH_<KEY><n>` global of a `SlashCmdList` key spelling
  `/bw` in any case, and for the client's `hash_SlashCmdList` cache entry. It reads only.
- Free: `/bw` is registered onto the same dispatcher and becomes the primary the help header names.
- Taken: nothing is registered, and an `[Init]` line says so.

Every printed example (perf, the debug console, the simulator, the skin's absent line) names `/bwho`,
which works on every install. This is a documented deviation from slash-commands-§1's 2-3 character
primary (`docs/ARCHITECTURE.md`).
