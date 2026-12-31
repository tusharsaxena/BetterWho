# Execution plan: Ka0s Better Who, 2026-12-31, second run

Ordered steps for a separate engagement, each its own commit whose subject starts with the ID. Every step ends on the green gate: 0 failed, luacheck 0/0. Neither blocks a release.

| Row | ID | Step | Rule, grade | Needs |
|---|---|---|---|---|
| 1 | BW-025 | Correct five load-order notes in `BetterWho.toc` and add the one for `modules\Self.lua` | `toc-file-§5` MUST, Low | the owner's yes for the five; `modules\Self.lua` accepted 2026-12-31 |
| 2 | BW-023 | In LibKa0s: cancelable timers in the save box and the search box. Here: take that tag and add the disabled-state case | `slash-commands-§7` MUST, Low | a LibKa0s change first |

## After the steps

- The release run records a new automated-test bundle and rules on the 11 files on notice, `modules/Store.lua` (1439 lines) and `modules/CardView.lua` (1438 lines) first.
