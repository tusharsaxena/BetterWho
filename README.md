# Better Who (Forever)

![Interface](https://img.shields.io/badge/Forever-1.60.1-brown)
![CurseForge Version](https://img.shields.io/curseforge/v/1909695)
<br>
[![License](https://img.shields.io/badge/License-MIT-orange)](LICENSE)
[![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)](https://github.com/tusharsaxena/WowAddonStandards)
[![Tests](https://img.shields.io/badge/Tests-1397%2F1397_passing-green)](docs/automated-tests/RESULTS.md)

![Better Who: A better /who that remembers everyone you meet](https://media.forgecdn.net/attachments/2516/5/betterwho-showcase-webp.webp)

Better Who is a better `/who`. Type a search and the results land in a window you can sort,
filter and click through, instead of scrolling past in chat. Searches that hit the game's 50-player
limit get split into smaller ones, so you can keep going until you've seen everyone.

It also remembers. Every player you run into, through `/who` or out in the world, goes into a
history on your account. The next time a name looks familiar, shift-click it in chat and a small card
tells you when you last saw them, at what level, in which guild, and whether you've grouped before.
You can give them up to five stars, and leave yourself a note and a tag or two.

Everything is set up under **Settings → AddOns → Ka0s Better Who**, or with `/bwho`.

WoW Forever only. A Retail version is planned for later.

## Screenshots

**_Who was that player, and have we met?_**

![Who was that player, and have we met?](https://media.forgecdn.net/attachments/2516/6/betterwho-showcase-01-jpg.jpg)

**_Everyone you have met, in one list_**

![Everyone you have met, in one list](https://media.forgecdn.net/attachments/2516/7/betterwho-showcase-02-jpg.jpg)

**_Everything you know about one player_**

![Everything you know about one player](https://media.forgecdn.net/attachments/2516/8/betterwho-showcase-03-jpg.jpg)

**_Every slot, enchants included_**

![Every slot, enchants included](https://media.forgecdn.net/attachments/2516/9/betterwho-showcase-04-jpg.jpg)

**_Their build, point by point_**

![Their build, point by point](https://media.forgecdn.net/attachments/2516/10/betterwho-showcase-05-jpg.jpg)

**_What they have done, boss by boss_**

![What they have done, boss by boss](https://media.forgecdn.net/attachments/2516/11/betterwho-showcase-06-jpg.jpg)

**_Point at a player, know who they are_**

![Point at a player, know who they are](https://media.forgecdn.net/attachments/2516/12/betterwho-showcase-07-jpg.jpg)

**_Good group? Remember them_**

![Good group? Remember them](https://media.forgecdn.net/attachments/2516/13/betterwho-showcase-08-jpg.jpg)

**_See your server at a glance_**

![See your server at a glance](https://media.forgecdn.net/attachments/2516/14/betterwho-showcase-09-jpg.jpg)

**_Nine skins, one click_**

![Nine skins, one click](https://media.forgecdn.net/attachments/2516/15/betterwho-showcase-10-jpg.jpg)

## Usage

### Getting started

Type `/who` the way you always have. With Better Who on, the results open in its window instead of
the game's Who list and the chat. You can also open it with `/bwho show`, a key bound to **Toggle
Better Who window**, or the minimap button's menu. A second key, **Look up your target**, opens the card of the
player you have targeted, or your own when you target yourself. `/betterwho` works everywhere `/bwho` does, and so
does `/bw`, unless another addon already has it. BigWigs does, so most raiders will be typing `/bwho`.
If you open the game's own Who list by hand, Better Who docks beside it.

Drag the window by its title bar, resize it from the corner, and click the padlock to lock it. The
minimize mark folds it down to its title bar. `/bwho lock` and `/bwho unlock` do the padlock's job, and `/bwho hide` or
`/bwho toggle` puts the window away. To switch the whole addon off for a while, type `/bwho disable`, then `/bwho enable`. If you're not sure what a button or a column is for,
hover over it.

### The Who tab

Type a name, a guild, a zone or a level range like `10-20` and press Enter. The full `/who` syntax
works too. If you never learned it, press **Build…** and fill in a form: name, guild, class, race,
zone and levels, with guilds and zones you've seen suggested as you type. **My level** fills in five
levels either side of yours.

When a search comes back with 50 people, Better Who splits it by level, then race, then class. The
game only allows a search on a click, and only one every few seconds, so a **Continue** button counts down and waits for
you before each part. If a part gets no answer, the line above the list says which one. Your own guild needs none of
this: search its full name and everyone online shows at once.
**Stop** keeps what you've found so far. **Filter** narrows the results without searching
again, **Group** sorts them into guilds, zones or classes, and the column headers sort. Seen
says how often you've met someone, or *new*, and an eye under Info means Better Who has inspected them.
**Clear** empties the tab for the next search.

### Saved searches

Five searches are there from the start: your guild, your zone, players around your level, and players
without a guild in your zone or around your level. They follow whichever character you're on, because a
search can hold words that fill themselves in: `$myguild$`, `$myzone$`, `$mylevel$`, `$myclass$`, `$myrace$`, and
sums like `$mylevel-3$`.

Press **Save** to keep a search. With nothing in the search box, the Who tab lists your saved
searches and the last ten you ran, each with its own **Run** button. You can edit or delete a saved
search from its row, and save or remove a recent one. **Clear** brings you back to that list.

Click a saved search and the right side shows how many players are new since you last ran it, how many
aren't online and how many leveled, with the new names listed so you can open their cards. **Edit**
puts it back in the form. You can also have it remind you on login with a chat link, or pin it to the
Filter menu. It never runs on its own.

### Player cards

Click any player to see their card on the right. It starts with who they are, title and guild rank
included, how often you've seen them, when you last did, how long you've known them, and tags like how
many times you've grouped. Below that come the gear, item level, talents, professions, statistics, dungeon and
raid boss kills, and PvP figures from your last inspect, where they've been, and the groups, whispers, invites,
trades and duels you shared. **See gear** lays their items out with a picture, **See talents** opens their talent trees, and **See all** every statistic,
every place you saw them or everything you did together. Figures
kept from an earlier inspect show how old they are. Click a star under the name to rate them. Click the note line to write a note, and use **+ tag** to mark someone good,
caution or bad. Enter or **Save** keeps what you typed, and Escape takes it back. Whisper, Invite and Add friend are at the bottom, next to **Rescan**, which inspects them again, and **More** holds Ignore, Inspect, Copy name, Always keep and Forget player.

A part nobody read says *Not scanned yet*, and an empty one says so, such as *No boss kills*. A bar at the top names what is
missing. Rescan needs the player close by, as your target or in your group.

Shift-click a name in chat, or pick **Better Who** from a player's right-click menu (your own frame's too), for the same
card in its own window in the middle of the screen, the full card. The mark in the corner of the card beside your lists opens it too. Drag it where you like and write your
note right on it. **Open in Search** shows them on the Search tab.

### After a group

When a dungeon, raid or battleground is done, or your group breaks up, a window lists the people you were with.
Give each one to five stars, add a tag, write a note. Better Who also tags them Tank, Healer or DPS when it can tell.
The window waits until you're out of combat, and `/bwho party` brings the last one back. The **Party Summary** page
turns it off for some kinds of group, or swaps it for a small notice.

### In the game's tooltip

Point at a player and the game's own tooltip also shows what Better Who has on them: your stars, tags and note, when you
last grouped, where you last saw them, their class, talents and item level, and their boss kills and PvP. The **Tooltip** page
lets you reorder the lines within each section and show each one always, only while you hold Shift, or never. Your own frame shows your own
gear, talents and figures the same way.

### Guilds

The Guilds tab lists every guild you've seen, with its size, its activity, how many
of its members you've grouped with and where they usually are. Click one for its class mix,
usual zones, busiest hours and the members you've met, or to search for everyone in it who is online.
**No guild** at the top of the list finds unguilded players for recruiting. Its Whisper button types
your recruit message into the chat box for you to send.

### Search and Insights

**Search** lists everyone you've seen, with when and where you last did. Filter it by date, source, zone,
class, level, guild, your stars, how often you've seen them, whether you've inspected them or which of your characters saw them; a filter that's on gets an outline. You can group the rows, save the view you
like, or export it as CSV.

**Insights** turns the same filters into charts: who you see and group with most, the busiest zones and guilds, and a
weekday-by-hour grid that runs from green to red the busier the hour.

To start over, press **Purge history…** on the Data page. It keeps the players you gave stars, a note, a tag or Always keep
unless you tick the box that deletes them too. **Clean up capital nameplates…**, above it, removes only the crowd your
nameplates picked up in cities. Both ask first.

### Skins and test mode

`/bwho skin` opens the skin picker. While it's up the window shows sample data so you can see each skin
on something real-looking; **Apply** keeps your pick, and closing without it puts everything back.
If you use EllesmereUI, Better Who can take its look instead of a skin. Tool window scale, on Settings → General → Window,
resizes the skin picker, the simulation panel, the export window and the debug windows.
`/bwho test` fills every tab with sample players so you can look around safely, and `/bwho sim` opens a
simulator that plays a busy `/who`, a guild search, a walk through town, a dungeon run, a group to rate or a card being filled in by a scan. Neither one touches your real
history.

Everything else is under **Settings → AddOns → Ka0s Better Who** (`/bwho` or `/bwho config`), and `/bwho help` (or `/betterwho
help`) lists every command.

## How Better Who works

Better Who only learns from what your own game client shows you. It never talks to other players'
addons and never sends anything over the addon channel.

- Sightings come from `/who` results, nameplates, your target, the player under your mouse and your
  group. In capital cities only the players you look up count unless you want more, so the crowd you walk past
  stays out of your history. You can also list zones to skip. Only your own faction is recorded, apart from people in
  your group.
- Each one holds the name, level, race, class, guild, zone and subzone, the time, and which of your
  characters saw them. Never a map position.
- The same player in the same zone within an hour counts once, unless they leveled or changed guild in
  between.
- Sightings are kept for 90 days and a player's summary for a year after you last saw them, for up to
  30,000 players (past that, the ones you haven't seen for the longest time go first). A very full history lets its oldest
  sightings go sooner. You can change both times on the
  Data page, and the change applies to every character. Anyone you gave stars, a note or a tag stays for good, and
  so does anyone you picked **Always keep** for in a card's More menu. Players you grouped, whispered, traded or dueled
  with, or who invited you or were invited by you, stay too, until you change that under **Never delete** on the Data page.
  Old entries are cleared a little at a time after you log in, so you won't feel it.
- Titles and guild ranks come from players you can see, so someone you only know from `/who` won't have
  one yet.
- When you group with someone, Better Who notes the dungeon. It also notes when you whispered,
  invited, traded or dueled, but never what was said. Out of combat it
  inspects your target and group members from time to time, and after a fight or at a ready check, to keep their gear, talents and statistics current, then
  players nearby when it has nothing else to do, one every ten seconds at most. Untick **Inspect nearby
  players** on the Card page if you'd rather it didn't.
- History, stars, notes, tags and saved searches belong to your account, so every character sees them.
  Settings follow your profile.

## FAQ

| Question | Answer |
| -------- | ------ |
| Why doesn't `/bw` open Better Who? | Another addon got there first, usually BigWigs. Better Who never takes a command away from another addon, so use `/bwho`. |
| Can I get the old `/who` back? | Untick **Replace /who output** on the Who page and `/who` behaves as it did without Better Who. Everything it finds is still recorded. |
| Does it share my history with anyone? | No. Nothing leaves your client, and no other player's addon is asked about anyone. |
| Why does a search keep asking me to click Continue? | The game only sends a `/who` when you click or press a key, so each part of a split search waits for you. It counts down first because a `/who` sent too soon gets no answer. |
| Does it work on Retail? | Not yet. Better Who is for WoW Forever for now, and a Retail version is planned for later. |

## Troubleshooting

| Symptom | Fix |
| ------- | --- |
| The window won't open | Check the addon is on with `/bwho enable`. Test mode and the simulator won't start in combat. |
| The window is off screen | Open the settings and press **Reset position** under Master controls. It puts the full card and the party summary back in the middle too. |
| Some gear on a card is dimmed with dots | Your game hadn't loaded that item yet. Target the player up close and press **Rescan** on the card. |
| A card says *Scan incomplete* | Part of the player was never read. Target them up close and press **Rescan** on the bar. In a fight, wait for its end. |
| A search says it's not complete | The server left a part unanswered. Press **Try again**. |
| Nothing new shows up on the Search tab | Check the Record switches and the Never record list on the Capture page. In capital cities only players you look up count, unless you pick another choice under **In capital cities** there. |
| Something looks wrong and I want to report it | Follow [Reporting a bug](#reporting-a-bug) below. |

## Reporting a bug

- Type `/bwho debug on` and reproduce the bug.
- Type `/bwho diagnostics`.
- If the debug window isn't open, open it with `/bwho debug`. Press **Copy**, copy the entire output, and include it with your bug report.

The report is added after the debug trace in the same window, so one copy carries both.

## Issues and feature requests

Bugs and feature requests are tracked at
[github.com/tusharsaxena/BetterWho/issues](https://github.com/tusharsaxena/BetterWho/issues).
Please file them there rather than in comments. That's where the project's whole to-do list
lives.

## Version History

| Version | Date | Highlights |
| ------- | ---- | ---------- |
| 2.3.0 | 2027-01-02 | - Added your own character to the history, which now keeps sightings for 90 days instead of 30. If yours was set to 30, it changes to 90<br>- Renamed the Search tab to Who, and the History tab to Search<br>- Cards now say which parts of a player haven't been scanned yet, and show a Rescan button while that player is close by<br>- Notes and tags are now saved only when you press Enter or Save. Anything you haven't saved stays in the box until you log out<br>- Fixed alchemists showing too much First Aid, and a very full history growing too large for the game to load |
| 2.2.0 | 2026-12-28 | - First release: `/who` in a window, with searches split past 50 players<br>- A history of every player you see, with notes, tags and stars<br>- Character cards with gear, talents, statistics and your time together, from chat and player menus<br>- What you know about a player in the game's own tooltip, and a summary when a group ends<br>- Saved searches, and tabs for guilds, history and insights |

## Credits

- Icons from [Open Iconic](https://github.com/iconic/open-iconic) by Waybury, MIT license.
