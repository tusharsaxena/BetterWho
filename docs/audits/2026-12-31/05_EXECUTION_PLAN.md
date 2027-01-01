# Execution plan: Ka0s Better Who, 2026-12-31

Ordered steps for a separate engagement, each its own commit whose subject starts with the ID. Every step ends on the green gate: 0 failed, luacheck 0/0. None of them blocks a release.

| Row | ID | Step | Rule, grade | Needs |
|---|---|---|---|---|
| 1 | BW-020 | Add the load-order note over `modules\StoreKeep.lua` in `BetterWho.toc` | `toc-file-§5` MUST, Low | accepted 2026-12-31 |
| 2 | BW-018 | Build the tooltip's profession icons with the library's `IconText`; two tests | `skinning-§11` MUST, Low | accepted 2026-12-31 |
| 3 | BW-019 | Draw `chevron-left` and `chevron-right` beside the two Guilds labels; declare and vendor `chevron-left` from v1.151.0; tests, docs, one smoke row | `library-stack-§8` MUST, Low | accepted 2026-12-31 |
| 4 | BW-022 | Remove the `tools` line from `.pkgmeta` | `packaging`, Info | accepted 2026-12-31 |
| 5 | BW-024 | Cut the README's *Player cards* to 300 words or fewer | `documentation-§1` MUST, Low | the owner's yes |
| 6 | BW-023 | In LibKa0s: cancelable timers in the save box and the search box. Here: take that tag and add the disabled-state case | `slash-commands-§7` MUST, Low | a LibKa0s change first |

## After the steps

- The owner looks at row 3 in the game: both buttons, in two skins.
- The release run records a new automated-test bundle and rules on the 11 files on notice, `modules/CardView.lua` (1438 lines) first.
