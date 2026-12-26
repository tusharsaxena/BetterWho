local _, NS = ...
-- settings/PageRows.lua — the schema rows of the six feature pages (BW-SETTINGS, spec §9): Capture,
-- Search, Card, Hooks, Recruit and Data, and the acts behind them: the zone list's writer, the
-- retention's confirm, Clean up capital nameplates, Purge history… and the settings caches. settings/Pages.lua draws the pages.
--
-- DEFAULTS KEEP TODAY (options-ui-§26). Every row's default is defaults/Profile.lua's, which holds
-- what the modules read before the rows existed; the two new knobs, Reply timeout and Re-inspect
-- delay, default to the literals they replace (WhoRunner's 5 s, Inspect's 3600 s). Inspect nearby players
-- is a new feature's switch, on by default as the UX redesign's spec sets it (2026-12-26), and so are Read
-- statistics when inspecting and Ignore nameplates in capital cities, as the owner's second feedback round
-- sets them (2026-12-26).
--
-- THE CACHES (options-ui-§29). Reply timeout and Re-inspect delay are read on timers and events, so
-- they are cached on the modules' own fields (NS.WhoRunner.TIMEOUT, NS.Hooks.REPLY_WINDOW,
-- NS.Inspect.TTL), and the three switches of a nearby inspect, which every nameplate asks, as one flag
-- (NS.Inspect.NEARBY_ON), by PR.ApplyCache: the rows' onChange, OnInitialize and every profile event (a
-- switch, a copy, a reset, so Reset all settings too) call it.
--
-- A SHORTER RETENTION ASKS (BETTERWHO_SHORTEN). Lowering Keep sightings for, Keep people for or
-- Maximum sightings per person deletes history at the next prune, so a row change that lowers one
-- asks first: Yes starts the prune now, No (or Escape) writes the last confirmed value back through
-- the seam. A bulk write (a page's Defaults, Reset all settings) never asks here; it starts the
-- prune. Each has its own confirmation first: the Data page's Defaults asks (BETTERWHO_DATA_DEFAULTS,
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
PR.PAGES = { "capture", "search", "card", "hooks", "recruit", "data" }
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

--- Re-read every cached setting from the active profile: the runner's reply timeout and the
--- shift-click's wait on it, the inspect cache's re-inspect delay and whether it inspects nearby players, and the retention values a shorter
--- change is measured against.
function PR.ApplyCache()
    local timeout = NS.GetSetting("search.replyTimeout") or P.search.replyTimeout
    if NS.WhoRunner then NS.WhoRunner.TIMEOUT = timeout end
    if NS.Hooks then NS.Hooks.REPLY_WINDOW = timeout + PR.REPLY_MARGIN end
    if NS.Inspect then
        NS.Inspect.TTL = NS.GetSetting("capture.reinspect") or P.capture.reinspect
        NS.Inspect.NEARBY_ON = not (off("capture.inspectNearby") or off("capture.inspect") or off("capture.world"))
    end
    for _, path in ipairs(RETENTION) do confirmed[path] = NS.GetSetting(path) end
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

local pending     -- { path, value, old } while the confirmation is up
local restoring = false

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
    OnAccept     = function() PR.AcceptShorten() end,
    -- No, Escape and a dialog pushed off screen all end here: anything not accepted is declined.
    OnHide       = function() PR.DeclineShorten() end,
}

--- Yes: keep the shorter value and start the prune.
function PR.AcceptShorten()
    local p = pending
    pending = nil
    if not p then return end
    confirmed[p.path] = p.value
    prune()
end

--- No: write the last confirmed value back through the seam.
function PR.DeclineShorten()
    local p = pending
    pending = nil
    if not p then return end
    restoring = true
    NS.SetByPath(p.path, p.old)
    restoring = false
end

--- Whether restoring the Data page's defaults would lower a retention (and so delete history).
--- @return boolean
function PR.DefaultsShortens()
    for _, path in ipairs(RETENTION) do
        local row, value = NS.FindSchemaRow(path), NS.GetSetting(path)
        if row and type(value) == "number" and type(row.default) == "number" and value > row.default then
            return true
        end
    end
    return false
end

local function retentionChanged(path)
    return function(value)
        if restoring then return end
        local old = confirmed[path]
        local inBulk = NS.SchemaRuntime.InBulk and NS.SchemaRuntime.InBulk()
        if type(old) ~= "number" or type(value) ~= "number" or value >= old or inBulk
            or type(StaticPopup_Show) ~= "function" then
            confirmed[path] = value
            if type(old) == "number" and type(value) == "number" and value < old then prune() end
            return
        end
        pending = { path = path, value = value, old = old }
        StaticPopup_Show("BETTERWHO_SHORTEN", retentionLabel(path), tostring(value))
    end
