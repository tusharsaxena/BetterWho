# Testing — Ka0s Better Who

## The headless suite

```sh
KA0S_KIT_CLIENT=forever lua tests/run.lua       # the suite, under the WoW Forever profile
lua tests/run.lua --list                        # the case inventory, written to docs/test-cases.md
```

Better Who ships on WoW Forever only, so **the Forever profile is the commit gate** (clients-§6): the run must end
with 0 failed. `tests/client_pin.lua` pins it, so a bare `lua tests/run.lua` is Forever too, and asking for Retail raises. Long runs go through the bounded runner,
`~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua`.

The harness is the vendored LibKa0s testkit in `tests/_kit/` (its LibKa0s version is `CLAUDE.md`'s
provenance line; never edited: a kit problem is fixed upstream and re-vendored). `tests/run.lua` loads `libs/LibKa0s/LibKa0s.xml`'s
files and the TOC's files into one shared mocked environment (over `tests/wow_mock.lua`, a thin
extender of the kit's base mock), runs `OnInitialize`, and declares every suite: the addon's own under
`tests/` and the kit's (`test_diagnostics_contract`, `test_eol`, `test_prose`, `test_layout_cap`,
`test_lizard_sighted`, `test_skin_values`, `test_skin_switch`, `test_client_globals`,
`test_toc_paths`, `test_foreverdb_loads`) by directory. `test_prose`'s per-file, per-word waivers live
in `tests/prose_waivers.lua`, each with its reason.

A case that needs its own addon (combat on from the start, a stubbed slash table at login) builds one
through `T.newAddon`, `T.bootAddon` or `T.enableAddon`, each over a fresh mock.

