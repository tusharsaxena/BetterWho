# Better Who (Retail and Forever)

![Interface](https://img.shields.io/badge/Midnight-12.1.7-purple)
![Interface](https://img.shields.io/badge/Forever-1.60.1-brown)
<br>
![License](https://img.shields.io/badge/License-MIT-orange)
![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)
![Tests](https://img.shields.io/badge/Tests-375%2F375_passing-green)

Better Who is a better `/who`. You type a search and the results land in a list you can sort and
click through, instead of scrolling past in chat. It also remembers. Every player you run into, whether
through `/who` or out in the world, goes into a history, so the next time a name looks familiar you
can check where you saw them, when, and at what level.

Fair warning: this first version is only the frame. You get the window, the settings, the commands
and the minimap button. Search, history, the character card and insights come in the next releases,
and until then the window just tells you where they'll appear.

Supports Retail and WoW Forever.

## Screenshots

Screenshots come with the first release that has something to show.

## Usage

Type `/bwho` to open the settings, and `/bwho help` for the full list of commands. `/betterwho`
works too. `/bw` also works, unless another addon already uses it. BigWigs does, so most raiders
will be typing `/bwho`.

`/bwho show`, `/bwho hide` and `/bwho toggle` open and close the window. You can also bind a key
to **Toggle Better Who window** in the game's Keybindings. Drag the window by its title bar, resize
it from the corner, and click the padlock to lock it in place. The minimize mark folds it down to
its title bar.

`/bwho skin` opens the skin picker. While it is up, the window shows in test mode so you can see
each skin on it; **Apply** keeps your pick, and closing without it puts everything back. The same
choices live on the **Skin** tab in the settings.

`/bwho test` turns on test mode, which opens the window with a strip under the title bar telling you
nothing on screen is real. `/bwho sim` opens the simulator panel. Neither one saves anything.

Left-click the minimap button to open the settings. Right-click it for a quick menu: Enabled,
Locked, Test mode, Sim mode and Show window.

`/bwho disable` switches the addon off completely, without a reload, and `/bwho enable` turns it
back on. Everything else is under **Settings → AddOns → Ka0s Better Who**, and `/bwho help` (or
`/betterwho help`) lists every command.

## How Better Who works

Better Who only learns from what your own game client shows you. It never talks to other players'
addons and never sends anything over the addon channel. When the history arrives it will keep the
player's name, level, class, guild, zone and subzone for each sighting, and never a map position.
One player seen twice in the same zone within an hour counts as one sighting. Sightings older than
30 days are pruned, and you will be able to change that.

## FAQ

| Question | Answer |
| -------- | ------ |
| Why doesn't `/bw` open Better Who? | Another addon got there first, usually BigWigs. Better Who never takes a command away from another addon, so use `/bwho`. |
| Does it replace the game's Who tab? | No. The Social window's Who tab still works the way it always has. |
| Does it work on WoW Forever? | Yes. The same download runs on Retail and WoW Forever. |

## Troubleshooting

| Symptom | Fix |
| ------- | --- |
| The window won't open | Check the addon is on with `/bwho enable`. Test mode and the simulator won't start in combat. |
| The window is off screen | Open the settings and press **Reset position** under Master controls. |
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
| 0.1.0 | unreleased | - First build: the window, the settings, the slash commands, the minimap button, skins, test mode and the simulator's panel. Search, history, the character card and insights come next |

## Credits

- Icons from [Open Iconic](https://github.com/iconic/open-iconic) by Waybury, MIT license.
