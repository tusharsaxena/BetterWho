local _, NS = ...
-- modules/WhoRunner.lua — NS.WhoRunner, the /who search: one query at a time, past the 50 cap by
-- the planner's sub-queries, each sent by a click (spec §4.2).
--
-- ONE QUERY, ONE CLICK. C_FriendList.SendWho needs a hardware event (P-WHO1), so the runner never
-- sends from a timer or an event: Start sends the first query and must be called from a click or a
-- typed slash line; Continue sends the next and is the Continue button's OnClick (and the Search
-- key's, and Enter's in the search box). Continue is refused while a reply is outstanding, so the
-- server's own throttle is respected (spec §4.2).
--
-- THE REPLY. WHO_LIST_UPDATE (an NS.FEATURE_EVENTS row) reads the reply's rows through
-- NS.Compat.WhoInfo, merges them into the results by person key (NS.Store.Key; a person in two
-- replies is one result, first-seen order, a later row filling the fields the first lacked) and hands
-- each row to NS.Capture.FromWho, so every result is a sighting (spec §6). A reply at the cap (50 rows
-- shown, or a total above the rows shown, P-WHO3) goes to NS.WhoPlanner.Split; its parts are queued
-- ahead of the rest (depth first, so the results arrive in level order), and a floor hit is remembered
-- for WHO_DONE. A reply that arrives while no search waits (Blizzard's Who list, another addon's
-- query) is still recorded as sightings, never added to the results.
--
-- WHOSE REPLY (M3 review). A reply carries no tag naming its query, so one that arrives while a
-- query waits is judged against it: a row outside the query's level range, or (when the query names
-- a class this client knows, as the planner's parts do) of another class, means the reply is someone
-- else's (an earlier search replaced before its reply came, Blizzard's Who list refreshed, another
-- addon's /who). Such a reply is recorded as sightings only, and the query keeps waiting for its own
-- (or times out). An empty reply fits any query. A reply to a narrower query that happens to fit is
-- still taken (Known Limitations).
--
-- THE TIMEOUT (Review Focus 3). Each send arms a timer (TIMEOUT seconds). If no reply comes (the
-- server throttled the query, or another addon's SetWhoToUi call ate it), the query goes back to the
-- head of the queue, Continue is enabled again, the state says `timedOut` and the chat says so once.
-- A reply that still arrives before Continue is taken as that query's reply.
--
-- REPLIES TO THE LIST. Before each send the runner asks for the reply on the list
-- (NS.Compat.SetWhoToUi(true), builder's call, P-WHO4): with the reply routed to chat a small reply
-- may print there and never fire WHO_LIST_UPDATE. Keeping FriendsFrame from popping and the chat's
-- result lines quiet is BW-WHOHOOK's (docs/taint.md). Once the query is settled (its reply taken, its
-- timeout, Stop, Clear, the stand-down) the runner puts the flag back where Blizzard keeps it,
-- NS.Compat.RestoreWhoToUi: true while Blizzard's Who list shows, false otherwise (BetterWho#1). A reply
-- that arrives after a timeout may then print in chat instead; Continue asks again on the list.
--
-- THE MESSAGES (core/Bus.lua). WHO_PROGRESS(i, n, found) after each send, reply and timeout: query i
-- of the n known so far, `found` people merged. WHO_RESULTS() after each reply merged. WHO_DONE(floorHit)
-- when the queue runs out or Stop abandons it. A stood-down addon sends and records nothing; the
-- stand-down stops the search.
--
-- THE PREVIEW (test mode, modules/TestData.lua). Runner.Preview lays a sample search over the runner's
-- own: Results and State answer it until test mode takes it away, a search starts or the results are
-- cleared. The runner's own state underneath is never touched, its `run` number included, which says
-- whether the search under it is still the one it was laid over. HidePreview empties the sample in place (the
-- Search tab going back to its start page): no search is in hand until test mode takes the preview away and
-- the runner's own shows again, a search still in flight included.

NS.WhoRunner = NS.WhoRunner or {}
local Runner = NS.WhoRunner

Runner.CAP = 50       -- rows the server lists in one reply (P-WHO3)
Runner.TIMEOUT = 5    -- seconds before a reply counts as lost; *Reply timeout*, kept here by settings/PageRows.lua

local queue = {}      -- the specs still to send, head first
local current         -- the spec in flight (waiting) or the one that timed out (late reply welcome)
local waiting = false
local timedOut = false
local running = false
local floorHit = false
local stopped = false
local sent, planned = 0, 0   -- queries sent; queries known (sent + queued)
local results, byKey = {}, {}
local timer
local serial = 0      -- one more for every search started or cleared (the Search tab's cache key)
local run = 0         -- one more for every search started or cleared; a preview laid or lifted leaves it
local searchText      -- the search's own text: its first query written out, " + " and the rest
local preview         -- test mode's sample search { rows, text }, answered in place of the runner's
local routed = false  -- this runner set SetWhoToUi(true) for a query not yet settled

local function send(name, ...)
    if NS.bus and NS.MSG and not NS.IsStoodDown() then NS.bus:SendMessage(NS.MSG[name], ...) end
end

local function progress() send("WHO_PROGRESS", sent, planned, #results) end

local function cancelTimer()
    if timer then NS.addon:CancelTimer(timer) end
    timer = nil
end

-- The query is settled: the reply routing goes back where Blizzard keeps it (see REPLIES TO THE LIST).
local function release()
    if not routed then return end
    routed = false
    NS.Compat.RestoreWhoToUi()
end

local function onTimeout()
    timer = nil
    if not waiting then return end
    waiting, timedOut = false, true
    release()
    table.insert(queue, 1, current)
    NS.Print(NS.L["No /who reply came. Press Continue to try again."])
    NS.Debug("Who", "no reply after %d s: %s", Runner.TIMEOUT, NS.WhoQuery.Format(current))
    progress()
end

-- Send the queue's head. False (and nothing changes) when the client refuses the query.
local function sendHead()
    local spec = queue[1]
    if not spec then return false end
    NS.Compat.SetWhoToUi(true)
    routed = true
    if not NS.Compat.SendWho(NS.WhoQuery.Format(spec)) then release(); return false end
    table.remove(queue, 1)
    if not timedOut then sent = sent + 1 end
    current, waiting, timedOut = spec, true, false
    cancelTimer()
    timer = NS.addon:ScheduleTimer(onTimeout, Runner.TIMEOUT)
    progress()
    return true
end

local function finish()
    running, waiting, current = false, false, nil
    cancelTimer()
    release()
    send("WHO_DONE", floorHit)
end

-- The search's text for the Search tab's box: each query written out, joined by " + ".
local function textOf(specs)
    local parts = {}
    for i, spec in ipairs(specs) do parts[i] = NS.WhoQuery.Format(spec) end
    return table.concat(parts, " + ")
end

-- A list of specs from Start's argument: text, one spec, or a list of specs.
local function specsOf(arg)
    if type(arg) == "string" then
        if NS.Compat.IsSecret(arg) then return {} end
        return { NS.WhoQuery.Parse(arg) }
    end
    if type(arg) ~= "table" then return {} end
    if arg[1] == nil then return { arg } end
    local out = {}
    for _, s in ipairs(arg) do
        if type(s) == "string" then s = NS.WhoQuery.Parse(s) end
        if type(s) == "table" then out[#out + 1] = s end
    end
    return out
end

--- Start a search: `/who` text, one spec, or a list of specs run in turn and merged (a saved search's
--- terms). Clears the last search's results and sends the first query, so it MUST be called from a
--- hardware-event path (a click, a typed slash line). False, with nothing changed, for a stood-down
--- addon, no query or one the client refuses (an empty query).
--- @param textOrSpecs string|table
--- @return boolean
function Runner.Start(textOrSpecs)
    if NS.IsStoodDown() then return false end
    local specs = specsOf(textOrSpecs)
    if #specs == 0 or NS.WhoQuery.Format(specs[1]) == "" then return false end
    local text = textOf(specs)   -- before the send, which takes the first spec off this same list
    local was = { queue, current, waiting, timedOut, running, floorHit, stopped, sent, planned, results, byKey,
        serial, searchText, preview, run }
    queue, current, waiting, timedOut, running, floorHit, stopped = specs, nil, false, false, true, false, false
    sent, planned, results, byKey = 0, #specs, {}, {}
    -- before the send, whose WHO_PROGRESS already speaks of the new search
    serial, searchText, preview, run = serial + 1, text, nil, run + 1
    if not sendHead() then
        queue, current, waiting, timedOut, running, floorHit, stopped, sent, planned, results, byKey,
            serial, searchText, preview, run = unpack(was, 1, 15)
        return false
    end
    NS.Saved.NoteRecent(text)
    return true
end

--- Send the next query (the Continue button's OnClick: a hardware event). False while a reply is
--- outstanding, when nothing is left, or when the client refuses it.
--- @return boolean
function Runner.Continue()
    if not running or waiting or NS.IsStoodDown() then return false end
    return sendHead()
end

--- Abandon the rest of the search. The results so far stay (Runner.Results). Answers whether a search
--- was running; WHO_DONE follows when it was.
--- @return boolean
function Runner.Stop()
    if not running then return false end
    queue, stopped, timedOut = {}, true, false
    finish()
    return true
end

--- Forget the last search's results and state (a running search is stopped silently first).
function Runner.Clear()
    cancelTimer()
    release()
    queue, current, waiting, timedOut, running, floorHit, stopped = {}, nil, false, false, false, false, false
    sent, planned, results, byKey = 0, 0, {}, {}
    serial, searchText, preview, run = serial + 1, nil, nil, run + 1
end

--- Lay a sample search over the runner's own (test mode): `rows` (Results' shape, each with `key`)
--- found by `text`; nil takes it away. Results and State answer the preview while it is there.
--- @param rows table[]|nil
--- @param text string|nil
function Runner.Preview(rows, text)
    preview = type(rows) == "table" and { rows = rows, text = text } or nil
    serial = serial + 1
    send("WHO_RESULTS")
end

--- Empty the sample search laid over the runner's own, which stays under it. False with none there.
--- @return boolean
function Runner.HidePreview()
    if not preview then return false end
    Runner.Preview({})
    return true
end

--- The search's state for the Search tab: { running, waiting (a reply outstanding), canContinue,
--- timedOut, stopped, floorHit, i (queries sent), n (queries known), found (people merged), query (the
--- text in flight, or the next one), search (the search's own text, its queries joined by " + "), serial
--- (one more for every search started or cleared, and for a preview laid or lifted), run (the runner's own
--- search alone, the one under a preview included), sample (true while a preview answers) }.
--- @return table
function Runner.State()
    if preview then
        return { running = false, waiting = false, canContinue = false, timedOut = false, stopped = false,
            floorHit = false, sample = true, i = 1, n = 1, found = #preview.rows, search = preview.text, serial = serial,
            run = run }
    end
    local spec = current or queue[1]
    return { running = running, waiting = waiting, canContinue = running and not waiting and queue[1] ~= nil,
        timedOut = timedOut, stopped = stopped, floorHit = floorHit, i = sent, n = planned, found = #results,
        query = spec and NS.WhoQuery.Format(spec) or nil, search = searchText, serial = serial, run = run }
end

--- The text of the search in hand, a preview's while one is laid; nil for none. State().search without the
--- table State makes, for what a paint asks.
--- @return string|nil
function Runner.SearchText()
    if preview then return preview.text end
    return searchText
end

--- Whether no search is in hand and none runs (the Search tab's start page shows).
--- @return boolean
function Runner.IsIdle()
    return not Runner.SearchText() and (preview ~= nil or not running)
end

--- The search's people, first-seen order: each a copy of Compat.WhoInfo's row plus `key`.
--- @return table[]
function Runner.Results()
    local out = {}
    for i, r in ipairs(preview and preview.rows or results) do
        local c = {}
        for k, v in pairs(r) do c[k] = v end
        out[i] = c
    end
    return out
end

-- One row into the results: a new person appended, a known one's missing fields filled.
local function merge(info)
    local key = NS.Store.Key(info.name, info.realm)
    if not key then return end
    local r = byKey[key]
    if not r then
        r = { key = key }
        byKey[key] = r
        results[#results + 1] = r
    end
    for k, v in pairs(info) do
        if r[k] == nil then r[k] = v end
    end
end

-- The class token a spec's class names, when it is one of this client's class names (the planner
-- writes ClassName's); nil for no class or a word the player typed, which is never judged.
local function specClass(spec)
    local want = type(spec.class) == "string" and spec.class:lower()
    if not want then return nil end
    for _, token in ipairs(NS.Compat.Classes()) do
        local name = NS.Compat.ClassName(token)
        if name and name:lower() == want then return token end
    end
    return nil
end

-- Whether every row could be a reply to `spec` (see WHOSE REPLY).
local function fits(spec, rows)
    local lo, hi, class = tonumber(spec.minLevel), tonumber(spec.maxLevel), specClass(spec)
    for _, info in ipairs(rows) do
        local lv = info.level
        if lv and ((lo and lv < lo) or (hi and lv > hi)) then return false end
        if class and info.classToken and info.classToken ~= class then return false end
    end
    return true
end

-- The reply's rows, each recorded as a sighting.
local function readReply(shown)
    local rows = {}
    for i = 1, shown do
        local info = NS.Compat.WhoInfo(i)
        if info then
            rows[#rows + 1] = info
            NS.Capture.FromWho(info)
        end
    end
    return rows
end

-- Whether `rows` answer the search's outstanding query (see WHOSE REPLY).
local function isMine(rows)
    if not (running and current ~= nil) then return false end
    return (waiting or timedOut) and fits(current, rows)
end

--- WHO_LIST_UPDATE: read the reply, record it, and (for the search's query) merge it and plan on.
function NS.addon.OnWhoListUpdate()
    if NS.IsStoodDown() then return end
    local shown, total = NS.Compat.WhoCount()
    local rows = readReply(shown)
    if not isMine(rows) then
        if running and waiting then NS.Debug("Who", "a reply that is not %s's: recorded only", NS.WhoQuery.Format(current)) end
        return
    end
    for _, info in ipairs(rows) do merge(info) end
    if timedOut then table.remove(queue, 1) end   -- the late reply's query was put back at the head
    waiting, timedOut = false, false
    cancelTimer()
    release()
    local parts, floor = NS.WhoPlanner.Split(current, shown >= Runner.CAP or total > shown, rows)
    if floor then floorHit = true end
    for i = #parts, 1, -1 do table.insert(queue, 1, parts[i]) end
    planned = planned + #parts
    send("WHO_RESULTS")
    progress()
    if queue[1] == nil then finish() end
end

local EV = NS.FEATURE_EVENTS
EV[#EV + 1] = { "WHO_LIST_UPDATE", "OnWhoListUpdate" }

-- The stand-down cancels every timer after its steps run; the search is dropped with it, results kept.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    timer = nil
    queue, current, waiting, timedOut, running = {}, nil, false, false, false
    release()
end
