local _, NS = ...
-- modules/WhoRunner.lua — NS.WhoRunner, the /who search: one query at a time, past the 50 cap by
-- the planner's sub-queries, each sent by a click (spec §4.2).
--
-- ONE QUERY, ONE CLICK. C_FriendList.SendWho needs a hardware event (P-WHO1), so the runner never
-- sends from a timer or an event: Start sends the first query and must be called from a click or a
-- typed slash line; Continue sends the next and is the Continue button's OnClick (and the Search
-- key's, and Enter's in the search box). Continue is refused while a reply is outstanding.
--
-- THE GAP (measured by the owner on WoW Forever, 2026-12-27: a /who 1 second after the last gets no reply, one
-- 5 seconds after it does). GAP seconds lie between two sends: Continue is refused until they are over
-- (State().wait, which the Search tab counts down), and a search started inside them is set up and not sent: it
-- waits for Continue the same way. The end of the gap sends nothing by itself.
--
-- THE WORDS (modules/SearchWords.lua). Start fills in `$myguild$` and the like once, before anything is sent, so a
-- search of several queries keeps the values it began with. State().search has the words, State().asSent the values
-- (Recent's text). A word that cannot be filled in refuses the search, with the reason as Start's second answer.
--
-- THE REPLY. WHO_LIST_UPDATE (an NS.FEATURE_EVENTS row) reads the reply's rows through
-- NS.Compat.WhoInfo, merges them into the results by person key (NS.Store.Key; a person in two
-- replies is one result, first-seen order, a later row filling the fields the first lacked) and hands
-- each row to NS.Capture.FromWho, so every result is a sighting (spec §6). A reply at the cap (50 rows
-- shown, or a total above the rows shown, P-WHO3) goes to NS.WhoPlanner.Split with its rows; its parts are queued
-- ahead of the rest (depth first, so the results arrive in level order), and a floor hit is remembered
-- for WHO_DONE. A reply that arrives while no search waits (Blizzard's Who list, another addon's
-- query) is still recorded as sightings, never added to the results.
--
-- WHOSE REPLY (M3 review). A reply carries no tag naming its query, so one that arrives while a
-- query waits is judged against it: a row outside the query's level range, or (when the query names
-- a class or a race this client knows, as the planner's parts do) of another one (a race the client's list lacks is
-- not judged: it may be the same one in other words), means the reply is someone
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
-- NOT COMPLETE. A part with no answer is not left unsaid: State().noAnswer names it while it waits to be tried
-- again, and after Stop or the stand-down, with State().notAsked for the parts never sent. A search whose parts were all answered
-- has neither.
--
-- REPLIES TO THE LIST. Before each send the runner asks for the reply on the list
-- (NS.Compat.SetWhoToUi(true), builder's call, P-WHO4): with the reply routed to chat a small reply
-- may print there and never fire WHO_LIST_UPDATE. Keeping FriendsFrame from popping and the chat's
-- result lines quiet is BW-WHOHOOK's (docs/taint.md). Once the query is settled (its reply taken, its
-- timeout, Stop, Clear, the stand-down) the runner puts the flag back where Blizzard keeps it,
-- NS.Compat.RestoreWhoToUi: true while Blizzard's Who list shows, false otherwise (BetterWho#1). A reply
-- that arrives after a timeout may then print in chat instead; Continue asks again on the list.
--
-- THE PLAYER'S OWN GUILD (modules/GuildRoster.lua). A search the guild list answers whole sends no /who. The
-- list the client holds may be old, so it is asked for (State().asking) and taken when GUILD_ROSTER_UPDATE (an
-- NS.FEATURE_EVENTS row) says it came; one updated within ROSTER_FRESH seconds is taken at once, since the client
-- asks the server no sooner. Each member is recorded as a /who row is, source "who". An update that says the
-- client may ask again is asked for again, and is taken after all when no other follows. When no list comes within
-- TIMEOUT, State().lost says so and Continue sends the search as a /who.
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
Runner.GAP = 5        -- seconds between two sends (see THE GAP)
Runner.ROSTER_FRESH = 10   -- seconds a guild list just updated is taken as it is; the client asks no sooner
Runner.TIMEOUT = 5    -- seconds before a reply counts as lost; *Reply timeout*, kept here by settings/PageRows.lua

