# Execution plan: Ka0s Better Who, 2026-12-30

Ordered steps for a separate engagement, each its own commit whose subject starts with the ID. Every step ends on the green gate: 0 failed, luacheck 0/0. None of them blocks a release.

| Row | ID | Step | Rule, grade | Needs |
|---|---|---|---|---|
| 1 | BW-020 | Add the load-order note over `modules\StoreKeep.lua` in `BetterWho.toc` | `toc-file-§5` MUST, Low | nothing |
| 2 | BW-018 | Build the tooltip's profession icons with the library's `IconText`; two tests | `skinning-§11` MUST, Low | nothing |
| 3 | BW-019 | Draw `chevron-left` and `chevron-right` beside the two Guilds labels; declare and vendor `chevron-left`; tests, docs, one smoke row | `library-stack-§8` MUST, Low | the owner's yes to a small visible change |
| 4 | BW-022 | Remove the `tools` line from `.pkgmeta` | `packaging`, Info | nothing |
| 5 | BW-021 | One docs pass over the four places | `documentation-§5` MUST, Low | last, so it covers rows 1 to 4 |

BW-016 has no step: the next plan follows the naming shape.

## After the steps

- The owner looks at row 3 in the game: both buttons, in two skins.
- The release run records a new automated-test bundle and carries the 11 files on notice.
