-- tests/test_settings.lua — the seven feature pages (BW-SETTINGS; settings/PageRows.lua and
-- settings/Pages.lua): Capture, Search, Card, Party Summary, Tooltip, Recruit and Data, between
-- General and Profiles.
--
-- Each new setting is pinned the way options-ui-§28 asks: its default reproduces what the addon did
-- before the row existed (§26), a `/bwho set` past its range is held inside it, and the value
-- reaches the decision it names (the capture switches, the hooks' Sync, the runner's timeout, the
-- inspect delay, the recruit message, the retention). The page acts are pinned too: the Capture
-- page's Defaults confirms before it empties the zone list (options-ui-§13), a shorter retention asks
-- before anything is deleted, and Purge history… confirms and refuses in combat (options-ui-§2).

local T = _G.BW_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local FEATURE_PAGES = { "capture", "search", "card", "party", "tooltip", "recruit", "data" }

-- Every feature row's path and the value the addon used before the row existed (§26): the literal
-- the code held, or the defaults tree's value the modules already read. Inspect nearby players came with
-- its feature, on by default as the UX redesign's spec sets it (2026-12-26); Read
-- statistics when inspecting as the second feedback round does; In capital cities starts at the players
-- looked up alone, and who the clean-up never deletes with those grouped with and in contact, as the owner ruled (2026-12-27). The party
-- summary's and the unit tooltip's came with their features too, on as the owner ruled (2026-12-26).
local TODAY = {
    ["capture.who"] = true, ["capture.world"] = true, ["capture.cities"] = "lookups",
    ["capture.cooldown"] = 3600, ["capture.inspect"] = true, ["capture.reinspect"] = 3600,
    ["capture.inspectNearby"] = true, ["capture.statistics"] = true,
    ["search.replyTimeout"] = 5,
    ["hooks.who"] = true, ["hooks.whoFrame"] = true, ["hooks.shiftClick"] = true, ["hooks.chatMenu"] = true,
    ["hooks.unitMenu"] = true, ["hooks.applicant"] = true,
    ["recruit.message"] = "Hi {name}! My guild is recruiting. Would you like an invite?",
    ["global.retention.sightingsDays"] = 90, ["global.retention.peopleDays"] = 365,
    ["global.retention.perPerson"] = 50,
    ["global.retention.keep.grouped"] = true, ["global.retention.keep.groupedMin"] = 1,
    ["global.retention.keep.contact"] = true, ["global.retention.keep.guild"] = false,
    ["global.retention.keep.inspected"] = false, ["global.retention.keep.often"] = false,
    ["global.retention.keep.oftenMin"] = 10,
    ["party.enabled"] = true, ["party.show"] = "window", ["party.dungeon"] = true, ["party.raid"] = true,
    ["party.world"] = true, ["party.battleground"] = true, ["party.minMinutes"] = 2, ["party.roleTags"] = true,
    ["tooltip.enabled"] = true, ["tooltip.combat"] = true, ["tooltip.modifier"] = "none",
    ["tooltip.rating"] = true,
}

