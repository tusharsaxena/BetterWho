# Dependencies — Ka0s Better Who

What you need installed to build, run, test or release this addon. Commands are for
**WSL2 / Ubuntu** (the collection's development environment). How to *verify* the addon once
you are set up is `docs/testing.md`; this file only covers *what to install*.

Every entry says what needs it and how that is known.

## Runtime (in-game) — what a player needs

- **World of Warcraft: Retail** (12.1.x) **or WoW Forever** (1.60.x). `BetterWho.toc` carries one
  `## Interface: 120107, 16001` line and no load gating, so both clients list the addon
  (toc-file-§3, clients).
- **Nothing else.** Every library is vendored under `libs/` and committed (library-stack), so the
  player installs no separate library addon. `## OptionalDeps:` names the vendored libs for load
  ordering, not as things to download.
- **Optional: EllesmereUI.** A third-party addon, not required and not vendored. `## OptionalDeps:`
  also names it so it loads first when installed; with it present, the General page's Skin source
  can take this addon's look from EllesmereUI instead of a Ka0s skin (`core/SkinSetup.lua`).
- **Large data: the history** (performance-§14), the addon's own SavedVariables table `BetterWhoDB`. At its caps
  (30,000 people, 150,000 sightings) it is about 19 MB on disk and 55 MB in memory (measured headless, 2026-12-27).
  The client loads it with the addon, so no setting picks its moment. The one build over it at login is the key list
  (`NS.Store.Warm`, from `OnInitialize`, on the loading screen): 7 to 8 ms and 1.8 MB at the caps; `/bwho diagnostics`
  prints the player's own figures. Combat rule: the login build runs before the world is entered, and the prune armed
  after login waits for combat to end. Better Who reads no ForeverDB data; its CLAUDE.md declares `LibKa0s forever: no.`

The addon is not published on CurseForge yet: the TOC carries the project id line as a comment.

## Development — the contributor toolchain

| Tool | Version | Needed for | Evidence |
|---|---|---|---|
| `lua5.1` (+ `luac`) | **5.1 exactly** | the headless suite, `lua tests/run.lua` and `KA0S_KIT_CLIENT=forever lua tests/run.lua` | `tests/_kit/loader.lua` uses `setfenv` |
| `luacheck` | any recent | `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`, part of the green gate | `.luacheckrc` at the repo root |
| `lizard` | any recent | the `complexity` suite of `tests/_kit/run-automated-tests.sh`, which runs it over a sanitized shadow (automated-tests-§3) | `lizard --version` |
| `git` | any recent | the kit's eol, prose, layout-cap, skin-values, client-globals, toc-paths, ForeverDB-loads and vendor-sync suites read `git ls-files` | `tests/_kit/test_eol.lua`, `tests/_kit/vendor_sync.lua` |
| `ka0s-bounded` (dev-copilot plugin, `~/.claude/dev-copilot/bin/`) | the plugin's | runs `luacheck .` and `tests/_kit/run-automated-tests.sh` with bounds, as the green gate requires (testing-§15) | the CLAUDE.md gate line; `docs/testing.md` |

**Lua 5.1 is a requirement, not a preference.** The harness sandboxes each source file with
`setfenv`, which was removed in 5.2.

```sh
# Lua 5.1 and luacheck
sudo apt-get update
sudo apt-get install -y lua5.1 luarocks
sudo luarocks install luacheck

# lizard — via pipx, NOT pip (Ubuntu 24.04 marks its Python EXTERNALLY-MANAGED, PEP 668)
sudo apt-get install -y pipx
pipx ensurepath          # then open a new shell
pipx install lizard

# verify — each of these must print a version
lua5.1 -v
luacheck --version
lizard --version
git --version
```

## Release / assets

**One entry: Pillow**, and only for **regenerating** the logos. `media/logos/betterwho.logo.tga`
(300x300), `betterwho.logo.128.tga` (128x128, uncompressed 32-bit) and `betterwho.logo.jpg` are
committed, generated from `betterwho.logo.png` (2000x2000) with layout-§4's recipe
(`Image.open(src).convert("RGBA").resize((128, 128), Image.LANCZOS).save(out, format="TGA")`).
**None of this group is required to build, run or test the addon.**

```sh
sudo apt-get install -y python3-pil
python3 -c "import PIL; print(PIL.__version__)"
```

## Am I set up correctly?

```sh
lua tests/run.lua                                     # the suite, Retail profile — must be green
KA0S_KIT_CLIENT=forever lua tests/run.lua             # the suite, Forever profile — must be green
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .     # must be 0 warnings / 0 errors
~/.claude/dev-copilot/bin/ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle
                                                      # the sighted complexity report (release-time); never raw
                                                      # `lizard`, which is blind in Lua (automated-tests-§3)
```

See `docs/testing.md` for what those commands mean and when each is run.