end

-- ── Purge history… (BETTERWHO_PURGE) ─────────────────────────────────────────────────────────

StaticPopupDialogs.BETTERWHO_PURGE = {
    text         = L["Purge every sighting, group and inspect Better Who has recorded, on every character, and the recent searches? Ratings, notes, tags and saved searches are kept. This cannot be undone."],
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
    text         = L["Remove %s nameplate sightings in capital cities, and %s players seen nowhere else? Players with a note, a tag, a group, an inspect, or a whisper or invite from you stay. This cannot be undone."],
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

NS.RegisterSchemaRows({
    -- Capture > General: where sightings are recorded (spec §6.3, §6.4).
    { path = "capture.who", page = "capture", group = GENERAL, type = "bool", default = C.who,
      label = L["Record from /who"],
      desc = L["Record every player a /who search lists, typed or from the Search tab. Default: on."] },
    { path = "capture.world", page = "capture", group = GENERAL, type = "bool", default = C.world,
      label = L["Record in the open world"],
      desc = L["Record the players around you: nameplates, your target, your mouseover and your group. Off also stops the automatic inspects. Default: on."],
      onChange = applyCache },
    { path = "capture.capitals", page = "capture", group = GENERAL, type = "bool", default = C.capitals,
      label = L["Record in capital cities"],
      desc = L["Record sightings in capital cities too. Off keeps the busy cities out of your history. Default: on."] },
    { path = "capture.skipCapitalPlates", page = "capture", group = GENERAL, type = "bool",
      default = C.skipCapitalPlates,
      label = L["Ignore nameplates in capital cities"],
      desc = L["Do not record the players whose nameplates appear in a capital city. Players you target, mouse over, group with, inspect or find through /who there still count. Default: on. Needs Record in the open world and Record in capital cities."],
      disabledIf = function() return off("capture.capitals") or off("capture.world") end },
    { path = "capture.cooldown", page = "capture", group = GENERAL, type = "number", default = C.cooldown,
      min = 300, max = 86400, step = 300,
      label = L["Sighting cooldown (seconds)"],
      desc = L["How long a player seen again in the same zone is not recorded again. A level or guild change always records, and their last seen time still moves. Default: 3600 seconds."] },
    -- Capture > Never record: drawn by settings/Pages.lua's host tab, written whole through the seam.
    { path = "capture.zones", page = "capture", group = PR.ZONES_TAB, type = "map", skipRender = true,
      default = C.zones,
      label = L["Never record in these zones"],
      desc = L["The zones where nothing is recorded, by name. Default: none."] },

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
      desc = L["Inspect your target and your group members by yourself, out of combat, for the card's gear, item level, talents and PvP figures. The card's Inspect still works while this is off. Default: on. Needs Record in the open world (Capture > General)."],
      disabledIf = function() return off("capture.world") end,
      onChange = applyCache },
    { path = "capture.inspectNearby", page = "card", group = GEAR, type = "bool", default = C.inspectNearby,
      label = L["Inspect nearby players"],
      desc = L["Inspect the players on nameplates and under your mouse too, when no other inspect is waiting: at most one every 10 seconds, out of combat, and never where sightings are not recorded. Default: on. Needs Inspect automatically."],
      disabledIf = function() return off("capture.inspect") or off("capture.world") end,
      onChange = applyCache },
    { path = "capture.statistics", page = "card", group = GEAR, type = "bool", default = C.statistics,
      label = L["Read statistics when inspecting"],
      desc = L["Read a player's statistics when they are inspected, for the card's Statistics section: one player at a time, and never while the achievement window is open or another comparison is up. Default: on. Needs Inspect automatically."],
      disabledIf = function() return off("capture.inspect") or off("capture.world") end },
    { path = "capture.reinspect", page = "card", group = GEAR, type = "number", default = C.reinspect,
      min = 300, max = 86400, step = 300,
      label = L["Re-inspect delay (seconds)"],
      desc = L["How long to wait before inspecting the same player again automatically. Default: 3600 seconds. Needs Inspect automatically."],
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
      desc = L["How long a player's summary (first seen, levels, guilds, groups with you, the last inspect) is kept after you last saw them. A player with a note or a tag is always kept; a shorter value asks first. Shared by every character. Default: 365 days."],
      onChange = retentionChanged("global.retention.peopleDays") },
    { path = "global.retention.perPerson", page = "data", group = PR.HISTORY_TAB, type = "number",
      default = R.perPerson, min = 5, max = 500, step = 5,
      label = L["Maximum sightings per person"],
      desc = L["The most sightings kept for one player; the oldest go first. A smaller value asks first. Shared by every character. Default: 50."],
      onChange = retentionChanged("global.retention.perPerson") },
})
