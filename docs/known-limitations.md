# Known limitations — Ka0s Better Who

What Better Who does not do, does only partly, or does in a way a reader might not expect, with the
builder's call behind each (the item that made it in parentheses). The hub's summary is
`docs/ARCHITECTURE.md` -> `## Known Limitations`; this page is the whole list (documentation-§3, the
spill rule).

## `/who` and the search

- The `/who` runner (builder's calls, BW-WHO): it asks for every reply on the Who list
  (`SetWhoToUi(true)`, probe P-WHO4) before each send. A reply carries no tag naming its query, so one that arrives while a search waits is
  judged against it: a row outside the query's levels, or of another class or race when the query names one
  the client knows, makes it someone else's reply (recorded as sightings, never merged; the query keeps
  waiting). Another `/who` whose reply happens to fit the waiting query (a narrower one) is still
  merged into the results. A lost reply is offered again (**Try again**)
  after *Reply timeout* (`search.replyTimeout`, 5 seconds by default). A single level, class and race still at the cap is the floor: the
  search ends with `floorHit` and lists the first fifty. The planner's parts run depth first.
  Its callers are the Search tab, a typed `/who`, a saved search's run and the Guilds tab's **/who all
  of**.
- The gap between two `/who` (the owner's ruling of 2026-12-27): 5 seconds from send to send, on both clients, though it was
  measured on WoW Forever alone and the exact limit is not known. Only Better Who's own searches are
  counted. A `/who` sent by Blizzard's list, a shift-clicked name, another addon or, with *Replace /who output* off, a
  typed line is not, so a search right after one may get no reply and has to be tried again.
- A search said to be complete is complete for the moments it ran: someone who hides from `/who`, or who logs in, logs out
  or gains a level while it runs, can still be missed. The parts it says are missing are named three at most, then "and n more".
- One's own guild (builder's calls, feedback round 4): only its whole name counts, capitals or not, so part of the name, or
  the name with a player, race, zone or free word, is a `/who` as before. A guild whose name holds yours ("Copper Lanterns
  II") is then not in the results, as `/who` would list it. Someone online in the phone app alone is left
  out. A member whose race the history does not know has none in the list. A list with a member whose name or presence is secret
  (Retail in combat) is not shown as everyone: `/who` is offered. A saved search of several terms uses the list only when each term does.
- The `/who` hooks (builder's calls, BW-WHOHOOK, [taint.md](taint.md)): with *Replace /who output*
  off, Blizzard's list is untouched, so a Better Who search (the Search tab) pops it as a
  typed `/who` would. While the setting is on, a search made in Blizzard's list with that list shut
  (another addon calling `SendWho`) does not pop it either. The chat filter drops a `/who` line
  printed by anyone inside a Better Who search's quiet window. The setting's row (the Search page)
  calls `NS.WhoHook.Sync`; a typed `/who` opens the window on the Search tab
  (`NS.MainWindow.Open("search")`). On WoW Forever the hand-opened Who tab does not fill
  from the last reply as it opens (Blizzard's `LFGWhoListFrame` refreshes only on a reply).
- The Search tab (builder's calls, BW-SEARCH): the Search button and Enter in the box continue the
  search in hand when it can go on and the box holds its own text (spec §4.2's "the Search key and
  Enter"), and start a new search otherwise. The Filter menu narrows the results without a new `/who`,
  each dimension offering only the values the results hold (level bands of ten and the level cap on
  its own, the classes, races, zones and guilds found, and "No guild"); the filters are session-only,
  the sort and grouping remembered (`search.*`). Seen is the lifetime count, or *new* for someone first
  seen after this search began who has no note, stars, tag of your own or group with you: every result is recorded the moment it
  arrives, so "has history" cannot mean "is in the store". The card's *New to you* has another line, not
  seen before today, so a player can be *new* in no search and still *New to you* on the card. Info's eye says
  only that some inspect is stored. **Clear** works at any time, even while a reply is awaited; that reply, when
  it comes, is recorded as sightings and shown nowhere. A floor hit is said on the progress line in every state ("50+ (could not split
  further)"). Saved searches pin their rows to the top of the Filter menu through
  `NS.SearchTab.AddMenuSource` (BW-SAVED). The list draws through LibKa0s's VirtualList. In test mode
  it shows a sample search (`NS.WhoRunner.Preview`) until test mode ends or a real search starts; the
  real search's filters are set aside and come back with it, its card and selection do not.
- The start page and the saved searches (builder's calls, BW-SAVED and the UX redesign): the start page is
  the Search tab with no search in hand, and it cannot be reached while a search runs (Stop ends one).
  Saved searches live in the history store's root (`global.saved`, account-wide; a scratch root has its
  own), never pruned or purged. A blank name is the search itself. A run is always a click (a Run button,
  a pinned row, the login reminder's link): it starts the terms in the `/who` runner, puts the saved
  filters on the Search tab and opens it, where Continue is. The delta is stamped when the runner says
  `WHO_DONE` for that run (the runner's `run`, which test mode's sample leaves alone); a stopped run,
  or a search started over it, stamps nothing. Only results that pass the saved filters count, but the filters never decide who is online: a
  person in the reply whom they now leave out (moved zone, dinged out of the band) is not "not online
  now", and a ding still counts as a level-up. A run that ends on the planner's floor (`floorHit`) is
  partial: stamped `partial` with when and how many, compared with nothing, the last full run's people
  kept (Found reads "50+"). An unread level is never a level-up. New terms forget the last run; a new name
  alone does not. The saved filters come from the results in hand when Save is pressed (Times seen and Inspected among them); Edit keeps them
  and has no control to change them.
  The login reminder is one chat line per search with the option on, once a session at the first
  stand-up, its link `|Haddon:BetterWho:saved:<id>|h` handed to `NS.Saved.OnItemRef` by
  `modules/Hooks.lua`'s one `SetItemRef` post-hook (probe P-LINK; the shift-click setting does not
  gate it). The pin puts the search at the top of the Search tab's Filter menu, with **Save this
  search** under it. Delete asks first. The selection is session-only.
- The recent searches (`global.recentSearches`): ten at most, each text once, account-wide. Every search
  that really started is noted, a typed `/who` included; the parts a search is split into are not, and
  neither is a search made in Blizzard's own list. A row's remove mark takes one without asking, **Clear all**
  asks, and *Purge history* empties them. Found counts everyone the search found, with a + after
  it when the search was stopped or ended on the floor; one stopped before it found anybody, or run before the count was
  kept, shows none.
- The words that fill themselves in (builder's calls, feedback round 5): Recent holds what was sent, so a search saved from
  a Recent row has the values and not the words; one saved from the search box or the results has the words. A word on its own is its own filter:
  `$myguild$` is `g-"$myguild$"`. A saved search keeps one last run, not one a character: run on two characters in turn, or
  after a new level or in another zone, each run is a first run. With *Replace /who output* off a typed `/who` is the
  game's, which knows no words. A guild not loaded yet, for a moment after login, reads as no guild.
- The default searches: `/who` cannot ask for players without a guild, so the two *No guild* searches ask for the zone or
  the levels and hide everyone with a guild. They are named in the client's language of the day they were added.
- The start page's room (the owner's ruling of 2026-12-27): ten saved searches show before their table scrolls and Recent
  takes the rest, three rows at least; on a screen too small for both the saved ones give way first.
- The Build window: one form holds one term. A saved search of several terms, joined by " + ", is edited
  as text in one box, so none is lost. The name, guild and zone fields match part of a name, as `/who`
  does. The Race menu lists the races the player's own `/who` can return. The suggestions are the guilds
  and zones of people already in the history. The window is not remembered between openings.

## Sightings, groups and inspects

- Your own character is in the history like anyone you inspected, so it counts in History, Insights and the Guilds tab too. It is
  left out of the party summary. The recruiting list and how many of a guild you met leave out every character of yours that has
  logged in with Better Who. Your other characters are read as you play them.
- Zone names are compared as the client reports them, enUS in `defaults/Capitals.lua`: on a client in
  another language *In capital cities* leaves nobody out until the list carries that
  language's names, and the capital clean-up, which goes by the same list, finds nothing.
- Only the player's own faction is recorded, except a member of their group. Someone whose side the client does not
  say is recorded all the same (a whisper or an invite from a race both sides play), and one
  saved before 2026-12-27 stays while a character that met them has not logged in with the new version.
- *In capital cities* records only the players you look up by default: a nameplate, the mouse and a target add
  nobody there, and no nearby inspect happens. Groups with you are recorded all the same. With *Everyone but
  nameplates* the mouse passing over a crowd records, and may inspect, whoever it touches.
- The capital clean-up goes by the zone name each sighting kept. A person whose older sightings the prune
  already dropped, and who has only capital nameplates left, goes with them unless a rating, a note, a tag of your own, a group with
  you, any contact, an inspect, a contacted mark or a rule of *Never delete* keeps them. What is removed cannot be brought back.
- The history has to fit a file the game can load, so a very full one keeps fewer sightings than *Keep sightings for* says, the
  oldest going first, and past that fewer players. Players who are kept are never dropped for it: with *Inspected* on
  and about 7,200 of them inspected by hand, a clean-up leaves nobody who is not kept. The numbers are in [schema.md](schema.md), *The budget of constants*.
- Groups with you are recorded whatever the sighting exclusions say (capitals, the never-record
  list, *Record in the open world*): those gate sightings, not groups (builder's call, BW-GROUPS). Contacts follow the
  never-record list alone, by the zone you stand in: a whisper that reaches you there is not kept, wherever the other
  player is, and in a capital they are kept whatever *In capital cities* says.
  A member's group entry names the first instance the group entered; a second dungeon in the same
  group is not a second entry. An entry names the sub-zone only from feedback 2 on: an older one shows its zone alone.
- Contacts with you (feedback 3): whispers, group invites, trades and duels, from the update that brought them on, and
  never a word that was said. Battle.net whispers are left out. A trade does not say who asked for it. An invite you
  send counts once the game's own chat line says so, so an addon that rewrites that line stops the count. A name
  typed after `/duel` counts only for someone already in your history. On Retail the names in a chat lockdown (a boss
  fight, a keystone, a rated match) are secret, and those whispers are missed. The newest `NS.Store.CONTACTS_CAP` (50)
  are kept per person. While *In contact with you* is on, whoever whispers you once is kept for good; with it off,
  someone known by a whisper alone goes *Keep people for* after the first one.
- *In your guild* goes by the guild's name, for a person's guild is kept with no realm: on Retail, members of a guild
  of the same name on another realm are kept too. A character's guild counts from the first login with it. *Inspected*
  counts every inspect but those made only because someone was near, so the automatic ones of your target and
  your group count.
- The inspect cache (builder's calls, BW-INSPECT): an automatic inspect runs only out of combat,
  with *Inspect automatically* (`capture.inspect`, the Card page) and *Record
  in the open world* on, and not again within *Re-inspect delay* (`capture.reinspect`, an hour by default) of the person's last inspect; a job whose
  player has left, cannot be inspected or is out of range leaves the queue. The target and the group members are
  tried again for a while, everyone else at the next occasion. A member you forget is not inspected by itself again
  while that group lasts (a `/reload` ends that), though a sighting or the next group makes them known again. Someone asked for a duel by you is not inspected for it: the client
  reports only the requests you receive. An inspect of a player already known is stored whatever the sighting
  exclusions say. One of a stranger is stored where a target is recorded, or when made by hand. In a zone on the
  never-record list an inspect by hand shows a stranger's gear, talents and statistics on their card and keeps nothing:
  one player at a time, gone with the next such inspect or a `/reload`. Rating, noting, tagging or marking them makes them known
  by that alone, so their gear leaves the card until the next inspect. And
  an inspect keeps the person for *Keep people for* as a sighting does. Talents are the
  points in each tree and each talent's rank on both clients, and the loadout string where the client makes one.
- What a player's unit shows (the UX redesign's X1): the title, the guild rank and the faction come from a
  unit in sight only, never from `/who`, so someone met in searches alone has none. In an instance Retail may
  hide a player's identity; what is hidden is left as it was. The Mythic+ rating is asked for the target, the
  group and an inspect, not for nameplates, because the client builds a list of every run for each question.
- An inspect's figures (X1): the client's talent and PvP answers name no player, they are whoever was
  inspected last. Better Who takes the talents only while that is known to be the right player, and the PvP
  figures only from an inspect it sent itself that no other addon inspected over. When one player's PvP figures never
  arrive, the inspects sent after it go without theirs until ten seconds pass with none sent, since nobody could tell whose came. So a card can have gear and
  no talents or no PvP figures, and gets them at a later inspect; one that has
  older ones keeps them and says beside them when they were read. A player you inspect in the game's own window gives
  talents and no PvP figures. The hero tree and the class tree have no icon file on Retail, only the
  specialization has one. On WoW Forever a PvP rank shows as a number while the player's faction is not known.
- The talents one by one (feedback 2): an inspect from before the ranks were read has the points of each tree
  and no more; the talent window then says the talents are read at the next inspect. The tree itself is drawn from
  a layout read once per class or spec and game build, so the first inspect of one takes a little longer. After a patch
  that renumbers talents, the players inspected before it show their points alone, with the same line. When an
  inspect gets the points and no talents, the last ones stay only while nothing says the build changed, and the
  window then dates them by their own read.
- Statistics (feedback 2): only the figures on Better Who's own list (`defaults/Statistics.lua`) are read, one player
  at a time, behind the inspect, never in combat, and never while the achievement window is open or another
  addon compares. Someone who gives no answer is not asked again by itself for ten minutes. In a raid the members get
  their turn one after another, which takes up to four minutes when nobody answers. Someone inspected
  within *Re-inspect delay* before statistics were read gets them at the inspect after it. A figure the client
  writes in words Better Who does not know is left out, never guessed. A boss's name and place are cut from the
  client's own title, and only English's " kills" is taken off it. Retail's boss kills cover this expansion only.
  WoW Forever can mark a boss's statistic hidden, likely until your own character has the kill (not proven, probe
  P-BOSSKILLS), so Better Who asks for them by id. It gets answers for other players, but maybe not for every boss: a 0
  on the card can be a kill the game did not show, and its tooltip says so. The game counts one boss for each raid
  size there: The Wild King (20 players), Onyxia (40) and Sonya Darkhallow (10, in the statistics window alone). Kills in
  Molten Core and the like are not counted. It has two statistics for Baron Rivendare, shown as one row with the higher
  count. A profession's figure is the highest skill ever reached, so one given up may still be listed; the tooltip says
  so. WoW Forever adds the Alchemy skill to First Aid's figure, so Better Who takes it out again; should Blizzard correct
  that, an alchemist's First Aid would read too low until Better Who is updated. Retail's places have no level in Better Who's data, so they are listed by kills. A figure is as old as the date
  beside the section, and a read never takes away one already known. The client writes a statistic that is 0 as none, so the
  statistics window shows 0 for whatever it asked for and got no figure of, and its tooltip says that the game may not
  have shown it. *Not known* there means that the player was last read before Better Who asked for that figure. Retail has
  no reputation, gear, collection or single battlegrounds yet (issue #7). *Alliance factions at Exalted* or the Horde's is
  chosen by the player's faction, or by your own where theirs was never read.
- Nearby inspects (X1) are kept for 500 players at most, the newest, one every ten seconds at most, so in a
  crowd most people pass without one. A player further than inspect range is skipped until they come closer.
- Not read at all: achievements and achievement points, and a guild's member count.

## The party summary and the unit tooltip

- The party summary (builder's calls, BetterWho#6): one a run, not one a group. The same people in a second dungeon
  get a second summary, and so does whoever joined after the first and stayed. Going back into the same instance after
  a reset is only known by a boss that dies twice or the client saying complete twice; until then it is one long run.
- A battleground is asked about by itself, and the party that went in is asked about again when it ends. A second
  match on the same map within a minute, on a client that sends no event for a finished one, counts as the first.
- A group left before *Shortest group* (2 minutes by default), and a kind of group whose switch is off,
  is never asked about later, and `/bwho party` does not know it. The last summary is kept for the session, not saved.
- Opening by itself waits for combat to end, and for the summary or notice that is up to be closed or
  gone. `/bwho party` does not. Only the newest summary waits; one it replaces is gone.
- After a logout of more than ten minutes the group is not asked about. Each character has its own.
- On a client that sends no event for a finished run, the summary opens a minute after leaving the instance with a
  boss dead, or when the group ends (probes P-RUNDONE and P-BOSS).
- A role comes from the group, else the inspect, else the class when it can only deal damage. A Warrior, Paladin,
  Priest, Shaman or Druid with no assigned role gets no tag when never inspected, nor on WoW Forever with most points
  in a damage tree or in none. There the trees are read by their place, first to third (probe P-TREES).
- Only people in the history are listed. A tag line on a row shows your own tags and the role, cut to one line with a
  "+2" for the rest.
- The unit tooltip (builder's calls, BetterWho#5): no lines when the client hides both the name and the GUID, which
  Retail may do in an instance, and none at all on a client with neither hook (probe P-TIP; `/bwho diagnostics` then
  says `hook=none`).
- Someone new has the lines there are but no *Last seen*. Lines that come while the tooltip is up are added under the
  block; in combat, or with another addon's lines under it, they wait for the next time the tooltip is filled.
- The item level's color compares with the players of the same level you inspected, so it says how someone stands among them and
  not in the game. It is white while there are fewer than 20. The cards and the tooltip share it.
- *Gear gaps* looks at enchants only on someone inspected at the level cap (60 on WoW Forever), and only in the slots the game's data says take
  one (`defaults/Facts.lua` names the sources). An item that had not loaded counts as neither.
- *Bosses in this dungeon* shows only where the client's own data ties a boss's statistic to the place. Elsewhere it is left out.
- Under *Hold Shift*, the number on a tooltip that is already up stays until it is filled again.
- An encounter (builder's calls) ends after five minutes without a sighting. A nameplate that stays up counts as being
  seen. With nameplates off, someone who stands by unnoticed for longer than that reads as last seen when the mouse,
  the target or the group last found them. A `/reload` picks the encounter up from the kept sightings, so then someone
  met twice within the capture cooldown can count as there all along.
- *Last seen* after a `/reload` goes by the sightings still kept. Someone whose older ones were pruned and who is in
  sight again has no such line then.
- Another character can take a name you know, and a character can get another GUID and stay the same player (a realm
  transfer). Better Who cannot tell the two apart, so the tooltip shows none of the earlier note, stars, tags (a role's
  included) and groups for the new GUID. Nothing is lost: the card, the History tab and the party summary still show
  everything. Rate, note or tag them again and the tooltip shows it all. Someone whose GUID was not known before (a
  `/who` row alone) is taken for the same player.
- The Raider.IO line is that addon's score alone, never the client's own Mythic+ rating.
- In test mode the history in view is the sample one, so real players get no lines. The simulator's `group` shows a
  sample tooltip at its last step, with only what the session recorded.

## The window, the card and the popup

- The window has four tabs (Search · Guilds · History · Insights) and two panes (BW-WIN); Insights spans
  both. Each tab registers its body (`NS.MainWindow.RegisterTab`) and BW-CARD's card registers once
  (`NS.MainWindow.RegisterCard`). A tab body may answer the footer's status line (`footer`), and a second
  string for its right line; a tab without one leaves both empty.
- The window's size: 1200 x 660 at first and at least, cut to the screen when it opens, and to the room right of
  Blizzard's Who list when it opens docked beside it; neither cut is stored. A smaller stored size opens at the
  least. With less than 1200 of room beside the Who list the window opens at its own place instead, over or
  beside the list as that falls. On a screen (or at a scale) with less room than the least, the window is as
  large as the screen lets it be, and only there do the narrow layouts show: with less than about 500 pixels of list
  the Search tab's buttons take a second row, and Insights puts its sections one under another.
- The two panes (builder's call, BW-WIN): the card keeps a fixed width (`C.WINDOW.CARD_W`) and the list
  takes the rest; a narrow window shrinks the card to `CARD_MIN` before the list gives up `LIST_MIN`.
  The split is not draggable and not saved: the window's size is the one thing the player sets. The
  right pane shows the card of the last person asked for, or the active tab's own detail view (a
  tab body's `detail`: Guilds' selected guild, Search's selected saved search) when it has one and no card was asked
  for since the tab was picked, else one centered line. Picking a tab drops the card, leaving
  Guilds drops the selected guild, and a search that starts clears the pane. A card asked for from Insights
  opens on History. A `wide` tab has no right pane. The card's person is session-only; the active tab is remembered.
- The character card (builder's calls, BW-CARD): the header, the note and the actions show for
  everyone, a never-seen player included ("Never seen"); every other section hides without data
  (`NS.CardData.Build` leaves it out), and so does a figure not known yet. Interactions shows for everyone
  who has been seen, saying so when there are none. *Seen* counts a player's
  sightings for good, one per zone and hour; for someone stored before the count was kept it starts from
  the sightings still in the history, so it can read low. The note is one line edited in place: Enter or
  Save stores it, Escape puts the stored note back, and leaving the box keeps the text there unsaved. A logout or a
  `/reload` drops unsaved text. "+ tag" opens a text box with a tone button
  (Good, Caution, Bad, painted `sem.good`, `sem.warn`, `sem.bad`); a click on a tag removes it. The stars under the
  guild save at a click, for someone never seen too. Taking the only stars off such a player leaves an empty
  person behind, as clearing a note does.
  Raider.IO is read defensively from its public profile table (`mythicKeystoneProfile`, `raidProfile`), so
  a shape it changes hides the section rather than raising; the owner's smoke confirms the fields on a
  live install. Raider.IO names a main only by score, so *Main* shows the main's M+ score. The
  loadout string is not readable text, so the Talents section offers to copy it, and the More menu too. Inspect is offered only
  while the person is the target, focus, mouseover or a group member the client can inspect. Forget
  player asks first (`BETTERWHO_FORGET`) and closes the card. Interactions shows the newest
  `NS.CardData.INTERACTION_ROWS` (3) lines and Statistics four; **See all** opens the rest. PvE has no **See all** of its own: the one beside Statistics opens the same window. Whereabouts' **See all** lists every sighting still
  kept, so it goes back no further than *Keep sightings for* and the cap per player.
- The gear grid shows the sixteen slots that count (seventeen on WoW Forever, with the ranged slot); the
  shirt and the tabard are left out. An item the client had not loaded shows dim with dots and counts as
  not loaded in "15 of 16 slots"; Better Who reads it again five times over three seconds, then leaves it
  for the next inspect. An inspect stored before the slots were kept shows a question mark on each slot it
  has no item for, until that player is inspected again.
- A section's line and a talent's or profession's bar are sized in screen pixels when they are painted or shown
  (`NS.UI.Rule`, `NS.UI.WholePixels`). After a change of the game's own UI scale an open window keeps the old size until it is
  painted again or reopened: Better Who listens to no scale event.
- The gear window (feedback 5, `modules/GearWindow.lua`): the client draws another player only while they are near, so
  for everyone else the picture is your own character, with your race and face, in their items, and it says so. The game's
  bodies of the other races have no skin of their own: they come out white. It
  shows the items as they are, not a changed look the other player chose. The neck, the rings, the trinkets and WoW
  Forever's ranged weapon are listed but not on the picture. Once it is the player themselves it stays so when they leave,
  until another player's gear is opened or you reload. An item no longer in the game
  keeps its name and has no level. A slot's level has a rank's color only once 20 items of that slot, worn at that level, are
  known to the client; it asks for what it lacks, some 80 at a time, so the colors can come a few seconds after the window. A simulation never shows another player's own picture.
- See talents (feedback 5, `modules/TalentLink.lua`) opens the game's own talent window only for a stored build of the
  version this client reads, read with or after the points on the card, and outside a fight. In a fight, in test mode, after a patch
  that changes the format or the talent trees, and for someone last inspected before this version it opens Better Who's own window instead.
  The game's window does not close with the card, and Better Who cannot tell when it is open.
- The windows over the cards (feedback 2, `modules/Modal.lua`): one at a time; opening one closes the *Build a
  search* window too. Each belongs to the window whose card opened it: closing the popup, or closing or folding the
  Better Who window, closes its own and leaves the other's. Each opens at the center of the screen; where it is dragged holds until the next `/reload`. The
  first full card of a session closes one that is open, and so does the first opening of the Better Who window. A window taller than the screen is scaled down to it.
- The full card (builder's calls, BW-POPUP, spec §5, and the UX redesign): one popup, reused, so a
  second look takes over the open one. Every card opens at the screen's center (feedback 6); where it is dragged holds only while
  it shows that person, and *Reset position* centers an open one. It hangs from its top, so a player with more to
  show makes it taller downward. It is 560 wide, its blocks two abreast, for anyone but a stranger, whose card is 400, and one that widens as the
  first sighting lands, or taller as the inspect does, is moved when it would leave the screen (one never dragged is centered again), unless it is being dragged. It opens from Blizzard's chat and unit menus, and also from the window
  card's Pop out and a party summary row, but stands by itself, so it is not a companion window (standalone-windows, *Title-bar controls*):
  it carries settings and close, no lock and no minimize (the popup carve-out), and *Lock frame* does not
  hold it; its strata is `LAYERS.STRATA.WINDOW` (`HIGH`, an on-demand window), raised in it each time a card is asked for; a window of a higher layer (a dialog, a
  full-screen window) still covers it. It has the window card's sections
  but no way to add a tag. With more to show than the screen is tall it scrolls with the mouse wheel under its header. Opened
  from chat or a menu for a real player it ends test mode or a running simulation first. A stranger's popup reads "No /who result;
  never seen" (RF1), leaves out Invite, and repaints when the shift-click's `/who` reply is recorded. The
  four switches (`hooks.shiftClick`, `hooks.chatMenu`, `hooks.unitMenu`, `hooks.applicant`) are the rows of
  Card > Opening the card, each calling `NS.Hooks.Sync`. The player's own menu carries the entry too; WoW Forever's
  applicant rows get no button (owner). The menu tags are Blizzard's `MENU_UNIT_<which>` names read in its
  source (probe P-MENU2 confirms them in game).
- The full card's ways in (builder's calls, BW-HOOKS, [taint.md](taint.md)): a shift-click opens the
  card and lets the game's own exact-name `/who` (sent by Blizzard's link handler on that click, probe
  P-SHIFT) refresh it; Better Who sends no second one. That reply refreshes the card through
  `WHO_LIST_UPDATE` when it goes to the list, or from its result line when it prints in chat (read
  with the client's own `WHO_LIST_FORMAT` and `WHO_LIST_GUILD_FORMAT`; race and class are left
  unknown when the line's class is not one of the client's male class names, as a female form in
  some locales is not). Every hook opens
  the full card (`NS.Popup.Show`); only an install without it falls back to the main window on the
  person's card (`NS.MainWindow.ShowCard`).

## History, Insights and Guilds

- The History tab (builder's calls, BW-HIST; one row a player from feedback 2): a row is the player's newest
  sighting that passes the filters, so a zone filter shows when they were last seen *there*, at the level they had.
  The tab does not list older sightings one by one (the card's Interactions and Whereabouts windows do); the row menu's *Delete the sighting of …* deletes the one
  shown, and the next newest takes its place. A view saved while the list could be grouped by player opens
  ungrouped. Source and Seen by have columns only when all of them fit. At the least window size the Zone column holds a zone's
  name and the sub-zone is cut; the row's tooltip has it, and a wider window gives Zone its room first. Stars given
  while the list is open show in it at the next re-read, about two seconds later. The model is its own file, `modules/HistoryView.lua`, so
  the Insights tab reads the same views and matcher. Save / Reset / Clear are Loot History's: Save keeps
  the live view (grouping, sort, the filters and the search) in `savedViews.history`, Reset deletes it and
  puts the stock view (everyone, last seen first) live, Clear goes back to the saved view or the stock
  one; only a saved view outlives the session, and test mode refuses Save. A view saved while
  the tab still had Date, Time and Sub-zone columns opens sorted by the column that took theirs in. Each filter is one pick (Any
  or a value), as on the Search tab, and every menu offers what the store holds, not what the other
  filters left; the Guild and Zone menus open by first letter past twenty names, in the Search
  tab's own Filter menu too. A character of the player's own is colored
  once it has logged in with this version. Date offers Any time, Today, Last 7 days and Last 30 days; the search box matches the
  name, the guild, the zone and the sub-zone; "No guild" also takes a sighting whose guild was not read.
  The rows are gathered a step a frame (`NS.Store.Walker`, `NS.Store.CHUNK_MS` each) and only the rows
  the filters keep are held, so a filter change is a new gather and a sort or grouping change re-orders
  the rows in hand; the rows on show stay until a new gather lands. A store change is read again at most
  once every `RELOAD_S` (2) seconds while the tab is on show. The level-up mark (a green chevron, the
  safe-glyph set has no triangle) is a known level above the person's previous sighting with one, read
  before the filters. Group heads fold on a click (session-only) and count their players and sightings. The footer reads "N players · M sightings"
  ("Showing X of N players · M sightings" under a filter) and
  "Database ~size · kept D days" (`NS.Store.StatsWalker`, read once per gather). Export is LibKa0s-Export-1.0's
  modal (`NS.ExportWindow`): All data (everyone, a row each, gathered and sorted a step a frame) or Current view, CSV or
  TSV, with Level up, Rating, Seen and Inspected columns, the date as year-month-day, and the time and the sub-zone in columns of their
  own. Delete sighting has no confirm (it drops
  one row; the summary stays); Forget player asks first. Every stage of a read runs in steps
  (BW-VFY-M5): the gather, the order (`NS.HistoryView.NewOrder`, a stable merge sort over sort values
  read once each), the items (`NewItems`: buckets, the groups' own sort, heads and rows) and the size
  (`NS.Store.StatsWalker`); each step stops at `NS.Store.CHUNK_MS` or `NS.HistoryView.STEP_OPS`
  operations and the read lands in O(1). A sort, grouping or fold change re-orders the rows in hand the
  same way, the items on show staying until it lands. The next stale re-read waits `HT.Interval()` from
  the last landing, not its start: `RELOAD_S`, or `RELOAD_SCALE` (3) times as long as the last read took
  when that is longer (BW-PERF). The day grouping formats each quarter hour's date once. The walks take
  the store's roster as their snapshot, with no copy; the 150k figures are in
  [performance.md](performance.md) (BW-PERF).
- The Insights tab (builder's calls, BW-INS): the filter bar is the History tab's
  (`modules/FilterBar.lua`, shared, not copied) on its own view (`savedViews.insights`; Save / Reset /
  Clear as on History) without Group by, which orders rows and Insights has none (the mockup's Group menu
  is left out on purpose). The figures (`modules/Insights.lua`) are a tally over
  `NS.Store.Walker`, a step a frame: it reads the person fields as the
  History gather does, then keeps counters only, never the rows. Caching: only the last result is kept,
  keyed by the view's filter version; a store change is read again at most once every `IT.Interval()`
  seconds while the tab is on show (`RELOAD_S`, 2, or three times the last tally's length, BW-PERF); nothing is computed off screen; the layout is redrawn only when the
  result or the width moves. Players by class counts each player once by their class; Players by level by
  the band of their newest kept sighting (`NS.HistoryView.Band`, highest band first); Top zones and By
  source count sightings (By source as a share); Top guilds counts the players seen in each guild; each
  section shows `TOP_N` (8) bars at most, the two most grouped ones ten. A person counts once in the race, talent and
  group sections, and those figures are the person's whole ones, whatever the date filter says. The talent section
  counts inspected players alone, by their main tree on WoW Forever and their specialization on Retail. New players per
  day covers the last 14 days. New this week is a player first seen in the 7 days before now. The library cuts a
  bar's label at 16 characters; its tooltip has the whole name. Labels are white; the names of grouped players and
  of the player's own characters alone keep their class color. A section with nothing to show keeps its heading
  over one muted line. A tie goes to the name first in order. The heatmap is weekday (Monday first) by local hour, colored in
  nine steps from green to red, red for the busiest cell. The tiles, bars and heatmap draw through `NS.Charts` (`core/ChartsSetup.lua`); without the
  library the tab keeps its bar and footer and says the charts are unavailable. The most seen tile and a most grouped player's bar open
  that person's card, on the History tab. Export writes the figures on show (Section, Label, Value); before the first tally
  lands it tallies its own a step at a time. The class, level and guild sections and the most seen tile
  are counted as the tally goes, so the layout walks no player; the tally's walk reuses its rows
  (BW-PERF, [performance.md](performance.md)).
- The Guilds tab (builder's calls, BW-GUILDS, spec §8): the model is its own file, `modules/Guilds.lua`.
  The tally walks the person summaries a step a frame (`NS.Store.PeopleWalker`, `NS.Store.CHUNK_MS` each)
  and keeps each guild's member keys, its first seen and who joined and left; the counts, the detail and
  the recruits are read from the members' live summaries at paint time, so the Seen window, the filters
  and a contacted mark need no new tally. A person is in the guild their newest known guild says ("" is
  No guild); a person whose guild was never read is in no list. Left (spec §8) is last seen in the guild,
  later seen in another or in none; an unread guild is no change, and someone seen back in it has not left.
  Joined is a member whose newest guild entry follows a different known one; someone first seen already in
  the guild is not counted. Joined and left count the last 30 days ("this month" in the mockup). The
  level-cap count and the level line use `NS.Compat.MaxLevel` (the cap, the ten below it, under that).
  The usual zones and the online-most hours read each member's newest 10 sightings taken in the guild,
  3000 at most in all; the hours are the busiest three-hour window, with "weekends" when Saturday and
  Sunday hold more than 40% of them. The list's Seen window (Any time, Today, Last 7, 30 or 90 days;
  stock: Last 30 days, the mockup's) narrows every count and drops a guild with no one left in it; Grouped is how many of its members you have grouped with, and Usual
  zone where most of them were last seen, a tie to the name first in order; the
  sort is a header click (stock: Seen, most first) where the mockup has a Sort menu; No guild stays on
  top whatever the filter. The recruiting view's Class menu takes several classes at once; its Level
  menu offers the cap, the cap less 5 to the cap, the cap less 10 to the cap and under that; its rows are
  most recently seen first and not sortable; contacted players hide until Contacted: Show. Whisper opens
  the chat box as a whisper to the player's whole name with the recruit message typed in
  (`recruit.message`, `{name}` substituted; `NS.Compat.OpenWhisper`) and never sends; Guild invite shows
  only when `CanGuildInvite` says yes (probe P-GUILD); either marks the person contacted with the date.
  The message is the Recruit page's row. **/who all of <guild>** opens
  the Search tab and starts the guild search there from the click (split past the cap like any search).
  Everything but the message is session-only. The guild list is read a step at a time after the tally
  lands (`NS.Guilds.NewList`, BW-PERF), and so are the recruiting view and a guild's detail
  (`NewRecruits`, `NewDetail`, BetterWho#2): what is on show stays until the new read lands.

## Test mode and the simulator

- Test mode (builder's calls, BW-TESTSIM): `modules/TestData.lua` builds a sample world through the
  store's own writers into a scratch root, then lays it over the real one (`NS.Store.Overlay`) and a
  sample search over the runner's (`NS.WhoRunner.Preview`), so every tab, the card and the popup draw
  sample data through their real paths. The world: the library's five sample characters and sixty of
  its seed-1 crowd, up to six sightings each over 30 days (three people 40 to 65 days longer ago), mostly in the evening (level-ups, a guild left),
  five groups, one person with more groups and contacts than the window shows at once, one known by a whisper alone, gear from an inspect (one slot still loading, one inspect from before the
  slots were kept) with this client's talent split and PvP figures, titles, guild ranks and on Retail a
  Mythic+ rating (one inspected person has none of it, and nobody has a loadout string, since a made-up one
  would not import), stars (5, 4 and 1; the rest have none), notes, tags, role tags on the last group, a contacted recruit, the guilds *Sample Company*, *Mock Brigade* and
  *Sample Wardens* and two dozen small ones, ten saved searches (the five defaults, whose words take the
  real character's guild, zone and level; one pinned, one reminded, two with what changed, one last run in another zone) and recent ones. The sample search's last row is a stranger, whose card is the short
  one, and the one before it the whisperer. "Seen by" is the library's sample "you" and a crowd alt, never the real character. The
  gear is ten real items both clients hold (`TestData.GEAR`), so no invented id reaches an
  item tooltip; their item levels are sample numbers and the enchants on some are real ids. While you are in no instance the
  cards and the tooltip take you to be in one place this client has bosses for (`TestData.HERE`). The overlay takes the player's writes (stars, a note,
  a tag, Forget, a saved search) and drops them with the sample; the capture engine writes past it,
  so what Better Who sees while test mode is on is still recorded. `/bwho party` shows a sample raid group of nine then, more than the window has rows for. Whisper, Invite, Add friend,
  Ignore and the recruiting view's Whisper and Guild invite refuse on a sample person with one line.
  Purge history… refuses while test mode or a simulation is on. With the library absent there is no
  sample person and test mode shows an empty window under its strip.
- In test mode and a simulation the export dialog and its copy window say under the title that the rows are
  samples (LibKa0s#171). The exported text holds no such line, and a copy window opened in test mode keeps its strip
  after test mode ends, because its text is still samples. An open dialog's Current view follows the strip: the
  rows of the history in view then, whichever tab is on show. A large export still being made when test mode or a
  simulation starts or ends is refused with a line in the dialog, and is started again by hand.
- In test mode and a simulation the full card and the windows over the cards carry the same strip as the main
  window, with the same right-click menu, and are that much taller. A real player's popup reads "never seen" then:
  the history in view is the made-up one.
- A player who wears nothing at all reads *Not scanned yet* under Gear, and the bar stays: the client answers the same for
  someone bare as for gear that has not arrived (`modules/Inspect.lua`). Your own character's gear is always known.
- Someone of level 10 or more who really has no talent point spent reads *Not scanned yet* under Talents, and the bar
  stays: the client can answer *no points* before the talents have arrived, so that answer is not taken from them.
- An inspect stored before 2026-12-30 kept no word of a player with no talent point, so their Talents read *Not scanned yet*
  until the next scan. The same goes for a statistics read that came back with nothing.
- The simulator (builder's calls, BW-TESTSIM): six scenarios in `modules/SimScenario.lua`. `who`
  runs a search for every level over sixty sample people, so the first reply is at the cap and the
  real planner splits it; each step sends the runner's next query and fires the reply the server would
  send for the query actually sent. `guild` searches the player's own guild, whose list comes at the next step, then
  another guild with `/who`, whose second query gets no reply. A step's query skips the gap on the session's own clock. `world` is a nameplate burst in a town outside the capitals (twelve
  new, then six again inside the cooldown, a target who asks for a duel, a mouseover you invite, a level-up, the same player's change of guild, six in the next zone, a crowd in a capital that is left out by default, one player inspected, and a sample tooltip of that player and of the one who changed). `group` is a
  Deadmines run (the tank invites you, a group forms, enters, the tank is inspected, a ready check finds the healer too far away, who is inspected once closer, one member whispers and is answered, one trades, the group
  breaks up, and a sample tooltip shows the tank). `party` is a group with roles that enters the Deadmines, lets 72
  minutes pass, kills a boss and breaks up; the party summary opens a few seconds after the last step. `scan` opens the card of a target too far away, inspects them
  without two items and the statistics, reads the rest by Rescan, then a new character with nothing to show, another character who has the first one's name by now, and a
  target of the other faction, who is left out. Every scenario starts in a town outside the capitals, where a target and a group are recorded by default. A session records into a scratch root attached at its start (`NS.Store.Attach`); the
  scratch starts empty, so the real history is never copied and never touched, and the stop attaches
  the real root again. The runner's search, the open group set and the inspect queue are cleared at
  the start and the stop. The seam answers every world read from the session's world (a real unit
  mid-session answers nothing) and guards every outward member: the `/who` query, the inspect request
  and the card's and recruiting view's actions, which print one line. Every refusal applies (stood
  down, test mode, combat, an instance, a group): the scenarios read the group and the instance.

## Slash commands

- `/bw` is claimed at PLAYER_LOGIN. An addon that registers `/bw` later (a load-on-demand addon
  loaded after login) is shadowed by whichever registration the client resolves last; `/bwho` always
  works.
