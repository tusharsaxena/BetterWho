local _, NS = ...
-- defaults/Profile.lua — the AceDB defaults tree, the only place a default is written
-- (savedvariables-§2). Every schema row's `default` reads it.

NS.defaults = {
    profile = {
        enabled = true,     -- the Enable Ka0s Better Who row (slash `enable` / `disable`)
        scale   = 1,        -- the Better Who window's scale (0.5 .. 2)
        alpha   = 1,        -- the Better Who window's opacity (0 .. 1)
        locked  = false,    -- the Better Who window cannot be dragged or resized while true
        -- The General > Window tab (options-ui-§24): windows fade in on show and out on hide, the
        -- durations in seconds (0 = no fade). LibKa0s-Widgets-1.0's fader reads this table at every
        -- show and hide (W.RegisterFade, core/WidgetsSetup.lua); the library's own windows follow it.
        general = { fade = true, fadeIn = 0.2, fadeOut = 0.2 },
        -- The window (modules/Window.lua). Its drop point and size are drag- and resize-only state no
        -- control sets (`point`, `size`), written by modules/Window.lua alone (architecture-§5's
        -- named-owner rule; docs/ARCHITECTURE.md names the writer), with no default: it opens
        -- centered at C.WINDOW's size. `minimized` is the window folded to its title bar (the minimize
        -- mark's state, stored like the lock and written by modules/Window.lua alone). `tab` is the
        -- window's active tab (modules/MainWindow.lua's MW.TABS), written by modules/MainWindow.lua alone.
        window = { minimized = false, tab = "search" },
        -- The full card's drop point is drag-only state too (`popup.point`), written by
        -- modules/Popup.lua alone, with no default: it opens at the screen's center.
        -- The Search tab (modules/SearchTab.lua, the only writer of these three): the results' sort column (one of
        -- NS.SearchTab.COLUMNS' keys), its direction, and the grouping (none, guild, zone or class).
        -- `replyTimeout` (the Search page's *Reply timeout*, settings/PageRows.lua): seconds the /who
        -- runner waits for a reply before it counts as lost (modules/WhoRunner.lua).
        search = { sort = "name", desc = false, groupBy = "none", replyTimeout = 5 },
        -- The history store's rules (modules/Store.lua, spec §6.3 and §6.5). `capture.cooldown`: a
        -- sighting of the same person in the same zone inside this many seconds is a dedupe.
        -- Where capture is on (modules/Capture.lua, spec §6.4): `who` records /who rows, `world`
        -- every unit source (nameplates, target, mouseover, group, inspect), `cities` who
        -- of them in a capital city (defaults/Capitals.lua): "all", "skipPlates" (everyone but nameplates) or
        -- "lookups" (only a /who and what the player asks for by hand), and `zones` lists the zones never recorded, by name
        -- (no sighting, no contact and no stranger's inspect; groups with you are kept).
        -- `inspect` inspects the target and group members by itself, out of combat (modules/Inspect.lua;
        -- the card's Inspect asks whatever it says), and `inspectNearby`, under it, the players on
        -- nameplates and under the mouse too, when nothing else waits. `statistics` reads an inspected
        -- player's statistics too. `reinspect`: seconds before an automatic inspect asks for the same person again (modules/Inspect.lua's TTL).
        capture = { cooldown = 3600, who = true, world = true, cities = "lookups",
            zones = {}, inspect = true, inspectNearby = true, statistics = true, reinspect = 3600 },
        -- The ways in that hook the game (spec §3, modules/WhoHook.lua and modules/Hooks.lua; each its own switch, spec §3's
        -- last line). `who` is *Replace /who output*: a typed /who runs in Better Who, and Blizzard's Who
        -- list and the chat's /who lines stay quiet while Better Who searches; off, Blizzard's /who is
        -- untouched. `whoFrame` opens Better Who beside the Who list the player opens by hand. The full
        -- card's ways in (modules/Hooks.lua): `shiftClick` a shift-clicked player name in chat,
        -- `chatMenu` and `unitMenu` the Better Who entry on the chat-name and unit-frame menus,
        -- `applicant` the look-up button on Group Finder applicants (Retail only).
        -- The Guilds tab's recruiting view (modules/Guilds.lua, spec §8): `message` is what Whisper types
        -- into the chat box, `{name}` standing for the player's name; it is never sent by itself.
        recruit = { message = "Hi {name}! My guild is recruiting. Would you like an invite?" },
        -- The party summary (modules/PartyRun.lua decides when, modules/PartySummary.lua draws it): `show` is
        -- "window" or "notice"; `dungeon`, `raid`, `world` and `battleground` the groups it asks about;
        -- `minMinutes` the shortest one; `roleTags` tags each member with the role they had.
        party = { enabled = true, show = "window", dungeon = true, raid = true, world = true, battleground = true,
            minMinutes = 2, roleTags = true },
        -- The unit tooltip's block about a player (modules/UnitTip.lua): `combat` shows it in combat too,
        -- `modifier` is the key it waits for ("none", "shift", "ctrl", "alt"), `rating` the stars beside its title. `order`
        -- and `when` hold what the player changed about its lines (modules/TipLines.lua), so both start empty.
        tooltip = { enabled = true, combat = true, modifier = "none", rating = true, order = {}, when = {} },
        hooks = { who = true, whoFrame = true, shiftClick = true, chatMenu = true, unitMenu = true, applicant = true },
        skin = {
            source      = "ka0s",                     -- Ka0s skins, or EllesmereUI
            skin        = NS.DEFAULT_SKIN or "ka0s",  -- the library's per-client default
            ignorePanel = true,                       -- skinning-§3: the settings panel keeps the client look by default
            ignoreFonts = false,
            font        = "",                         -- a LibSharedMedia key; "" keeps the skin's
            texture     = "",                         -- a LibSharedMedia key; "" keeps the skin's
            outline     = "hud",
            pickerSeen  = false,                      -- the first-run skin picker was closed here
        },
    },
    -- 0, never the current version: AceDB strips a value equal to its default at logout and
    -- backfills it onto legacy accounts (savedvariables-§1). minimap is LibDBIcon's own table,
    -- shared with the Minimap button row (launcher-§3).
    -- `retention` is account-wide (the owner's ruling of 2026-12-25), like the history it prunes: raw sightings
    -- are kept `sightingsDays`, a person's summary `peopleDays` after they were last seen, and at most
    -- `perPerson` sightings per person (newest kept). Schema step 3 (core/Database.lua) lifted it out of the profiles.
    -- `retention.keep` is who the clean-up never deletes, however long unseen (modules/StoreKeep.lua), as the owner
    -- ruled (2026-12-27): grouped with the player at least `groupedMin` times, in contact, in one of their guilds, inspected
    -- and not in passing, seen at least `oftenMin` times.
    global = { schemaVersion = 0, minimap = { hide = false },
        retention = { sightingsDays = 30, peopleDays = 365, perPerson = 50,
            keep = { grouped = true, groupedMin = 1, contact = true, guild = false, inspected = false, often = false, oftenMin = 10 } } },
}