local function rowsOn(NS, page)
    local out = {}
    for _, row in ipairs(NS.Schema) do
        if row.page == page and row.type ~= "note" then out[#out + 1] = row end
    end
    return out
end

-- Each page's rows as "subsection: label, label", in order, as the approved mockup lays them out.
local function outline(NS, page)
    local out, last = {}, nil
    for _, row in ipairs(rowsOn(NS, page)) do
        if row.subgroup ~= last then
            out[#out + 1] = tostring(row.subgroup) .. ": " .. row.label
            last = row.subgroup
        else
            out[#out] = out[#out] .. ", " .. row.label
        end
    end
    return out
end

local function tipOf(row)
    local tip = row.tooltip or row.desc
    if type(tip) == "function" then tip = tip(row) end
    return tip
end

-- Show page `key` and answer its ctx (the library's suite seam).
local function showPage(NS, key)
    local ctx = NS.Helpers.__panelFor(key)
    assertTrue(ctx ~= nil, "page " .. key .. " was built")
    ctx.panel:Show()
    ctx.panel:__fire("OnShow")
    return ctx
end

local function clickTab(ctx, key)
    for _, b in ipairs(ctx.__tabLayout.buttons) do
        b:__fire("OnClick")
        if ctx.activeTab == key then return end
    end
    error("no tab " .. tostring(key))
end

test("settings: the pages register General, the seven feature pages, then Profiles", function()
    local NS = T.enableAddon()
    local keys = {}
    for _, page in ipairs(NS.Helpers.__pages()) do keys[#keys + 1] = page.key end
    -- red under: the feature pages registered after Profiles, or one of them missing
    assertEqual(table.concat(keys, ","), "general,capture,search,card,party,tooltip,recruit,data,profiles")
end)

test("settings: every feature row defaults to what the addon did before the row (options-ui-§26)", function()
    local NS = T.NS
    local seen = 0
    for path, today in pairs(TODAY) do
        local row = NS.FindSchemaRow(path)
        assertTrue(row ~= nil, path .. " has a row")
        seen = seen + 1
        -- red under: a default "improved" in the row or the defaults tree
        assertEqual(row.default, today, path .. "'s row default")
        local tree, rel = NS.defaults.profile, path
        if path:sub(1, 7) == "global." then tree, rel = NS.defaults.global, path:sub(8) end
        assertEqual(NS.ResolvePath(tree, rel), today, path .. " in defaults/Profile.lua")
    end
    local zones = NS.FindSchemaRow("capture.zones")
    assertTrue(zones ~= nil and type(zones.default) == "table" and #zones.default == 0, "the zone list starts empty")
    -- red under: a line order stored as the default, which a later version's new line would shuffle
    for _, path in ipairs({ "tooltip.order", "tooltip.when" }) do
        local row = NS.FindSchemaRow(path)
        assertTrue(row ~= nil and type(row.default) == "table" and next(row.default) == nil, path .. " starts empty")
    end
    assertEqual(seen, 38)
end)

test("settings: every feature row has a group, a tooltip with its default, and a range with a unit on a number", function()
    local NS = T.NS
    for _, page in ipairs(FEATURE_PAGES) do
        local rows = rowsOn(NS, page)
        assertTrue(#rows > 0, page .. " has rows")
        for _, row in ipairs(rows) do
            assertTrue(type(row.group) == "string", row.label .. " has a group")
            local tip = tipOf(row)
            -- red under: a tooltip with no default sentence (options-ui-§32)
            assertTrue(type(tip) == "string" and tip:find("Default: ", 1, true) ~= nil, row.path .. " says its default")
            if row.type == "number" then
                assertTrue(type(row.min) == "number" and type(row.max) == "number" and type(row.step) == "number",
                    row.path .. " has min, max and step")
                assertTrue(row.default >= row.min and row.default <= row.max, row.path .. "'s default is in range")
                assertEqual((row.default - row.min) % row.step, 0, row.path .. "'s default is on a step from min")
            end
        end
    end
end)

test("settings: a /bwho set past a number row's range is held inside it (options-ui-§28)", function()
    local NS = T.enableAddon()
    for _, path in ipairs({ "capture.cooldown", "search.replyTimeout", "capture.reinspect", "global.retention.perPerson" }) do
        local row = NS.FindSchemaRow(path)
        NS.Slash:OnSlash("set " .. path .. " 999999")
        local v = NS.GetSetting(path)
        -- red under: a row with no max (the CLI stores anything)
        assertTrue(v >= row.min and v <= row.max, path .. " stayed in range, got " .. tostring(v))
        NS.SetByPath(path, row.default)
    end
end)

test("settings: the Hooks and Search switches reach their Sync", function()
    local NS = T.enableAddon()
    local who, hooks = 0, 0
    local realWho, realHooks = NS.WhoHook.Sync, NS.Hooks.Sync
    NS.WhoHook.Sync = function() who = who + 1 end
    NS.Hooks.Sync = function() hooks = hooks + 1 end
    NS.SetByPath("hooks.who", false)
    NS.SetByPath("hooks.whoFrame", false)
    NS.SetByPath("hooks.applicant", false)
    NS.WhoHook.Sync, NS.Hooks.Sync = realWho, realHooks
    -- red under: a hooks row with no onChange
    assertEqual(who, 2, "Replace /who output and Open beside the Who list re-sync the Who list")
    assertTrue(hooks >= 1, "the applicant switch hides or shows the buttons")
    assertFalse(NS.db.profile.hooks.who)
end)

test("settings: Master scale, Master opacity and Reset position name everything they reach", function()
    local NS = T.enableAddon()
    for _, path in ipairs({ "scale", "alpha" }) do
        local tip = tipOf(NS.FindSchemaRow(path))
        -- red under: a sentence that names the Better Who window alone, after one about the whole addon
        assertTrue(tip:find("Covers the Better Who window, the full card, the party summary and its small notice, and the windows opened from a card.", 1, true) ~= nil, tip)
    end
end)

test("settings: the applicant row is Retail's alone", function()
    local row = T.NS.FindSchemaRow("hooks.applicant")
    assertEqual(table.concat(row.clients or {}, ","), "retail")
end)

test("settings: Reply timeout reaches the runner and the shift-click's wait, on every route", function()
    local NS = T.enableAddon()
    assertEqual(NS.WhoRunner.TIMEOUT, 5, "today's timeout")
    assertEqual(NS.Hooks.REPLY_WINDOW, 7, "today's shift-click wait: the timeout plus 2")
    NS.SetByPath("search.replyTimeout", 9)
    -- red under: the row's onChange left out (the runner keeps 5)
    assertEqual(NS.WhoRunner.TIMEOUT, 9)
    assertEqual(NS.Hooks.REPLY_WINDOW, 11)
    NS.db:ResetProfile()
    -- red under: the profile callback not refreshing the cache (options-ui-§29)
    assertEqual(NS.WhoRunner.TIMEOUT, 5, "a profile reset puts the default back")
end)

test("settings: Re-inspect delay reaches the inspect cache's wait, and grays while auto inspect is off", function()
    local NS = T.enableAddon()
    assertEqual(NS.Inspect.TTL, 3600, "today's wait")
    NS.SetByPath("capture.reinspect", 600)
    assertEqual(NS.Inspect.TTL, 600)
    local row = NS.FindSchemaRow("capture.reinspect")
    assertFalse(row.disabledIf(row), "live while Inspect automatically is on")
    NS.SetByPath("capture.inspect", false)
    assertTrue(row.disabledIf(row), "grayed while Inspect automatically is off")
    assertTrue(tipOf(row):find("Needs Inspect automatically.", 1, true) ~= nil, "the Needs tail")
    local inspect = NS.FindSchemaRow("capture.inspect")
    NS.SetByPath("capture.inspect", true)
    NS.SetByPath("capture.world", false)
    assertTrue(inspect.disabledIf(inspect), "Inspect automatically grays while Record in the open world is off")
    NS.SetByPath("capture.world", true)
    NS.SetByPath("capture.reinspect", 3600)
end)

test("settings: Inspect nearby players sits under Inspect automatically and depends on it", function()
    local NS = T.enableAddon()
    local row = NS.FindSchemaRow("capture.inspectNearby")
    assertTrue(row ~= nil, "the row")
    assertEqual(row.default, true)
    local paths = {}
    for _, r in ipairs(rowsOn(NS, "card")) do paths[#paths + 1] = r.path end
    -- red under: the ways to open the card behind the inspects, or on a page of their own
    assertEqual(table.concat(paths, ","), "hooks.shiftClick,hooks.chatMenu,hooks.unitMenu,hooks.applicant,"
        .. "capture.inspect,capture.inspectNearby,capture.statistics,capture.reinspect")
    assertTrue(tipOf(row):find("Needs Inspect automatically.", 1, true) ~= nil, "the Needs tail")
    assertFalse(row.disabledIf(row))
    NS.SetByPath("capture.inspect", false)
    assertTrue(row.disabledIf(row), "grayed while Inspect automatically is off")
    NS.SetByPath("capture.inspect", true)
    NS.SetByPath("capture.world", false)
    assertTrue(row.disabledIf(row), "and while Record in the open world is off")
    NS.SetByPath("capture.world", true)
end)

test("settings: Read statistics when inspecting depends on Inspect automatically, as Inspect nearby players does", function()
    local NS = T.enableAddon()
    local row = NS.FindSchemaRow("capture.statistics")
    assertTrue(tipOf(row):find("Needs Inspect automatically.", 1, true) ~= nil, "the Needs tail")
    for _, path in ipairs({ "capture.inspect", "capture.world" }) do
        assertFalse(row.disabledIf(row), "live while " .. path .. " is on")
        NS.SetByPath(path, false)
        -- red under: a row that ignores the switch above it
        assertTrue(row.disabledIf(row), "grayed while " .. path .. " is off")
        NS.SetByPath(path, true)
    end
end)

test("settings: In capital cities is one dropdown of three choices, and says what still works there", function()
    local NS = T.enableAddon()
    local paths = {}
    for _, r in ipairs(rowsOn(NS, "capture")) do paths[#paths + 1] = r.path end
    assertEqual(table.concat(paths, ","), "capture.who,capture.world,capture.cities,capture.cooldown,capture.zones")
    local row = NS.FindSchemaRow("capture.cities")
    assertEqual(row.widget, "Dropdown")
    local values = {}
    for _, v in ipairs(row.values) do values[#values + 1] = v.value .. "=" .. v.text end
    assertEqual(table.concat(values, "|"),
        "all=Everyone|skipPlates=Everyone but nameplates|lookups=Only players you look up")
    for _, word in ipairs({ "/who", "hift%-click", "menu entry", "key", "inspect" }) do
        assertTrue(tipOf(row):find(word) ~= nil, "the tooltip names " .. word)
    end
    assertFalse(row.disabledIf(row))
    NS.SetByPath("capture.world", false)
    assertTrue(row.disabledIf(row), "grayed while Record in the open world is off")
    NS.SetByPath("capture.world", true)
    NS.SetByPath("capture.cities", "all")
    NS.Helpers.RestoreDefaults("capture")
    assertEqual(NS.GetSetting("capture.cities"), "lookups", "the page's Defaults")
end)

test("settings: the three switches of a nearby inspect reach one resolved flag, on every route", function()
    local NS = T.enableAddon()
    assertEqual(NS.Inspect.NEARBY_ON, true, "on by default")
    for _, path in ipairs({ "capture.inspectNearby", "capture.inspect", "capture.world" }) do
        NS.SetByPath(path, false)
        -- red under: a row with no onChange (options-ui-§29)
        assertEqual(NS.Inspect.NEARBY_ON, false, path .. " off")
        NS.SetByPath(path, true)
        assertEqual(NS.Inspect.NEARBY_ON, true, path .. " on")
    end
    NS.SetByPath("capture.inspect", false)
    NS.Helpers.RestoreDefaults("card")
    assertEqual(NS.Inspect.NEARBY_ON, true, "the Card page's Defaults")
    NS.SetByPath("capture.world", false)
    NS.Helpers.RestoreDefaults("capture")
    assertEqual(NS.Inspect.NEARBY_ON, true, "the Capture page's Defaults")
    NS.SetByPath("capture.inspectNearby", false)
    local own = NS.db:GetCurrentProfile()
    NS.db:SetProfile("Other")
    assertEqual(NS.Inspect.NEARBY_ON, true, "a new profile")
    NS.db:SetProfile(own)
    assertEqual(NS.Inspect.NEARBY_ON, false, "and back")
    NS.db:ResetProfile()
    assertEqual(NS.Inspect.NEARBY_ON, true, "a reset")
end)

test("settings: the capture switches reach the capture", function()
    local NS = T.enableAddon()
    NS.SetByPath("capture.who", false)
    assertEqual(NS.Capture.FromWho({ name = "Zul", level = 10, zone = "Elwynn Forest" }), "off")
    NS.SetByPath("capture.who", true)
    NS.SetByPath("capture.cities", "all")
    assertFalse(NS.Capture.IsExcludedFor("Stormwind City", "nameplate"))
    NS.SetByPath("capture.cities", "lookups")
    assertTrue(NS.Capture.IsExcludedFor("Stormwind City", "target"))
end)

test("settings: the zone list adds by name or the current zone, refuses a repeat, removes, through the seam", function()
    local NS, m = T.enableAddon()
    local PR = NS.PageRows
    assertTrue(PR.AddZone("  Elwynn   Forest "), "a typed name")
    assertTrue(NS.Capture.IsExcludedFor("elwynn forest", "target"), "the capture reads the new list at once")
    assertFalse(PR.AddZone("ELWYNN FOREST"), "a repeat in another case is refused")
    assertFalse(PR.AddZone("   "), "an empty name is refused")
    m.GetRealZoneText = function() return "Duskwood" end
    assertTrue(PR.AddCurrentZone(), "the current zone")
    assertEqual(table.concat(NS.GetSetting("capture.zones"), "|"), "Elwynn Forest|Duskwood")
    local before = NS.db.profile.capture.zones
    assertTrue(PR.RemoveZone(1))
    -- red under: an in-place table.remove (the capture's set is rebuilt only for a new table or length)
    assertTrue(NS.db.profile.capture.zones ~= before, "a fresh table written through the seam")
    assertFalse(NS.Capture.IsExcludedFor("Elwynn Forest", "target"))
    assertEqual(table.concat(NS.GetSetting("capture.zones"), "|"), "Duskwood")
    PR.RemoveZone(1)
end)

test("settings: the Capture page's Defaults confirms before it empties the zone list, and refuses in combat", function()
    local NS, m = T.enableAddon()
    NS.PageRows.AddZone("Duskwood")
    NS.SetByPath("capture.cooldown", 600)
    local ctx = showPage(NS, "capture")
    m.__popups = {}
    ctx.panel.defaultsOnClick()
    -- red under: the click resetting at once
    assertEqual(#NS.GetSetting("capture.zones"), 1, "nothing reset on the click")
    assertEqual(m.__popups[1], "BETTERWHO_CAPTURE_DEFAULTS")
    local popup = m.StaticPopupDialogs.BETTERWHO_CAPTURE_DEFAULTS
    assertTrue(popup.text:find("Never record", 1, true) ~= nil, "the popup names the zone list")
    local realCombat = m.InCombatLockdown
    m.InCombatLockdown = function() return true end
    popup.OnAccept()
    assertEqual(#NS.GetSetting("capture.zones"), 1, "the accept refused in combat")
    m.InCombatLockdown = realCombat
    popup.OnAccept()
    assertEqual(#NS.GetSetting("capture.zones"), 0, "the accept empties the list")
    assertEqual(NS.GetSetting("capture.cooldown"), 3600, "and restores the page's other rows")
end)

test("settings: a shorter retention asks first; No writes the old value back, Yes prunes", function()
    local NS, m = T.enableAddon()
    local PR = NS.PageRows
    local pruned = 0
    local realSchedule = NS.Capture.SchedulePrune
    NS.Capture.SchedulePrune = function() pruned = pruned + 1 end
    m.__popups = {}
    NS.SetByPath("global.retention.sightingsDays", 120)
    assertEqual(#m.__popups, 0, "a longer retention deletes nothing and asks nothing")
    NS.SetByPath("global.retention.sightingsDays", 7)
    assertEqual(m.__popups[1], "BETTERWHO_SHORTEN", "a shorter one asks")
    m.__answerPopup("BETTERWHO_SHORTEN", false)
    -- red under: a decline that keeps the refused value
    assertEqual(NS.GetSetting("global.retention.sightingsDays"), 120, "No puts the confirmed value back")
    assertEqual(pruned, 0)
    NS.SetByPath("global.retention.sightingsDays", 7)
    m.__answerPopup("BETTERWHO_SHORTEN", true)
    assertEqual(NS.GetSetting("global.retention.sightingsDays"), 7, "Yes keeps it")
    assertEqual(pruned, 1, "and starts the prune")
    -- a reset (a bulk write) asks nothing and prunes
    m.__popups = {}
    NS.SetByPath("global.retention.perPerson", 100)
    NS.Helpers.RestoreDefaults("data")
    assertEqual(#m.__popups, 0, "the bulk write itself asks nothing (the Defaults button asks, below)")
    assertEqual(NS.GetSetting("global.retention.perPerson"), 50)
    assertTrue(PR ~= nil)
    NS.Capture.SchedulePrune = realSchedule
end)

test("settings: the Data page's Defaults confirms before it shortens retention, and refuses in combat", function()
    local NS, m = T.enableAddon()
    local pruned = 0
    local realSchedule = NS.Capture.SchedulePrune
    NS.Capture.SchedulePrune = function() pruned = pruned + 1 end
    local ctx = showPage(NS, "data")
    -- nothing above its default: Defaults deletes nothing, so it resets with no popup
    NS.SetByPath("global.retention.peopleDays", 30)
    m.__popups = {}
    ctx.panel.defaultsOnClick()
    assertEqual(#m.__popups, 0, "a Defaults that only lengthens asks nothing")
    assertEqual(NS.GetSetting("global.retention.peopleDays"), 365)
    assertEqual(pruned, 0, "and prunes nothing")
    -- a value above its default: the press asks, and nothing changes until Yes
    NS.SetByPath("global.retention.sightingsDays", 365)
    NS.SetByPath("global.retention.perPerson", 500)
    m.__popups = {}
    ctx.panel.defaultsOnClick()
    -- red under: the click resetting and pruning at once
    assertEqual(m.__popups[1], "BETTERWHO_DATA_DEFAULTS", "a shortening Defaults asks")
    assertEqual(NS.GetSetting("global.retention.sightingsDays"), 365, "nothing reset on the click")
    assertEqual(pruned, 0, "nothing pruned on the click")
    local popup = m.StaticPopupDialogs.BETTERWHO_DATA_DEFAULTS
    assertTrue(popup.text:find("deleted", 1, true) ~= nil, "the popup says history is deleted")
    local realCombat = m.InCombatLockdown
    m.InCombatLockdown = function() return true end
    popup.OnAccept()
    assertEqual(NS.GetSetting("global.retention.perPerson"), 500, "the accept refused in combat")
    m.InCombatLockdown = realCombat
    popup.OnAccept()
    assertEqual(NS.GetSetting("global.retention.sightingsDays"), 90, "Yes restores the defaults")
    assertEqual(NS.GetSetting("global.retention.perPerson"), 50)
    assertTrue(pruned >= 1, "and starts the prune")
    NS.Capture.SchedulePrune = realSchedule
end)

test("settings: the retention is account-wide; a profile switch, reset or copy leaves it alone", function()
    local NS = T.enableAddon()
    NS.SetByPath("global.retention.sightingsDays", 45)
    NS.db:SetProfile("Other")
    -- red under: retention read from the profile
    assertEqual(NS.GetSetting("global.retention.sightingsDays"), 45, "a switch keeps it")
    NS.ResetProfileCounted(NS.db)
    assertEqual(NS.GetSetting("global.retention.sightingsDays"), 45, "Reset all settings keeps it")
    assertEqual(NS.db.profile.retention, nil, "no profile copy is made")
    for _, path in ipairs({ "global.retention.sightingsDays", "global.retention.peopleDays",
        "global.retention.perPerson" }) do
        local row = NS.FindSchemaRow(path)
        assertEqual(tostring(row.desc):find("Account-wide: shared by every profile. ", 1, true), 1, path .. " says it is shared")
    end
end)

test("settings: Purge history… confirms, refuses in combat, and keeps notes and tags", function()
    local NS, m = T.enableAddon()
    local key = NS.Store.Record({ name = "Zul", level = 10, zone = "Duskwood", source = "who", t = 1000 })
    assertTrue(key ~= nil)
    local k = NS.Store.Key("Zul")
    NS.Store.SetNote(k, "healer")
    m.__popups = {}
    NS.PageRows.AskPurge()
    assertEqual(m.__popups[1], "BETTERWHO_PURGE")
    assertTrue(NS.Store.Sightings(k)() ~= nil, "nothing purged on the press")
    local popup = m.StaticPopupDialogs.BETTERWHO_PURGE
    -- red under: whispers, invites, trades and duels deleted that neither question names
    assertTrue(popup.text:find("contact", 1, true) ~= nil, "Purge says the contacts go")
    assertTrue(m.StaticPopupDialogs.BETTERWHO_FORGET.text:find("contacts", 1, true) ~= nil, "and so does Forget")
    assertTrue(popup.text:find("recent search", 1, true) and popup.text:find("saved searches", 1, true) and true or false,
        "it says the recent searches go and the saved ones stay")
    local realCombat = m.InCombatLockdown
    m.InCombatLockdown = function() return true end
    popup.OnAccept()
    assertTrue(NS.Store.Sightings(k)() ~= nil, "the accept refused in combat")
    m.InCombatLockdown = realCombat
    popup.OnAccept()
    assertEqual(NS.Store.Sightings(k)(), nil, "the sightings went")
    assertEqual(NS.Store.Person(k).note, "healer", "the note stayed")
end)

test("settings: Purge history… has a box for the kept players too, not ticked each time it asks", function()
    local NS, m = T.enableAddon()
    local k
    local function ask()
        NS.Store.Record({ name = "Zul", level = 10, zone = "Duskwood", source = "who", t = 1000 })
        k = NS.Store.Key("Zul")
        NS.Store.SetKept(k, true)
        NS.PageRows.AskPurge()
        return m.__popup("BETTERWHO_PURGE").insertedFrame
    end
    local box = ask()
    assertTrue(box:IsShown())
    assertFalse(box.everyone)
    box.check:__fire("OnClick", "LeftButton")
    m.__answerPopup("BETTERWHO_PURGE", false)
    assertTrue(NS.Store.IsKept(k), "No purges nobody")
    -- red under: the box still ticked from the question before
    assertFalse(ask().everyone)
    m.__answerPopup("BETTERWHO_PURGE", true)
    assertTrue(NS.Store.IsKept(k), "unticked, the mark stays")
    ask().check:__fire("OnClick", "LeftButton")
    m.__answerPopup("BETTERWHO_PURGE", true)
    -- red under: a box nobody reads
    assertEqual(NS.Store.Person(k), nil)
end)

test("settings: Data > History lays out How long to keep, then Never delete with its count", function()
    local NS = T.enableAddon()
    assertEqual(table.concat(outline(NS, "data"), " / "), "How long to keep: Keep sightings for (days), "
        .. "Maximum sightings per person, Keep people for (days) / Never delete: Grouped with you, Groups it takes, "
        .. "In contact with you, In your guild, Inspected, Seen often, Times seen it takes")
    for _, name in ipairs({ "grouped", "often" }) do
        local row = NS.FindSchemaRow("global.retention.keep." .. name .. "Min")
        NS.SetByPath("global.retention.keep." .. name, true)
        assertFalse(row.disabledIf() and true or false)
        NS.SetByPath("global.retention.keep." .. name, false)
        -- red under: a minimum that can be set while its rule is off
        assertTrue(row.disabledIf() and true or false, name)
    end
    for _, row in ipairs(rowsOn(NS, "data")) do
        -- red under: a scope that is not the first thing said, or said twice (options-ui-§32)
        assertEqual(row.desc:find("Account-wide: shared by every profile. ", 1, true), 1, row.path)
        assertEqual(row.desc:find("every character", 1, true), nil, row.path)
    end
    local last = NS.Schema[#NS.Schema]
    -- red under: a heading the page draws by hand (options-ui-§7)
    assertEqual(last.type .. "|" .. last.page .. "|" .. last.subgroup, "note|data|Stored history")
end)

test("settings: the line under Never delete counts who is kept, again after a rule changes, grouped by thousands", function()
    local NS = T.enableAddon()
    for _, name in ipairs({ "Zul", "Pom", "Ash" }) do
        NS.Store.Record({ name = name, level = 10, zone = "Duskwood", source = "who", t = os.time() })
    end
    NS.Store.SetKept(NS.Store.Key("Zul"), true)
    NS.Store.Person(NS.Store.Key("Pom")).seen = 30
    local said, real = {}, NS.PageRows.KeptText
    NS.PageRows.KeptText = function(...) said[#said + 1] = real(...) return said[#said] end
    showPage(NS, "data")
    local total = NS.Store.Stats().people
    local before = tonumber(said[#said]:match("^(%d+) of"))
    assertEqual(said[#said], ("%d of %d people are kept"):format(before, total))
    NS.SetByPath("global.retention.keep.often", true)
    -- red under: a count made once, when the page was drawn
    assertTrue(tonumber(said[#said]:match("^(%d+) of")) > before)
    local ctx, n = NS.Helpers.__panelFor("data"), #said
    NS.Helpers.RefreshPanel(ctx, true)
    -- red under: a redraw walking everyone again
    assertEqual(#said, n)
    ctx.panel:__fire("OnHide")
    ctx.panel:__fire("OnShow")
    -- red under: a page shown again with the count of its first show
    assertTrue(#said > n)
    -- the client hides the page through the window around it: its own IsShown stays true
    local visible = ctx.panel.IsVisible
    ctx.panel:__fire("OnHide")
    rawset(ctx.panel, "IsVisible", function() return false end)
    n = #said
    NS.SetByPath("global.retention.keep.often", false)
    assertEqual(#said, n, "nobody sees it")
    NS.Store.Record({ name = "Tam", level = 10, zone = "Duskwood", source = "who", t = os.time() })
    rawset(ctx.panel, "IsVisible", visible)
    ctx.panel:__fire("OnShow")
    -- red under: a count made while the page was hidden, shown as today's
    assertEqual(said[#said], ("%d of %d people are kept"):format(before, total + 1))
    NS.PageRows.KeptText = real
    assertEqual(NS.PageRows.KeptText(21, 1510), "21 of 1,510 people are kept")
end)

test("settings: Clean up capital nameplates counts, asks with both numbers, removes and says so", function()
    local NS, m = T.enableAddon()
    local function press() m.__popups = {} m.__resetPrinted() NS.PageRows.AskClean() end
    local realShow, args = m.StaticPopup_Show, nil
    m.StaticPopup_Show = function(name, a, b) args = { a, b } return realShow(name, a, b) end
    local function said(text) return table.concat(m.__printed(), "\n"):find(text, 1, true) ~= nil end
    press()
    assertEqual(#m.__popups, 0, "nothing to remove asks nothing")
    assertTrue(said("No nameplate sightings in capital cities to clean up."))
    for i = 1, 1200 do
        NS.Store.Record({ name = "Passer" .. i, zone = "Orgrimmar", source = "nameplate", t = os.time() })
    end
    NS.Store.Record({ name = "Zul", zone = "Orgrimmar", source = "nameplate", t = os.time() })
    NS.Store.SetNote(NS.Store.Key("Zul"), "healer")
    press()
    for _ = 1, 10 do m.__fireTimers() end
    assertEqual(m.__popups[1], "BETTERWHO_CLEAN_PLATES")
    assertEqual(table.concat(args, "|"), "1,201|1,200", "both numbers")
    assertEqual(NS.Store.Stats().people, 1201, "nothing removed on the press")
    local popup = m.StaticPopupDialogs.BETTERWHO_CLEAN_PLATES
    assertTrue(popup.text:format(args[1], args[2]):find("Remove 1,201 nameplate sightings in capital cities, and 1,200", 1, true) ~= nil)
    m.InCombatLockdown = function() return true end
    popup.OnAccept()
    m.InCombatLockdown = function() return false end
    for _ = 1, 10 do m.__fireTimers() end
    assertEqual(NS.Store.Stats().people, 1201, "the accept refused in combat")
    popup.OnAccept()
    for _ = 1, 10 do m.__fireTimers() end
    assertEqual(NS.Store.Stats().people, 1, "only the noted one is left")
    assertTrue(said("Removed 1,201 nameplate sightings in capital cities and 1,200 players."))
end)

test("settings: the recruit message reaches the recruiting view's Whisper", function()
    local NS = T.enableAddon()
    NS.SetByPath("recruit.message", "Hey {name}, join us")
    local key = NS.Store.Key("Zul")
    assertEqual(NS.Guilds.RecruitMessage(key):sub(1, 4), "Hey ")
    NS.SetByPath("recruit.message", TODAY["recruit.message"])
end)

test("settings: every feature page draws each of its tabs; Data ends with the readout and Purge history…", function()
    local NS = T.enableAddon()
    local tabs = {
        capture = "General|Never record", search = "General", card = "Opening the card|Inspecting",
        party = "General", tooltip = "General", recruit = "Message", data = "History",
    }
    for _, page in ipairs(FEATURE_PAGES) do
        local ctx = showPage(NS, page)
        local seen = {}
        for i, b in ipairs(ctx.__tabLayout.buttons) do
            b:__fire("OnClick")
            seen[i] = ctx.activeTab
        end
        assertEqual(table.concat(seen, "|"), tabs[page], page .. "'s tabs")
    end
    local text = NS.PageRows.StorageText()
    -- red under: a readout that is not the store's counts
    assertTrue(text:find("people", 1, true) ~= nil and text:find("sightings", 1, true) ~= nil, text)
    local ctx = showPage(NS, "capture")
    clickTab(ctx, "Never record")
end)

-- ── the Party Summary and Tooltip pages (#5, #6) ─────────────────────────────────────────────

test("settings: the Party Summary and Tooltip pages lay their rows out as the mockup does", function()
    local NS = T.NS
    -- red under: a row out of its place, or under another heading
    assertEqual(table.concat(outline(NS, "party"), " | "),
        "When a group ends: Show the party summary, Show as"
        .. " | For these groups: Dungeons, Raids, Open-world parties, Battlegrounds, Shortest group (minutes, 0 = any)"
        .. " | Tags: Tag Tank, Healer and DPS")
    assertEqual(table.concat(outline(NS, "tooltip"), " | "),
        "When to show: Show in unit tooltips, Show in combat, Only while holding"
        .. " | What the tooltip shows: Show rating, Order of the lines, When each line shows")
end)

test("settings: every party and tooltip row grays while its page's first switch is off, and says so", function()
    local NS = T.enableAddon()
    for page, needs in pairs({ party = "Needs Show the party summary.", tooltip = "Needs Show in unit tooltips." }) do
        local rows = rowsOn(NS, page)
        assertEqual(rows[1].path, page .. ".enabled")
        assertEqual(rows[1].disabledIf, nil, "the switch itself never grays")
        for i = 2, #rows do
            local row = rows[i]
            assertTrue(type(row.disabledIf) == "function", row.path .. " depends on the switch")
            assertFalse(row.disabledIf(row), row.path .. " is live while it is on")
            NS.SetByPath(page .. ".enabled", false)
            -- red under: a row that ignores the switch, the tag row included
            assertTrue(row.disabledIf(row), row.path .. " grays while it is off")
            NS.SetByPath(page .. ".enabled", true)
            assertEqual(tipOf(row):sub(-#needs), needs, row.path .. "'s last sentence")
        end
    end
end)

test("settings: the two dropdowns offer their values in order, and the slash takes those and no other", function()
    local NS = T.enableAddon()
    local want = {
        ["party.show"] = { "window=Window|notice=Small notice", "notice" },
        ["tooltip.modifier"] = { "none=No key|shift=Shift|ctrl=Ctrl|alt=Alt", "alt" },
    }
    for path, w in pairs(want) do
        local row, seen = NS.FindSchemaRow(path), {}
        for i, v in ipairs(row.values) do seen[i] = v.value .. "=" .. v.text end
        assertEqual(row.widget, "Dropdown")
        assertEqual(table.concat(seen, "|"), w[1], path .. "'s choices")
        NS.Slash:OnSlash("set " .. path .. " " .. w[2])
        assertEqual(NS.GetSetting(path), w[2], path .. " from the slash")
        NS.Slash:OnSlash("set " .. path .. " sideways")
        -- red under: a string row with no values (the slash stores anything)
        assertEqual(NS.GetSetting(path), w[2], path .. " refuses a value it does not offer")
    end
end)

test("settings: the shortest group runs from 0 to 30 minutes, one at a time, and the slash stays inside", function()
    local NS = T.enableAddon()
    local row = NS.FindSchemaRow("party.minMinutes")
    assertEqual(row.min .. "," .. row.max .. "," .. row.step, "0,30,1")
    NS.Slash:OnSlash("set party.minMinutes 99")
    -- red under: a row with no max
    assertTrue(NS.GetSetting("party.minMinutes") <= 30)
    NS.Slash:OnSlash("set party.minMinutes 0")
    assertEqual(NS.GetSetting("party.minMinutes"), 0, "0 asks about every group")
end)

-- The Tooltip page's list as "name=mode", and its rows by line id.
local function lineList(NS)
    local out, by, at = {}, {}, {}
    for _, row in ipairs(NS.PageRows.LineRows()) do if row:IsShown() then at[row.dataIndex] = row end end
    for i, id in ipairs(NS.TipLines.Shown()) do
        local row = at[i]
        assertEqual(row.id, id, "row " .. i)
        out[i], by[id] = row.name:GetText() .. "=" .. tostring(row.menu:GetValue()), row
    end
    return out, by
end

test("settings: the Tooltip page lists the lines in their order, each with Always, With Shift or Never", function()
    local NS = T.enableAddon()
    showPage(NS, "tooltip")
    local list, by = lineList(NS)
    assertEqual(list[1], "Class, talents and item level=always")
    assertEqual(list[#list], "Their guild, from your side=never")
    local heads = {}
    for i, head in ipairs(NS.PageRows.LineHeads()) do heads[i] = head.name:GetText() end
    -- red under: one long list with no sections
    assertEqual(table.concat(heads, ","), "General,PvE,PvP,Social")
    -- red under: the client's sort arrow for a handle, and rows with no box
    assertTrue(tostring(by.class.handle.art:GetTexture()):find("segment", 1, true) ~= nil, tostring(by.class.handle.art:GetTexture()))
    assertTrue(by.class.box ~= nil)
    -- red under: a line WoW Forever has none of listed there
    assertEqual(by.raiderio ~= nil, not T.forever)
    assertEqual(by.class.sub:GetText(), "Class color and icon; item level by rank")
    by.gold.menu:__fire("OnValueChanged", "shift")
    assertEqual(NS.TipLines.When("gold"), "shift")
    assertEqual(NS.db.profile.tooltip.when.gold, "shift")
    -- a drag, a write from elsewhere and a profile switch all land on the rows, on the same frames
    local rows, row = #NS.PageRows.LineRows(), NS.PageRows.LineRows()[1]
    NS.TipLines.Move(2, 1)
    NS.PageRows.PaintLines()
    assertEqual(lineList(NS)[1], "Gear gaps=never")
    NS.Helpers.RefreshPanel(NS.Helpers.__panelFor("tooltip"), true)   -- drawn again, as a tab or a skin does
    assertEqual(lineList(NS)[1], "Gear gaps=never")
    -- red under: a set of frames for each time the page is drawn
    assertEqual(#NS.PageRows.LineRows(), rows)
    assertTrue(NS.PageRows.LineRows()[1] == row, "the same frame")
end)

test("settings: the lines' list grays with the page's first switch, and Defaults puts order and choices back", function()
    local NS = T.enableAddon()
    local ctx = showPage(NS, "tooltip")
    NS.TipLines.Move(1, 4)
    NS.TipLines.SetWhen("note", "never")
    NS.SetByPath("tooltip.enabled", false)
    for _, fn in ipairs(ctx.refreshers) do fn() end
    local _, by = lineList(NS)
    -- red under: menus that still answer while nothing shows
    assertTrue(by.note.menu.disabled == true, "grayed")
    ctx.panel.defaultsOnClick()
    local list
    list, by = lineList(NS)
    assertEqual(list[1] .. ", " .. list[3], "Class, talents and item level=always, Primary professions=always")
    assertFalse(by.note.menu.disabled == true)
end)

test("settings: a tooltip row reaches NS.UnitTip.ApplySettings, on every route, and does without it", function()
    local NS = T.enableAddon()
    local real, calls = NS.UnitTip, 0
    NS.UnitTip = nil
    assertTrue(NS.SetByPath("tooltip.rating", false), "no unit tooltip module: the row still saves")
    NS.UnitTip = {}
    assertTrue(NS.SetByPath("tooltip.rating", true), "nor one with nothing to call")
    local seen
    NS.UnitTip = { ApplySettings = function() calls, seen = calls + 1, NS.db.profile.tooltip.combat end }
    for _, row in ipairs(rowsOn(NS, "tooltip")) do
        calls = 0
        if row.type == "map" then NS.SetByPath(row.path, { "note" }) elseif row.type == "bool" then NS.SetByPath(row.path, false) else NS.SetByPath(row.path, "shift") end
        -- red under: a tooltip row with no onChange
        assertEqual(calls, 1, row.path .. " applies")
    end
    assertEqual(seen, false, "it reads the new value")
    calls = 0
    NS.Helpers.RestoreDefaults("tooltip")
    assertTrue(calls > 0 and seen == true, "the page's Defaults")
    local own = NS.db:GetCurrentProfile()
    local function reached(name)
        -- red under: PR.ApplyCache leaving the unit tooltip out
        assertTrue(calls > 0, "a profile " .. name)
        calls = 0
    end
    calls = 0
    NS.db:SetProfile("Other")
    reached("switch")
    NS.db:CopyProfile(own)
    reached("copy")
    NS.ResetProfileCounted(NS.db)
    reached("reset")
    NS.UnitTip = real
end)

test("settings: each page's Defaults, Reset all settings and a profile switch cover the new rows", function()
    local NS = T.enableAddon()
    local function change(page)
        for _, row in ipairs(rowsOn(NS, page)) do
            local other = { ["party.show"] = "notice", ["party.minMinutes"] = 7, ["tooltip.modifier"] = "ctrl" }
            local v = other[row.path]
            if v == nil then v = false end
            if row.type == "map" then v = { gold = "always" } end
            assertTrue(NS.SetByPath(row.path, v), row.path)
            if row.type ~= "map" then assertEqual(NS.GetSetting(row.path), v) end
        end
    end
    -- a page's Defaults leaves a row this client does not draw alone (the library's rule)
    local function atDefaults(page, why, drawnOnly)
        for _, row in ipairs(rowsOn(NS, page)) do
            local skip = drawnOnly and row.clients and T.forever
            local got = NS.GetSetting(row.path)
            if row.type == "map" then
                assertTrue(type(got) == "table" and next(got) == nil, row.path .. " empty after " .. why)
            else
                assertEqual(skip and row.default or got, row.default, row.path .. " after " .. why)
            end
        end
    end
    for _, page in ipairs({ "party", "tooltip" }) do
        change(page)
        -- red under: a row kept on another page, or out of the profile
        showPage(NS, page).panel.defaultsOnClick()
        atDefaults(page, "the page's Defaults", true)
        change(page)
        NS.ResetProfileCounted(NS.db)
        atDefaults(page, "Reset all settings")
        change(page)
        local own = NS.db:GetCurrentProfile()
        NS.db:SetProfile("Fresh " .. page)
        atDefaults(page, "a switch to a new profile")
        NS.db:SetProfile(own)
        assertEqual(NS.GetSetting(page .. ".enabled"), false, "and back")
        NS.ResetProfileCounted(NS.db)
    end
end)

test("retention texts: what keeps a player is a rating, a note or a tag the player added", function()
    -- red under: "a note or a tag", which a rated player and one with a role tag alone read wrong
    local NS, desc, keys = T.NS, nil, 0
    for _, row in ipairs(NS.Schema) do
        if row.path == "global.retention.peopleDays" then desc = row.desc end
    end
    assertTrue(desc:find("a rating, a note or a tag you added", 1, true) ~= nil)
    assertTrue(T.mocks.StaticPopupDialogs.BETTERWHO_CLEAN_PLATES.text:find("a rating, a note, a tag you added", 1, true) ~= nil)
    for key in pairs(NS.L) do
        keys = keys + 1
        assertEqual(key:find("with a note", 1, true), nil, key)
    end
    assertTrue(keys > 100, "the locale was walked")
end)

-- ── text boxes that store ───────────────────────────────────────────────────────────────────

-- An addon whose AceGUI edit boxes have the input frame the client's have, which the library's save box needs.
local function typing()
    local NS, m = T.enableAddon({ mock = function(mock)
        mock.LibStub("AceGUI-3.0").WidgetRegistry.EditBox = function()
            local w = mock.__makeAceGUIWidget("EditBox")
            w.editbox = mock.CreateFrame("EditBox")
            return w
        end
    end })
    local H, AceGUI = NS.Helpers, m.LibStub("AceGUI-3.0")
    local X = {}
    -- The newest box on screen under `label`.
    function X.box(label)
        for i = #AceGUI.__created, 1, -1 do
            local w = AceGUI.__created[i]
            if w.type == "EditBox" and w.labelText == label and H.SaveBoxState(w) then return w end
        end
        error("no box " .. label)
    end
    function X.type(w, text)
        w.text = text
        w.editbox:__fire("OnTextChanged", true)
    end
    function X.save(w) rawget(w.editbox, "__lkSaveBox").face.save:__fire("OnClick", "LeftButton") end
    return NS, H, X
end

test("settings: Add a zone stores on Enter or Add alone, keeps the text over a redraw, and refuses a repeat", function()
    local NS, H, X = typing()
    local ctx = showPage(NS, "capture")
    clickTab(ctx, "Never record")
    local function zones() return table.concat(NS.GetSetting("capture.zones"), "|") end
    local w = X.box("Add a zone")
    assertEqual(H.SaveBoxState(w), "empty")
    X.type(w, "Duskwood")
    assertEqual(H.SaveBoxState(w), "unsaved")
    w.editbox:__fire("OnEditFocusLost")
    H.RefreshPanel(ctx, true)
    assertEqual(zones(), "")
    w = X.box("Add a zone")
    -- red under: a box the page redraws empty
    assertEqual(w:GetText(), "Duskwood")
    assertEqual(H.SaveBoxState(w), "unsaved")
    X.save(w)
    assertEqual(zones(), "Duskwood")
    w = X.box("Add a zone")
    assertEqual(w:GetText(), "")
    X.type(w, "Westfall")
    w:__fire("OnEnterPressed", "Westfall")
    assertEqual(zones(), "Duskwood|Westfall")
    w = X.box("Add a zone")
    X.type(w, "duskwood")
    w:__fire("OnEnterPressed", "duskwood")
    -- red under: a repeat wiped as if it had been added
    assertEqual(w:GetText(), "duskwood")
    assertEqual(H.SaveBoxState(w), "unsaved")
    w.editbox:__fire("OnEscapePressed")
    assertEqual(w:GetText(), "")
end)

test("settings: text not saved goes when the profile changes, is copied or is reset", function()
    local NS, H, X = typing()
    local own = NS.db:GetCurrentProfile()
    NS.db:SetProfile("Other")
    NS.db:SetProfile(own)
    local acts = {
        change = function() NS.db:SetProfile("Other") NS.db:SetProfile(own) end,
        copy   = function() NS.db:CopyProfile("Other") end,
        reset  = function() NS.db:ResetProfile() end,
    }
    for name, act in pairs(acts) do
        showPage(NS, "recruit")
        local row = X.box("Recruit message")
        X.type(row, "half a message")
        assertEqual(H.SaveBoxState(row), "unsaved", name)
        local ctx = showPage(NS, "capture")
        clickTab(ctx, "Never record")
        X.type(X.box("Add a zone"), "Dusk")
        act()
        showPage(NS, "recruit")
        -- red under: no DropSaveDrafts in reloadProfile (core/BetterWho.lua)
        assertEqual(X.box("Recruit message"):GetText(), NS.GetSetting("recruit.message"), name)
        ctx = showPage(NS, "capture")
        clickTab(ctx, "Never record")
        assertEqual(X.box("Add a zone"):GetText(), "", name)
    end
end)
