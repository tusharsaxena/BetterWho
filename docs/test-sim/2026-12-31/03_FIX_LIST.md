# Better Who: test and sim data, fix list, 2026-12-31

| Id | Priority | Gap | Fix | Pinned by | Smoke |
|---|---|---|---|---|---|
| TS-1 | P2 | The sample party summary had four people for its four rows, so its scroll bar and "4 of N shown" were seen in no mode, and trying them needed a real raid | The sample group is a raid of nine (`TD.PartyRun`), on their cards too. `party` still shows a group that fits | `testsim_party_full` | TEST-17 |
| TS-2 | P2 | No sample tag was Bad, and nobody had more tags than a row of the summary holds, so "+N" was never seen | The person with one star has four tags of every tone, and their role's | `testsim_party_full`, `testsim_words` | TEST-26 |
| TS-3 | P3 | Every sample note was a few words long, and the box has a Save button beside its text now | The same person has a note of about 140 letters | `testsim_words` | TEST-26 |

Nothing is left for later. Nothing for LibKa0s.

**Side finding, left alone:** `media/screenshots/showcase.json`, shot `03-party`, takes the sample summary as four players in The Deadmines. The
picture there is still right. To take it again, play `/bwho sim start party`, or change the shot's words to the raid.
