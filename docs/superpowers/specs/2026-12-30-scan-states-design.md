# Scan states on the cards: design

Owner feedback of 2026-12-30. The look is `2026-12-30-scan-states-mockups.html` (approved: "Looks good go ahead").

## Intent

A card showed the same words for a part nobody had read and for one that was read and is empty. The two have to look
different, and a card with something missing has to offer the scan that would bring it.

## What a part says

| State | When | Words | Color |
|---|---|---|---|
| data | there is something to draw | none | |
| none | it was read, and there is nothing | "No gear worn", "No talent points spent", "No professions learned", "Nothing counted yet", "No boss kills", "No PvP yet" | `text.muted` |
| unread | it was not read | "Not scanned yet" | `sem.warn` |
| off | it is never read here | "Statistics are turned off", "Not shown by this game" | `text.muted` |

- Gear: a slot that is empty was read. One whose item has not loaded, or from an inspect before the states were kept, was
  not. With no slot read the whole part is unread.
- Talents: the stored inspect gains `unspent`, set when the client answered with no point in any tree. Trees clear it. A
  read without an answer keeps it at the same level and specialization, and another character's read drops it.
- Professions, Statistics and PvE are one read, `stats`. A read answered with blanks alone is now stored, empty. A read by
  an older list counts as read.
- PvP was read when the inspect holds `pvp`. The kills a statistic knows are drawn before that, and PvP is still missing.
- Whereabouts keeps its words: no scan fills it.

## The bar

Under the header, above the tags. With nothing missing there is none.

| Case | Title | Line | Rescan |
|---|---|---|---|
| in range | Scan incomplete | Not read: 2 gear slots, professions, statistics, PvE | yes |
| out of range or sight | the same | the line, then "Target them up close to rescan." | no |
| in a fight | the same | the line, then "You can rescan them after the fight." | no |
| the other faction | the same | the line, then "Players of the other faction cannot be inspected." | no |
| being read | Scanning… | Reading professions, statistics, PvE | no |
| never inspected | Not scanned yet | Gear, talents, professions, statistics and PvP are unknown | as above |

- In reach means the target, the focus or a group member. The mouse's unit is left out: it is gone on the way to the button.
- Your own character is always in reach, and the statistics setting does not rule it.
- A card on the screen with a bar is looked at once a second and painted again only on a change. Nothing is inspected by it.
  The range is not asked for in a fight, where the client blocks the call.
- With the statistics off they are not missing, and no text names them.
- A stranger's narrow card has the bar and no blocks.
- Someone shown and not kept has the bar as anyone does.
- In test mode one sample person counts as in range, so the button can be seen. A click prints the usual refusal.

## Where it lives

`modules/ScanState.lua` (pure: states, what is missing, words), `modules/ScanBar.lua` (the bar, its look and its timer),
`modules/CardData.lua` (`model.scan`) and `modules/CardSections.lua` (which words a block gets, and the bar's place).

## Not solved

A player who wears nothing reads as gear not scanned: the client answers the same for gear that has not arrived.
