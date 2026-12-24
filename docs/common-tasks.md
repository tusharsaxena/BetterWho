# Common tasks — Ka0s Better Who

## Add a setting

- Add its default to `defaults/Profile.lua`.
- Register its row in the page file (`settings/General.lua`, or a new page) with a `group`, a
  `label` and a `desc`.
- Give it an `onChange` if something must react, and add the reaction to the module it belongs to.
- Run `lua tests/run.lua`: `test_schema` holds every row to the defaults tree.

## Add a slash verb

- Add `{verb, L["..."], handler}` to `NS.COMMANDS` in `settings/Slash.lua`.
- Add the description to `locales/enUS.lua` (`test_locale` fails until you do).
- If it is a feature verb, `test_disabled` checks it refuses on one line while disabled.
- Add the row to `docs/slash-dispatch.md`.

## Add a message

- Add it to `NS.MSG` in `core/Bus.lua` as `Ka0s_BetterWho_<PascalCase>`.
- Subscribe from a module's own bus target (`NS.NewBusTarget()`), never the addon object.

## Add a locale string

- Route it through `L["..."]`, the key being the English text, and add `L["..."] = true` to
  `locales/enUS.lua` in key order.

## Add a perf bucket

- Declare it in `core/PerfSetup.lua`, bracket the code in the gated shape (performance-§2), and add a
  case to `tests/test_perf.lua` that reaches it.
