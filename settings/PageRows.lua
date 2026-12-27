local _, NS = ...
-- settings/PageRows.lua — the schema rows of the eight feature pages (BW-SETTINGS, spec §9): Capture,
-- Search, Card, Hooks, Party Summary, Tooltip, Recruit and Data, and the acts behind them: the zone list's writer, the
-- retention's confirm, Clean up capital nameplates, Purge history… and the settings caches. settings/Pages.lua draws the pages.
--
-- DEFAULTS KEEP TODAY (options-ui-§26). Every row's default is defaults/Profile.lua's, which holds
-- what the modules read before the rows existed; the two new knobs, Reply timeout and Re-inspect
-- delay, default to the literals they replace (WhoRunner's 5 s, Inspect's 3600 s). Inspect nearby players
-- is a new feature's switch, on by default as the UX redesign's spec sets it (2026-12-26), and so is Read
-- statistics when inspecting, as the owner's second feedback round sets it (2026-12-26). In capital cities
-- starts at the players looked up alone, as the owner ruled (2026-12-27). The party summary's and the unit tooltip's rows are new features' too (#6, #5):
-- everything on, the summary as a window, as the owner ruled (2026-12-26).
--
-- THE CACHES (options-ui-§29). Reply timeout and Re-inspect delay are read on timers and events, so
-- they are cached on the modules' own fields (NS.WhoRunner.TIMEOUT, NS.Hooks.REPLY_WINDOW,
-- NS.Inspect.TTL), and the three switches of a nearby inspect, which every nameplate asks, as one flag
-- (NS.Inspect.NEARBY_ON), by PR.ApplyCache: the rows' onChange, OnInitialize and every profile event (a
-- switch, a copy, a reset, so Reset all settings too) call it. It also has the unit tooltip re-read its
-- settings (NS.UnitTip.ApplySettings), which a Tooltip row's change does by itself. The party summary's rows
-- are read when a group ends, so nothing is called for them.
--
-- A SHORTER RETENTION ASKS (BETTERWHO_SHORTEN). Lowering Keep sightings for, Keep people for or
-- Maximum sightings per person deletes history at the next prune, so a row change that lowers one
-- asks first: Yes starts the prune now, No (or Escape) writes the last confirmed value back through
-- the seam. The library stores the value before the answer, so while the question is open NS.Store goes by
-- the confirmed one (Store.HoldLimit), and every way out but Yes counts as No: another limit's question, a Yes
-- in combat, the addon turned off, a logout or /reload (core/BetterWho.lua). Each question carries its own
-- record as the dialog's data, for the client hides a visible dialog before it shows the name again.
-- A bulk write (a page's Defaults, Reset all settings) never asks here; it starts the prune. Each has its own confirmation first: the Data page's Defaults asks (BETTERWHO_DATA_DEFAULTS,
-- settings/Pages.lua) whenever PR.DefaultsShortens says it would lower a retention, and Reset all
-- settings always asks. Raising a value deletes nothing and asks nothing.
--
-- LOAD ORDER. After settings/OptionsSetup.lua (NS.Helpers) and settings/General.lua; before
-- settings/Pages.lua, which reads NS.PageRows at FILE SCOPE.

local L = NS.L
local P = NS.defaults.profile

NS.PageRows = NS.PageRows or {}
local PR = NS.PageRows

-- The page keys, in sidebar order (registration order, settings/Pages.lua).
PR.PAGES = { "capture", "search", "card", "hooks", "party", "tooltip", "recruit", "data" }
-- The Capture page's second tab: the zone list's map row's group and its host tab's key.
PR.ZONES_TAB = L["Never record"]
PR.HISTORY_TAB = L["History"]
-- Seconds a shift-click's wait for its /who line runs past the runner's timeout (modules/Hooks.lua).
PR.REPLY_MARGIN = 2

local function refusedInCombat(act, scope)
    local H = NS.Helpers
    return type(H.RefuseInCombat) == "function" and H.RefuseInCombat(act, scope) == true
end

-- ── the caches (options-ui-§29) ──────────────────────────────────────────────────────────────

local function off(path) return NS.GetSetting(path) == false end

local RETENTION = { "global.retention.sightingsDays", "global.retention.peopleDays", "global.retention.perPerson" }
local confirmed = {}   -- path -> the retention value last confirmed (account-wide, re-read on every profile event)
local asks = {}        -- path -> the open question about it, { path, value, old }; its value is not confirmed

-- The unit tooltip re-reads its settings (modules/UnitTip.lua).
local function applyUnitTip()
    if NS.UnitTip and NS.UnitTip.ApplySettings then NS.UnitTip.ApplySettings() end
end

--- Re-read every cached setting from the active profile: the runner's reply timeout and the
--- shift-click's wait on it, the inspect cache's re-inspect delay and whether it inspects nearby players, and the retention values a shorter
--- change is measured against. With the automatic inspects off, nobody waits for one any more. The unit tooltip re-reads its own.
function PR.ApplyCache()
    local timeout = NS.GetSetting("search.replyTimeout") or P.search.replyTimeout
    if NS.WhoRunner then NS.WhoRunner.TIMEOUT = timeout end
    if NS.Hooks then NS.Hooks.REPLY_WINDOW = timeout + PR.REPLY_MARGIN end
    if NS.Inspect then
        NS.Inspect.TTL = NS.GetSetting("capture.reinspect") or P.capture.reinspect
        NS.Inspect.NEARBY_ON = not (off("capture.inspectNearby") or off("capture.inspect") or off("capture.world"))
        if not NS.Inspect.IsAuto() then NS.Inspect.DropAutomatic() end
    end
    for _, path in ipairs(RETENTION) do
        if not asks[path] then confirmed[path] = NS.GetSetting(path) end
    end
    applyUnitTip()
end

-- ── the zone list (Capture > Never record) ───────────────────────────────────────────────────

-- A typed zone name, trimmed and its spaces squeezed; nil when nothing is left.
local function clean(name)
    if type(name) ~= "string" or NS.Compat.IsSecret(name) then return nil end
    name = name:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    if name == "" then return nil end
    return name
end

local function zones()
    local list = NS.GetSetting("capture.zones")
    return type(list) == "table" and list or {}
end

-- The list copied, so the write stores a fresh table (modules/Capture.lua rebuilds its set for a new
-- table or a new length).
local function copyZones()
    local out = {}
    for i, name in ipairs(zones()) do out[i] = name end
    return out
end

--- Add `name` to *Never record in these zones*. Refused (false) for an empty name or one already on
--- the list, whatever its case.
--- @param name string
--- @return boolean added
function PR.AddZone(name)
    name = clean(name)
    if not name then return false end
    local lower = name:lower()
    for _, have in ipairs(zones()) do
        if type(have) == "string" and have:lower() == lower then
            NS.Print(L["%s is already on the list."]:format(have))
            return false
        end
    end
    local list = copyZones()
    list[#list + 1] = name
    return NS.SetByPath("capture.zones", list) == true
end

--- Add the zone the player stands in. False when the client gives none.
--- @return boolean added
function PR.AddCurrentZone()
    local zone = NS.Compat.ZoneText()
    if not zone then return false end
    return PR.AddZone(zone)
end

--- Remove the `i`th zone from the list.
--- @param i number
--- @return boolean removed
function PR.RemoveZone(i)
    local list = copyZones()
    if type(i) ~= "number" or not list[i] then return false end
    table.remove(list, i)
    return NS.SetByPath("capture.zones", list) == true
end

-- ── a shorter retention asks (BETTERWHO_SHORTEN) ─────────────────────────────────────────────

local function prune()
    if NS.Capture and NS.Capture.SchedulePrune then NS.Capture.SchedulePrune(0) end
end

local function retentionLabel(path)
    local row = NS.FindSchemaRow(path)
    return row and row.label or path
end

StaticPopupDialogs.BETTERWHO_SHORTEN = {
    text         = L["Change %s to %s? History past the new limit is deleted. This cannot be undone."],
    button1      = YES,
    button2      = NO,
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept     = function(_, ask)
        -- The popup sits at DIALOG, above the page's combat cover, so the accept asks too; refused is No.
        if refusedInCombat("shorten", "history") then return PR.DeclineShorten(ask) end
        PR.AcceptShorten(ask)
    end,
    -- No, Escape and a dialog pushed off screen all end here: anything not accepted is declined.
    OnHide       = function(_, ask) PR.DeclineShorten(ask) end,
}

local function limitName(path) return path:match("[^%.]+$") end

local function open(ask)
    asks[ask.path] = ask
    NS.Store.HoldLimit(limitName(ask.path), ask.old)
end

-- Close `ask`. True once, and only for the newest question about its limit.
local function take(ask)
    if not ask or asks[ask.path] ~= ask then return false end
    asks[ask.path] = nil
    NS.Store.HoldLimit(limitName(ask.path), nil)
    return true
end

--- Yes: keep the shorter value and start the prune.
--- @param ask table the question's record
function PR.AcceptShorten(ask)
    if not take(ask) then return end
    confirmed[ask.path] = ask.value
    prune()
end

--- No: write the last confirmed value back through the seam, and have an open page read it.
--- @param ask table the question's record
function PR.DeclineShorten(ask)
    if not take(ask) then return end
    NS.SetByPath(ask.path, ask.old)   -- no lower than the confirmed value, so it asks nothing
    if NS.Helpers.RefreshScalars then NS.Helpers.RefreshScalars() end
end

--- Answer every open question No and take the dialog down.
function PR.DeclineOpen()
    for _, path in ipairs(RETENTION) do
        if asks[path] then
            PR.DeclineShorten(asks[path])
            StaticPopup_Hide("BETTERWHO_SHORTEN")
        end
    end
end
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() PR.DeclineOpen() end

--- Whether restoring the Data page's defaults would lower a retention (and so delete history), measured from
--- the confirmed value while a lower one is being asked about.
--- @return boolean
function PR.DefaultsShortens()
    for _, path in ipairs(RETENTION) do
        local row, value = NS.FindSchemaRow(path), asks[path] and asks[path].old or NS.GetSetting(path)
        if row and type(value) == "number" and type(row.default) == "number" and value > row.default then
            return true
        end
    end
    return false
end

-- A value that asks nothing: it is the confirmed one, and a question still open about its limit is settled.
local function settle(path, value)
    confirmed[path] = value
    if take(asks[path]) then StaticPopup_Hide("BETTERWHO_SHORTEN") end
end

local function retentionChanged(path)
    return function(value)
        local old = confirmed[path]
        local lower = type(old) == "number" and type(value) == "number" and value < old
        local inBulk = NS.SchemaRuntime.InBulk and NS.SchemaRuntime.InBulk()
        if not lower or inBulk or type(StaticPopup_Show) ~= "function" then
            settle(path, value)
            if lower then prune() end
            return
        end
        local ask = { path = path, value = value, old = old }
        open(ask)
        -- No dialog to spare: nobody can say Yes.
        if not StaticPopup_Show("BETTERWHO_SHORTEN", retentionLabel(path), tostring(value), ask) then
            PR.DeclineShorten(ask)
        end
    end
end

-- ── Purge history… (BETTERWHO_PURGE) ─────────────────────────────────────────────────────────

StaticPopupDialogs.BETTERWHO_PURGE = {
    text         = L["Purge every sighting, group, contact and inspect Better Who has recorded, on every character, and the recent searches? Ratings, notes, tags and saved searches are kept. This cannot be undone."],
    button1      = YES,
    button2      = NO,
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept     = function()
        -- The popup sits at DIALOG, above the page's combat cover, so the accept asks too.
        if refusedInCombat("purge", "history") then return end
        PR.Purge()
    end,
}

-- Test mode and a simulation lay a scratch history over the real one, so a purge would empty the
-- scratch while saying the history went: refused, with one line (Sim host contract H5).
local function refusedInPreview()
    local simOn = NS.Sim and NS.Sim:IsActive()
    if not (simOn or NS.IsTestMode()) then return false end
    NS.Print(L["Purge history… is off while test mode or a simulation is on."])
    return true
end

--- Purge history…'s press: the confirmation, refused in combat (options-ui-§2) and while test mode
--- or a simulation is on.
function PR.AskPurge()
    if refusedInCombat("purge", "history") or refusedInPreview() then return end
    StaticPopup_Show("BETTERWHO_PURGE")
end

--- Empty the history (NS.Store.Purge) and say so. Answers false, with nothing purged, while test
--- mode or a simulation is on.
--- @return boolean
function PR.Purge()
    if refusedInPreview() then return false end
    NS.Store.Purge()
    NS.Print(L["History purged."])
    if PR.OnPurged then PR.OnPurged() end
    return true
end

-- ── Clean up capital nameplates (BETTERWHO_CLEAN_PLATES) ─────────────────────────────────────

-- "1,204", as the History tab writes it.
local function thousands(n)
    local HT = NS.HistoryTab
    return HT and HT.Thousands and HT.Thousands(n) or tostring(n)
end

StaticPopupDialogs.BETTERWHO_CLEAN_PLATES = {
    text         = L["Remove %s nameplate sightings in capital cities, and %s players seen nowhere else? Players with a rating, a note, a tag you added, a group, an inspect, or a whisper or invite from you stay. This cannot be undone."],
    button1      = YES,
    button2      = NO,
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept     = function()
        if refusedInCombat("clean", "history") then return end
        PR.Clean()
    end,
}

--- Clean up capital nameplates' press: count first (NS.StoreClean.Count, a slice a frame), then the
--- confirmation with both numbers, or one line when there is nothing to remove. Refused in combat and
--- while test mode or a simulation is on.
function PR.AskClean()
    if refusedInCombat("clean", "history") then return end
    NS.StoreClean.Count(function(n)
        if n.sightings == 0 then
            NS.Print(L["No nameplate sightings in capital cities to clean up."])
            return
        end
        StaticPopup_Show("BETTERWHO_CLEAN_PLATES", thousands(n.sightings), thousands(n.players))
    end)
end

--- Remove them (NS.StoreClean.Run) and say what went.
function PR.Clean()
    NS.StoreClean.Run(function(n)
        NS.Print(L["Removed %s nameplate sightings in capital cities and %s players."]:format(
            thousands(n.sightings), thousands(n.players)))
        if PR.OnPurged then PR.OnPurged() end
    end)
end

--- The Data > History readout: "1,204 people · 18,340 sightings · about 3.1 MB". One walk of the
--- store (NS.Store.Stats), so it is read when the tab draws and after a purge, never per frame.
--- @return string
function PR.StorageText()
    local st = NS.Store.Stats() or { people = 0, sightings = 0, bytes = 0 }
    local HT = NS.HistoryTab
    local n = HT and HT.Thousands or tostring
    local size = HT and HT.Size and HT.Size(st.bytes) or tostring(st.bytes)
    return L["%s people · %s sightings · about %s"]:format(n(st.people), n(st.sightings), size)
end

-- ── the rows ─────────────────────────────────────────────────────────────────────────────────

local function syncWhoHook() if NS.WhoHook and NS.WhoHook.Sync then NS.WhoHook.Sync() end end
local function syncHooks() if NS.Hooks and NS.Hooks.Sync then NS.Hooks.Sync() end end
local function applyCache() PR.ApplyCache() end

local GENERAL, GEAR, POPUP, MESSAGE = L["General"], L["Gear"], L["Popup card"], L["Message"]
local C, H, R = P.capture, P.hooks, NS.defaults.global.retention
-- The Party Summary and Tooltip pages: one General tab each, its headings, and the first switch every other row needs.
local PS, UT = P.party, P.tooltip
local WHEN, WHICH, TAGS = L["When a group ends"], L["For these groups"], L["Tags"]
local CITIES = {
    { value = "all", text = L["Everyone"] }, { value = "skipPlates", text = L["Everyone but nameplates"] },
    { value = "lookups", text = L["Only players you look up"] },
}
local TIP_WHEN, LINES = L["When to show"], L["Lines"]
local function partyOff() return off("party.enabled") end
local function tooltipOff() return off("tooltip.enabled") end

NS.RegisterSchemaRows({
    -- Capture > General: where sightings are recorded (spec §6.3, §6.4).
    { path = "capture.who", page = "capture", group = GENERAL, type = "bool", default = C.who,
      label = L["Record from /who"],
      desc = L["Record every player a /who search lists, typed or from the Search tab. Default: on."] },
    { path = "capture.world", page = "capture", group = GENERAL, type = "bool", default = C.world,
      label = L["Record in the open world"],
      desc = L["Record the players around you: nameplates, your target and your mouseover, of your own faction only, and everyone in your group. Off also stops the automatic inspects. Default: on."],
      onChange = applyCache },
    { path = "capture.cities", page = "capture", group = GENERAL, type = "string", widget = "Dropdown",
      values = CITIES, default = C.cities,
      label = L["In capital cities"],
      desc = L["Who is recorded in capital cities. Only players you look up leaves out everyone around you: nameplates, anyone your mouse passes over and your target. Everyone but nameplates leaves out only the nameplates, so everyone your mouse passes over is still recorded and may be inspected. Whatever you pick, the groups you join, a /who, a shift-click on a name in chat, the Better Who menu entry, its key and an inspect you make yourself still work there and are recorded. Default: Only players you look up. Needs Record in the open world."],
      disabledIf = function() return off("capture.world") end },
    { path = "capture.cooldown", page = "capture", group = GENERAL, type = "number", default = C.cooldown,
      min = 300, max = 86400, step = 300,
      label = L["Sighting cooldown (seconds)"],
      desc = L["How long a player seen again in the same zone is not recorded again. A level or guild change always records, and their last seen time still moves. Default: 3600 seconds."] },
    -- Capture > Never record: drawn by settings/Pages.lua's host tab, written whole through the seam.
    { path = "capture.zones", page = "capture", group = PR.ZONES_TAB, type = "map", skipRender = true,
      default = C.zones,
      label = L["Never record in these zones"],
      desc = L["The zones where nobody is recorded, by name. Groups with you are still kept. Default: none."] },

    -- Search > General: the typed /who and the search's wait (spec §3.1, §3.6, §4.2).
    { path = "hooks.who", page = "search", group = GENERAL, type = "bool", default = H.who,
      label = L["Replace /who output"],
      desc = L["Run a typed /who in Better Who, and keep Blizzard's Who list and the chat's /who lines quiet while it searches. Off leaves Blizzard's /who as it was. Default: on."],
      onChange = syncWhoHook },
    { path = "hooks.whoFrame", page = "search", group = GENERAL, type = "bool", default = H.whoFrame,
      label = L["Open beside the Who list"],
      desc = L["Open Better Who beside Blizzard's Who list when you open that list yourself. Default: on."],
      onChange = syncWhoHook },
    { path = "search.replyTimeout", page = "search", group = GENERAL, type = "number",
      default = P.search.replyTimeout, min = 2, max = 30, step = 1,
      label = L["Reply timeout (seconds)"],
      desc = L["How long a search waits for the server's reply before it counts as lost and Continue is offered again. Default: 5 seconds."],
      onChange = applyCache },

    -- Card > Gear: the inspect cache behind the card's Gear section (spec §5).
    { path = "capture.inspect", page = "card", group = GEAR, type = "bool", default = C.inspect,
      label = L["Inspect automatically"],
      desc = L["Inspect your target and your group by yourself, out of combat, for the card's gear, item level, talents and PvP figures. It happens when you target someone, when your group changes, at a ready check, after a fight, a boss kill or a finished run, and when someone trades with you or asks you for a duel. Group members who are too far away are tried again until they are read. The card's Inspect still works while this is off. Default: on. Needs Record in the open world (Capture > General)."],
      disabledIf = function() return off("capture.world") end,
      onChange = applyCache },
    { path = "capture.inspectNearby", page = "card", group = GEAR, type = "bool", default = C.inspectNearby,
      label = L["Inspect nearby players"],
      desc = L["Inspect the players on nameplates and under your mouse too, when no other inspect is waiting: at most one every 10 seconds, out of combat, and only where that nameplate or mouseover is recorded (see In capital cities, Capture > General). Default: on. Needs Inspect automatically."],
      disabledIf = function() return off("capture.inspect") or off("capture.world") end,
      onChange = applyCache },
    { path = "capture.statistics", page = "card", group = GEAR, type = "bool", default = C.statistics,
      label = L["Read statistics when inspecting"],
      desc = L["Read a player's statistics when they are inspected, for the card's Statistics section: one player at a time, and never while the achievement window is open or another comparison is up. Default: on. Needs Inspect automatically."],
      disabledIf = function() return off("capture.inspect") or off("capture.world") end },
    { path = "capture.reinspect", page = "card", group = GEAR, type = "number", default = C.reinspect,
      min = 300, max = 86400, step = 300,
      label = L["Re-inspect delay (seconds)"],
      desc = L["How long to wait before inspecting the same player again automatically. A player whose level changed is inspected sooner. Default: 3600 seconds. Needs Inspect automatically."],
      disabledIf = function() return off("capture.inspect") or off("capture.world") end,
      onChange = applyCache },

    -- Hooks > Popup card: the popup card's ways in (spec §3.2 to §3.5).
    { path = "hooks.shiftClick", page = "hooks", group = POPUP, type = "bool", default = H.shiftClick,
      label = L["Shift-click a name in chat"],
      desc = L["Open the popup card when you shift-click a player's name in chat with the chat box closed, and ask /who about them. Default: on."],
      onChange = syncHooks },
    { path = "hooks.chatMenu", page = "hooks", group = POPUP, type = "bool", default = H.chatMenu,
      label = L["Show Better Who on chat name menus"],
      desc = L["Show a Better Who entry on the menu a right-click on a player's name in chat opens. Default: on."],
      onChange = syncHooks },
    { path = "hooks.unitMenu", page = "hooks", group = POPUP, type = "bool", default = H.unitMenu,
      label = L["Show Better Who on unit menus"],
      desc = L["Show a Better Who entry on the right-click menus of unit frames: you, your target, your focus, your party and your raid. Default: on."],
      onChange = syncHooks },
    { path = "hooks.applicant", page = "hooks", group = POPUP, type = "bool", default = H.applicant,
      clients = { "retail" },
      label = L["Show the applicant look-up button"],
      desc = L["Show a look-up button on each Group Finder applicant, which opens their popup card. Default: on."],
      onChange = syncHooks },

    -- Party Summary > General: when it asks, and about which groups (#6; modules/PartyRun.lua reads them).
    { path = "party.enabled", page = "party", group = GENERAL, subgroup = WHEN, type = "bool", default = PS.enabled,
      label = L["Show the party summary"],
      desc = L["Show the players you grouped with when the run or the group ends, so you can rate, tag and note them. It opens once per group, and waits until you are out of combat. Default: on."] },
    { path = "party.show", page = "party", group = GENERAL, subgroup = WHEN, type = "string", widget = "Dropdown",
      values = { { value = "window", text = L["Window"] }, { value = "notice", text = L["Small notice"] } },
      default = PS.show,
      label = L["Show as"],
      desc = L["Window opens the summary by itself. Small notice shows a short message that you click to open it. Default: Window. Needs Show the party summary."],
      disabledIf = partyOff },
    { path = "party.dungeon", page = "party", group = GENERAL, subgroup = WHICH, type = "bool", default = PS.dungeon,
      label = L["Dungeons"],
      desc = L["Show the summary after a dungeon. Default: on. Needs Show the party summary."],
      disabledIf = partyOff },
    { path = "party.raid", page = "party", group = GENERAL, subgroup = WHICH, type = "bool", default = PS.raid,
      label = L["Raids"],
      desc = L["Show the summary after a raid. Default: on. Needs Show the party summary."],
      disabledIf = partyOff },
    { path = "party.world", page = "party", group = GENERAL, subgroup = WHICH, type = "bool", default = PS.world,
      label = L["Open-world parties"],
      desc = L["Show the summary after a group that stayed in the open world. Default: on. Needs Show the party summary."],
      disabledIf = partyOff },
    { path = "party.battleground", page = "party", group = GENERAL, subgroup = WHICH, type = "bool", default = PS.battleground,
      label = L["Battlegrounds"],
      desc = L["Show the summary after a battleground. Default: on. Needs Show the party summary."],
      disabledIf = partyOff },
    { path = "party.minMinutes", page = "party", group = GENERAL, subgroup = WHICH, type = "number",
      default = PS.minMinutes, min = 0, max = 30, step = 1,
      label = L["Shortest group to ask about (minutes)"],
      desc = L["Groups that lasted less than this show no summary, and players who were with you for less are left off the list. 0 asks about every group. Default: 2 minutes. Needs Show the party summary."],
      disabledIf = partyOff },
    { path = "party.roleTags", page = "party", group = GENERAL, subgroup = TAGS, type = "bool", default = PS.roleTags,
      label = L["Tag Tank, Healer and DPS"],
      desc = L["Tag each player with the role they had in the group. Only groups the summary asks about are tagged, and a tag you remove is not added again. Default: on. Needs Show the party summary."],
      disabledIf = partyOff },

    -- Tooltip > General: the unit tooltip's block about a player (#5; modules/UnitTip.lua reads them).
    { path = "tooltip.enabled", page = "tooltip", group = GENERAL, subgroup = TIP_WHEN, type = "bool", default = UT.enabled,
      label = L["Show in unit tooltips"],
      desc = L["Show what Better Who has on a player in the game's tooltip when you point at them, as soon as there is something to show. Default: on."],
      onChange = applyUnitTip },
    { path = "tooltip.combat", page = "tooltip", group = GENERAL, subgroup = TIP_WHEN, type = "bool", default = UT.combat,
      label = L["Show in combat"],
      desc = L["Show these lines while you are in combat too. Default: on. Needs Show in unit tooltips."],
      disabledIf = tooltipOff, onChange = applyUnitTip },
    { path = "tooltip.modifier", page = "tooltip", group = GENERAL, subgroup = TIP_WHEN, type = "string", widget = "Dropdown",
      values = { { value = "none", text = L["No key"] }, { value = "shift", text = L["Shift"] },
          { value = "ctrl", text = L["Ctrl"] }, { value = "alt", text = L["Alt"] } },
      default = UT.modifier,
      label = L["Only while holding"],
      desc = L["Show these lines only while you hold this key. No key shows them without holding anything. Default: No key. Needs Show in unit tooltips."],
      disabledIf = tooltipOff, onChange = applyUnitTip },
    { path = "tooltip.rating", page = "tooltip", group = GENERAL, subgroup = LINES, type = "bool", default = UT.rating,
      label = L["Rating"],
      desc = L["Show the stars you gave them. Default: on. Needs Show in unit tooltips."],
      disabledIf = tooltipOff, onChange = applyUnitTip },
    { path = "tooltip.tags", page = "tooltip", group = GENERAL, subgroup = LINES, type = "bool", default = UT.tags,
      label = L["Tags"],
      desc = L["Show their tags. Default: on. Needs Show in unit tooltips."],
      disabledIf = tooltipOff, onChange = applyUnitTip },
    { path = "tooltip.note", page = "tooltip", group = GENERAL, subgroup = LINES, type = "bool", default = UT.note,
      label = L["Note"],
      desc = L["Show your note on them. Default: on. Needs Show in unit tooltips."],
      disabledIf = tooltipOff, onChange = applyUnitTip },
    { path = "tooltip.groups", page = "tooltip", group = GENERAL, subgroup = LINES, type = "bool", default = UT.groups,
      label = L["Groups together"],
      desc = L["Show how often you grouped with them, and where and when you last did. Default: on. Needs Show in unit tooltips."],
      disabledIf = tooltipOff, onChange = applyUnitTip },
    { path = "tooltip.seen", page = "tooltip", group = GENERAL, subgroup = LINES, type = "bool", default = UT.seen,
      label = L["Last seen"],
      desc = L["Show where and when you last saw them, and how many times you have. Default: on. Needs Show in unit tooltips."],
      disabledIf = tooltipOff, onChange = applyUnitTip },
    { path = "tooltip.gear", page = "tooltip", group = GENERAL, subgroup = LINES, type = "bool", default = UT.gear,
      label = L["Gear and talents"],
      desc = L["Show their item level and talents from the last time you inspected them. Default: on. Needs Show in unit tooltips."],
      disabledIf = tooltipOff, onChange = applyUnitTip },
    { path = "tooltip.raiderio", page = "tooltip", group = GENERAL, subgroup = LINES, type = "bool", default = UT.raiderio,
      clients = { "retail" },
      label = L["Raider.IO score"],
      desc = L["Show their Mythic+ score, if you have the Raider.IO addon. Default: on. Needs Show in unit tooltips."],
      disabledIf = tooltipOff, onChange = applyUnitTip },

    -- Recruit > Message: what the recruiting view's Whisper types (spec §8).
    { path = "recruit.message", page = "recruit", group = MESSAGE, type = "string", dialogControl = "EditBox",
      wide = true, default = P.recruit.message,
      label = L["Recruit message"],
      desc = L["What Whisper types into the chat box in the Guilds tab's No guild view. {name} stands for the player's name. Nothing is sent until you press Enter, and an empty message types the default. Default: Hi {name}! My guild is recruiting. Would you like an invite?"] },

    -- Data > History: the retention (spec §6.5), then the readout and Purge history… (settings/Pages.lua).
    { path = "global.retention.sightingsDays", page = "data", group = PR.HISTORY_TAB, type = "number",
      default = R.sightingsDays, min = 1, max = 365, step = 1,
      label = L["Keep sightings for (days)"],
      desc = L["How long each sighting is kept. Older sightings are deleted a few at a time; a shorter value asks first. Ratings, notes and tags are never deleted. Shared by every character. Default: 30 days."],
      onChange = retentionChanged("global.retention.sightingsDays") },
    { path = "global.retention.peopleDays", page = "data", group = PR.HISTORY_TAB, type = "number",
      default = R.peopleDays, min = 30, max = 1825, step = 5,
      label = L["Keep people for (days)"],
      desc = L["How long a player's summary (first seen, levels, guilds, groups with you, the last inspect) is kept after you last saw them. A player with a rating, a note or a tag you added is always kept; a shorter value asks first. Shared by every character. Default: 365 days."],
      onChange = retentionChanged("global.retention.peopleDays") },
    { path = "global.retention.perPerson", page = "data", group = PR.HISTORY_TAB, type = "number",
      default = R.perPerson, min = 5, max = 500, step = 5,
      label = L["Maximum sightings per person"],
      desc = L["The most sightings kept for one player; the oldest go first. A smaller value asks first. Shared by every character. Default: 50."],
      onChange = retentionChanged("global.retention.perPerson") },
})
