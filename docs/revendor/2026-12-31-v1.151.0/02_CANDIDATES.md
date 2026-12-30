# Candidates: LibKa0s v1.150.0 -> v1.151.0

Read from the library's `CHANGELOG.md` block v1.151.0 and the two new `docs/api/` pages (Widgets and Options).

| Surface | What it is | Here |
|---|---|---|
| `W.SaveBox` and its four calls | A text box whose text is stored on Enter or Save, and shows whether it is | The note (`modules/CardView.lua`) and the "+ tag" line (`modules/Card.lua`), on both cards and the party summary |
| `O.SaveBox` | The same on an AceGUI box a page makes by hand | *Add a zone* (`settings/Pages.lua`) |
| `O.DropSaveDrafts` | Forgets the settings pages' unsaved text | The profile changed, copied and reset handlers (`core/BetterWho.lua`) |
| Every `dialogControl = "EditBox"` row | Is a save box | Delivered by the copy: `recruit.message` |

The release adds no module, so no whole-module adoption comes up.
