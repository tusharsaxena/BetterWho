# Decisions

The owner decided the adoption for the whole collection on 2026-12-31 (Ka0sAddonsCommonTasks
`docs/2026-12-31-SAVE_BOXES/00_SPEC.md`), so nobody was asked again here.

| Candidate | Decision |
|---|---|
| `W.SaveBox` for the note and the tag line | adopt |
| `O.SaveBox` for *Add a zone* | adopt |
| `O.DropSaveDrafts` on a profile change, copy and reset | adopt |

Nothing was declined, so no issue is filed.

## The icons line

| Question | Decision |
|---|---|
| `LIB:icons`: drop `export` from the `LibKa0s icons:` line | yes, as recommended (the owner, 2026-12-31) |

Nothing draws that icon. `settings/General.lua:132` is a tool window's key, `modules/FilterBar.lua:223` is a text button,
and in the library the name is only a catalog entry (`Media.lua:102`) and a window key (`OptionsWindowTab.lua:68`).