| Suite | Covers |
|---|---|
| `test_loadorder` | the runner's load lists, the TOC's Forever-only shape, the client read in Compat alone |
| `test_schema` | every row against the defaults tree, the write seam, the minimap inversion, Reset all in combat |
| `test_settings` | the seven feature pages (Capture, Search, Card, Party Summary, Tooltip, Recruit, Data): each row's default, range and effect, the zone list and its add box, the recruit message, the confirms, Purge history…, the readout, the Party Summary and Tooltip rows' layout, graying and choices, and the tooltip's re-read |
| `test_retention` | the question a shorter retention asks: two limits, one limit twice, Defaults, combat, a logout, the addon turned off, and no deletion before the answer; the same for a rule of Never delete that keeps fewer |
| `test_locale` | enUS carries every routed key and nothing the addon's files no longer read |
| `test_database` | the migration runner, the store's own name, the per-client default skin |
| `test_bus` | the message catalog |
| `test_shared` | the helpers the modules share; the start of the day on both clock-change days, in a child `lua` started in New York's time zone rule (`tests/dst_probe.lua`) |
| `test_store` | the person key, the record and its cooldown, retention and the caps, forget, purge, the encoding |
| `test_store_roster` | the store's roster: the key list every walk and prune takes without a copy, kept by every write, compacted by the prune |
| `test_capture` | the sighting sources, the exclusions, the secret skips, the O(1) handler, the after-login prune |
| `test_ratings` | star ratings, automatic role tags and what they keep, the row of stars, the group reads, the roster message |
| `test_partyrun` | when the party summary is asked for: the complete signals, the way out after a boss, corpse runs, the group's end, one ask a run, the next run, the settings, combat and test mode, a `/reload` and a logout, the roles |
| `test_groups` | groups with you: entries opened, continued and closed, the instance, the counts |
| `test_contacts` | whispers, invites, trades and duels: each way, a burst, the person made, the prune, the secrets, the cap |
| `test_inspect` | the inspect cache: the throttled queue, combat, the TTL, what lands on the person, items that load late and the slot states, foreign inspects, the timeout, the events |
| `test_inspect_nearby` | whose talents and PvP figures a read may take, the wait for the honor event, the nearby pass behind the queue and its cap, its O(1) handler |
| `test_inspect_when` | what sets off an automatic inspect, the looks for members and a target out of range and their end, a raid in a city staying cheap, a request by hand going first |
| `test_inspect_stats` | the statistics read: one comparison at a time and whose answer it is, a takeover, the achievement window, combat, the timeout, the boss list on each client, someone read before it had them, secret answers, the stand-down |
| `test_self` | your own character: what is stored and from which events, a burst, a fight, test mode, an item that loads late, talents not applied yet, the sighting a day, Forget and Purge, Rescan, the recruiting list, the skills of now over the statistics, the read as your card opens |
| `test_statistics` | a figure's text into a number, the packed store and what drops it, the summary, the professions, the PvE rows, the sections and the boss kills by kind and level, the window's own sections with none, 0 and not known, each client's list |
| `test_talents` | each talent's rank and the shared layout: the read in steps, a new build, a secret, what is drawn, Retail's hero trees, the game's own talent window |
| `test_storekeep` | who is never deleted: each rule and its minimum, the caps, the *Always keep* mark, Purge with and without its box, every reason in order, the characters' guilds, the counts |
| `test_storebudget` | the history always fits its file: one too big for a Lua chunk is trimmed until it loads, the estimate against the constants really there, sightings before people, nobody kept dropped, the count before a rule is turned off |
| `test_storeclean` | the capital clean-up: what goes and what stays, the summary behind it, the steps, combat, the refusals |
| `test_storesides` | the one-time clean-up of the other faction's players: who goes, alts of either side, once a character, combat |
| `test_everytip` | every figure, line, heading's note and age on both cards and in the statistics, talents and gear windows has a tooltip, over test mode's people |
| `test_gearwindow` | the gear window: every slot's place, name and level, whose picture it shows and how it is turned, items that load late, no model, its link and owner, test mode and a simulation, and that no file opens the game's own inspect or talent window |
| `test_talentlink` | See talents as the game's own link: its text on both cards, no code of the addon on its click, its hover, each case that leaves the button there, a build older than the trees, both edges of a fight |
| `test_modal` | the windows over the cards: one at a time, Escape, the owner each closes with, the repaint, the stand-down, and what Interactions, Whereabouts, the talents and the statistics draw |
| `test_partysummary` | the party summary: its rows and their fixed order, the stars, tags and notes given there, forty people in four rows with no draft crossing over or lost, one summary waiting while the player types, someone forgotten, the notice, `/bwho party`, test mode, its place, the stand-down |
| `test_drafts` | a note and a tag typed and not saved: Enter and Save alone store them, on both cards and in the party summary, through a close, a scroll and test mode; the new tag's green and the footer's count (`tests/save_box.lua` is the player's hands; `tests/live_frame.lua`, a frame that remembers its scale, opacity and place, serves the three window suites) |
| `test_who` | the `/who` parser and formatter, the split planner past the 50 cap and its floor, the click-driven runner, the gap between two sends, its reply timeout and the parts without an answer |
| `test_guildroster` | one's own guild from the guild list: which searches it answers, the wait for it, what is recorded, a list that does not come or cannot be read |
| `test_whohook` | the typed `/who` in Better Who, Blizzard's Who list kept shut and its chat lines quiet, the dock beside the list opened by hand |
| `test_hooks` | the full card's ways in: shift-click, the player menus' entry, Retail's applicant button, the switches |
| `test_slash` | `NS.COMMANDS`, the reserved verbs, `slash_bw_claim_free`, `slash_bw_claim_taken` |
| `test_ui` | the shared controls: a control's tooltip and its placement, the button's tones, icon and primary look over a skin switch, a list's rows, the checkbox row, the empty pane's line, all without the library too |
| `test_window` | the window's chrome, lock, position, size (the default and the least, the cut to the screen and beside the Who list), test mode, the sim strip, the fold |
| `test_mainwindow` | the window's body: the tab strip and its order, the two panes and their widths, the remembered tab, the tab and card registries, `Open`, `ShowCard`, `Toggle`, the fold over the body |
| `test_searchbuilder` | the Build a search window: the form's text, the menus and suggestions, the keys, Save and Edit, its title and layer, every way it closes; a query in words |
| `test_searchwords` | the words that fill themselves in: read and written back, their values, level 1 and the cap, a zone with quotes, no value and unknown words; the same search on two characters; the default searches, on a new history and an upgraded one |
| `test_searchstart` | the Search tab's start page: the saved and recent tables, their rows' buttons, what a click runs or shows, the ways back to it, the recent searches' rules, which button is the next step |
| `test_searchtab` | the Search tab: the filters, the sort and grouping, the progress line with Continue, its countdown and Stop, Clear, Seen and Info, the Name column's width, the footer, the filters put back after test mode |
| `test_card` | the card's model and the window card: the sections in order, the header's title, rank and faction, the four figures, the gear's slot states, the talents, the professions, the statistics, the PvE and PvP lines, the interactions, the tags, Raider.IO on Retail, the stars in the header and its height, the note, the actions, the Forget question across test mode, and the pieces both cards share |
| `test_fullcard` | the full card in two columns: when it is wide, where each section stands, the place each keeps with nothing to draw, before an inspect too, kept on the screen as it widens, Open in History from every tab; the profession rows: the ranks, the icons, the learned ones alone; the bars level with their icons and the section lines, in whole screen pixels |
| `test_scanstate` | what of a player was read, over the real store and card model: each part not read, empty and turned off, what is missing, the bar's words, no talent point spent, a blank statistics read, another character |
| `test_scanbar` | the bar on both cards: Rescan as the player comes into range and goes, scanning, a fight, the other faction, your own card, a guest, and a timer that runs only while there is a bar |
| `test_api` | `BetterWho.API.v1`, the global other addons call: what it publishes, `OpenCard` by a chat sender's name, its refusals while disabled and for a name that names no player |
| `test_popup` | the full card: the window card's sections, a tall one scrolled, its place (the center each time, a drag, Reset position), that it comes to the front, the note typed in it, the stars, the inspect it asks for, a stranger's popup, the repaint, the stand-down |
| `test_personfacts` | the facts of `modules/PersonFacts.lua`: the item level's rank as inspects land, gear gaps on each client, the guild's members, the bosses of a place |
| `test_cardfacts` | the same facts on both cards: the item level's color and note, the gaps on the gear, the guild's members met, the guild left, the bosses here, the line over the interactions, each with nothing to say; the repaint on `FACTS_READY` and in another place; test mode's samples |
| `test_unittip` | the block under the unit tooltip: its header, every line and what it shows with nothing known, the order, the headings, Shift, the catalog; a player met just now, lines that come while it is up, a tooltip filled again, what counts as this encounter, another character who took the name, each line and its switch, the lines kept and dropped, the modifier key, the two hooks, secrets, the library absent, the simulator's sample |
| `test_endtoend` | a nameplate, a target, a group member and a nearby player from the client's event through the capture, the store and the inspect to both cards, on each client's own answers, nothing written by hand; two inspects in a row |
| `test_lettermenu` | a long menu cut by first letter: the groups and their sharing, accents, digits and other alphabets, a long letter split again, the tick on the way to the picked row |
| `test_filterbar` | the filter bar History and Insights share: a filter in force outlined, class colors in its menus and buttons, the fixed menus of Seen, Info and Rating |
| `test_reads` | how the three tabs read a large history: a step a frame, held by a fight and said so, stopped off screen, dropped as test mode ends; the rows in hand, the cards and the exports through a fight; no stepper in the library |
| `test_history` | the History tab: one row a player, each filter, the Rating column with its sort, the columns and their widths, class colors, a cut cell's tooltip, the group heads, Save / Reset / Clear, a view saved with the old columns, export, the level-up mark, the row menu, the footer, the stale re-read |
| `test_insights` | the Insights tab: the tiles, the sections, the wide and narrow layouts, the heatmap's buckets, colors and legend, every figure following the filter bar |
| `test_guilds` | the Guilds tab: the guild list and its counts, the left rule, the recruiting view, Whisper and Guild invite, /who all of |
| `test_saved` | the saved searches: create, edit, rename, delete, several terms merged, what changed since the last run and its cap, the login reminder, the pin, one search's detail in the right pane |
| `test_tips` | every control has a tooltip: each view of the window, both cards and the search builder walked in a recording client, every control on show hovered, a bare one named; what is off says why; column heads placed beside the window; how a tooltip reads (`core/Tip.lua`'s facts, points and hints, their colors, a long value), and in no view a fact without its bullet. `tests/tip_lines.lua` answers the lines a hover drew |
| `test_tips_data` | what the tooltips of shown data say, a case a view over test mode's people: every cell of a list row whether it is cut or not, column heads, counts, figures and footers, the Insights tiles and the heatmap's labels, and every menu row a click acts on |
| `test_compat` | the client key per profile, the world reads, the instance read, the inspect reads, secrets, the seam's wrapped set |
| `test_compat_inspect` | the title pattern, the guild rank, the rating, the talent trees and the PvP figures as each client answers them, missing and secret answers |
| `test_sim` | the Sim mode pair, the refusals, the sample people, the stand-down, the six scenarios through the real engine, the guarded members, nothing saved across a session (H4), the seam's wrapped set |
| `test_testdata` | test mode's sample world through the real store: the people, sightings, groups, gear with every slot state, ratings, tags in every tone and a role's, a long note, a party summary that scrolls, titles, ranks, talents and PvP figures for this client, guilds and zones past a flat menu, the week's quiet and busy hours, saved and recent searches, the stranger, the real history untouched, a note being typed as it starts or ends, capture underneath, combat, the refusals, the strip on the popup and the windows over the cards, real item ids only, no sample-name literal in shipped code |
| `test_launcher` | the broker object and its five-entry menu |
| `test_keybinds` | Bindings.xml and the toggle button |
| `test_skinsetup` | the skin owner, the picker's preview, `/bwho skin`, the look of every figure box |
| `test_perf` | every bucket reached by a real bracket |
| `test_surface_parity` | every degradation stub against the live surface (testing-§8) |
| `test_vendor_sync` | `libs/LibKa0s/` and `tests/_kit/` byte-identical to the tag (testing-§11) |
| `test_disabled` | slash-commands-§7's ten steps |
| `test_debugtrace` | what the debug trace says of each flow, that a repeat is silent, and that logging off writes and builds nothing |
| `test_diagnostics` | this addon's report sections |
| `test_docs` | the doc set's checkable claims: the message bus page, the Documentation map, the hub's spill threshold, the smoke file's shape, the README's shape and tests badge |

## Lint

```sh
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .
```

0 warnings and 0 errors is the gate. `.luacheckrc` names every global the addon reads or writes.

## Offline perf scenarios

`tests/perf.lua` (the window checks), `tests/perf_bigdata.lua` (the 150k-sighting database: the
prune in slices, the walks, the tab reads) and `tests/perf_windows.lua` (the other windows, a person's card, a simulation's
start, the settings bodies the addon draws itself) run under the kit's budget judge: they never fail a run and
never gate a commit, but the release tag is gated on all four suites plus zero functions above CCN 15,
evaluated by `/dev-copilot:wow-automated-tests release=X.Y.Z` from the run's `manifest.json`;
`/dev-copilot:bump-version` refuses without that ready result (automated-tests-§3).
The automated-test record runs them; the figures and the ceilings are in
[performance.md](performance.md).

## The automated-test record

`tests/_kit/run-automated-tests.sh` runs lint, tests, perf and complexity and writes a bundle under
`docs/automated-tests/`. See [automated-tests/README.md](automated-tests/README.md).
