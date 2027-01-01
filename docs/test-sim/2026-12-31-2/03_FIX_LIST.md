# Better Who: test and sim data, fix list, second look of 2026-12-31

| Id | Priority | Gap | Fix | Pinned by | Smoke |
|---|---|---|---|---|---|
| TS-1 | P3 | The case `self_reading` said that test mode's hold is no read under way, and never turned test mode on. Your own card asks for a read each time it opens now, so a mistake there would leave its bar at *scanning* for as long as the mode is on | The case asks for a read in test mode and in a simulation, and sees it due once the mode is over | itself | none |

Nothing is left for later. Nothing for LibKa0s.

**Side finding, left alone, from the first look:** `media/screenshots/showcase.json`, shot `03-party`, takes the sample summary as four players in
The Deadmines, and test mode shows a raid of nine. The picture there is still right.
