# Message bus — Ka0s Better Who

Better Who's AceEvent messages: who sends each one, what it carries and who listens. The hub's summary
is `docs/ARCHITECTURE.md` -> `## Message Bus`. The catalog is `NS.MSG` in `core/Bus.lua`, built by
LibKa0s's `Bus.Catalog`, so reading a constant that is not declared raises instead of answering nil.
Every wire name is `Ka0s_BetterWho_<Event>`, the event PascalCase and named for what happened
(architecture-§4). The execution plan's `BW_PERSON_UPDATED`, `BW_WHO_PROGRESS`, `BW_WHO_RESULTS` and
`BW_WHO_DONE` are these constants.

## Targets

- **One publisher.** `NS.bus` is the one target every sender calls `SendMessage` on; it fans out to
  every receiver.
- **One target per receiver.** Each module that listens registers on its own target from
  `NS.NewBusTarget()` (CallbackHandler keys a registration by message and target, so two modules on one
  target would overwrite each other).
- **The stand-down.** `NS.BusStandDown` drops every receiver's registrations and `NS.BusStandUp`
  replays them (slash-commands-§7); a registration the record rejects on stand-up is logged under
  `[Bus]` in the debug console. The `/who` runner also sends nothing while stood down.

## Messages

| Constant | Wire name | Sent by | Payload | Heard by |
|---|---|---|---|---|
| `TEST_MODE_CHANGED` | `Ka0s_BetterWho_TestModeChanged` | `NS.ToggleTestMode` in `core/BetterWho.lua`, including combat's end of test mode | `on` (boolean) | `modules/Window.lua` (redraws the window and every open window's test strip, the export dialog's too); `modules/PartyRun.lua` (on its end, a party summary that waited) |
| `PERSON_UPDATED` | `Ka0s_BetterWho_PersonUpdated` | `NS.Store.Changed`, which has `NS.PersonFacts` count the change first, since the listeners are called in no order; `settings/PageRows.lua` also sends it itself, for the people on the open cards, when a *Never delete* rule changes. `modules/Store.lua` on any change to a person (a sighting; a report inside the cooldown only when the last seen, the level, the guild, the title, the rank, the faction or the rating changed; a note, a star rating, a tag, a contact, an inspect, statistics from `modules/StoreStats.lua`, a group entry, Forget); with nil after a prune or a purge that changed many, and once at the end of a capital clean-up that removed something (`modules/StoreClean.lua`) or of the other faction's clean-up that removed someone (`modules/StoreSides.lua`); `modules/TestData.lua` with nil when test mode's sample root is laid over the store and taken off; `modules/Sim.lua` with nil when a session's scratch root is attached and when the real one comes back | `key` (string), or nil when many people changed at once | `modules/MainWindow.lua` (repaints the card on show when the key is its person or nil); `modules/Popup.lua` (the same for an open popup); `modules/Modal.lua` (the same for the window open over the cards, which closes when its person is gone from the history in view); `modules/UnitTip.lua` (drops the tooltip lines kept for that person, or all of them on nil); `modules/SearchTab.lua` (bumps its store version, so the Seen and Info columns are read again, and with nil repaints the tab on show, whose recent searches a purge takes); `modules/Sim.lua` (notes everyone a session changed, so the stop closes a popup left on one since forgotten); `modules/HistoryTab.lua`, `modules/InsightsTab.lua` and `modules/GuildsTab.lua` (mark their read stale and, while the tab is on show, time one re-read); `modules/SearchBuilder.lua`, `modules/SavedDetail.lua` and `modules/Card.lua` (on nil: the builder, the questions before a delete and before the recent searches are cleared, and the Forget question close when the store's root was swapped under them); `modules/PartySummary.lua` (repaints an open party summary, dropping someone forgotten) |
| `WHO_PROGRESS` | `Ka0s_BetterWho_WhoProgress` | `modules/WhoRunner.lua` after each `/who` send, reply and timeout, when a search is set up but held for the gap, and when the guild list is asked for, comes or does not | `i` (queries sent), `n` (queries known so far), `found` (people merged) | `modules/SearchTab.lua` (the progress line, Continue and Stop; a search that just started clears the right pane); `modules/WhoHook.lua` (opens and closes the chat's quiet window around a search) |
| `WHO_RESULTS` | `Ka0s_BetterWho_WhoResults` | `modules/WhoRunner.lua` after a reply is merged into the results, after one's own guild is read from the guild list, and when test mode's sample search is laid over or taken away | none | `modules/SearchTab.lua` (repaints the results list of an open window on the Search tab) |
| `WHO_DONE` | `Ka0s_BetterWho_WhoDone` | `modules/WhoRunner.lua` when the search runs out of queries or is stopped | `floorHit` (boolean: a query still at the cap could not be split further) | `modules/SearchTab.lua` (the final progress line, "50+ (could not split further)" on a floor hit); `modules/Saved.lua` (stamps the recent search with what it found, and the saved search's run when the runner serial is that run's) |
| `GROUP_SYNCED` | `Ka0s_BetterWho_GroupSynced` | `modules/Groups.lua` after a roster pass that knew who is in the group (never one with a loading member whose GUID is not known) | none; `NS.Groups.Open()` lists them | the party summary (`modules/PartyRun.lua`) |
| `FACTS_READY` | `Ka0s_BetterWho_FactsReady` | `modules/PersonFacts.lua` once its counts over everyone (item levels by level, members met by guild) are ready to answer, and as you enter another place | none | `modules/MainWindow.lua` and `modules/Popup.lua` (paint an open card again), `modules/UnitTip.lua` (drops the kept tooltip lines, so the next fill has the item level's rank color) |

## Adding one

The recipe is in [common-tasks.md](common-tasks.md): declare the constant in `core/Bus.lua` with a
comment naming its sender and payload, send it on `NS.bus`, listen on a target of your own, and add its
row here. `tests/test_docs.lua` fails until this page names the new constant and its wire name.
