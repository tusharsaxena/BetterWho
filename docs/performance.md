# Performance — Ka0s Better Who

The harness is LibKa0s-Perf-1.0 (`core/PerfSetup.lua`), with captures in `BetterWhoPerfDB`.

## Buckets

| Bucket | Bracketed in | `within` | Measures |
|---|---|---|---|
| `windowRender` | `modules/Window.lua` `W.Render` | — | one repaint of the window |

The bracket has the gated shape (performance-§2), and `tests/test_perf.lua` holds the bucket to being
reached and to noting nothing while capture is off:

```lua
local t0 = Perf.on and debugprofilestop()
-- ... work ...
if t0 then Perf.Note("windowRender", debugprofilestop() - t0) end
```

## Offline scenarios and frame budgets

`tests/perf.lua` (outside the gate, performance-§9) runs the frame-budget checks through
`tests/_kit/perf_budget.lua` first (performance-§13): the window's first open, a repaint, the fold,
test mode's start and end, and the diagnostics report. Each prints one `budget:` line, held to the
owner's budgets (50 ms first open, 16 ms a repaint or transition or frame) times the kit's machine
factor, and to the deterministic ceilings in the file. Then the orientation table:
`windowRenderOff` (the zero-overhead evidence), `windowRenderOn` and `settingsRead`.

## Large data

None. Better Who reads no ForeverDB data and declares `LibKa0s forever: no`.

## Taking an in-game capture

`/bwho perf` shows the steps. See [perf-analysis/README.md](perf-analysis/README.md).
