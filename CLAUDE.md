# CLAUDE.md — Ka0s Better Who

**Ka0s WoW addon.** Adheres to the **Ka0s WoW Addon Standard** —
https://github.com/tusharsaxena/WowAddonStandards

## Standards compliance (read first)

This repo is built to the **Ka0s WoW Addon Standard** (URL above). All development here — features,
refactors, doc changes — MUST conform to it. The standard is the source of truth for layout, TOC
shape, the Ace substrate, schema-driven settings, slash/prefix conventions, locales, Compat,
tests/lint, and doc structure.

**If a change would deviate from the standard, STOP and flag the deviation explicitly.** Do not
silently deviate and do not silently "fix" to match. Surface it and let the user decide which of
two things it is:

1. **An accepted deviation** — this addon intentionally differs; record it as a row in
   `docs/ARCHITECTURE.md` -> `## Documented deviations`, shaped
   `| Rule | What differs | Why | Decided | Re-check trigger |`, where Rule is the `filename-§N`
   reference. That register is the single home: a deviation not in it is not ratified.
2. **A change to the standard itself** — the standard's definition should evolve; the update
   belongs upstream in the WowAddonStandards repo, after which this addon conforms to the new rule.

When in doubt, treat standard conformance as a hard requirement and ask.

Start here, then read the docs:

- **`docs/ARCHITECTURE.md`** — module map, settings schema, message bus, slash surface, event
  wiring, taint notes, known limitations, documented deviations. What this addon actually is.
- **`docs/testing.md`** — how to verify: the headless harness, lint, and the green commit gate.
- Topic detail in `docs/` — **Tier 1 is always present**: `scope.md`, `module-map.md`, `schema.md`,
  `settings-panel.md`, `data-flow.md`, `common-tasks.md`. `docs/ARCHITECTURE.md` -> `## Documentation map`
  lists every page under `docs/` and says which conditional ones do not apply here (documentation-§3).
- **`DEPENDENCIES.md`** — the toolchain contract: what to install to build, run, test or release.

**WoW Forever only** (roster Clients `Forever`, clients-§9; the owner's decision of 2026-12-27, a Retail port later).
Green gate before every commit: `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed; clients-§6; pinned in-repo by
`tests/client_pin.lua`, so a bare run is Forever too), and `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0; the kit bounds the suite
on load, `luacheck` loads no kit, so it runs through the bounded runner, testing-§15), and no authored
`.lua` over 1500 lines (layout-§1). Never edit `libs/` or `tests/_kit/` (vendored; re-vendor instead).
Never auto-stage/commit/push and never bump the version without an explicit instruction.

## Retail code is dead code (for now)

The addon ships on WoW Forever alone, and its TOC keeps Retail from listing it. The Retail branches and data are still here
on purpose, for the port (BetterWho#11). **None of it runs, and no test covers it.** It is every `ForClient({ "retail" })`,
`IsRetail`, `clients = { "retail" }` and `retail = ` list; the larger pieces are marked, so `grep -rn "RETAIL, DEAD CODE"`
finds them.

- **Do not** extend it, fix it, test it or tune it, and do not add new Retail branches: build for WoW Forever.
- **Do not** delete it either: the owner keeps it until the port (`docs/ARCHITECTURE.md` -> `## Documented deviations`).
- When a change breaks the shape it depends on, change it the least that keeps it loading, and note it on #11.
- Do not trust it: it last ran on Retail at `392f8a3`. The port re-checks all of it.

## Vendored LibKa0s — the provenance line

Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.151.0 (MIT).
LibKa0s icons: chevron-down, chevron-left, chevron-right, chevron-up, clear, close, confirm, copy, expand, external-link, eye, info, lock, minimise, move, reset, search, segment, settings, sort-down, sort-up, star, unlock, volume-high.
LibKa0s forever: no.

That line is the single answer to "which LibKa0s does this build carry?", and it is machine-read:
`tests/test_vendor_sync.lua` reads it out of **this file** and compares both vendored payloads —
`libs/LibKa0s/` and `tests/_kit/` — against that tag in the sibling LibKa0s checkout. The icons line
under it names exactly the icons `libs/LibKa0s/media/icons/` ships (pruned with the tag's own
`tools/prune-icons.lua`); `LibKa0s forever: no.` says this addon reads neither LibKa0s-ForeverDB-1.0
nor LibKa0s-Recipes-1.0, so `LibKa0sForever.xml` and its files are pruned and the TOC never names
that aggregate. The tag moves **in the same commit as the vendored bytes**.

**`docs/agent-context.md` does not exist in this repo and MUST NOT be created** (documentation-§3,
anti-pattern #49): the new-addon context pack is fetched at scaffold time and never stored. This
root `CLAUDE.md` is the repo's only agent brief.
