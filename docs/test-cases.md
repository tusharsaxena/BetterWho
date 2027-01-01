# Test Cases

The full inventory of every headless test case in this repo, grouped by the suite file it
lives in. The `## Totals` table below counts the cases that run: its **Total** is the
authoritative pass count, and the README test badge and any count quoted in the docs must equal
it. A declared skip is listed by name in its group and counted on the `Skipped` row, never in
Total.

**Generated — do not hand-edit.** Regenerate with `lua tests/run.lua --list > docs/test-cases.md`.

### test_loadorder.lua (6)

- loadorder: the runner loads exactly the TOC's files and the library XML's files
- loadorder: FONT_MONO resolved from the Media seam, not the fallback (MediaSetup before Constants)
- loadorder: NS.Print is reclaimed from AceConsole and is the same object as NS.Util.print
- toc: the Forever-only shape (clients-§9): Forever's number alone, and the pair that keeps it off Retail
- clients: the client is read in core/Compat.lua alone (clients-§3)
- loadorder: the one MakeCloseButton wrapper is the only caller of the library factory

### test_schema.lua (10)

- schema: every row resolves against the defaults tree
- schema: every row carries a group, a label and a desc (options-ui-§13)
- schema: the Master controls come first, General visibility omitted, Test mode present
- window tab: Tool window scale is the fourth row, 0.5 to 2, default 1
- window tab: Tool window scale's tooltip names this addon's own tool windows and Master scale
- window tab: a new Tool window scale reaches the open debug console at once
- schema: a write through the seam lands in the profile and reaches its reaction
- schema: the minimap row says SHOWN while LibDBIcon's stored key says hidden (launcher-§3)
- schema: the reset-all veto keeps the minimap row and every profile row out of the walk
- schema: Reset all settings refuses in combat on the press and on the accept, through the library

### test_settings.lua (36)

- settings: the pages register General, the seven feature pages, then Profiles
- settings: every feature row defaults to what the addon did before the row (options-ui-§26)
- settings: every feature row has a group, a tooltip with its default, and a range with a unit on a number
- settings: a /bwho set past a number row's range is held inside it (options-ui-§28)
- settings: the Hooks and Search switches reach their Sync
- settings: Master scale, Master opacity and Reset position name everything they reach
- settings: the applicant row is Retail's alone
- settings: Reply timeout reaches the runner and the shift-click's wait, on every route
- settings: Re-inspect delay reaches the inspect cache's wait, and grays while auto inspect is off
- settings: Inspect nearby players sits under Inspect automatically and depends on it
- settings: Read statistics when inspecting depends on Inspect automatically, as Inspect nearby players does
- settings: In capital cities is one dropdown of three choices, and says what still works there
- settings: the three switches of a nearby inspect reach one resolved flag, on every route
- settings: the capture switches reach the capture
- settings: the zone list adds by name or the current zone, refuses a repeat, removes, through the seam
- settings: the Capture page's Defaults confirms before it empties the zone list, and refuses in combat
- settings: a shorter retention asks first; No writes the old value back, Yes prunes
- settings: the Data page's Defaults confirms before it shortens retention, and refuses in combat
- settings: the retention is account-wide; a profile switch, reset or copy leaves it alone
- settings: Purge history… confirms, refuses in combat, and keeps notes and tags
- settings: Purge history… has a box for the kept players too, not ticked each time it asks
- settings: Data > History lays out How long to keep, then Never delete with its count
- settings: the line under Never delete counts who is kept, again after a rule changes, grouped by thousands
- settings: Clean up capital nameplates counts, asks with both numbers, removes and says so
- settings: the recruit message reaches the recruiting view's Whisper
- settings: every feature page draws each of its tabs; Data ends with the readout and Purge history…
- settings: the Party Summary and Tooltip pages lay their rows out as the mockup does
- settings: every party and tooltip row grays while its page's first switch is off, and says so
- settings: the two dropdowns offer their values in order, and the slash takes those and no other
- settings: the shortest group runs from 0 to 30 minutes, one at a time, and the slash stays inside
- settings: the Tooltip page lists the lines in their order, each with Always, With Shift or Never
- settings: the lines' list grays with the page's first switch, and Defaults puts order and choices back
- settings: a tooltip row reaches NS.UnitTip.ApplySettings, on every route, and does without it
- settings: each page's Defaults, Reset all settings and a profile switch cover the new rows
- retention texts: what keeps a player is a rating, a note or a tag the player added
- settings: Add a zone and Recruit message are the page's own boxes, with nothing of a save box

### test_retention.lua (22)

- retention_two_limits: a second question declines the first, and answers only for itself
- retention_same_limit_twice: Yes keeps the newest value, No the one confirmed before either
- retention_raised_again: a question no longer true is taken down
- retention_defaults_open: the Data page's Defaults settles an open question
- retention_defaults_measure: Defaults is measured against the confirmed limits, not the asked one
- retention_combat: a Yes in combat is refused and puts the old value back
- retention_open_question: no prune and no new sighting uses a limit still being asked about
- retention_logout: a logout or /reload with the question up counts as No, disabled or not
- retention_disable: turning the addon off takes the question down as a No
- retention_reread: a profile switch, Reset all settings or another setting's change confirms nothing
- retention_no_dialog: a client with no dialog to spare keeps the confirmed value
- retention_no_redraws: No has an open page read the value back
- keep_less_asks: turning off the rule that keeps someone asks, No keeps it, Yes lets them go
- keep_less_minimum: raising how many it takes asks the same way, lowering it does not
- keep_less_nobody: with nobody to lose it asks nothing and counts at once
- keep_less_ways_out: another question, a logout and the addon turned off all count as No
- keep_less_two_rules: a question is counted again once another rule goes, and Yes deletes what it says
- keep_less_while_counting: rules turned off, or days accepted, before a count ends start it again
- keep_less_declined: the question a newer one puts away starts no count, and the newer one is answered
- keep_less_damaged: a stored rule of the wrong type is measured as its default, and asks
- keep_less_clean_up: the capital clean-up's question goes when a rule changes under it
- keep_less_defaults: Defaults asks when the defaults keep fewer, and not otherwise

### test_locale.lua (6)

- locale: the TOC loads one enUS file, locales/enUS.lua
- locale: every enUS key is written once
- locale: the scan finds routed literals in the addon's files
- locale: enUS carries every string routed through NS.L
- locale: every enUS key is still read by the addon's files
- locale: every string drawn uses only characters each shipped skin's face has (localization-§7)

### test_database.lua (18)

- database: the defaults stamp 0 and the runner raises it to the code's target
- database: the runner is idempotent
- database: the store is the addon's own; nothing names another addon's SavedVariables
- database: a fresh profile wears the library's per-client default skin (skinning-§2)
- database: v3 lifts the retention to the account, the longest of every profile, and drops the profile copies
- database: v4 starts Times seen from the sightings still kept, at least 1 for a person seen
- database: v4 raises a small stored window to 1280 x 740 in every profile, once, a larger dimension kept
- database: v5 deletes the saved loot of every group and leaves the rest of the entry
- database: v6 turns the two city checkboxes into In capital cities, in every profile
- database: v8 turns the tooltip's switches into its lines' choices, in every profile
- database: v9 forgets where the full card was last dropped, in every profile, and nothing beside it
- database: v10 gives the tooltip's three boss lines the choice and the place of the one before
- database: v11 keeps sightings for 90 days where nothing was stored, a fresh install included
- database: v11 writes 90 over a stored 30, and leaves every other value, people and the cap alone
- database: v11 runs once, so a 30 chosen after it stays
- database: a shorter Keep sightings for is measured against the 90 that v11 wrote
- database: v12 takes the Alchemy out of every stored First Aid, once
- database: v3 counts a profile with no stored value at the 30 days of its build, not at today's 90

### test_bus.lua (3)

- bus: the message is declared once, PascalCase on the wire
- bus: the catalog is strict, so a misspelled constant raises instead of going silent
- bus: a subscriber on its own target receives a published message

### test_shared.lua (5)

- shared_trim: the blanks at both ends go, those inside stay, and nothing reads as an empty text
- shared_bar_inset: the scroll bar and its gap, and none without the library's list
- shared_one_home: no module keeps its own copy of a shared helper
- shared_day_start_clocks_back: the day the clocks go back starts at midnight
- shared_day_start_clocks_forward: the day the clocks go forward starts at midnight

### test_store.lua (27)

