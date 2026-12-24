# Module map — Ka0s Better Who

Every non-vendored file, in TOC load order (`BetterWho.toc`). The folder order is `libs` → `locales` →
`core` → `defaults` → `modules` → `settings` (layout-§1).

| File | Responsibility |
|---|---|
| `locales/enUS.lua` | `NS.L` and its key-on-miss fallback; every routed string |
| `core/Namespace.lua` | Version, chat prefix, `NS.Print`'s early form, the LibKa0s-missing line |
| `core/Compat.lua` | The client questions, the name readers, the world reads (combat, instance, group), the secret guard and the probed seams: `/who`, inspect, menus, classes, races and the level cap |
| `core/SimSetup.lua` | The simulator seam over `NS.Compat`, the Sim mode pair, the sample people |
| `core/MediaSetup.lua` | `NS.Icon` and `NS.MediaFont` over LibKa0s-Media-1.0 |
| `core/Constants.lua` | Brand, fonts, logo paths, the layers table, the window's geometry |
| `core/State.lua` | Session-only state: the debug flag and test mode |
| `core/EnvSetup.lua` | LibKa0s-Env-1.0: the client's metadata reads |
| `core/CoreSetup.lua` | LibKa0s-Core-1.0: printers, table helpers, `NS.Util` |
| `core/SkinSetup.lua` | The skin owner: the stored choice, the picker, the `skin` verb |
| `core/Bus.lua` | `NS.MSG` (strict) and the bus targets |
| `core/WidgetsSetup.lua` | LibKa0s-Widgets-1.0: fades, the footer, the search box, the context menu |
| `core/PoolSetup.lua` | LibKa0s-Pool-1.0 |
| `core/LifecycleSetup.lua` | LibKa0s-Lifecycle-1.0: the holds (`disabled`, `perf`) |
| `core/PerfSetup.lua` | LibKa0s-Perf-1.0: the `windowRender` bucket, `/bwho perf` |
| `core/DebugLogSetup.lua` | LibKa0s-DebugLog-1.0: the console and `/bwho diagnostics` |
| `core/BetterWho.lua` | The AceAddon: `OnInitialize`, `OnEnable`, the stand-down and stand-up, test mode |
| `core/Database.lua` | AceDB and the migration runner (`SCHEMA_VERSION` 1) |
| `core/LauncherSetup.lua` | LibKa0s-Launcher-1.0: the broker object and the minimap button |
| `defaults/Profile.lua` | The defaults tree, the only place a default is written |
| `modules/Store.lua` | `NS.Store`, the history store: the person key, the record and its cooldown, notes and tags, prune and the caps, forget, purge, the packed encoding |
| `modules/Window.lua` | The Better Who window: chrome, lock, fold, the two strips, the key binding |
| `modules/Sim.lua` | The simulator instance (`/bwho sim`), its refusals and panel |
| `modules/Diagnostics.lua` | This addon's sections of the diagnostics report |
| `settings/Schema.lua` | The schema instance and the one write seam |
| `settings/Slash.lua` | `NS.COMMANDS`, the dispatcher, the `/bw` claim |
| `settings/OptionsSetup.lua` | LibKa0s-Options-1.0's instance and the landing page |
| `settings/General.lua` | The General page: Master controls, Window, Skin, Keybindings |
| `settings/Profiles.lua` | The Profiles page (AceDBOptions) |

## Per-client features

| Feature | Retail | WoW Forever | Declared in |
|---|---|---|---|
| Every feature in this scaffold | yes | yes | nowhere: nothing differs yet |
| The person key | `Name-realm`, own realm filled in | the whole name, no realm | `modules/Store.lua` `Store.Key`, through `NS.Compat.RegionalNames` (forever-quirks-§4) |
| `/who` split lists: classes, races, level cap | 13 classes, 26 races, 90 | 9 classes, 8 races, 60 | `core/Compat.lua` seeds, picked once by `ClientKey()` (clients-§5) |

A character's name is read through `NS.Compat.UnitCharacterName`, which answers "First Surname" with no
realm on WoW Forever and the name and realm on Retail (forever-quirks-§4).