-- One search's state. `queue` holds the specs still to send, head first; `current` the one in flight (waiting)
-- or the one that timed out (late reply welcome); `sent` and `planned` count the queries sent and known (sent +
-- queued); `one` says the search began as one query, so its parts differ in levels, race and class alone; `text`
-- is its own text, its first queries written out and joined by " + ", and `asSent` the same with the words filled in. `asking`, `heard`, `lost` and `fromRoster` are
-- the guild list's (THE PLAYER'S OWN GUILD).
local function blank(specs)
    specs = specs or {}
    return { queue = specs, current = nil, waiting = false, timedOut = false, running = specs[1] ~= nil,
        floorHit = false, stopped = false, sent = 0, planned = #specs, one = #specs == 1, text = nil, asSent = nil,
        noAnswer = nil, notAsked = nil, asking = false, heard = false, lost = false, fromRoster = nil, results = {}, byKey = {} }
end

local s = blank()     -- the search in hand
local timer
local serial = 0      -- one more for every search started or cleared (the Search tab's cache key)
local run = 0         -- one more for every search started or cleared; a preview laid or lifted leaves it
local preview         -- test mode's sample search { rows, text, noAnswer }, answered in place of the runner's
local routed = false  -- this runner set SetWhoToUi(true) for a query not yet settled
local sentText        -- the text of the query sent last, as the debug lines name it
local clock = { now = function() return GetTime() end }   -- `sent` and `roster`: when the last query went out and the guild list last came

local function send(name, ...)
    if NS.bus and NS.MSG and not NS.IsStoodDown() then NS.bus:SendMessage(NS.MSG[name], ...) end
end

local function progress() send("WHO_PROGRESS", s.sent, s.planned, #s.results) end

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

--- The seconds left before the next query may go out (THE GAP), 0 when it may.
--- @return number
function Runner.Wait()
    if not clock.sent then return 0 end
    return math.min(Runner.GAP, math.max(0, Runner.GAP - (clock.now() - clock.sent)))
end

--- Put another clock in place, { now = a function, ... }, and answer the one before it: a simulation's runs
--- ahead of the real one, and what it sends counts against no real query.
--- @param other table
--- @return table
function Runner.UseClock(other)
    local was = clock
    clock = other
    return was
end

local function onTimeout()
    timer = nil
    if not s.waiting then return end
    s.waiting, s.timedOut = false, true
    release()
    table.insert(s.queue, 1, s.current)
    NS.Print(NS.L["No /who reply came. Press Try again on the Search tab."])
    NS.Debug("Who", "no reply after %s s: %s", Runner.TIMEOUT, sentText)
    progress()
end

-- Send the queue's head. False (and nothing changes) when the client refuses the query.
local function sendHead()
    local spec = s.queue[1]
    if not spec then return false end
    NS.Compat.SetWhoToUi(true)
    routed = true
    local text = NS.WhoQuery.Format(spec)
    if not NS.Compat.SendWho(text) then
        release()
        NS.Debug("Who", "not sent, the client takes no such query now: %s", text)
        return false
    end
    clock.sent, sentText = clock.now(), text
    table.remove(s.queue, 1)
    if not s.timedOut then s.sent = s.sent + 1 end
    s.current, s.waiting, s.timedOut, s.lost = spec, true, false, false
    cancelTimer()
    timer = NS.addon:ScheduleTimer(onTimeout, Runner.TIMEOUT)
    NS.Debug("Who", "sent %s of %s: %s", s.sent, s.planned, text)
    progress()
    return true
end

local takeRoster   -- below, with the results

-- No list: the client could not be asked (`unasked`), or what came in the time given could not be read.
local function rosterLost(unasked)
    s.asking, s.lost = false, true
    if unasked then NS.Debug("Who", "no guild list: the client cannot be asked")
    elseif s.heard then NS.Debug("Who", "no guild list: it came and could not be read")
    else NS.Debug("Who", "no guild list: none came in %s s", Runner.TIMEOUT) end
    progress()
end

local function onRosterTimeout(unasked)
    timer = nil
    if not s.asking or (s.heard and takeRoster()) then return end
    rosterLost(unasked == true)
end

local function askRoster()
    cancelTimer()
    if not NS.Compat.RequestGuildRoster() then return onRosterTimeout(true) end
    NS.Debug("Who", "asking for the guild list")
    timer = NS.addon:ScheduleTimer(onRosterTimeout, Runner.TIMEOUT)
end

-- The player's own guild: from the list. A fresh one is taken on the next frame, so whoever started the search
-- hears WHO_DONE after Start has answered, as for a /who.
local function beginRoster()
    cancelTimer()
    release()
    s.asking = true
    if clock.roster and clock.now() - clock.roster < Runner.ROSTER_FRESH then
        timer = NS.addon:ScheduleTimer(function()
            timer = nil
            if s.asking and not takeRoster() then askRoster() end
        end, 0)
    else
        askRoster()
    end
    progress()
    return true
end

-- The first query: sent, or held for Continue inside THE GAP; the guild list instead when it answers the search.
local function begin()
    if NS.GuildRoster.Covers(s.queue) then return beginRoster() end
    if Runner.Wait() <= 0 then return sendHead() end
    cancelTimer()
    release()
    NS.Debug("Who", "held for the gap: %s s to go", Runner.Wait())
    progress()
    return true
end

local function finish()
    s.running, s.waiting, s.asking, s.lost, s.current = false, false, false, false, nil
    cancelTimer()
    release()
    NS.Debug("Who", "search over: %s people, %s of %s queries sent, stopped=%s, floor=%s", #s.results, s.sent, s.planned,
        s.stopped, s.floorHit)
    send("WHO_DONE", s.floorHit)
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
    for _, term in ipairs(arg) do
        if type(term) == "string" then term = NS.WhoQuery.Parse(term) end
        if type(term) == "table" then out[#out + 1] = term end
    end
    return out
end

local function refused(why)
    NS.Debug("Who", "search refused: %s", why)
    return false
end

--- Start a search: `/who` text, one spec, or a list of specs run in turn and merged (a saved search's
--- terms). Clears the last search's results and sends the first query (or holds it, see THE GAP), so it MUST be
--- called from a hardware-event path (a click, a typed slash line). False, with nothing changed, for a stood-down
--- addon, no query, one the client refuses (an empty query), or a word with nothing to fill in, which alone answers
--- why too (see THE WORDS).
--- @param textOrSpecs string|table
--- @return boolean started, string|nil why
function Runner.Start(textOrSpecs)
    if NS.IsStoodDown() then return refused("stood down") end
    local specs = specsOf(textOrSpecs)
    if #specs == 0 or NS.WhoQuery.Format(specs[1]) == "" then return refused("no query") end
    local filled, why = NS.SearchWords.Fill(specs)
    if why then return refused(why), why end
    local was, over = s, preview
    -- before the send, which takes the first spec off this same list and whose WHO_PROGRESS already speaks of
    -- the new search
    local asSent = textOf(filled)
    s, serial, preview, run = blank(filled), serial + 1, nil, run + 1
    s.text, s.asSent = textOf(specs), asSent
    NS.Debug("Who", "search: %s (%s queries)", asSent, s.planned)
    if not begin() then
        s, serial, preview, run = was, serial - 1, over, run - 1
        return false   -- sendHead said why
    end
    NS.Saved.NoteRecent(asSent)
    return true
end

-- Why Continue sends nothing now, or nil when it may.
local function continueRefusal()
    if not s.running then return "no search is running" end
    if s.waiting or s.asking then return "a reply is awaited" end
    if NS.IsStoodDown() then return "stood down" end
    return Runner.Wait() > 0 and "inside the gap" or nil
end

--- Send the next query (the Continue button's OnClick: a hardware event). False while a reply is
--- outstanding, inside THE GAP, when nothing is left, or when the client refuses it.
--- @return boolean
function Runner.Continue()
    local why = continueRefusal()
    if why then
        NS.Debug("Who", "Continue refused: %s", why)
        return false
    end
    return sendHead()
end

-- The words for a list of the search's queries (NS.WhoQuery.PartWords), nil for none.
local function partWords(specs) return specs[1] and NS.WhoQuery.PartWords(specs, s.one) or nil end

-- Drop what is left of the running search and keep what is missing (NOT COMPLETE).
local function abandon()
    if s.timedOut then table.remove(s.queue, 1) end   -- the unanswered query was put back at the head
    s.noAnswer = (s.timedOut or s.waiting) and partWords({ s.current }) or nil
    s.notAsked = partWords(s.queue)
    s.queue, s.stopped, s.timedOut = {}, true, false
end

--- Abandon the rest of the search (what is missing is kept, see NOT COMPLETE). The results so far stay (Runner.Results). Answers whether a search
--- was running; WHO_DONE follows when it was.
--- @return boolean
function Runner.Stop()
    if not s.running then return false end
    abandon()
    finish()
    return true
end

--- Forget the last search's results and state (a running search is stopped silently first).
function Runner.Clear()
    cancelTimer()
    release()
    if s.running then NS.Debug("Who", "search dropped: %s people so far", #s.results) end
    s, serial, preview, run = blank(), serial + 1, nil, run + 1
end

--- Lay a sample search over the runner's own (test mode): `rows` (Results' shape, each with `key`)
--- found by `text`, the part `noAnswer` names missing; nil takes it away. Results and State answer the preview
--- while it is there.
--- @param rows table[]|nil
--- @param text string|nil
--- @param noAnswer string|nil
function Runner.Preview(rows, text, noAnswer)
    preview = type(rows) == "table" and { rows = rows, text = text, noAnswer = noAnswer } or nil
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

--- The search's state for the Search tab: { running, waiting (a reply outstanding), ready (a query is next and
--- none is out), wait (the seconds before that one may go, 0 for now), canContinue (ready, and no wait),
--- asking (the guild list is awaited), lost (it did not come: Continue sends a /who), fromRoster ("all" or "some"
--- for a search the guild list answered, whole or narrowed), timedOut, noAnswer and notAsked (the parts missing, in words; "" for the whole search; nil for none, see NOT
--- COMPLETE), stopped, floorHit, i (queries sent), n (queries known), found (people merged), query (the
--- text in flight, or the next one), search (the search's own text, its queries joined by " + "), asSent (the same,
--- its words filled in), serial
--- (one more for every search started or cleared, and for a preview laid or lifted), run (the runner's own
--- search alone, the one under a preview included), sample (true while a preview answers) }.
--- @return table
function Runner.State()
    if preview then
        return { running = false, waiting = false, ready = false, wait = 0, canContinue = false, timedOut = false,
            stopped = false, floorHit = false, sample = true, i = 1, n = 1, found = #preview.rows,
            search = preview.text, asSent = preview.text, noAnswer = preview.noAnswer, serial = serial, run = run }
    end
    local spec = s.current or s.queue[1]
    local ready = s.running and not (s.waiting or s.asking) and s.queue[1] ~= nil
    local wait = ready and Runner.Wait() or 0
    return { running = s.running, waiting = s.waiting, ready = ready, wait = wait, canContinue = ready and wait <= 0,
        timedOut = s.timedOut, stopped = s.stopped, floorHit = s.floorHit, i = s.sent, n = s.planned,
        found = #s.results, query = spec and NS.WhoQuery.Format(spec) or nil, search = s.text, asSent = s.asSent, serial = serial, run = run,
        asking = s.asking, lost = s.lost, fromRoster = s.fromRoster,
        noAnswer = s.timedOut and partWords({ s.current }) or s.noAnswer, notAsked = s.notAsked }
end

--- The text of the search in hand, a preview's while one is laid; nil for none. State().search without the
--- table State makes, for what a paint asks.
--- @return string|nil
function Runner.SearchText()
    if preview then return preview.text end
    return s.text
end

--- Whether no search is in hand and none runs (the Search tab's start page shows).
--- @return boolean
function Runner.IsIdle()
    return not Runner.SearchText() and (preview ~= nil or not s.running)
end

--- The search's people, first-seen order: each a copy of Compat.WhoInfo's row plus `key`.
--- @return table[]
function Runner.Results()
    local out = {}
    for i, r in ipairs(preview and preview.rows or s.results) do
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
    local r = s.byKey[key]
    if not r then
        r = { key = key }
        s.byKey[key] = r
        s.results[#s.results + 1] = r
    end
    for k, v in pairs(info) do
        if r[k] == nil then r[k] = v end
    end
end

-- This client's races as a set, in lower case.
local function raceSet()
    local set = {}
    for _, race in ipairs(NS.Compat.Races()) do set[race:lower()] = true end
    return set
end

-- Whether a row's `race` is another than `want`, both in the client's list `races`; any other word is not judged.
-- Part of the name is enough, as for /who itself: "Dwarf" lists a Dark Iron Dwarf.
local function isOtherRace(race, want, races)
    race = race and race:lower()
    return race ~= nil and races[want] ~= nil and races[race] ~= nil and not race:find(want, 1, true)
end

-- Whether every row could be a reply to `spec` (see WHOSE REPLY).
local function fits(spec, rows)
    local lo, hi = tonumber(spec.minLevel), tonumber(spec.maxLevel)
    local class, race = NS.WhoQuery.ClassToken(spec), type(spec.race) == "string" and spec.race:lower() or nil
    local races = race and raceSet()
    for _, info in ipairs(rows) do
        local lv = info.level
        if lv and ((lo and lv < lo) or (hi and lv > hi)) then return false end
        if class and info.classToken and info.classToken ~= class then return false end
        if race and isOtherRace(info.race, race, races) then return false end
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
    if not (s.running and s.current ~= nil) then return false end
    return (s.waiting or s.timedOut) and fits(s.current, rows)
end

local function strayReply(n)
    if s.running and (s.waiting or s.timedOut) then NS.Debug("Who", "a reply that is not %s's: %s rows recorded only", sentText, n)
    else NS.Debug("Who", "a reply to no search of ours: %s rows recorded only", n) end
end

--- WHO_LIST_UPDATE: read the reply, record it, and (for the search's query) merge it and plan on.
function NS.addon.OnWhoListUpdate()
    if NS.IsStoodDown() then return end
    local shown, total = NS.Compat.WhoCount()
    local rows = readReply(shown)
    if not isMine(rows) then return strayReply(#rows) end
    local late = s.timedOut
    for _, info in ipairs(rows) do merge(info) end
    if s.timedOut then table.remove(s.queue, 1) end   -- the late reply's query was put back at the head
    s.waiting, s.timedOut = false, false
    cancelTimer()
    release()
    local parts, floor = NS.WhoPlanner.Split(s.current, shown >= Runner.CAP or total > shown, rows)
    if floor then s.floorHit = true end
    for i = #parts, 1, -1 do table.insert(s.queue, 1, parts[i]) end
    s.planned = s.planned + #parts
    NS.Debug("Who", "%s: %s rows of %s listed, %s people so far, split into %s, %s queries left%s", late and "late reply" or "reply",
        shown, total, #s.results, #parts, #s.queue, floor and ", over the cap and cannot be split" or "")
    send("WHO_RESULTS")
    progress()
    if s.queue[1] == nil then finish() end
end

-- The guild list as the search's answer. False, with nothing changed, while there is none to read.
takeRoster = function()
    local rows = NS.GuildRoster.Read(s.queue)
    if not rows then return false end
    s.fromRoster = NS.GuildRoster.IsWhole(s.queue) and "all" or "some"
    s.queue, s.asking, s.lost, s.sent, s.planned = {}, false, false, 1, 1
    for _, info in ipairs(rows) do
        NS.Capture.FromWho(info)
        merge(info)
    end
    NS.Debug("Who", "guild list: %s people (%s)", #rows, s.fromRoster)
    send("WHO_RESULTS")
    progress()
    finish()
    return true
end

--- GUILD_ROSTER_UPDATE: the guild list a search waits for (one that came too late, before Continue, too).
--- `more` is true when the client may ask for it again. With no such search it costs one clock read.
function NS.addon.OnGuildRosterUpdate(_, _, more)
    if NS.IsStoodDown() then return end
    local wanted = s.asking or s.lost
    if not NS.Compat.IsSecret(more) and more == true then
        s.heard = true
        if wanted then NS.Compat.RequestGuildRoster() end
        return
    end
    clock.roster = clock.now()
    if wanted then takeRoster() end
end

local EV = NS.FEATURE_EVENTS
EV[#EV + 1] = { "GUILD_ROSTER_UPDATE", "OnGuildRosterUpdate" }
EV[#EV + 1] = { "WHO_LIST_UPDATE", "OnWhoListUpdate" }

-- The stand-down cancels every timer after its steps run; the search is dropped with it, results kept.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    timer = nil
    if s.running then abandon() end
    s.queue, s.current, s.waiting, s.timedOut, s.running = {}, nil, false, false, false
    s.asking, s.lost = false, false
    release()
end
