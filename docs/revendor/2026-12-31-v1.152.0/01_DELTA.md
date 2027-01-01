# Delta: LibKa0s v1.151.0 -> v1.152.0

The payload is the bytes of the local annotated tag v1.152.0, which is not on GitHub yet. The span takes in v1.151.1.

| File | Old | New |
|---|---|---|
| `Options.lua` | 44 | 46 |
| `OptionsWidgets.lua` | 50 | 52 |
| `OptionsSaveBox.lua` | 1 | gone |
| `WidgetsSaveBox.lua` | 1 | 3 |

`LibKa0s.xml` drops the file that went. Every other file and the test kit (revision 84) are the same bytes. The icons and
forever lines in `CLAUDE.md` are kept.

**Blockers:** the calls of `O.SaveBox` and `O.DropSaveDrafts` and their stand-ins, taken out in the same commit.
