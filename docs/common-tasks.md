# Common tasks — Ka0s Better Who

## Add a setting

- Add its default to `defaults/Profile.lua`.
- Register its row in the page file (`settings/General.lua`, or a feature page's rows in
  `settings/PageRows.lua`) with a `group`, a `label` and a `desc`.
- Give it an `onChange` if something must react, and add the reaction to the module it belongs to.
- Run `lua tests/run.lua`: `test_schema` holds every row to the defaults tree. Add the row to
  `docs/settings-panel.md` and `docs/schema.md`, and a smoke check to `docs/smoke-tests.md`.

## Add a slash verb

- Add `{verb, L["..."], handler}` to `NS.COMMANDS` in `settings/Slash.lua`.
- Add the description to `locales/enUS.lua` (`test_locale` fails until you do).
- If it is a feature verb, `test_disabled` checks it refuses on one line while disabled.
- Add the row to `docs/slash-dispatch.md`.

## Add a message

- Add it to `NS.MSG` in `core/Bus.lua` as `Ka0s_BetterWho_<PascalCase>`.
- Subscribe from a module's own bus target (`NS.NewBusTarget()`), never the addon object.
- Add its row (sender, payload, receivers) to `docs/message-bus.md`, and its key to the list in
  `tests/test_docs.lua` `docs_message_bus`, which fails until both name it.

## Add a control to a window

- A list's row takes `NS.UI.ListRow` for its stripe, hover and picked look.
- Make it with `NS.UI.Button` or `NS.UI.Checkbox` (`core/UI.lua`), with its `tip` in the options. The
  surface's next step takes `primary = true`; Continue and Stop take `tone`. An arrow beside the words is
  `mark`, an icon's name, never a typed character.
- Anything else a player can hover (a box, a header, a row) takes `NS.Tip.Attach(frame, text, title,
  place)`, `place` `"chrome"` for a bar's or a modal's control.
- Words that are data and no control (a count, a figure, a footer's line) take `NS.UI.HoverText(host, fs, text, title,
  place)`: a hover over the font string `fs` that lets a click through and says nothing while `fs` is empty. A section's
  title, an empty line, a field's label and loading words have none.
- A menu's row takes `tooltip`, a plain sentence of what it does; one that names the row is `NS.FilterBar.LabelTip(words)`,
  read at the hover. A row that opens a submenu has none: it would open over the submenu.
- **How a tooltip reads.** One plain sentence stays a sentence. Two facts or more are a list of lines, made with
  `core/Tip.lua` and never put together from `"%s: %s"` and line breaks (`tests/test_tips.lua` `tips_facts` finds those):
  - `Tip.Fact(label, value, color)`: a bullet, the label in the title's gold, the value in the body color or its own
    (`sem.info` for how someone was seen, `sem.good` for a level gained and for won, `sem.bad` for lost, `text.accent`
    for a rating). It is nil without a value, so put facts in `Tip.List(...)`, which leaves those out.
  - `Tip.Line(text, color)`: a bullet without a label. `Tip.Head(label)` with `Tip.Point(text)` under it: a list in a fact.
  - `Tip.Hint(text)`: what a click does, last, after a gap, muted.
  - A player's name in a title or a value is `Tip.Person(name, class)`, their class's color; a class is colored with
    `Tip.Class(token)`.
  - The bullet is U+2022, which every font LibKa0s ships has. The colors are read at the hover, so a skin switch shows
    at once.
- A player's name takes `NS.Compat.ClassColor`; everything else a skin token.

## Add a section to the cards

- Put its model in `modules/CardData.lua`'s `Build`, left out without data.
- Add its id to `CS.ORDER` and `CS.ROWS` in `modules/CardSections.lua` (and to `room` when it keeps its place with
  nothing to show; one that a scan fills goes in `modules/ScanState.lua` too), with a line that builds it and one that paints it from
  `NS.CardView`'s pieces (`BuildSection`, `PaintLines`, `PaintPairs`, `AddLink`). Both cards show it.
- Give it sample data (below), and cover it in `tests/test_card.lua` and `tests/test_popup.lua`.

## Add a window over the cards

- `NS.Modal.New{ name, title, width, height, build, paint }` from a file of its own that loads after
  `modules/Modal.lua`; its header has the contract. Open it from a control on a card, never by itself, and pass
  `Open` the card's `opts.owner`, so it closes with that window: that keeps it a companion window
  (standalone-windows), with the close mark alone. The test and sim strips come with it.

## Add a statistic

- Add a row to this client's list in `defaults/Statistics.lua` (its id, section and label), and the label to
  `locales/enUS.lua`. An id that exists on one client only goes in that client's list. The read, the store and
  the window need nothing else; `tests/test_statistics.lua` holds each row whole and once.
- One for the statistics window alone goes in WoW Forever's `sheet()` in that file, in one of the window's own sections
  (`reputation`, `gear`, `collection`, `duels`, `battlegrounds`), with `since`, the new `NS.STATISTICS_REV`: a player read
  before then shows it as *not known* and not as 0. A new section also goes in `SHEET` (`modules/Statistics.lua`) and in a
  column of `modules/StatsWindow.lua`. Give it a sample figure in `modules/TestData.lua` (`FIGURE`).
- A new boss kill goes in `bosses.kinds` under its kind (`dungeon`, `raid10`, `raid20`, `raid40`, `raid`), on WoW Forever in
  its place's entry with the place's level, which orders the window. A new kind needs a row in `bosses.sections`. On Retail the
  client lists them by itself, and one in no kind shows under *Other bosses*. The boss and the place come from the client's title.
- Raise `NS.STATISTICS_REV` with it, so that players read before are read once more.
- If the client answers it with another statistic's figure added, as WoW Forever does with First Aid and Alchemy, name the
  pair in the client's `adds` in that file.

## Add a tab or its right pane

- `NS.MainWindow.RegisterTab(key, spec)` from the tab's own file: `build` and `refresh` for the list,
  `footer`, `pick` (the empty right pane's line), `detail` for a view of the tab's own there, or `wide`
  for a tab with no right pane. `modules/MainWindow.lua`'s header has the contract.

## Add a locale string

- Route it through `L["..."]`, the key being the English text, and add `L["..."] = true` to
  `locales/enUS.lua` in key order.

## Add a perf bucket

- Declare it in `core/PerfSetup.lua`, bracket the code in the gated shape (performance-§2), and add a
  case to `tests/test_perf.lua` that reaches it.

## Add to the test mode sample world

- Write it in `modules/TestData.lua`'s `Build` through the store's own writers (never into the root's
  tables by hand), so the window draws it through the real path. A person comes from the library
  (`TD.People`), never a name of the addon's own; a guild starts Sample or Mock and has at most 24 letters; a zone is a
  real place on both clients; an item names a real id (`TD.GEAR`). A new state a screen can show (a slot
  not loaded yet, a stranger) gets a sample of its own and a case in `tests/test_testdata.lua`.

## Add a simulator scenario

- Add its def to `modules/SimScenario.lua` (`label`, `people`, a pure `timeline` of steps with an
  `op`) and its name to `SC.names`. An op changes the session's world and fires the client's events
  through `NS.Sim:Fire`; it never calls a store writer. A world read it needs is a provider there, and
  an outward member is guarded in `core/SimSetup.lua`. Cover it in `tests/test_sim.lua`, the byte-
  identical case included.
