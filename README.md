# Better Who (Retail and Forever)

![Interface](https://img.shields.io/badge/Midnight-12.1.7-purple)
![Interface](https://img.shields.io/badge/Forever-1.60.1-brown)
<br>
![License](https://img.shields.io/badge/License-MIT-orange)
![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)
![Tests](https://img.shields.io/badge/Tests-428%2F428_passing-green)

Better Who is a better `/who`. Type a search and the results land in a window you can sort,
filter and click through, instead of scrolling past in chat. Searches that hit the game's 50-player
limit get split into smaller ones, so you can keep going until you've seen everyone.

It also remembers. Every player you run into, through `/who` or out in the world, goes into a
history on your account. The next time a name looks familiar, shift-click it in chat and a small card
tells you when you last saw them, at what level, in which guild, and whether you've grouped before.
You can leave yourself a note and a tag or two. Group applicants get the same look-up button on
Retail.

Everything is set up under **Settings → AddOns → Ka0s Better Who**, or with `/bwho`.

Supports Retail and WoW Forever.

## Screenshots

Screenshots come with the first release.

## Usage

Type `/who` the way you always have. With Better Who on, the results open in its window instead of
the game's Who list and the chat. You can also open it with `/bwho show`, a key bound to **Toggle
Better Who window**, or the minimap button's menu. `/betterwho` works everywhere `/bwho` does, and so
does `/bw`, unless another addon already has it. BigWigs does, so most raiders will be typing `/bwho`.
If you open the game's own Who list by hand, Better Who docks beside it.

The Search tab takes everything `/who` understands: names, guilds, zones, classes, races and level
ranges. When a search comes back with 50 people, Better Who splits it by level, then class, then race,
and the progress line asks you to press **Continue** for the next part. The game only allows a search
on a click, so each part waits for yours. **Stop** keeps what you've found so far. The Filter menu
narrows the results without searching again, Group by sorts them into guilds, zones or classes, and
the column headers sort. A check mark under Known means you've met that person before.

Click any player to see their card on the right. The top strip shows who they are, their guild, and
tags like how often you've grouped. Below that you get their gear and item level from your last
inspect, the dungeons and loot you shared, where and when you've seen them, and on Retail their
Raider.IO score if you run that addon. Click the note line to write a note, and use **+ tag** to mark
someone good, caution or bad. Whisper, Invite and Add friend sit under the note, with Ignore, Inspect,
Copy name and Forget player in the **…** menu. Shift-clicking a name in chat, or picking **Better Who**
from a player's right-click menu, opens a smaller popup version of the card; **Open in Better Who**
takes you to the full one.

The other tabs work from your history. **History** lists every sighting, with filters for date,
source, zone, class, level, guild and which of your characters saw them; group the rows, save the
view you like, or export it as CSV. **Insights** turns the same filters into charts: who you see most,
the busiest zones and guilds, and a weekday-by-hour grid of when people are around. **Guilds** lists
every guild you've seen with its size and activity, and the No guild view finds unguilded players for
recruiting. Its Whisper button types your recruit message into the chat box for you to send.
**Saved** keeps searches you run often and tells you who's new, who's offline and who leveled since
last time. It can remind you on login with a chat link, and it never searches on its own.

Drag the window by its title bar, resize it from the corner, and click the padlock to lock it. The
minimize mark folds it down to its title bar. `/bwho skin` opens the skin picker. While it's up the
window shows sample data so you can see each skin on something real-looking; **Apply** keeps your
pick, and closing without it puts everything back. `/bwho test` fills every tab with sample players so
you can look around safely, and `/bwho sim` opens a simulator that plays a busy `/who`, a walk through
town or a dungeon run. Neither one touches your real history.

Everything else is under **Settings → AddOns → Ka0s Better Who**, and `/bwho help` (or `/betterwho
help`) lists every command.

## How Better Who works

Better Who only learns from what your own game client shows you. It never talks to other players'
addons and never sends anything over the addon channel.

- Sightings come from `/who` results, nameplates, your target, the player under your mouse and your
  group. You can leave out capital cities, or list zones to skip.
- Each one holds the name, level, race, class, guild, zone and subzone, the time, and which of your
  characters saw them. Never a map position.
- The same player in the same zone within an hour counts once, unless they leveled or changed guild in
  between.
- Sightings are kept for 30 days and a player's summary for a year after you last saw them, for up to
  30,000 players (past that, the ones you met longest ago go first). You can change both times on the
  Data page, and the change applies to every character. Anyone you gave a note or a tag stays for good.
  Old entries are cleared a little at a time after you log in, so you won't feel it.
- When you group with someone, Better Who notes the dungeon and the loot they got. Out of combat it
  inspects your target and group members from time to time to keep their gear current.
- History, notes, tags and saved searches belong to your account, so every character sees them.
  Settings follow your profile.

## FAQ

| Question | Answer |
| -------- | ------ |
| Why doesn't `/bw` open Better Who? | Another addon got there first, usually BigWigs. Better Who never takes a command away from another addon, so use `/bwho`. |
| Can I get the old `/who` back? | Untick **Replace /who output** on the Search page and `/who` behaves as it did without Better Who. Everything it finds is still recorded. |
| Does it share my history with anyone? | No. Nothing leaves your client, and no other player's addon is asked about anyone. |
| Why does a search keep asking me to click Continue? | The game only sends a `/who` when you click or press a key, so each part of a split search waits for you. |
| Does it work on WoW Forever? | Yes, the same download runs on Retail and WoW Forever. Raider.IO, talents and the Group Finder applicant button are Retail only. |

## Troubleshooting

| Symptom | Fix |
| ------- | --- |
| The window won't open | Check the addon is on with `/bwho enable`. Test mode and the simulator won't start in combat. |
| The window is off screen | Open the settings and press **Reset position** under Master controls. |
| A search says no reply came | The server throttles fast searches. Wait a moment and press **Continue**. |
| Nothing new shows up in History | Check the Record switches and the Never record list on the Capture page. Capital cities can be switched off there too. |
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
| 0.1.0 | unreleased | - First release: `/who` in a window, with searches split past 50 players<br>- A history of every player you see, with notes and tags<br>- The character card and the popup card from chat, player menus and Group Finder applicants<br>- Search, Saved, Guilds, History and Insights tabs<br>- Settings, skins, test mode and the simulator |

## Credits

- Icons from [Open Iconic](https://github.com/iconic/open-iconic) by Waybury, MIT license.
