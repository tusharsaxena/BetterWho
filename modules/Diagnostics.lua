local addonName, NS = ...
-- modules/Diagnostics.lua — this addon's sections of `/bwho diagnostics` (debug-logging-§14). The
-- library writes the markers, the identity header, a pcall per section and the cap.
NS.Diagnostics = NS.Diagnostics or {}

local TAG = "Diag"

-- Read state, never act: no hold, no event, no timer. `out:add` formats %s only, so raw values.
local function identity(out)
    local db, LC = NS.db, NS.Lifecycle
    out:add(TAG, "schema stored=%s code=%s", db.global.schemaVersion, NS.SCHEMA_VERSION)
    out:add(TAG, "profile=%s", db:GetCurrentProfile())
    out:add(TAG, "enabled=%s stoodDown=%s", NS.GetSetting("enabled"), NS.IsStoodDown())
    out:joined(TAG, "holds", LC:Holds())
    local l = NS.Store.LoadStats()
    out:add(TAG, "history load: moment=loading screen; %s", l
        and ("%.1f ms +%.1f MB (Store.Warm, %d people)"):format(l.ms, l.mb, l.people) or "not built")
end

local function settings(out)
    -- get(row) is handed the row: read its path.
    out:nonDefaults(NS.Schema, function(row) return NS.GetSetting(row.path) end,
        function(row) return row.default end, nil, { always = { "enabled", "skin.source", "skin.skin" } })
end

-- The /who search, the typed /who and the reads of the history.
local function searching(out)
    local w, h = NS.WhoRunner.State(), NS.WhoHook.State()
    out:add(TAG, "who search running=%s people=%s sent=%s of %s stopped=%s floor=%s", w.running, w.found, w.i, w.n, w.stopped,
        w.floorHit)
    out:add(TAG, "typed /who taken=%s, the client's list held=%s, chat filter=%s", h.wrapped, h.guarded, h.filter)
    local r = NS.HistoryTab.Result()
    out:add(TAG, "reads held by a fight=%s History=%s of %s players loading=%s", NS.Reads.Held(), r and r.players or 0,
        r and r.people or 0, NS.HistoryTab.Loading())
end

-- How big the history is and how full its file, as the last prune counted it.
local function historySize(out)
    local people, sightings, constants = NS.Store.Size()
    if not sightings then return out:add(TAG, "history people=%s; no prune has ended since the login", people) end
    out:add(TAG, "history people=%s; at the last prune sightings=%s constants=%s of %s", people, sightings, constants,
        NS.Store.CONSTANT_BUDGET)
end

local function state(out)
    if NS.IsStoodDown() then out:add(TAG, "stood down: runtime state released") return end
    out:add(TAG, "window shown=%s testMode=%s locked=%s minimized=%s", NS.Window.IsShown(), NS.IsTestMode(),
        NS.GetSetting("locked"), NS.GetSetting("window.minimized"))
    local c = NS.Capture.Counters()
    out:add(TAG, "capture seen=%s new=%s deduped=%s skipped=%s excluded=%s other faction=%s off=%s", c.seen, c.new, c.deduped,
        c.skipped, c.excluded, c.otherside, c.off)
    historySize(out)
    out:add(TAG, "typed and not saved: notes=%s tags=%s", NS.Drafts.Counts())
    local g = NS.Groups.Counters()
    out:add(TAG, "groups open=%s contacts=%s", g.open, NS.Contacts.Count())
    local r = NS.PartyRun.Counters()
    out:add(TAG, "party run=%s members=%s asked=%s skipped=%s held=%s", r.kind, r.members, r.asked, r.skipped, r.held)
    local i, q = NS.Inspect.Counters(), NS.Inspect.QueueState()
    out:add(TAG, "inspect requested=%s sent=%s stored=%s timeouts=%s queued=%s inFlight=%s", i.requested, i.sent,
        i.stored, i.timeouts, q.queued, q.inFlight ~= nil)
    local w = NS.InspectWhen.State()
    out:add(TAG, "inspect looks=%s waiting=%s", w.looks, w.waiting)
    out:add(TAG, "nearby inspects sent=%s noted=%s kept=%s cap=%s", i.nearby, q.nearby, NS.Store.NearbyCount(),
        NS.Store.NEARBY_CAP)
    local own = NS.Self.State()
    out:add(TAG, "own character reading=%s waiting=%s forgotten=%s", own.reading, own.waiting, own.forgotten)
    local s, people, layouts = NS.InspectStats.Counters(), NS.Store.StatisticsCount()
    out:add(TAG, "statistics asked=%s stored=%s timeouts=%s lost=%s queued=%s people=%s", s.asked, s.stored, s.timeouts,
        s.lost, s.queued, people)
    out:add(TAG, "boss kills in the last statistics=%s of %s", s.bosses, s.listed)
    out:add(TAG, "talents ranks=%s layouts=%s", i.ranks, layouts)
    local tip = NS.UnitTip.Counters()
    out:add(TAG, "unit tooltip hook=%s drawn=%s secret=%s unknown=%s", tip.hook, tip.drawn, tip.refused, tip.unknown)
    searching(out)
end

local function skin(out)
    local lib = LibStub and LibStub("LibKa0s-Skin-1.0", true)
    out:add(TAG, "skin engine=%s", lib and lib.MINOR or "absent")
    if not lib then return end
    local source, key = NS.SkinChoice()
    local appliedSource, appliedKey = lib:GetChoice(addonName)
    out:add(TAG, "stored=%s:%s applied=%s:%s", source, key, appliedSource, appliedKey)
end

local function rejected(out)
    out:list(TAG, "rejected events", NS.rejectedEvents or {})
end

-- A read that never raises: its answer, "unreadable" on an error, "unavailable" with no function.
local function read(fn, ...)
    if type(fn) ~= "function" then return "unavailable" end
    local ok, v = pcall(fn, ...)
    if not ok then return "unreadable" end
    return v
end

-- The client, the chat commands this install holds, the simulator, the launcher and the hooks.
local function integrations(out)
    out:add(TAG, "client=%s", read(NS.Compat.ClientKey))
    out:add(TAG, "slash: /bw=%s", read(NS.IsSlashClaimed, "/bw"))
    local sim = NS.Sim
    out:add(TAG, "sim: active=%s panel=%s", sim and read(sim.IsActive, sim), sim and read(sim.IsPanelShown, sim))
    local Lc = NS.Launcher
    out:add(TAG, "launcher: registered=%s shown=%s", Lc and read(Lc.IsRegistered, Lc), Lc and read(Lc.IsShown, Lc))
    local h = read(NS.Hooks.State)
    if type(h) == "table" then
        out:add(TAG, "hooks: itemRef=%s chatMenus=%s unitMenus=%s applicant=%s buttons=%s", h.itemRef, h.chatMenus,
            h.unitMenus, h.applicant, h.buttons)
    end
end

--- The sections, in report order (read at RUN time by core/DebugLogSetup.lua's descriptor).
function NS.Diagnostics.Sections()
    return {
        { "identity", identity },
        { "settings", settings },
        { "state", state },
        { "integrations", integrations },
        { "skin", skin },
        { "rejected", rejected },
    }
end