- store_record_new
- store_cooldown_same_zone_1h
- store_level_change_breaks_cooldown
- store_guild_change_breaks_cooldown
- store_lastseen_updates_when_deduped
- store_zone_change_records
- key_normalization_sources
- store_guid_name_merge
- store_prune_90d
- store_prune_keeps_noted_people
- store_people_365d
- store_per_person_cap_50
- store_global_cap_drops_oldest
- store_people_cap_drops_least_recent: the person summaries have a cap of their own (BetterWho#3)
- store_people_cap_with_global_cap: both caps over trims sightings only as far as the global cap needs (BetterWho#3)
- store_people_cap_all_kept: people with notes over both caps still end the prune (review of BetterWho#3)
- store_forget
- store_purge
- store_encode_roundtrip
- store: a secret name or an unknown source is skipped, a secret field is dropped
- store: a walk stepped by the library visits every person in chunks and reports done
- store_seen_lifetime: each stored sighting raises Times seen by one, a deduped one does not
- store_seen_kept: the count outlives the per-person cap and the prune, and goes with Forget and Purge
- store_seen_overlay: test mode reads the sample root's count while the capture counts on the real one
- store_stats_inspect: the size estimate counts a stored inspect
- store_charclass_person: a character that never logged in with the addon takes the class it was seen with
- store_charclass: the player's character is stamped at login with its class

### test_store_roster.lua (5)

- store_roster_walkers_take_no_copy
- store_roster_follows_every_write
- store_roster_forget_then_record_lists_once
- store_roster_compacts_in_slices_and_loses_nobody
- store_roster_purge_rebuilds

### test_capture.lua (23)

- capture_cities_plates: with Everyone but nameplates a nameplate in a capital is dropped and every other source counts
- capture_cities_all: Everyone records the nameplates too
- capture_cities_lookups: by default only a /who and what the player asked for by hand are recorded in a capital
- capture_cities_inspect: with lookups only, an inspect made by hand is recorded and an automatic one is not
- capture_cities_nearby: a nameplate in a capital brings no nearby inspect, also of a known player, unless Everyone
- capture_never_stranger: in a zone never recorded an inspect by hand shows a stranger's gear and makes nobody
- capture_zone_list
- capture_nonplayer_nameplate_ignored
- capture_secret_name_skipped
- capture_seen_by_character
- capture_handler_o1
- capture_from_who: the row's fields, a known guildless, the who switch
- capture_from_who: Compat.WhoInfo keeps a plain empty guild as known guildless
- capture_world_off: the world switch stops every unit source, /who still records
- capture_skips_self_and_far_units
- capture_group_scan: one debounced pass over the members
- capture_inspect_ready: the inspected unit is found by its GUID
- capture_events_wired: the five events reach the handlers, and a stood-down addon records nothing
- capture_prune_after_login: the stand-up runs the prune in slices
- capture_prune_combat: the prune waits out combat, before it starts and between two slices, then goes on
- capture_faction: a player of the other faction is recorded from no source, unless they are in your group
- capture_faction_neutral: a player with no side of their own yet leaves nobody out
- capture_faction_secret: a group's answer the client hides drops no member

### test_storekeep.lua (21)

- keep_defaults: grouped once and contact keep, the other three rules start off
- keep_rules: each rule keeps its own people from the prune, and off it keeps nobody
- keep_minimums: fewer groups or sightings than it takes keep nobody
- keep_contacted: someone reached from the recruiting view counts as contact, a passing inspect as none
- keep_sightings_expire: a kept person keeps the summary, their single sightings go
- keep_caps: the people cap and the nearby cap pass a kept person over
- keep_mark: Always keep holds off the prune and Purge, comes off, and goes with Forget player
- keep_purge: Purge leaves nobody a rule alone keeps, and with everyone nobody at all
- keep_reasons: every reason in order, the player's own first; none for someone nothing keeps
- keep_guilds: the guild of every character counts, an unreadable one clears nothing, leaving does
- keep_guild_event: a change of guild is written at once, leaving one after the wait
- keep_compat_in_guild: plain answers alone
- keep_clean_up: the capital clean-up leaves whom a rule keeps
- keep_other_name: a sighting under another guild shows none of the mark
- keep_count: kept of everyone, in slices for a large store, a newer count replacing the older
- keep_count_lost: only those the setting alone keeps and who are past Keep people for
- keep_count_cap: over the people cap the count is what the prune takes, and says how many are the cap's
- keep_guest: someone the store does not have is not shown as kept
- keep_damaged: a rule's setting or a person's figures of the wrong type stop no prune
- keep_sides_rules: a rule turned on while the other faction's clean-up waits counts
- keep_prune_restarts: a rule turned off mid-prune lets go those the pass had already kept

### test_storebudget.lua (8)

- budget_file_loads: a store inside both caps and too big for one Lua chunk is trimmed until its file loads
- budget_weights: the estimate is no lower than the constants a store takes, and not far above
- budget_weights_history: groups, contacts and the stamps of someone who leveled weigh too
- budget_sightings_first: the oldest sightings go to the budget, nobody is dropped, a second prune takes no more
- budget_people_next: when the people alone are too many the least recently met go, never one who is kept
- budget_kept_alone: people who are kept over the whole budget all stay, the prune ends and says so once
- budget_nearby: the nearby inspects past their cap do not count against the sightings
- budget_count: what a rule turned off would lose counts the people the budget takes, and the people it leaves

### test_storeclean.lua (8)

- storeclean_mixed: capital nameplates go, the rest stays and the summary follows it
- storeclean_summary: an older first meeting and a later sighting elsewhere stand
- storeclean_people: one with nothing left goes, one known otherwise stays
- storeclean_store: the interned names and the roster stay right
- storeclean_client: the capitals are this client's
- storeclean_steps: a big store is walked a slice at a time, held by combat
- storeclean_purged_meanwhile: a purge between two slices leaves the new history alone
- storeclean_refused: not in combat, in test mode or with the addon off, and a stand-down drops it

### test_storesides.lua (5)

- storesides_run: whom only the other side's characters met goes, once, with their sightings
- storesides_kept: whom a rule of Never delete keeps stays
- storesides_alts: a second character's side finishes what the first could not tell
- storesides_both: the Horde character's people stay, and the Alliance ones it never met too
- storesides_wait: combat holds it, a side the client does not say starts nothing, what a unit showed outranks the race

### test_groups.lua (10)

- groups_open_close
- groups_places: an entry keeps the zone and the sub-zone, an old one still reads
- groups_count
- groups: a /reload inside the group continues the entry, a stale one closes where it was last seen
- groups: a pass before the client has loaded the roster closes nothing
- groups: a member still loading after a reload keeps their entry, never a second one
- groups: a loading member with no readable GUID holds every close until the next pass
- groups: a member's secret name is skipped, and a group-only person survives the prune
- groups: purge and forget drop the entries
- groups_events_wired: the roster, world and logout events, and a stood-down addon records nothing

### test_contacts.lua (15)

- contacts_whisper: both directions of a talk are one entry with a count, and no word of it is kept
- contacts_person: someone unknown is made with who they are, and it is no sighting
- contacts_prune: with In contact with you off, a contact lengthens nobody's stay
- contacts_skipped: secrets, a game master, Battle.net, yourself and a stood-down addon
- contacts_never_zone: nothing is kept in a zone never recorded, and a capital's choice leaves contacts alone
- contacts_invites: one sent once the client says so, one received with who sent it
- contacts_trade: a trade that opens, whoever asked
- contacts_duels: asked by the menu or a typed name, and received
- contacts_cap: the oldest entries go past the cap, and Purge keeps none
- contacts_typed_duel: a name typed after /duel finds the person and changes nothing of who they are
- contacts_noted_first: a contact dates someone who was only noted, so the prune does not take them for old
- contacts_overlay: test mode's sample takes none of what happens meanwhile
- contacts_other_character: what was said with an earlier one is not the new one's
- contacts_faction: nobody of the other faction is made known by a contact, but a member of the group is
- contacts_faction_name: a race whose token both sides share goes by its name

### test_ratings.lua (6)

- ratings_set: one to five whole stars, cleared with none, anything else refused
- ratings_kept: a rating survives Purge and the prune, a role tag alone does neither
- role_tags: once per role, never beside the same word, never again once removed
- stars_row: a click rates, a click on the last star clears, a hover previews
- compat_group: a role, a spec's role and the sort of instance, plain values only
- groups_synced: a full pass tells who is in the group, one still loading does not

### test_partyrun.lua (37)

- partyrun_not_you: the summary has no row for your own character, whom the history knows
- partyrun_complete: the client's word that the run is complete asks at once, and only once
- partyrun_left: out of the instance for a minute after a won boss asks; a lost one or a quick return does not
- partyrun_boss_kill: BOSS_KILL counts too, a secret answer does not, nor a boss out in the world
- partyrun_ghost: nothing is asked of the dead, and a long corpse run is no way out
- partyrun_group_ends: the player alone asks, once nobody is back a moment later
- partyrun_held: combat and test mode hold the ask, their end lets it through
- partyrun_next: another dungeon is a run of its own, the same one again only once a boss dies twice
- partyrun_unfinished: a dungeon left with no boss dead gives its name to the group, and the next takes it over
- partyrun_battleground: its end asks, or leaving it where the client says nothing; each match is its own
- partyrun_settings: the switches, the kinds, the least time together, read when it asks
- partyrun_reload: a reload keeps the start and the boss kill, and never asks again
- partyrun_reload_over: a group that ended meanwhile is asked about after a reload, never hours later
- partyrun_reload_held: an ask held by a fight outlives a reload in it
- partyrun_reload_waiting: a reload on the way out, or as the group ends, loses neither ask
- partyrun_overlay: the run is kept in the player's own root, never the sample's
- partyrun_roles: the assigned role, else the talents when they settle it, else nothing; tagged only when asked
- partyrun_unsettled: Feral, an even split and a hybrid's damage trees settle no role
- partyrun_forgotten: someone forgotten meanwhile is not listed, and a group of nobody is not asked about
- partyrun_stand_down: the addon off forgets the session, and what comes after is read afresh
- partyrun_events: every signal is a feature event, so a client that lacks one is tolerated
- partyrun_alt: another character has a run of its own, and neither ends nor goes on with the first one's
- partyrun_saved_bound: every character's old entry goes at a login, and so does one with no stamp
- partyrun_premade: a party goes on through a battleground, whoever loads in first, and each is asked about once
- partyrun_two_ends: a match and the party that end in one look are both asked about, in order
- partyrun_same_place: a loading screen from one copy of a dungeon into the next, never outside, is seen
- partyrun_solo_match: a battleground with no party of one's own is asked about, and leaves nothing behind
- partyrun_match_after_dungeon: the dungeon left for a battleground is asked about once, and is still the party's after it
- partyrun_repairs: the only complete, after a break for repairs, is no second run
- partyrun_turnover: whoever joined after the ask is asked about at the group's end, and nobody twice
- partyrun_joined_between: one who joined between two dungeons is asked about with the second, or as it begins when gone
- partyrun_held_joiners: those who joined while the ask waited are added to it, and a short group never takes its place
- partyrun_minute_alive: the minute outside starts again when the player is back to life, not when a fight ends
- partyrun_early_leaver: one who left during the visit that proves the reset is in the new run's list
- partyrun_sim_logout: a logout in a simulation leaves the real run stamped, so it is never asked about days later
- partyrun_former_member: a new group with someone who had left the old one is another run
- partyrun_logout_loading: a logout before the first roster pass does not make an old run new

### test_inspect.lua (29)

- inspect_forget_drops_asked: Forget and Purge drop an inspect asked for, at any stage, and a new request stores
- inspect_other_character: a sighting of another character of the same name takes the old one's inspect away
- inspect_queue_throttle
- inspect_skips_in_combat
- inspect_stores_on_person
- inspect: an auto request inside the TTL is fresh; a manual one inspects again
- inspect: the switches, non-players, the player and a stood-down addon
- inspect: a job whose unit cannot be inspected or left is dropped
- inspect: no reply frees the queue after the timeout
- inspect: someone else's inspect of a player in sight is read too
- inspect: a secret link or level is skipped, an empty read stores nothing
- inspect: Blizzard's inspect window holds the queue
- inspect: target and roster events request auto inspects, combat's end resumes
- inspect: a person met only by an inspect is kept by it through the prune
- inspect_events_wired: the events are registered, and a stood-down addon inspects nothing
- inspect_slots: every gear slot is an item, empty or pending; WoW Forever's ranged slot is one
- inspect_retry: a pending slot is read again until its link loads, and only then is the inspect released
- inspect_retry_bounded: the retries stop after about three seconds, and the partial read is tried again soon
- inspect_retry_leaves: a target who leaves during the retries keeps what was read
- inspect_retry_moved: the player is followed to another unit during the retries
- inspect_retry_standdown: a stood-down addon reads no more
- inspect_partial_keeps: a later partial read keeps a known link of the same item, and takes a changed one
- inspect_level_only: an item level with no item anywhere is gear not loaded, never a bare player
- inspect_link_whole: an item's enchant, gems and suffix stay in the stored link
- inspect_hidden_item: a slot whose id is a secret holds an item, so the known link stays
- inspect_retry_quiet: a retry that learns nothing stores nothing and tells nobody
- inspect_partial_kept_link: a read with a slot not loaded is incomplete, even when a kept link fills it
- inspect_extra_slots: the shirt and the tabard keep a known link and take one that loads on a retry
- inspect_partial_carries: an incomplete read keeps the level, spec and talents it has no answer for

### test_inspect_nearby.lua (17)

- inspect_figures: our own flight stores the trees and, once the honor update has come, the PvP figures
- inspect_figures: an honor update before INSPECT_READY counts, and one that never comes ends the hold
- inspect_figures: another inspect over ours, or a late update of an earlier one, never lands on the wrong player
- inspect_figures: two updates still owed are two not taken, one of them settled in an earlier flight
- inspect_figures: two inspects of another addon owe two updates, and an old one owes none
- inspect_figures: someone else's inspect gives its player's trees, never PvP figures
- inspect_figures: a read without them keeps the last, and a changed specialization drops the trees
- inspect_rating: an inspect brings the Mythic+ rating, from a unit no sighting asked
- nearby: a nameplate is inspected when nothing waits, marked, and once inside the delay
- nearby: ten seconds after any inspect, and behind everything queued
- nearby: gone players are dropped, far ones wait, and the note stays small
- nearby: never with a switch off, in combat, in an unrecorded zone, or for a creature
- nearby: a fight parks it, and its end takes it up again
- nearby: any other inspect clears the mark for good, also one that takes the flight over
- nearby: Blizzard's inspect window is never taken over, and a stood-down addon notes nobody
- nearby_cap: the prune keeps the newest inspects only the nearby pass made, and every person
- nearby_handler_o1: a nameplate costs the same in a city of ten as in a store of twenty thousand

### test_inspect_when.lua (22)

- when_missing: a member too far away is looked for again until read, and then nothing is left running
- when_spacing: the looks for a member who never comes near grow apart, one timer at a time, and end with the group
- when_off: no timer runs with the settings off, nor in combat, and combat's end takes it up again
- when_silent: a member whose inspect never answers is given up after a few tries
- when_partial: a member with an item that never loads is given up by the looks, though another stays out of reach
- when_statistics: a look asks for no statistics again of someone who did not answer
- when_forgotten: a forgotten member is not read again by itself while the group lasts, until asked for by hand
- when_off_queue: turning the automatic inspects off drops the members still waiting, not the one asked for by hand
- when_target: a target too far away is looked for again, for a while and never for ever
- when_swaps: changing targets does not put off the look for a missing member
- when_combat: the end of a fight asks for the target and for whoever of the group is missing
- when_ready: a ready check asks for the group, and never for a member inspected within the delay
- when_boss: a won boss or a finished run asks for the missing ones, once out of combat; a lost one does not
- when_level: a player whose level changed since their last inspect is not fresh any more
- when_trade: a trade and a duel request inspect that player
- when_wired: every trigger is registered, and a stood-down addon asks for nobody and keeps no timer
- when_raid_city: forty in a city are read one at a time, two seconds apart, the crowd not at all
- when_look_cost: a look at forty members who are still missing is far under a frame's work
- when_raid_statistics: a raid read before gets its statistics one by one, everyone once, a silent one too
- when_statistics_by_hand: the one asked for by hand is next, whatever a raid's pass puts behind
- when_by_hand: a request by hand is sent next, however many of a raid wait, and a full queue takes it
- when_lookups_city: with lookups only, the group is still read in a capital and a targeted stranger is not

### test_inspect_stats.lua (26)

- inspect_stats: asked for once the inspect is over, read when the client names the player, let go
- inspect_stats: an alchemist's First Aid is stored without the Alchemy the client adds to it
- inspect_stats: only the player asked for: another GUID's answer and a secret one are not read
- inspect_stats: the unit holds someone else by the time the answer is in: nothing lands on anyone
- inspect_stats: anyone else's comparison ends ours, is left alone, and ours gets another turn
- inspect_stats: our own calls are no takeover, through the hooks the client runs
- inspect_stats: the achievement window holds everything: no start, no read, no clear
- inspect_stats: out of combat alone, and after it the player's turn comes
- inspect_stats: one asked for by hand goes before those who wait, and no crowd pushes them out
- inspect_stats: no answer in time is given up, and the next player asked for
- inspect_stats: off with its switch, and not again inside the inspect's TTL
- inspect_stats: an inspect by hand reads them again however new they are, an automatic one does not
- inspect_stats: a target whose gear is fresh has them read when none are stored, without another inspect
- inspect_stats: someone read before the boss kills were gets another turn at once, and only one
- inspect_stats: neither the switches off nor combat ask for a fresh target's
- inspect_stats: a nearby player with fresh gear and none stored takes the nearby turn for them alone
- inspect_stats: the boss kills are asked for by id, on Retail listed once, a few a frame
- inspect_stats: the whole list is asked once each, no more than a step's worth a frame, in three frames at most
- inspect_stats: a takeover in the middle of the read stores none of it
- inspect_stats: Forget and Purge hold against an answer still on its way
- inspect_stats: secret answers are skipped one by one, and a client without the API is never asked
- inspect_stats: the stand-down lets the comparison go and forgets who waited
- inspect_stats_panel: Blizzard's comparison panel does not hear our answers, late ones neither
- inspect_stats_panel: it hears again once someone else compares, and at a stand-down
- inspect_stats_panel: one that loads while an answer is due is quiet too, one for a comparison is not
- inspect_stats_panel: one that did not listen is not made to

### test_self.lua (24)

- self_stored: your own character is stored as an inspected one, with no inspect sent
- self_skills_folded: a line under a folded header is asked for by itself, and only one learned for sure
- self_skills: a skill the statistics still have at its login figure shows as it is now
- self_first_aid: an alchemist's own First Aid is the skill, not the statistic with the Alchemy in it
- self_skills_none: a client with no skill list, or a broken one, keeps the statistics
- self_opened: the window's card reads you each time it opens, and not again as it is painted
- self_ranks: the talents one by one are read from your own build
- self_refresh: a burst of events is one read, and what changed is read again
- self_spacing: two reads are SPACING seconds apart, and a change during one brings another
- self_unspent: with every point taken back the old split goes
- self_reading: a read due or under way says so, and test mode's hold does not
- self_guild_late: a login that knows no guild yet is no one leaving it
- self_events: each key event asks, and a unit's only for you
- self_combat: a fight holds the read, and its end makes it
- self_test_mode: test mode's world is never taken for you, and the read comes after it
- self_pending: an item the client has not loaded is read again
- self_staged: talents placed and not applied yet are not your build
- self_sightings: one a day, and one for a new level or guild
- self_switches: no switch of the inspects or the targets rules it; a zone never recorded has no sighting
- self_who: your own /who row is not recorded
- self_forgotten: forgotten, you stay out until a Rescan; Purge only empties
- self_card: Rescan and Inspect need no target
- self_guilds: you are no recruit, and not one of the guild's people you met
- self_enabled: login reads you in the running addon, and a disabled one does not

### test_statistics.lua (34)

- statistics_parse: counts, with any language's separators
- statistics_parse: blanks and what is no count answer nothing
- statistics_parse: money in coins, atlases or letters is copper
- statistics_store: packed on the person by id, base 36, and read back
- statistics_store: a poorer read keeps what it has no answer for, an empty one stores nothing
- statistics_store: they go with the person: Forget, and Purge even where a note keeps someone
- statistics_store: nobody without an inspect gets any, so a read still waiting brings nobody back
- statistics_store: another character of the same name starts from nothing
- statistics_store: the prune keeps a recent person and drops them with a capped nearby inspect
- statistics_store: the size estimate counts them
- statistics_for: sections in order, pairs on one row, blanks left out
- statistics_summary: gold, quests and the two kill counts, and nothing the card says elsewhere
- statistics_professions: primary and secondary apart, the highest skill first
- statistics_first_aid: an alchemist's First Aid is without the Alchemy the client adds to it
- statistics_for: a pair with one side blank, and amounts under a gold
- statistics_for: boss kills by count, the boss and the place out of the client's title
- statistics_bosses: a section for each kind of place, a place's bosses together
- statistics_bosses: WoW Forever's dungeons by level, equal ones by name, Upper Blackrock Spire over Lower
- statistics_bosses: a stored figure that names no place and is on no list is no boss
- statistics_for: two statistics of one title are one boss, with the higher count
- statistics_pve: WoW Forever's four lines, the smallest first, a 0 shown, and the most killed in the tooltip
- statistics_pve: Retail's lines, the entered ones and this expansion's kills, each only with a figure
- statistics_pve: the tooltip names the five most killed
- statistics_for: nobody, nothing read, and nothing to show
- statistics_ids: each client's rows are whole, once each, and what a client lacks is not in it
- statistics_ids: WoW Forever's bosses are the fixed list, and Retail's the client's own
- statistics_pve_rev: kills never asked for are not drawn as 0
- statistics_ids: WoW Forever alone reads the new figures, each id once
- statistics_sheet: reputation, gear and collection, the factions of the player's own side
- statistics_sheet: nobody met and more at a standing than met are no share
- statistics_sheet: won and lost with their share and what else was counted
- statistics_sheet: never played is 0 won and 0 lost with no percentage, and never read is not 0
- statistics_cards: the new figures reach neither the cards' summary nor PvE
- statistics_for: someone known by the window's own figures alone still has the window

### test_talents.lua (11)

- talents_read: every rank is packed on the inspect, the layout kept once on its own grid
- talents_read: the next of the class costs only the layout's nodes, a new build all of them again
- talents_read: a frame's share at a time, and another's inspect in between ends it
- talents_read: the PvP figures that come in between two frames of the ranks are kept
- talents_read: someone forgotten while the ranks are read is not stored again
- talents_read: a secret or a missing piece keeps the split and no node
- talents_store: ranks outlive a read without them only while the split is the same
- talents_store: another loadout drops the ranks kept, and ranks nobody read again keep their own date
- talents_store: another character of the same name takes over nothing
- talents_for: the headline, the split and every talent of each tree
- talents_for: ranks a later layout does not hold are not known, never a talent at 0

### test_who.lua (22)

- query_parse_all_prefixes
- query_roundtrip
- planner_bisect_levels
- planner_cut_by_reply: a level range is cut where the reply's own levels divide most evenly
- planner_race_then_class: one level at the cap splits by race, then by class
- planner_unknown_race: a race this client's list lacks means class first, and is then asked for by its name
- planner_floor (Review Focus 4)
- planner_floor: a level-60 search at the cap for every class stops and says so
- runner_merge_dedupe
- runner_continue_waits_for_reply
- runner_reply_timeout (Review Focus 3)
- runner_gap: two /who go out five seconds apart, and never from a timer
- runner_gap_stock: the gap a player gets is five seconds
- runner_not_complete: a part with no answer is named, also after Stop, and a retry clears it
- query_part_words: neighbors are joined, a long list is cut, a list of searches names each
- runner_race_unlisted: a reply with a race the client's list lacks is not turned away for it
- runner_race_part: a reply of another race is not a race part's
- runner_restores_who_routing: a settled query puts SetWhoToUi back where Blizzard keeps it (BetterWho#1)
- runner_foreign_reply_not_merged: a reply that cannot be the query's is recorded, never merged (M3 review)
- runner_records_sightings
- runner_idle: IsIdle and SearchText answer as State does, a preview included
- runner: refuses an empty search

### test_searchwords.lua (15)

- words_round_trip: a search with words reads and writes back with the words, whatever their case
- words_fill: each word has the player's value of now, the level held between 1 and the cap
- words_no_value: a word with nothing to fill in, or one that is not known, says so and sends nothing
- words_typed: the box keeps the words, the /who has the values, and so has Recent
- words_typed_who: a typed /who fills them in too, and one that cannot is not handed to the game
- words_builder: the form holds the words, shows the values it sends and says why it cannot
- words_saved_row: a row shows the values of now, its Run off with the reason while there is none
- words_read_once: one paint of the page reads each of the player's values once, and the next one reads them again
- words_two_characters: a run is compared only with a run of the same filled-in search
- words_two_realms: the same text sent on another realm or side is another search too
- words_builder_levels: a level box takes a level from 1 up or a level word, and names anything else
- words_saved_before: a search saved before this compares with its last run as ever
- defaults_first_login: a new history has the five searches, once, and one deleted stays away
- defaults_upgrade: a list saved by the version before keeps its searches, order, names and ids
- defaults_run: the five send what they say, the guild's from the guild list, two of them for the guildless

### test_guildroster.lua (9)

- guildroster_compat: a member online is a /who row with no race, and a secret one is said to be unread
- guildroster_covers: only one's own guild by its exact name, with levels or a class besides
- guildroster_search: the list is asked for, shown when it comes, and each member online is a sighting
- guildroster_off: with the /who capture off the list is shown and nobody is recorded
- guildroster_lost: a list that does not come offers /who, sent by a click
- guildroster_secret: a list with a member that cannot be read is never called everyone
- guildroster_more: an update that says the client may ask again asks, and counts when no other follows
- guildroster_stop: Stop and Clear let go of the list
- guildroster_event: the update is one of the addon's feature events

### test_whohook.lua (9)

- whohook_replace_on: a typed /who runs Better Who's search, keeps Blizzard's list shut and its chat lines quiet
- whohook_replace_off_passthrough: with Replace /who output off, the typed /who goes to the game as typed, with no Blizzard Lua run under Better Who
- whohook: the typed /who is wrapped only once Replace /who output is on with the addon up
- whohook_whoframe_opens_alongside: the Who list opened by hand opens Better Who docked beside it
- whohook: an already open Better Who is left where it is
- whohook: the Who list loaded after login is hooked on its ADDON_LOADED
- whohook: Compat's /who seams answer nothing without Blizzard's side
- whohook: Compat takes a chat filter out by the client's call, its older one, or says it cannot
- whohook: on a client that cannot take the filter out it is added once, and passes every line while off

### test_hooks.lua (10)

- hooks_shiftclick_opens_popup: shift-clicking a player's name in chat opens the full card
- hooks_shiftclick_chat_reply_recorded: the game's /who reply printed in chat refreshes the clicked person (M3 review)
- hooks_open_ends_test_mode: a real player clicked in chat shows their own record, not "never seen"
- hooks_shiftclick_editbox_open_ignored: with the chat edit box open the click is Blizzard's alone
- hooks_menu_entry_added: the chat-name and unit-frame menus carry a Better Who entry
- hooks_menu_entry_own_frame: your own frame's menu opens your card and reads you again
- hooks_applicant_retail_only: a look-up button on each Group Finder applicant, on Retail only
- hooks_setting_off: each hook stays out of the way with its setting off, and all while stood down
- hooks: Popup absent, a hook opens the main window instead
- hooks: Compat's hook seams answer nothing without Blizzard's side

### test_api.lua (4)

- api_published: the global holds the versioned API and nothing else
- api_open_card: another addon opens a player's full card by the chat sender's name
- api_refuses_while_disabled: false while disabled or stood down, with nothing shown or printed
- api_bad_name_false: a name that names no player answers false and opens nothing

### test_slash.lua (10)

- slash: every entry is a positional triple
- slash: the reserved verbs are all present, `skin` directly after `config`
- slash: /bwho lock and /bwho unlock write `locked` through the seam and echo it
- slash: /bwho test flips test mode, and again turns it off
- slash: the stub's one library string is pinned to the live major
- slash: the stub's capture line comes out of the locale table
- slash: on a library-absent load, /bwho enable still lands through writeThrough
- slash_bw_claim_free: with /bw free, /bw, /bwho and /betterwho all reach the dispatcher
- slash_bw_claim_taken: with BigWigs holding /bw, /bw is left alone and /bwho is registered
- slash: the /bw check reads the client's hash cache and any alias case

### test_ui.lua (14)

- tip_hover: Attach shows the title and the text on hover, reads a function each time, and hides its own
- tip_placement: a chrome control's tooltip is asked above it, a body one's beside the window
- ui_button_tone: Continue and Stop are a see-through wash with a colored edge and a readable label, on every skin
- ui_button_icon: an icon button shows its icon, smaller than the button
- ui_button_mark: an arrow beside a button's words is a catalog icon in the label's own color, on every skin
- ui_button_primary: the next step wears the skin's own primary button
- ui_checkbox: a box and a label with no backdrop, painted by SetChecked and clicked anywhere
- ui_list_row: the picked row has a black ground and an accent outline, and a pooled row loses them
- ui_list_row_pixel: the picked row's four edges are one screen pixel at any scale, and follow a new scale
- ui_rule_scale: a new window scale sizes every section line again, with no repaint of its own
- ui_picktext: an empty pane's line is centered and muted
- ui_degraded: with no library the tooltip, the button, the checkbox and the line still work
- ui_icontext: game art in a line of text takes the library's crop, and is no text without the library
- tip_style_degraded: without the library the client's own tooltip has the same lines

### test_window.lua (22)

- window: Show builds a toplevel, clamped window in the layers table's strata, Escape-closable
- window: the layers table has the standard's keys, each with its one strata (frame-layering-§1)
- window: every strata and level is read from the layers table (frame-layering-§5)
- window: the title-bar marks are lock, minimize, settings, close, left to right (standalone-windows)
- window: the lock mark writes `locked` through the seam, and the lock holds the drag
- window: the lock mark shows the padlock of the lock's state, through the mark's SetArt
- window: a title-bar drag's end stores the drop point, and Reset position clears it
- window: a locked window does not start a drag
- window: test mode opens the window with the strip, and off takes both down
- window: combat ends test mode (preview-mode)
- window: test mode refuses to start in combat
- window: Master scale and opacity reach the window
- window: the sim strip docks under the title bar while a simulation is active, and hides after
- window: the fold collapses the body and a second toggle restores it
- window: the fold pins through NS.Compat.IsSecret, so a coordinate it rejects is never set
- window: it opens at 1200 x 660, cut to the screen at the window's scale, and the cut is never stored
- window: docked beside the Who list it opens no wider than the room right of it, and stores nothing
- window: with less room beside the Who list than its least width it opens at its own place, uncut
- window: folded while docked and closed, the next opening away from the list has its full width back
- window: a resize keeps the larger stored size of the axis it did not move
- window: it never gets smaller than 1200 x 660, and a smaller screen lowers the grip's bounds, never the stored size
- window: Reset position and a profile reset open at the new default size

### test_mainwindow.lua (21)

- mainwindow_tabs_order: the strip is Search, Guilds, History, Insights, left to right
- mainwindow_two_panes: the body splits into the list host on the left and the card host on the right
- mainwindow_open_tab_remembered: Open(tab) selects the tab, stores it and the next open keeps it
- mainwindow_tab_click: clicking a tab selects it
- mainwindow_lazy_build: a registered tab body is built once, on its first show, and refreshed on each paint
- mainwindow_showcard: ShowCard opens the window and hands the key to the card host
- mainwindow_card_placeholder: with no card picked the right pane says how to pick one
- mainwindow_tab_clears_card: picking a tab, another or the same, drops the card for the pick text
- mainwindow_pick: the empty right pane shows the tab's own pick text, centered
- mainwindow_detail_clear: leaving a tab drops what was selected in it, re-picking it does not
- mainwindow_detail_has: a detail with nothing to show leaves the right pane to the pick text
- mainwindow_wide: a wide tab has no right pane, and a card asked for from it opens on History
- splitpane_wide: the left pane spans the host while wide and stops at the right pane otherwise
- mainwindow_tab_strip: no line under the tabs, and each tab says what it is for
- mainwindow_card_follows_person_updated: the shown card repaints on its person's message only
- mainwindow_toggle: Toggle opens a closed window and closes an open one
- mainwindow_stood_down: Open and ShowCard refuse while the addon is stood down
- mainwindow_fold: the fold hides the tabs and the panes and the expand brings them back
- mainwindow_fold_opens: a card, and a search's tab, open a folded window; a plain open leaves it folded
- splitpane_widths: the card keeps its width, the list takes the rest, and a narrow window shrinks the card first
- mainwindow: the typed /who's window opens on the Search tab

### test_searchbuilder.lua (19)

- whoquery_words: a query reads in words, and terms that differ in one field read as one
- builder_fields: every field writes its part of the live line, and the levels go in order
- builder_opens_filled: from the Search tab's box, and Search sends from the press and closes
- builder_keys: Enter searches, Tab walks the boxes, Escape closes this window alone
- builder_over_modal: opening it closes a window over the cards, so Escape still closes it alone
- builder_my_level: five levels either side, within 1 and the cap
- builder_suggestions: guilds and zones the store knows, by start then by how many, and Enter picks without searching
- builder_tab_keeps_text: Tab leaves a part of a name as typed, and takes only a suggestion marked with the arrows
- builder_save: Save asks for the name in the same window, then keeps the search
- builder_edit: a saved search is edited in place; a new name alone keeps its last run
- builder_start: what it was handed goes before the saved search's own, and the first box takes the focus
- builder_test_mode: it closes when test mode comes or goes, and never writes to the other world's searches
- builder_edit_terms: a search of several terms is edited as text and loses none
- builder_closes: with a tab pick, the window's body hidden, and the stand-down; it never opens while off
- builder_tips: every control says what it does
- builder_title: the bare name, then what the window is for
- builder_layer: toplevel and clamped at the modal tier, a question asked before it kept over it, the close mark alone in the shared strip
- builder_deleted_under_it: the saved search it edits deleted meanwhile closes it; another one's deletion does not
- builder_pick_stays_shut: a picked suggestion's list does not open again until the player types

### test_searchstart.lua (23)

- start_page: the saved searches in words with what changed, and the recent ones
- start_page_run: a row's Run sends inside the click, and the results take the page's place
- start_page_back: Enter on an empty box or its clear mark goes back, never while a search runs
- search_box_follows: a search started from a row or the builder is the box's text, whatever it held
- start_page_test_mode: going back from the sample search leaves the runner's own alone
- start_page_in_flight: a saved search run over one in flight replaces it, and stamps only itself
- recent_searches: newest first, each text once, ten at most, only for a search that started
- box_after_test_mode: the sample search's text goes with the sample, and what the player typed stays
- start_page_one_build: both tables have the same columns, widths and buttons
- start_page_buttons: Edit and remove on a saved row, Save and remove on a recent one, Clear all asks
- recent_searches_found: a search leaves how many it found when it is done, and a plus when there were more
- search_clear: Clear stops the search, empties the box and shows the start page, from anywhere
- recent_searches_purged: Purge history empties the table on show; the saved searches stay
- recent_searches_test_mode: a search over the sample world is noted nowhere
- search_next_step: Search is primary while idle or with other text; Save needs something to save
- start_page_room: ten saved searches show whatever Recent holds, which keeps three rows; the saved give way first
- search_filters_go: another search, from any way in, starts with no filters, and Save keeps none
- search_box_typed_twice: the text run before another search is that search's no more
- search_box_sample: test mode's sample search leaves the box with it, a typed text stays
- search_over_sample: Search on the sample's own text, the box focused, leaves the text that ran
- search_draft_test_mode: text typed over a search in hand outlasts test mode, the sample's does not
- search_continue_test_mode: Search still continues a split search, and Save keeps its filters, after test mode
- start_page_drag: a drag lays the page out once a frame and reads the searches once, at its end

### test_searchtab.lua (23)

- searchtab_filters_local: the filters narrow the results without a new /who
- searchtab_sort: every column sorts both ways, ties by name, and Group by heads the groups
- searchtab_old_sort: a sort kept on a column that is gone opens by name, A to Z
- searchtab_countdown: Continue counts down each second, lights up at 0 and is what sends
- searchtab_countdown_held: a new search inside the gap waits on Continue
- searchtab_countdown_stops: Stop, Clear, a finished search, another tab and a shut window end it
- searchtab_countdown_disabled: turning the addon off ends the countdown and the wait for the guild list
- searchtab_standdown_missing: a search the addon's turning off cut short says what is missing
- searchtab_line_room: the line takes the hidden buttons' room, and its tooltip has it whole
- searchtab_try_again: an unanswered part says which, and the button says Try again
- searchtab_guild_list: the button offers /who when one's guild list did not come
- searchtab_progress_line: the line follows the runner, Continue comes with the reply, Stop ends it
- searchtab_press_while_waiting: Enter or Search on the running search's text does nothing until the reply
- searchtab_seen_info: Seen is the lifetime count or new, Info an eye, and both filter
- searchtab_name_width: Name is as wide as its names and no wider, the rest to Guild and Zone
- searchtab_picked: the picked row wears the black ground and outline
- searchtab: a row click shows that person's card
- searchtab_colors: a name wears its class's color, and every header says what its column is
- searchtab_filter_menu: guilds and zones open by letter once long, and a class wears its color
- searchtab_bar_room: the search box keeps its room at every window size, the buttons on a second row when they must
- searchtab: an empty box searches nothing and shows the start page
- searchtab_filters_test_mode: the real search's filters come back when test mode ends, never on another search
- searchtab_paint_state: one paint builds the runner's state once, on the start page and over results

### test_card.lua (46)

- card_hides_empty_sections: a section with no data is left out, the rest keep the spec's order
- card_raiderio_absent_hidden: Raider.IO shows only when the addon is loaded, on Retail
- card_new_to_you_tag: New to you marks a person with no history before today
- card_grouped_tag: Grouped N×, its tooltip with when and where last, from Better Who's own group record
- card_interactions_and_whereabouts: the interactions list groups and contacts, newest first; Whereabouts reads the history
- card_note_and_tags: the note saves on Enter, a tag adds with its tone and a click removes it
- card_actions: Whisper, Invite and Add friend use the chat name; Forget asks first
- card_chat_name_keeps_the_key_realm: a never-seen or note-only cross-realm person keeps the realm
- card_note_draft_follows_its_person: a focused draft stays with its own person, unsaved, never the next
- card_forget_with_a_focused_note: Forget never brings the person back through the note
- card_inspect_needs_a_unit: Inspect is offered only when the person is a unit the client can inspect
- card_rescan: Rescan inspects the person by hand, and says why when it cannot or must wait
- card_actions_wrap: buttons with no room left go on a second line, and the row grows by it
- card_age_text: ages read now, minutes, hours, days, months
- card_stats: seen, last seen, known for and item level, an unknown figure left out
- card_known_for: a first date that came from a contact says met, and no level of a later day
- card_gear_slots: every gear slot is drawn with its state, and the heading counts while some are pending
- card_gear_old_inspect: an inspect stored before the slot states draws its items and calls nothing empty
- card_header: the class mark, and no specialization in brackets when it is the class's name
- card_tags_row: a click on the player's own tag removes it, on the others nothing
- card_controls_tip: every control of the window card has a tooltip, and Whisper is its primary button
- card_goes: a detail or a wide tab in its place keeps the note draft, unsaved, and shuts an empty tag line
- card_gear_icon_crop: an item's icon is drawn past its bevel, a glyph whole
- card_forget_test_mode: the Forget question goes when test mode comes or goes, and its Yes never reaches the other world
- card_title: the name wears its title where it fits, the plain name where not, and the tooltip has all of it
- card_faction: the header's tooltip names the faction only when it is not the player's own
- card_talents: the split over a row a tree, each with its points and its share of them
- card_talents_copy: an inspect with only the loadout string still offers its copy where the game can import one
- card_pvp: the honor or the rank, the kills and the ratings there are
- card_older_figures: talents and PvP figures kept from an older inspect say when they were read
- card_mplus_rating: the client's own rating makes the M+ tag when Raider.IO has no score
- card_least_width: at the card's least width the talent rows, the header and the copy button stay inside
- card_interactions: three at most, the counts and See all; none says so with no button
- card_links: Whereabouts' See all needs a sighting, and no link has a line under it
- card_statistics: the summary lines between Talents and PvP, and nothing read hides the section
- card_pve: its own section between Statistics and PvP on both cards, gone with no figure
- card_professions: a row each over Statistics on both cards, the primary ones first, gone with none
- card_pvp_statistics: battlegrounds in PvP, and the honorable kills once, the inspect's first
- card_talents_reader: NS.Talents' split and trees come first, and give See talents
- card_header_top: the class mark's top is level with the top of the name's capitals
- card_header_stays: the colored band stands over the scrolling part, which starts under it
- card_pop_out: the header's button opens the popup for the same person
- card_stars: a click in the header rates at once and repaints, on the last star it clears
- card_stars_note: rating someone leaves the note being typed alone
- card_stars_height: the header holds the stars under the guild, or in its place with none, and never cuts the mark
- card_role_tag: an automatic tag says where it came from and that it stays off, a typed one keeps its words

### test_popup.lua (22)

- popup_unknown_player: a player never seen, with no /who result, still gets a popup that says so (RF1)
- popup_full_facts: a known player's popup shows the figures, the gear, the whereabouts and the note
- popup_height: the popup's height follows its content
- popup_updates_on_message: the shown popup repaints on its person's PERSON_UPDATED only
- popup_note: the note is typed in the popup, saved by Enter alone, and never painted over
- popup_forget: Forget with a draft in the popup's note never brings the person back
- popup_place: every card opens at the screen's center, wherever the last one was dragged
- popup_front: a card is brought in front of the windows of its layer each time it is asked for
- popup_inspects: opening it asks for an inspect of a unit the client can inspect, once per opening
- popup_open_in_main: Open in History shows the player in the main window and closes the card
- popup_more: More opens the window card's menu, and a stranger's has only what can be done to a name
- popup_kept: a lock by the stars says every reason, and Always keep in the menu puts it on and off
- popup_reused: one popup frame, the next Show takes it over
- popup_stood_down: Show refuses while the addon is stood down, and the stand-down closes it
- popup_reset_position: Master controls' Reset position puts an open popup back at the screen's center
- popup_live_display: Master scale and opacity reach an open popup at once, which stays where it was dropped
- popup_open_full: Open in History shows the card over a folded window and an open search builder
- popup_same_sections: both cards show the same sections, in the same order down each column
- popup_scrolls: a popup taller than the screen stops at it and scrolls, from the top for another person
- popup_header_stays: on a screen too small for the full card its band stands and the rest scrolls
- popup_stars: the popup's header rates too, a stranger and all, and both cards follow
- popup_guild: the guild's name in a card's header opens the window on that guild

### test_fullcard.lua (19)

- fullcard_two_columns: rows of two blocks, each row level at its top, the gear, the note and the buttons across
- fullcard_places: an inspected player's blocks keep their places, an empty one saying that it was not read
- fullcard_no_gear: an inspect that read no gear keeps the gear's place too
- fullcard_long_block: more than a block's place holds moves the next row down and overlaps nothing
- fullcard_not_inspected: every block in its place before an inspect; a stranger's card has the bar alone and stays narrow
- fullcard_no_whereabouts: someone never seen has the whereabouts' place too
- fullcard_widens_on_screen: one that grows wide at the screen's right edge is moved back onto it
- fullcard_stays_put: a wide card stays where it stands as the inspect and the statistics land
- fullcard_drag: one that widens while it is dragged is left under the cursor
- fullcard_history_pane: the card in the window stays one column
- fullcard_open_history: Open in History shows the player on the History tab from any tab
- profession_ranks: a skill's rank by its number, at and past every step, on WoW Forever alone
- profession_icons: every profession the client has draws the client's own icon
- profession_rows: icon, name, rank and skill on both cards, the learned ones alone
- bar_rows: capitals level with the icon's top, the bar 2 high and level with its foot, uncut
- bar_rows_pixels: a bar is a whole number of screen pixels at any scale, never none
- bar_rows_new_scale: a bar painted before its window took its scale is sized again as it is shown
- section_line: one screen pixel at any scale, on the pixel grid, in every section and after a new scale
- profession_none: with no profession learned both cards say so

### test_scanstate.lua (11)

- scan_never: someone never inspected has every part unread, someone with no record too
- scan_empty: one read in full with nothing in it misses nothing, and each part says that it is empty
- scan_gear: a slot not loaded or from before the states is missing, an empty one is not
- scan_unspent: no point spent is kept until a read finds one, a level is gained or another character has the name
- scan_statistics: one read fills three parts; a blank one the client answered is a read, a silent one is not
- scan_off: with the statistics off, or none in the game, their parts say so and are not missing
- scan_pvp: the kills a statistic knows are drawn while the inspect's own figures are still missing
- scan_bar: its words by reach and by what is being read
- scan_reads: InspectStats says why statistics are not read
- scan_inspected: an inspect of someone with no point spent stores the mark through the real read
- scan_inspected: from level 10 on, no point in any tree is no answer, and the known trees stay

### test_scanbar.lua (10)

- scanbar_reach: the button comes with the player in range and goes with them, and nothing is painted without a change
- scanbar_rescan: the button runs the card's Rescan, and the bar says scanning at once and what is missing after
- scanbar_timer: it runs only while a bar is on the screen, and the stand-down ends it
- scanbar_combat: a fight asks for no range and offers no button, and says when there is one again
- scanbar_otherside: no button and no promise for the other faction, in sight or on record
- scanbar_mouse: a player under the mouse alone is not in reach, for the button is somewhere else
- scanbar_own: your own card can always be scanned again, whatever the statistics setting
- scanbar_guest: someone shown and not kept has their bar while the card is open
- scanbar_window: the card in the window has the same bar and keeps up by itself
- scanbar_color: the words not read yet are in the skin's warning tone, the read ones muted

### test_modal.lua (18)

- modal_open_close: they open for one person, one at a time, over both cards
- modal_escape: Escape closes the window over the cards alone, and the next one what is under it
- modal_first_popup: a popup built while one is open closes it, so Escape never takes both
- modal_first_window: the main window built while one is open closes it, so Escape never takes both
- modal_owner: each goes with the card it was opened from, and stays when the other one closes
- modal_owner_fold: folding the window closes the one its card opened; its filters keep the owner, another card's link moves it
- modal_follows: a change to its person repaints it, nobody else's does, and a forgotten person closes it
- modal_stand_down: it comes down with the addon, and does not open while it is down
- interactions_rows: newest first with date, place and details, an older entry with a dash
- interactions_filter: each choice lists its own with its count, Seen is never under All, another person starts at All
- whereabouts_rows: every kept sighting newest first, its level where it changed, and since when
- talentwindow_grid: the trees side by side, each talent in its place with its rank and tooltip
- talentwindow_fit: Retail's wide trees keep a readable cell and every talent inside its tree
- talentwindow_no_layout: the split alone says the talents are read at the next inspect; nothing read, no window
- statswindow_sections: three columns of the sections there are, dungeon and raid bosses with their place and count
- statswindow_sheet: reputation and collection on the left, duels and battlegrounds in the middle, a bar for the share won
- statswindow_screen: a screen too narrow or too low for it draws it smaller, whole
- modal_live_display: Master scale and opacity reach the open window at once, which keeps its place

### test_personfacts.lua (19)

- facts_rank: the color is the share of the inspected players of the same level who are lower
- facts_rank: white with fewer than 20 of the level, and until the counts are there
- facts_counts: a hover never walks everyone; one who changes is counted again, one forgotten goes
- facts_order: the counts are right before anyone hears of a change, and a walk begun on it is finished
- facts_gaps: a stored inspect whose level is no number has no enchants checked, and no error
- facts_counts: another world's counts never answer, and their arrival is told
- facts_counts: stood down they are dropped, and nothing is walked
- facts_against: their item level against the one you wear, and nothing without either
- facts_gaps: empty slots, and items without an enchant in slots that can have one
- facts_gaps: a missing enchant counts at the level cap alone, by the level they had at the inspect
- facts_gaps: the hands go by what they hold
- facts_gaps: an inspect from before the slots were kept says nothing
- facts_left: the guild before the present one, and none for who never changed
- facts_former: another character of the name has only their own past
- facts_levels: the levels gained since you met, and over how long
- facts_history: known since, groups and whispers
- facts_here: the bosses of the place you are in they have killed, where the client is sure of them
- facts_places: every boss the client counts belongs to one place, and none to two
- facts_compat: the item's kind and your item level, plain or nothing

### test_cardfacts.lua (14)

- cardfacts_ilvl: the figure in its rank's color, and what it is against yours under it
- cardfacts_ilvl: lower than yours, the same, and nothing where yours is not known
- cardfacts_ilvl: white with few to compare with, which the tooltip says once they are counted
- cardfacts_gear: the heading counts the gaps, a red dashed edge and an orange dot mark them
- cardfacts_gear: nothing missing leaves the heading and the icons as they were
- cardfacts_gear: the item's tooltip says it is not enchanted, and the gear window has the same gaps
- cardfacts_guild: how many of its members you have met, beside its name
- cardfacts_left: the guild they left stands under the one they are in, once
- cardfacts_left: a card painted after it has the line's color back
- cardfacts_here: the bosses of the place you are in come first in PvE, only while you are in it
- cardfacts_history: your past with them in one line over the interactions
- cardfacts_history: someone met today has no line and no room for one
- cardfacts_repaint: an open card takes the counts as they arrive, and the place as you enter or leave it
- cardfacts_testmode: the sample people show each of it, and each of it missing

### test_gearwindow.lua (19)

- gearwindow_slots: every slot in the place the game's window gives it, with its item's name, slot and level
- gearwindow_header: who it is, as the card's header has them, and the figures with a tooltip each
- gearwindow_words: a slot's three lines stand apart, on the right as on the left
- gearwindow_enchant: the enchant by name, and Not enchanted where one is missing
- gearwindow_ranks: a slot's level in the color of its rank among that slot of the players inspected at the level
- gearwindow_ranks_late: items the client does not hold are asked for, and the colors come when they are there
- gearwindow_ranks_many: more items than one look asks for: the looks go on until each was, and the last ones count
- gearwindow_reused: a row's rank line is never the last person's, and a stand-down forgets a look under way
- gearwindow_shown_late: a client that draws nothing on a hidden frame gets the picture as the window shows
- gearwindow_own: someone who is not there: the player's own character in their items, and it says so
- gearwindow_near: while the client draws them the picture is them, and it follows the target
- gearwindow_kept: a picture of them outlives the window, where the client keeps it, and no other person gets it
- gearwindow_away: another race is drawn on the player's character, never by a bare race body
- gearwindow_view: the picture turns, moves and zooms by the mouse and by buttons, and goes back
- gearwindow_late: an item the client does not hold is asked for, and put on when it comes
- gearwindow_no_model: without a model the window has the level and the date, and says nothing of a picture
- gearwindow_link: See gear on both cards opens it for stored gear, in combat too, and it goes with its card
- gearwindow_worlds: test mode's sample wears it on the player's character, and a simulation never draws a stranger
- gearwindow_never_the_games: no file calls the game's inspect or talent window, or opens a panel of the game's

### test_everytip.lua (2)

- everytip: no figure, line, heading's note or age on the cards and in their windows is without a tooltip
- everytip: a line says its whole value, a figure its name, and neither shows color codes as words

### test_talentlink.lua (10)

- talentlink_text: with a build kept, See talents is the game's own link to it, on both cards
- talentlink_click: no code of the addon is on the link's click, and nothing is written on its frame
- talentlink_hover: the link lights up and says what it does, in place of the template's own tooltip
- talentlink_fallback: without a build the game would open, the words are the button to Better Who's own window
- talentlink_patched: a build saved before a patch changed its trees, or cut short, is not the game's to open
- talentlink_no_template: a client without the template keeps the button, and is asked once
- talentlink_older: a build older than the trees on the card is not the one opened
- talentlink_combat: a fight puts the button there and its end the link, on a card already open
- talentlink_keeps_open: the game's talent window opens beside our windows, and they are Escape's again once it closes
- talentlink_events: both edges of a fight are the addon's own events, let go at the stand-down

### test_unittip.lua (48)

- unittip_own: your own character's tooltip shows what is stored, and nothing about you and them
- unittip_known: every line in the mockup's order, under a spacer
- unittip_now: someone met just now has the lines there are, and no Last seen
- unittip_encounter: in a group, last seen is from before the group began; pruned sightings leave the line out
- unittip_inspect_new: a new player's gear shows as soon as it is read, whoever asked for it
- unittip_late: an inspect that lands while the tooltip is up adds its lines, without filling it again
- unittip_late: not in combat, not for another's tooltip or an item's, nor once the mouse has left
- unittip_refilled: a tooltip filled again has the block again, told by the client or not
- unittip_stand_together: no Last seen while they keep being seen, then the time before
- unittip_plate_reload: a nameplate up for long before a /reload is still the same encounter
- unittip_purged_name: after a purge the new bearer of a noted name has only what is theirs
- unittip_who_row: a /who row is no meeting, and does not start or stretch one
- unittip_plate: a nameplate that stays up is standing together, unhovered
- unittip_forgotten: forgetting someone forgets the encounter too
- unittip_name_taken: another character of the name never wears the earlier one's words
- unittip_name_back: a note or a tag speaks for the new one, the earlier one coming back is known at once
- unittip_switches: each line has its switch, and with nothing left there is no header
- unittip_nothing: every line of someone only just seen has nothing to show
- unittip_class: icon, class color and build on the left, the item level in its rank color on the right
- unittip_class: talents read a day or more before the gear say when, and a build alone stands
- unittip_bosses: the raids of every size in one line, and one a size for who wants them
- unittip_lines: each of the other lines, as the mockup has them
- unittip_icons: a profession's icon is cropped by the library's own markup, and is its name without the library
- unittip_guildmet: nothing about a guild they are the only one you met of
- unittip_here: the bosses of the place you are in, made again when you enter another
- unittip_order: the player's own order inside each section, the sections always General, PvE, PvP, Social
- unittip_shift: lines that wait for Shift are counted, and a press shows them
- unittip_late_section: a late line of another section brings its heading, one of the same section does not
- unittip_late_gap: a line that comes under the stars alone brings the header's gap with it
- unittip_header: the one header of our tooltip blocks opens it, the stars at its right, nothing made for it
- tiplines: every line has a section, and the catalog lists them General, PvE, PvP, Social
- unittip_labels: a label is the client's true gray, its value the skin's
- tiplines: the stored order and choices, laid over the catalog
- tiplines: a drag and a choice are one write each, and a line this client lacks keeps its neighbor
- unittip_note_cut: a long note is cut by letters, never inside one
- unittip_combat: combat shows it unless its switch is off
- unittip_who: secrets, creatures, the player and another character of the name get no block
- unittip_secret: an unreadable name and GUID is no block and no error, a name that may be read is enough
- unittip_name: someone known from /who alone is found by name
- unittip_kept: a repeat hover reads no history; a change, the settings and a minute make the lines again
- unittip_once: a second fill call without a clear adds nothing, and nothing is written
- unittip_modifier: the key it waits for, and a press or release fills the tooltip again
- unittip_hook: a post call where the client has them, else the script, never both, only GameTooltip
- unittip_no_library: without LibKa0s-TooltipBlock-1.0 there is no block and no error
- unittip_raiderio: Raider.IO's score on Retail, where that addon answers
- unittip_perf: the block's fill is noted while a capture is on
- unittip_sim: the group scenario ends on the tooltip of someone grouped with
- unittip_sim: the town's crowd ends on the tooltip of someone met and inspected just now

### test_partysummary.lua (27)

- summary_rows: the header's figures, and one row a member, unrated first and then by name
- summary_ordinals: the count of groups reads as English does
- summary_stars: a star rates at once and the row stays where it is
- summary_tags: a tag is added on the row and removed by its chip, a role's tag says where it is from
- summary_tags_cut: more tags than the line holds end in a chip that counts the rest
- summary_note: Enter saves it, leaving the box and closing the window do not, and the words wait
- summary_forty: a raid opens in four rows, scrolls, and no draft crosses to the next person
- summary_forgotten: someone forgotten drops out, the last one closes the window
- summary_card: a name opens the full card, above the summary
- summary_ask: the window by default, or a notice whose click opens it
- summary_verb: /bwho party opens the last one again, or says there is none
- summary_test_mode: test mode shows a sample group, and what is given there goes with it
- summary_place: the center until it is dragged, then the drop, until Reset position
- summary_live_display: Master scale and opacity reach an open summary and the notice at once
- summary_notice_place: the notice comes under the top of the screen until it is dragged, then where it was dropped
- summary_escape: Escape closes it, and a window over the cards takes its place there
- summary_stand_down: the addon off closes it and refuses another
- summary_scroll_one: a tag being typed survives a scroll by one row, down and up
- summary_forgotten_above: a tag being typed survives when someone listed above is forgotten
- summary_tag_close: Close, Escape and another summary add no half-typed tag, which waits for its person
- summary_tag_scrolled: a tag typed on a row scrolled away waits through a Close too
- summary_tag_world: a tag typed as test mode starts waits for the real person
- summary_ask_waits: an automatic summary waits until the open one is closed
- summary_ask_waits_world: one that waits is kept through test mode and dropped with nobody left
- summary_logout: nothing typed is stored by a logout or a /reload
- summary_modal_stays: the first automatic summary leaves a window over the cards open
- summary_notice_world: the notice goes when test mode or a simulation starts or stops

### test_drafts.lua (22)

- draft_note_summary: stored by Enter and Save alone, kept by person, taken back by Escape
- draft_note_popup: stored by Enter and Save alone, kept by person, taken back by Escape
- draft_note_card: stored by Enter and Save alone, kept by person, taken back by Escape
- draft_note_shared: a note begun in one place shows in every other, and is one note
- draft_note_refused: a note over a history that went is refused and stays unsaved
- draft_note_resort: the words stay with their person when the list is opened in another order
- draft_note_unreadable: a name that cannot be read keeps nothing and stores nothing
- draft_tag_summary: added by Enter and Save alone, kept with its tone, taken back by Escape
- draft_tag_new_summary: a tag just added is green for two seconds, that one alone
- draft_tag_card: added by Enter and Save alone, kept with its tone, taken back by Escape
- draft_tag_new_card: a tag just added is green for two seconds, that one alone
- draft_tag_cut: a new tag past the end of the row turns the chip that counts the rest green
- draft_tag_refused: a tag over a history that went is refused, its words and tone still there
- draft_tag_shared: a tag begun in the summary is there on the card, and is one tag
- draft_tag_shared_line: the line opens and shuts in both places at once
- draft_tag_shared_tone: a tone picked in one place is the tag's in the other
- draft_tag_shared_leave: one place that goes leaves an empty line open in the other
- draft_tag_new_twin: of two tags with the same words only the new one is green
- draft_tag_forget: Forget drops the words, and they never bring the person back
- draft_footer: it counts the people with something not saved, in view or not
- draft_footer_elsewhere: a note typed on the full card counts, and a refused save still does
- draft_bare: with no library a note is still stored by Enter alone and kept by person

### test_endtoend.lua (10)

- endtoend_nameplate: a nameplate alone puts the title and the guild rank on both cards
- endtoend_target: a target is inspected and both cards show the talents, and the PvP figures
- endtoend_faction: the other faction's player is not recorded, inspected by hand or not
- endtoend_faction_asked: no inspect is sent for the other faction, known from before or not
- endtoend_group: a group member's title, rank and rating come with the roster, the talents with their inspect
- endtoend_nearby: a player only ever seen on a nameplate gets a window card from the nearby pass
- endtoend_two_inspects: two inspects one after the other keep each player's figures their own
- endtoend_everywhere: one inspect reaches both cards, their windows and History's tooltip
- endtoend_contact: a whisper, a trade and a group reach the card and the Interactions window with their place
- endtoend_cleanup: History, Insights and the open cards follow the clean-up of capital nameplates

### test_lettermenu.lua (6)

- lettermenu_flat: up to 20 options stay plain rows, in case-insensitive order
- lettermenu_groups: neighbors share a group up to 12 names, a letter with more stays alone
- lettermenu_odd_first_letters: digits, symbols, accents and other alphabets are never lost
- lettermenu_marks_selection: the group on the way to the picked option is ticked, alone
- lettermenu_split: a letter that outruns the screen splits by its next letters
- lettermenu_split_deep: shared beginnings, one alphabet, thousands of names and twins all fit

### test_filterbar.lua (6)

- filterbar_letters: guild and zone open by letter once long; Any and No guild stay on top
- filterbar_class_colors: class rows, and Seen by rows where the character's class is known
- filterbar_in_force: a dimension or date in force is outlined in the accent, its value in class color
- filterbar_seen_info: fixed menus, whatever is stored; outlined in force and gone with Clear
- filterbar_tips: every control says what it does, a filter with its whole value as the title
- filterbar_rating: any, five stars, four to one and up, not rated; the words on the button

### test_history.lua (37)

- history_filter_each_dimension: every filter keeps players at their newest match, last seen first
- history_one_row_a_player: at the newest sighting that matches, under every grouping and a stepped walk
- history_seen_and_info: both filter and sort, and an old saved view opens without them
- history_rating: filters by that many stars or more, sorts the most first and the unrated last either way
- history_rating_cell: the stars in their own column at the least window size, none left on a pooled row
- history_insights_every_sighting: Insights still counts every sighting, its seen and info filters too
- history_group_headers: each grouping heads its groups with a summary, folded groups hide rows
- history_save_reset_clear: Loot History's semantics, only a saved view survives
- history_export_csv: Current view and All data, the History columns
- export marker: refreshing the strips never builds an export dialog nobody opened
- export marker: neither mode, no strip and today's height; the text never says it
- export marker: test mode, then a simulation, each with its own strip
- export marker: the rows are the ones the strip speaks of, though history is not on show
- export marker: the rows are the ones the strip speaks of, though insights is not on show
- export marker: a build that test mode or a simulation cuts across is refused, not mixed
- history: the level-up mark is read before the filters
- history: the sort turns round and keeps blanks last
- history_old_sort_opens: a saved view sorted by a column that is gone opens on the one that took it in
- history_columns: one time column, the sub-zone is in Zone, every head says what it is
- history_wide_columns: Source and Seen by join when there is room, and the tooltip says them either way
- history_column_layout: the columns fill any width with no gap larger than another
- history_info: an eye for an inspected player, what is known in the tooltip, and none left on a pooled row
- history_picked_row: the picked player's row is marked, a group head on the same pooled row is not
- history_widths: at the default window size nothing common is cut
- history_row_paint: names in class colors, the sub-zone muted, every cell in full in the tooltip
- history: the row menu opens the card, whispers, deletes a sighting and forgets
- history: the footer says shown of total, players, the database size and the retention
- history: a store change is read again on show, at most once every RELOAD_S
- history_reread_interval_scales: a slow read waits longer before the next stale re-read
- history: a large store is gathered a step at a time
- store: Walker steps through every sighting; DeleteSighting drops one
- history: NewOrder sorts a step at a time, in the order HV.Order promises
- history: NewItems groups a step at a time, the same items HV.Items answers
- store: StatsWalker sizes the store a step at a time, as Stats does
- history: a re-read lands in steps: no frame sorts, groups or sizes the whole store
- history: a sort or a fold re-orders in steps; the rows on show stay until it lands
- history: All data's export sorts a step at a time

### test_insights.lua (22)

- insights_tiles: sightings, players, guilds, new this week, inspected, grouped with, busiest hour, most seen
- insights_by_class_level_zone_guild_source: each section's rows, largest first
- insights_heatmap_buckets: weekday by hour, Monday first, and the shades
- insights_heatmap_colors_drawn: green for the least, red for the most, an empty hour neutral, a skin switch too
- insights_bar_colors: white labels; a level band and a source keep their color whatever their rank
- insights_level_slots: every band of the level cap has a palette place of its own
- insights_groups: the most grouped players and guilds, ten at most, following the filters
- insights_race_days_by: races, new players a day over two weeks, and sightings by your character
- insights_trees: what the inspected play, the most spent tree on WoW Forever and the spec on Retail
- insights_empty_sections: a section with no data keeps its heading over a muted line
- insights_wide: no right pane; tiles in one row, the heatmap across, the charts side by side
- insights_heatmap_on_screen: with every list full, the heatmap still fits the stock window unscrolled
- insights_heatmap_pin: the map's cells, legend, labels, cursor and colors, wide and narrow
- insights_captions_fit: a caption wider than its tile wraps, and the row of tiles grows for it
- insights_narrow: the tiles wrap to two rows and the charts stack
- insights_scroll_clamp: content that got shorter never leaves the scroll past its end
- insights_mostseen_card: the most seen tile says a click opens the card, on the History tab
- insights_follows_filter: every figure follows the tab's own filter bar
- insights: the tally runs a step at a time through the library's stepper and lands once
- insights_reread_interval_scales: a slow tally waits longer before the next stale re-read
- insights: the footer, the empty line and the export of the figures
- insights: a re-read sizes the store in steps, never in the frame the tally lands

### test_guilds.lua (25)

- guilds_list_counts: Seen, the level-cap count, Active 7 d and Last seen; No guild on top
- guilds_list_grouped_zone: how many members you grouped with and where they are most often seen; both sort
- guilds_list_live: a member is counted as they stand now, not as the tally found them
- guilds_columns: the Guild column stops at its maximum, and what is left is shared
- guilds_left_rule: last seen in the guild, later seen in another or in none
- recruit_filters: level, class, seen within and the search narrow the unguilded
- recruit_contacted_hidden: a contacted player hides until Contacted: Show
- recruit_whisper_prefills_never_sends: Whisper opens the chat box with the message; Invite when permitted
- guilds: the Compat seams open a whisper and type into the box, and invite through C_GuildInfo
- guilds: the tally walks the people a step at a time and lands once
- guilds_list_steps: the guild list is read a step at a time and lands G.List's rows
- guilds_recruits_steps: the recruiting view is read a step at a time and lands G.Recruits' rows (BetterWho#2)
- guilds_detail_steps: a guild's detail is read a step at a time and lands G.Detail's (BetterWho#2)
- guilds: the tab reads the recruiting view and the detail in steps, and lands them with a repaint (BetterWho#2)
- guilds_open: a guild opened from a card is scrolled to and marked in the list, whatever hides it there
- guilds: a busy store does not keep restarting the reads; the detail still lands (review of BetterWho#2)
- guilds: the tab lists the guilds, opens the recruiting view and runs /who all of from a click
- guilds: with no guild picked the right pane is the pick text alone, every heading and line hidden
- guilds: left on the recruiting view, the tab is come back to on the guild list
- guilds: while a picked guild is read, or with no one unguilded, the empty pane says so
- guilds: the class mix names each class with its count and share, on the bar and in words
- guilds: names wear their class color, in the recruits and in a guild's members
- guilds: the Class menu's rows wear their class color
- recruit_seen_lifetime: a recruit's Seen is the lifetime count their card shows, not the sightings kept
- guilds: every control says what it does, and a row what its cells hold

### test_reads.lua (34)

- reads: a large history is never read in the frame that asked, and the pane says it reads: history
- reads: a history that fits one step is read in the paint, in a fight too: history
- reads: opened in a fight a large history waits for its end, and says so: history
- reads: a fight that starts in the middle of a read holds it where it is: history
- reads: rows in hand stay through a fight, and the store's changes are read after it: history
- reads: a fight that ends with the tab off screen reads nothing until it is back: history
- reads: hidden with the whole interface in the middle of a read, it goes on when shown: history
- reads: test mode ended by a fight takes its sample rows with it: history
- reads: a large history is never read in the frame that asked, and the pane says it reads: insights
- reads: a history that fits one step is read in the paint, in a fight too: insights
- reads: opened in a fight a large history waits for its end, and says so: insights
- reads: a fight that starts in the middle of a read holds it where it is: insights
- reads: rows in hand stay through a fight, and the store's changes are read after it: insights
- reads: a fight that ends with the tab off screen reads nothing until it is back: insights
- reads: hidden with the whole interface in the middle of a read, it goes on when shown: insights
- reads: test mode ended by a fight takes its sample rows with it: insights
- reads: a large history is never read in the frame that asked, and the pane says it reads: guilds
- reads: a history that fits one step is read in the paint, in a fight too: guilds
- reads: opened in a fight a large history waits for its end, and says so: guilds
- reads: a fight that starts in the middle of a read holds it where it is: guilds
- reads: rows in hand stay through a fight, and the store's changes are read after it: guilds
- reads: a fight that ends with the tab off screen reads nothing until it is back: guilds
- reads: hidden with the whole interface in the middle of a read, it goes on when shown: guilds
- reads: test mode ended by a fight takes its sample rows with it: guilds
- reads: a small history too slow for one step still lands in a fight: history
- reads: a small history too slow for one step still lands in a fight: insights
- reads: a small history too slow for one step still lands in a fight: guilds
- reads: History sorts, groups and folds the rows in hand in a fight
- reads: a filter changed in a fight takes the other filter's rows down until it is read
- reads: a sighting deleted, and a player forgotten, go from the rows in a fight
- reads: the Guilds tab in a fight sorts its list, opens a small guild and lets a contacted recruit go
- reads: Current view exports the filters on show while their rows wait for the fight's end
- reads: cards, the popup, tooltips and the exports work through a fight
- reads: without the library's stepper a read runs at once

### test_saved.lua (14)

- saved_crud: make, list, edit, rename, the options and delete; bad input refused
- saved_delta: new names, names not online now and level-ups since the last run
- saved_login_reminder_never_runs: the login line's link runs it on a click, never by itself
- saved_multiterm_merge: each term run in turn, one click each, merged by person
- saved_delta_cap: a delta keeps its first 50 people per list and says how many there were
- saved_detail: a saved search in the right pane says what changed, and its buttons act
- saved_delete_test_mode: the delete question goes when test mode comes or goes, and its Yes never reaches the other world
- saved_detail_room: the new names take what the pane leaves them, the options always inside it
- saved_delta_filtered_out: a person still in the reply but outside the saved filters is not 'not online now'; a level-up out of the band is a level-up
- saved_floor_hit_partial: a run that hit the planner's floor is stamped partial and never compared
- saved_run_root_crossing: a run started over test mode's sample root never stamps a real search
- saved_run_spans_test_mode: a run that ends after test mode came and went is stamped
- saved_run_replaced: a search started over a saved one's run never stamps it
- saved_pin_menu_open: a pinned row's /who goes out with the menu still open, and the menu closes after

### test_tips.lua (14)

- tips: a bare control is named by where the code keeps it
- tips_every_control: in every view, whatever a player can click, type in, tick or drag has a tooltip
- tips_facts: in every view, no tooltip has a fact without its bullet, or facts run together in one line
- tips_exemptions: every exemption is still met by something on show
- tips_disabled_say_why: a disabled button says what it is waiting for
- tips_grip_and_strips: the corner says resize, and each strip what its right-click does
- tips_menu_rows: a grayed-out menu row says why
- tips_can_fail: a bare button, box, clickable frame or silenced tooltip is caught by name
- tips_column_heads: every tab's column heads open their tooltip beside the window, as its rows do
- tips_style: a fact is a bullet with a gold label, a point is under it, a hint is last, apart and muted
- tips_style: a row has a name with a place in another color, and its figure in gold on the right
- tips_style: a sentence alone stays a sentence, and an empty list shows nothing
- tips_style: a long value goes on under its own words, not under the bullet
- tips_style: the colors are the skin's at the hover, and a name's its class's

### test_tips_data.lua (10)

- tips_menus: every menu row a click acts on says what it does
- tips_search_data: a result says all its row shows, and so do the bar, a group's heading and the footer
- tips_start_data: the saved and recent searches say all their rows show, and what the counts count
- tips_saved_data: a saved search's name, what it finds and its new players say what they are
- tips_history_data: a sighting says every cell of its row, whatever the list has room for
- tips_guilds_data: a guild, a recruit and a member say every cell, and the detail what its lines are
- tips_insights_data: each tile says what it counts, and so do the map's hours, days and colors
- tips_windows_data: the windows over the cards say what their columns and counts are
- tips_party_data: the party summary's figures and its people's lines say what they are
- tips_hover_text: a hover over words lets a click through and says nothing over none

### test_compat.lua (14)

- compat: the client key matches the kit profile this run loads
- compat: every world read answers a plain value, and the API's absence answers no
- compat: a secret unit name is never answered
- compat: the simulator wraps every member that is not a fact of the install (Sim-1.0 H2)
- compat: InstanceInfo names the instance only inside one, and skips a secret
- compat: a unit whose name the client has not loaded (Unknown) is no player yet
- compat_classes_per_client: each client splits by its own classes, never a filtered Retail list
- compat_classes_per_client: races follow the client and the player's faction, neutral ones in both
- compat_secret_skip: a secret /who field is dropped, a secret name drops the whole row
- compat: a /who row's gender reads in UnitSex's numbering, as a unit's sex does (BW-VFY-M2)
- compat_secret_skip: IsSecret is the client's guard, and the seams degrade without their APIs
- compat: the inspect reads skip secrets, zeros and absent APIs; talents are Retail's alone
- compat: the worn item's id tells a hidden one from none, and the item load request is guarded
- compat: a PvP rank's own title by side and sex, and the player's side

### test_compat_inspect.lua (16)

- compat_title: the name's place in UnitPVPName's answer is a %s, wherever it stands
- compat_title: on WoW Forever the answer may hold only the first name
- compat_title: a secret answer, a missing API and no unit are unknown
- compat_unit_player: the title, the rank and the faction come with the unit; a rank never without its guild
- compat_mplus: Retail's season rating; 0, a secret and a raise are unknown, and WoW Forever is never asked
- compat_trees: each client's trees in order with the points spent
- compat_trees: WoW Forever leaves an empty tree out of its answer, which is 0 points
- compat_trees: one unreadable tree is no split at all, and a sealed table is never indexed
- compat_pvp: the honor level and kills on both clients, the ratings on Retail, a zero rating left out
- compat_inspect_window: Blizzard's talent window over an inspected player counts as inspecting
- capture_unit_facts: every unit source stores the title, the rank and the faction; the rating not from a nameplate
- store_unit_facts: a deduped sighting refreshes them, nil never clears, false clears a title
- store_guild_rank: another guild, or none, takes the old rank with it
- store_quiet_dedupe: PERSON_UPDATED goes out for a deduped sighting only when something changed
- store_titled: a stored pattern is filled in by hand, and a damaged one is no title
- store_old_person: a person and an inspect from before these fields still read and take new ones

### test_sim.lua (29)

- sim: the instance is the library's, its verb /bwho sim
- sim: Sim mode reads the panel and ToggleSim opens and closes it
- sim: each refusal answers its own line, and none answers nil
- sim: the sample people are the library's, per client
- sim: the stand-down stops a session and closes the panel
- testsim_scenarios: who, guild, world, group, party and scan are listed, each with a timeline
- testsim_guarded: nothing outward reaches the client while a session runs
- testsim_who: a split search with scripted replies runs through the real runner into a scratch copy
- testsim_guild: one's own guild comes from the list, another guild loses a reply and is said not complete
- testsim_world: a nameplate burst, the cooldown, a level-up, a change of guild, a duel and an invite
- testsim_group: a dungeon run opens entries, names the dungeon, records an invite, a talk, a trade and gear
- testsim_party: a dungeon run ends in the party summary, through the real engine
- testsim_party_waits: a real group's summary held as a session starts is shown once it stops
- testsim_inspect: the tank's inspect brings talents, PvP figures and statistics through the real reads
- testsim_first_aid: the simulated client adds the Alchemy to First Aid, as WoW Forever does
- testsim_scan: a card says not scanned yet, then what is missing, then nothing, and a new character's says it is empty
- testsim_start_zone: a session starts outside the capitals, so a target and a group are recorded as their steps say
- testsim_scan_namesake: another character of a name you know has nothing of the first one's on their card
- testsim_scan_otherside: a player of the other faction is left out, and their card's bar says why, whatever is targeted for real
- testsim_tooltip: the lines of an inspected player can be seen in the dungeon run, and Shift fills the sample again
- testsim_talent_source: a tree is its own group on WoW Forever, its own currency or hero tree on Retail
- testsim_saved_untouched: BetterWhoDB is byte-identical across a whole session of each scenario (H4)
- testsim_purge_refused: Purge history refuses while a session runs
- testsim_unwrapped: every Compat member is behind the seam after the whole addon loads (H2)
- testsim_draft: a note being typed as a session starts or stops never crosses into the other history
- testsim_window: the open Search tab changes world with the session, and nothing picked crosses over
- testsim_sim_strip: the popup and the windows over the cards say sim mode while a session runs
- testsim_lookup_key: Look up your target ends the simulation before it reads the target
- testsim_forgotten: a simulated player forgotten while the popup shows them is not made real by a later note

### test_testdata.lua (40)

- testsim_sample_world: test mode shows sample people, sightings, groups, gear, guilds and saved searches
- testsim_real_untouched: the real history comes back unchanged when test mode ends
- testsim_capture_live: a sighting captured while test mode is on lands in the real history
- testsim_combat_ends: combat ends test mode and takes the sample world away
- testsim_purge_refused: Purge history refuses in test mode and empties nothing
- testsim_no_invented_id: every sample item link names one of the real items
- testsim_talents: every rank is one of the client's own nodes, spends the split and leaves no real layout
- testsim_talents: the layouts are made once a session, and test mode's second start draws the same
- testsim_statistics: the client's own ids, a page of boss kills, and none for the plain one
- testsim_statistics: the window's own sections, with a battleground never played and figures never read among them
- testsim_statistics: a card's sections from them, one of a read before the gear, and a card without PvE
- testsim_fullcard: the sample world shows a block with its figures, one nobody read, one never inspected and one read and empty
- testsim_statistics: every kind of boss there is, in the client's own ids
- testsim_interactions: one person's groups and contacts fill more than the window, every kind and direction among them
- testsim_met_by_whisper: one sample person is known by a whisper alone, in the sample search's list
- testsim_seen_by: "seen by" names the library's sample you, never the real character
- testsim_refuse_during_sim: test mode refuses to start while a simulation runs
- testsim_no_sample_literals: no Sample or Mock person literal lives in the shipped code
- testsim_actions_refused: the card's and the recruiting view's actions refuse on a sample person
- testsim_capture_fields_true: a sighting captured in test mode reads back its own zone, guild and seen-by
- testsim_seers_class: test mode's "seen by" characters carry a class, and the real store gets none of them
- testsim_gear_slots: a sample person's gear says which slots are empty, one is still loading, one is old
- testsim_shown: sample people wear titles and ranks, with talents, PvP figures and a rating for this client, and one has none of it
- testsim_full_menus: enough guilds and zones that their menus open by letter, and names as long as they get
- testsim_heatmap: the sample week has quiet and busy hours, every sighting in the past
- testsim_long_ago: some sample players were last seen more than 30 days ago, inside the days a sighting is kept
- testsim_not_complete: the sample search shows a part that got no answer
- testsim_stranger: the sample search's last person has no history, and is still a sample
- testsim_searches: a saved search with new names, and recent ones of several kinds
- testsim_draft_switch: a note being typed on a sample player goes with the sample
- testsim_draft_combat: a note being typed on a sample player goes with the sample
- testsim_draft_standDown: a note being typed on a sample player goes with the sample
- testsim_draft_kept: a real player's note being typed waits under the sample world, unsaved
- testsim_popup_strip: the popup says test mode under its title bar, makes room for it, and ends the mode
- testsim_modal_strip: the windows over the cards say test mode, a strip taller, and nothing after it
- testdata_crowd: the crowd is the library's, drawn once, and each caller owns its copy
- testsim_ratings: sample people show every state of the stars, and a group wears its automatic role tags
- testsim_party_full: the sample party summary lists more people than it shows, and one with more tags than a line holds
- testsim_words: the sample tags have every tone, and one note is longer than its box
- testsim_kept: a sample person is marked Always keep and has more reasons than one, and one is not kept

### test_launcher.lua (4)

- launcher: the object is the brand, the 128 px logo, registered once OnEnable runs
- launcher: left-click opens the settings panel through the same opener as /bwho config
- launcher: the menu is Enabled, Locked, Test mode, Sim mode, Show window in that order (launcher-§2)
- launcher: each entry runs the verb's own handler and reads its state

### test_keybinds.lua (5)

- keybinds: Bindings.xml is two CLICK lines in this addon's category, no header, no default
- keybinds: the bound button is plain and runs the window's one toggle handler
- keybinds: a press while stood down refuses on the toggle verb's line
- keybinds: the General page ends with the Keybindings tab over NS.BINDINGS (options-ui-§20)
- keybinds: Look up your target opens the target's card and inspects them, as the unit menu's entry does

### test_skinsetup.lua (6)

- skin: this addon is a registered owner wearing its stored choice
- skin: writing the skin row applies it through the owner
- skin: the picker's preview is the test mode (skinning-§10)
- skin: /bwho skin opens the library's picker
- skin: Ignore settings panel defaults to on, Ignore fonts to off (skinning-§3)
- skin: every figure box has the one look (skinning-§12)

### test_perf.lua (2)

- perf: the perf window's title is the short brand
- perf: windowRender is noted while a capture is on, and nothing is noted while off

### test_surface_parity.lua (10)

- parity: the Core stub publishes every NS member core/CoreSetup.lua publishes live
- parity: the DebugLog stub carries the whole live surface
- parity: the Options stub carries every helper the degraded build can reach
- parity: the Slash stub carries every dispatcher member the addon calls
- parity: the Launcher stub carries the whole live surface
- parity: the Lifecycle stub carries the whole live surface
- parity: the Bus stub carries the library's whole surface
- parity: the Schema stub carries the library's lib-level surface, and its instance a live one's
- parity: the Perf and Widgets stubs carry every member the addon reaches
- parity: the degraded load completes: options, slash, launcher and the window answer

### test_vendor_sync.lua (3)

- libs/LibKa0s is the LibKa0s release CLAUDE.md says this addon bundles
- tests/_kit is the test kit that shipped with that release
- the automated-test runner is recorded executable (100755)

### test_debugtrace.lua (41)

- debugtrace_who_search: a search over the cap says what it sent, what came, the split and how it ended
- debugtrace_who_refused: each search that does not start says why
- debugtrace_who_wait: the gap, a lost reply, a late one and one that is someone else's
- debugtrace_who_builds_nothing: a lost and a foreign reply write no query out again while logging is off
- debugtrace_who_guild: one's own guild says that the list was asked for and how it ended
- debugtrace_seen_target: a target is named, recorded or not and why, and the same one again is silent
- debugtrace_seen_crowd: nameplates and /who rows say each reason once, a group one line a pass
- debugtrace_seen_self: your own row in a /who answer is left out as your own character, said once
- debugtrace_prune: a prune says once what it removed and what is left, and an idle one repeats nothing
- debugtrace_prune_room: a prune says how many went for want of room, by a cap and by the file's budget
- debugtrace_size: the report says how many people there are and how full the last prune found the file
- debugtrace_deleted: a sighting, a player and the history each say that they went, and a refusal why it did not
- debugtrace_views: the window, a tab, a card and a window over it each say that they opened
- debugtrace_down: what is asked for while the addon is off says why nothing came
- debugtrace_reads: each tab says what its read found, once for its filters, and a timed re-read adds nothing
- debugtrace_fight: both edges of a fight say whether the reads wait, and a read held says so once
- debugtrace_inspect: a request, its send and the end of its read are one line each
- debugtrace_inspect_talents: the line of a read says whether the talents and the PvP figures came
- debugtrace_inspect_refused: what was not asked for, or waits, says why
- debugtrace_statistics: statistics that do not come say why
- debugtrace_self_costs: a read of your own character counts no slots for a line that is not written
- debugtrace_self_quiet: reads of your own character that find the same are one line
- debugtrace_self_skills: a read of your own character says what the skill list gave, and counts nothing unasked
- debugtrace_self_held: a read of your own character that waits, is refused or keeps no sighting says why
- debugtrace_party: a run, its bosses and its summary say what happened, and why none came
- debugtrace_party_waits: a summary that waits says for what, once, and one with nothing to show why
- debugtrace_contacts: a contact is kept, or says why not, and never quotes a word of it
- debugtrace_slash_who: a typed /who says whether it was taken over, and why not
- debugtrace_who_list: Blizzard's list held off its event and let go are one line each
- debugtrace_ways_in: a look-up, a shift-click and a card's button say what came of them
- debugtrace_unsaved: a note or a tag refused over another history says so, and the report counts what is not saved
- debugtrace_api: a card another addon asks for and does not get says why, without the name
- debugtrace_export: an export that test mode or a simulation cuts across says that it was refused
- debugtrace_settings: a list that is set is written out, not as a table's address
- debugtrace_words: stars, tags, notes and the mark say what was done, never the player's own words
- debugtrace_saved: a saved search made, changed, run and deleted, and a run not compared says why
- debugtrace_tooltip: a block that is not drawn says why, once for all the hovers
- debugtrace_costs: no debug call builds a text on its way to a console that is off
- debugtrace_report: the report says where a search, the /who hook, the reads and the tooltip stand
- debugtrace_sample: the sample world is one line, not one for each thing it is made of
- debugtrace_secret: a name the game hides is no error and is in no line, with logging on

### test_disabled.lua (28)

- disabled 1: the enabled addon registers something to stand down from
- disabled 2-3: writing `enabled` through the seam leaves NOTHING registered
- disabled 4: no timer is left armed
- disabled 4b: a raising stand-down step still leaves nothing registered or armed
- disabled 5: every frame that was on screen is hidden, and Show refuses
- disabled 6: firing every baseline event writes nothing, says nothing, shows nothing
- disabled 7: every live verb answers, and each feature verb refuses on one line
- disabled 7b: under the perf hold alone every feature verb refuses on the capture line and writes nothing
- disabled 8: the launcher's clicks and the key bindings while disabled
- disabled 9: re-enabling restores the registration set from current state
- disabled 10: releasing ONE hold does not resurrect an addon the other holds down
- disabled 4c: no re-read or layout the addon timed itself is left armed: search
- disabled 4c: no re-read or layout the addon timed itself is left armed: history
- disabled 4c: no re-read or layout the addon timed itself is left armed: insights
- disabled 4c: no re-read or layout the addon timed itself is left armed: guilds
- disabled 4d: the Insights figures' last two frames are not left armed
- disabled 4e: turned off at any frame of a read, nothing is left armed: the history
- disabled 4e: turned off at any frame of a read, nothing is left armed: a sort of it
- disabled 4e: turned off at any frame of a read, nothing is left armed: a fold of it
- disabled 4e: turned off at any frame of a read, nothing is left armed: the figures
- disabled 4e: turned off at any frame of a read, nothing is left armed: the guilds
- disabled 4e: turned off at any frame of a read, nothing is left armed: a guild's detail
- disabled 4f: a read that waits out a fight does not wake once the addon is off
- disabled 5b: every window the addon owns comes down, and none opens while disabled
- disabled 6b: the hooks that cannot be removed write, print, show and time nothing
- disabled 6c: the stand-up catches up with what the hooks skipped
- disabled 6d: the chat filter comes out with the addon and goes back in once
- disabled 7c: each live verb gives its normal output while disabled

### test_diagnostics.lua (5)

- diagnostics: the console's title is the short brand, the report's markers the full one
- diagnostics: the report carries this addon's sections and raises in none
- diagnostics: stood down, the state section says so and reads nothing else
- diagnostics: the integrations section names the client, the /bw claim, the sim, the launcher and the hooks
- diagnostics: the history's build at load has its line, its time and memory (performance-§14)

### test_docs.lua (5)

- docs_message_bus: every NS.MSG constant and its wire name is in docs/message-bus.md
- docs_map: every docs/ page is in the Documentation map and every row names a file that exists
- docs_hub_spill: no ARCHITECTURE.md content section passes the spill threshold (~60 lines)
- docs_smoke: every check has Do, Expect and Result, and the index counts each theme
- docs_readme: canonical section order, no placeholder or numbered list, tests badge equals the inventory

### test_diagnostics_contract.lua (9)

- diagnostics contract: both forms run the report
- diagnostics contract: the debug word is matched in any case
- diagnostics contract: both markers carry the brand and the end counts the report
- diagnostics contract: the report appends after what the console already holds
- diagnostics contract: the report lands with logging off and turns it on for the session
- diagnostics contract: an addon that opts out lands the report and leaves logging off (skipped: this addon keeps the default (Kit.diagnostics.enablesLogging is not false), so its report turns logging on; the case above holds it)
- diagnostics contract: with logging already on, the report writes no second enable line
- diagnostics contract: both forms run while the addon is disabled
- diagnostics contract: no other name runs the report

### test_eol.lua (2)

- eol: every tracked file carries the terminator .gitattributes declares for it
- eol: .gitattributes is line-endings-§5's canonical body for this repo kind

### test_prose.lua (16)

- prose: no authored file carries a British spelling from localization-§5's published list
- prose: the gate carries localization-§5's two lists whole, and nothing of its own
- prose self-test: the carve-out suppresses the named generated folder, and only it
- prose self-test: a path the carve-out does not name is not covered by one that looks like it
- prose self-test: a carve-out that is not a set of path strings is a failure, not a silence
- prose self-test: a TOC's file lines are read as paths, and its directives and comments are not
- prose self-test: a .pkgmeta's ignore block is read, and the keys around it are not
- prose self-test: an ignore entry covers a path exactly, by folder, and by wildcard
- prose self-test: the carve-out admits a generated dump and refuses a file the TOC loads
- prose self-test: a waiver-file exclusion meets the same two refusals as the carve-out
- prose self-test: each list is refused on the matching rule its own scan uses
- prose self-test: the scan and the refusals read the added exclusions through one reader
- prose self-test: a narrowing is refused by what it suppresses, not by how it is written
- prose self-test: the disclosure names what each entry suppressed, and says when it is bounded
- prose self-test: the seed-research, test-sim and settings-rework bundles are skipped, docs/testing.md is not
- prose self-test: a malformed waived is a failure, not a silence

### test_layout_cap.lua (13)

- layoutcap: every authored file over the 1500-line cap is named in the census
- layoutcap: no census row outlives the breach it records
- layoutcap: every over-cap census row carries one of layout-§1's three terminal states
- layoutcap: the census and the exempt set agree about which paths were exempted
- layoutcap: an empty census is written as a result rather than left standing empty
- layoutcap self-test: the parser reads the census nested under the register, and stops there
- layoutcap self-test: a census outside its register, or at the wrong level, is not read
- layoutcap self-test: an over-cap file missing from the census is reported, and an exempt one is not
- layoutcap self-test: a census row that outlives its breach is reported
- layoutcap self-test: an over-cap row that names no terminal state is reported
- layoutcap self-test: the census and the exempt set are held to naming the same paths
- layoutcap self-test: a census that states nothing is told apart from one that states none
- layoutcap self-test: the exempt set takes folders as well as paths

### test_lizard_sighted.lua (9)

- lizard sighted: every hazard lizard loses a function over is neutralized
- lizard sighted: fields, strings, comments and look-alike names come through unchanged
- lizard sighted: a method definition is rewritten to its dot form with self
- lizard sighted: no line is added or removed, CRLF included
- lizard sighted: a multi-line loop header keeps its line count
- lizard sighted: countFunctions counts the keyword, not strings, comments or longer names
- lizard sighted: listedCounts reads the per-file table, once per file
- lizard sighted: parity names every file whose counts differ, and only those
- lizard sighted: lizard lists every function of a hazard fixture once it is sanitized

### test_skin_values.lua (3)

- skin values: every host row carries its file, substring, why and a cause id or kit row category
- skin values: no typed value outside the kit's categories and the host's rows
- skin values: the check is falsifiable, a planted value of each shape is reported

### test_skin_switch.lua (30)

- skin switch: the check is falsifiable, a surface that redraws a literal is reported
- skin switch: the check is falsifiable, a bar whose texture never moves is reported
- skin switch: the Better Who window changes
- skin switch: the Better Who window changes with the Scope ignored
- skin switch: the Better Who window in test mode changes
- skin switch: the Better Who window in test mode changes with the Scope ignored
- skin switch: the Better Who window with a person's card changes
- skin switch: the Better Who window with a person's card changes with the Scope ignored
- skin switch: the full card changes
- skin switch: the full card changes with the Scope ignored
- skin switch: the interactions window changes
- skin switch: the interactions window changes with the Scope ignored
- skin switch: the whereabouts window changes
- skin switch: the whereabouts window changes with the Scope ignored
- skin switch: the gear window changes
- skin switch: the gear window changes with the Scope ignored
- skin switch: the talents window changes
- skin switch: the talents window changes with the Scope ignored
- skin switch: the statistics window changes
- skin switch: the statistics window changes with the Scope ignored
- skin switch: the search builder changes
- skin switch: the search builder changes with the Scope ignored
- skin switch: the party summary changes
- skin switch: the party summary changes with the Scope ignored
- skin switch: the party summary's notice changes
- skin switch: the party summary's notice changes with the Scope ignored
- skin switch: the export window changes
- skin switch: the export window changes with the Scope ignored
- skin switch: the debug console changes
- skin switch: the debug console changes with the Scope ignored

### test_client_globals.lua (3)

- client globals: no call of a global a client lacks
- client globals: every allowlist row has a reason and a finding to excuse
- client globals: the check is falsifiable, a planted bare call is flagged for both clients

### test_toc_paths.lua (2)

- toc paths: every core/modules/settings path a TOC comment names exists
- toc paths: the check is falsifiable, a planted stale path fails and a live one passes

### test_foreverdb_loads.lua (3)

- foreverdb loads: no addon code loads ForeverDB, ForeverDB_Full or ForeverDB_Locales itself
- foreverdb loads: every allowlist row has a path, a reason and a load to excuse
- foreverdb loads: the check is falsifiable, a planted load is flagged and a comment is not

## Totals

| Suite | Cases |
|-------|------:|
| test_loadorder.lua | 6 |
| test_schema.lua | 10 |
| test_settings.lua | 36 |
| test_retention.lua | 22 |
| test_locale.lua | 6 |
| test_database.lua | 18 |
| test_bus.lua | 3 |
| test_shared.lua | 5 |
| test_store.lua | 27 |
| test_store_roster.lua | 5 |
| test_capture.lua | 23 |
| test_storekeep.lua | 21 |
| test_storebudget.lua | 8 |
| test_storeclean.lua | 8 |
| test_storesides.lua | 5 |
| test_groups.lua | 10 |
| test_contacts.lua | 15 |
| test_ratings.lua | 6 |
| test_partyrun.lua | 37 |
| test_inspect.lua | 29 |
| test_inspect_nearby.lua | 17 |
| test_inspect_when.lua | 22 |
| test_inspect_stats.lua | 26 |
| test_self.lua | 24 |
| test_statistics.lua | 34 |
| test_talents.lua | 11 |
| test_who.lua | 22 |
| test_searchwords.lua | 15 |
| test_guildroster.lua | 9 |
| test_whohook.lua | 9 |
| test_hooks.lua | 10 |
| test_api.lua | 4 |
| test_slash.lua | 10 |
| test_ui.lua | 14 |
| test_window.lua | 22 |
| test_mainwindow.lua | 21 |
| test_searchbuilder.lua | 19 |
| test_searchstart.lua | 23 |
| test_searchtab.lua | 23 |
| test_card.lua | 46 |
| test_popup.lua | 22 |
| test_fullcard.lua | 19 |
| test_scanstate.lua | 11 |
| test_scanbar.lua | 10 |
| test_modal.lua | 18 |
| test_personfacts.lua | 19 |
| test_cardfacts.lua | 14 |
| test_gearwindow.lua | 19 |
| test_everytip.lua | 2 |
| test_talentlink.lua | 10 |
| test_unittip.lua | 48 |
| test_partysummary.lua | 27 |
| test_drafts.lua | 22 |
| test_endtoend.lua | 10 |
| test_lettermenu.lua | 6 |
| test_filterbar.lua | 6 |
| test_history.lua | 37 |
| test_insights.lua | 22 |
| test_guilds.lua | 25 |
| test_reads.lua | 34 |
| test_saved.lua | 14 |
| test_tips.lua | 14 |
| test_tips_data.lua | 10 |
| test_compat.lua | 14 |
| test_compat_inspect.lua | 16 |
| test_sim.lua | 29 |
| test_testdata.lua | 40 |
| test_launcher.lua | 4 |
| test_keybinds.lua | 5 |
| test_skinsetup.lua | 6 |
| test_perf.lua | 2 |
| test_surface_parity.lua | 10 |
| test_vendor_sync.lua | 3 |
| test_debugtrace.lua | 41 |
| test_disabled.lua | 28 |
| test_diagnostics.lua | 5 |
| test_docs.lua | 5 |
| test_diagnostics_contract.lua | 8 |
| test_eol.lua | 2 |
| test_prose.lua | 16 |
| test_layout_cap.lua | 13 |
| test_lizard_sighted.lua | 9 |
| test_skin_values.lua | 3 |
| test_skin_switch.lua | 30 |
| test_client_globals.lua | 3 |
| test_toc_paths.lua | 2 |
| test_foreverdb_loads.lua | 3 |
| Skipped | 1 |
| **Total** | **1397** |
