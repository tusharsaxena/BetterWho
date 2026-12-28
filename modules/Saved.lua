local addonName, NS = ...
-- modules/Saved.lua — NS.Saved, the saved searches (BW-SAVED, spec §4.3) and the recent ones: a name, one
-- or more /who terms run in turn and merged, and the Search tab's filters when it was saved. Make, Edit,
-- Rename, Delete, Run, what changed since the last run (new names, names not online now, level-ups),
-- *Remind me on login* and *Pin to the Filter menu*. modules/SearchStart.lua lists them on the Search tab,
-- modules/SavedDetail.lua draws one, and modules/SearchBuilder.lua makes and edits them.
--
-- ACCOUNT-WIDE. The list lives in the history store's root (BetterWhoDB.global.saved, reached through
-- NS.Store.SavedSearches), so every character shares it and a scratch root (the suites, test and sim
-- mode) has its own. Each entry: { id, name, terms = {text...}, filters|nil, remind, pin, created,
-- lastRun|nil, found|nil, queries|nil, partial|nil, ran|nil, last|nil = { [key] = level }, delta|nil = { new = {key...},
-- gone = {key...}, ups = {{ key, from, to }...}, counts|nil = { [list] = how many } } } (docs/schema.md).
-- Each of the delta's lists is kept to DELTA_CAP people; `counts` has the whole number of a list that was
-- cut. Prune and purge never touch it.
--
-- THE DEFAULTS (AddDefaults, feedback round 5): five searches whose words fill themselves in at each run
-- (NS.SearchWords), so one list serves every character. Put after whatever is there, once per history root: the
-- schema's step 7 does it for the real one, a simulation and test mode for theirs. `defaults` on the saved table says
-- it was done, so one that was deleted stays away. /who cannot ask for players without a guild: *No guild* is that
-- filter, saved with the search.
--
-- RECENT (`recentSearches`, the same root). Every search that really started, a typed /who included
-- (NS.WhoRunner.Start calls Saved.NoteRecent): its text and when, newest first, each text once, at most
-- RECENT_CAP. When it is done the entry also keeps how many players it found (`found`, and `partial` when it
-- was stopped or hit a floor, so there are more); a search still running, one dropped before any player was
-- found and an entry from before this was kept have none. Test mode's sample world has its own list, and a search started over it is not noted.
-- Purge history empties it (NS.Store.Purge): a search can hold a player's name.
--
-- A RUN IS A CLICK. Saved.Run starts the terms in NS.WhoRunner (one query sent, the rest each on a
-- Continue click, P-WHO1), puts the saved filters on the Search tab and opens it, where the progress
-- line and Continue are. It MUST be called from a hardware-event path: the start page's and the detail's Run buttons, the
-- pinned row in the Search tab's Filter menu, or a click on the login reminder's link.
--
-- THE DELTA. When the runner says WHO_DONE for the search Saved.Run started (the same runner `run`, which
-- test mode's sample leaves alone, not stopped), the results that pass the saved filters are
-- compared with the last run's people: new (not there last time), not online now (there last time, not now) and level-ups (a known level that went
-- up). A first run has nothing to compare with. A stopped run changes nothing (a partial result would
-- call everyone not reached "not online"), and neither does one whose list went away meanwhile (test mode
-- turned on or off: the same id names another search there). An unread level never counts as a change and
-- keeps the known one.
-- The saved filters choose who the search's people are, never who is online: a person in the reply whom
-- the filters now leave out (moved zone, dinged out of the level band) is not "not online now"; they
-- drop out of the search's people, and a level that went up still counts as a level-up.
--
-- THE SAME SEARCH ONLY. A search with words is another search on another character or in another zone. `ran` is
-- what its last run really sent: a run that sends something else is a first run, and until it runs again the figures
-- of the last one are not shown as this one's (IsElsewhere). The same text finds other people on another realm or side,
-- so `ranAt` is where it was sent (NS.SearchWords.Side). A search with no words keeps neither.
--
-- A FLOOR HIT IS PARTIAL. A run that ends with WHO_DONE(floorHit) listed only the first fifty of a
-- part it could not split (docs/ARCHITECTURE.md), so its people are not everyone online: it is stamped
-- (`partial`, when, how many found, the queries) and compared with nothing, and the last full run's
-- people stay for the next run to compare with.
--
-- EDIT (builder's call). New terms or new filters forget the last run: its people belong to the old
-- search, so the next run is a first run.
--
-- THE LOGIN REMINDER prints one chat line per search with the option on, once a session, at the first
-- stand-up. Its link (`|Haddon:BetterWho:saved:<id>|h`) runs the search when clicked: modules/Hooks.lua's
-- one SetItemRef post-hook hands every clicked link to Saved.OnItemRef (probe P-LINK). The line itself
-- NEVER runs anything.
--
-- THE PIN puts the search at the top of the Search tab's Filter menu (NS.SearchTab.AddMenuSource), with a
-- "Save this search" row under the pinned ones (the Search tab's Save).
--
-- LOAD ORDER. After modules/SearchTab.lua, whose AddMenuSource it calls at FILE SCOPE, core/Bus.lua
-- (NS.MSG, NS.NewBusTarget), its bus target's maker, and core/BetterWho.lua (NS.STAND_UP, NS.STAND_DOWN),
-- which it appends steps to at FILE SCOPE. modules/Store.lua, modules/WhoRunner.lua, modules/WhoQuery.lua,
-- modules/SearchWords.lua, modules/SearchBuilder.lua and modules/MainWindow.lua are reached at call time.

NS.Saved = NS.Saved or {}
local S = NS.Saved
local L = NS.L

S.SEP = " + "          -- between the terms in typed text (the runner's own search text uses it too)
S.NAMES_SHOWN = 8      -- names listed in one delta line before "and N more"
S.OPTIONS = { remind = true, pin = true }
S.DELTA_CAP = 50       -- people kept per delta list
S.RECENT_CAP = 10      -- recent searches kept

local pending          -- { id, run, root }: the run Saved.Run started, until its WHO_DONE
local reminded = false -- the login reminder printed this session

local function isSecret(v) return NS.Compat.IsSecret(v) end
local trim = NS.Shared.Trim

local function data() return NS.Store.SavedSearches() end

local function changed()
    if NS.Window and NS.Window.Render then NS.Window.Render() end
end

-- ── reading ─────────────────────────────────────────────────────────────────────────────────

--- Every saved search, in the order made (the live list: read, never write).
--- @return table[]
function S.List() return data().list end

--- How many searches are saved.
--- @return number
function S.Count() return #data().list end

--- The search with `id`, or nil.
--- @param id number
--- @return table|nil
function S.Get(id)
    for _, e in ipairs(data().list) do
        if e.id == id then return e end
    end
    return nil
end

local TERM_SEP = " · "   -- between the terms in a tooltip

-- /who specs written out, joined by `sep`.
local function written(specs, sep)
    local out = {}
    for i, spec in ipairs(specs) do out[i] = NS.WhoQuery.Format(spec) end
    return table.concat(out, sep)
end

--- What a run of search `e` would send now, its words filled in and its terms joined by " + "; nil, and why, when it
--- cannot run.
--- @param e table
--- @return string|nil text, string|nil why
function S.AsSent(e)
    local specs, why = NS.SearchWords.FillTerms(e.terms)
    if why then return nil, why end
    return written(specs, S.SEP)
end

--- Why search `e` cannot run now (a word with nothing to fill in), or nil.
--- @param e table
--- @return string|nil
function S.WhyNot(e)
    if not NS.SearchWords.In(e.terms) then return nil end
    return (select(2, S.AsSent(e)))
end

--- Whether the last run of search `e` was of something else than it would send now (see THE SAME SEARCH ONLY).
--- @param e table
--- @return boolean
function S.IsElsewhere(e)
    if e.ran == nil then return false end
    return e.ran ~= S.AsSent(e) or (e.ranAt ~= nil and e.ranAt ~= NS.SearchWords.Side())
end

--- A saved row's tooltip: what it sends; for a search with words what it sends now, or why it cannot run, and what it
--- is saved as.
--- @param e table
--- @return table  a list for NS.Tip
function S.TipText(e)
    local Tip = NS.Tip
    local own = table.concat(e.terms, TERM_SEP)
    local hint = Tip.Hint(L["Click for what changed since its last run."])
    if not NS.SearchWords.In(e.terms) then return { Tip.Fact(L["Sends"], own), hint } end
    local specs, why = NS.SearchWords.FillTerms(e.terms)
    return { why and Tip.Line(why, "sem.warn") or Tip.Fact(L["Sends"], written(specs, TERM_SEP)),
        Tip.Fact(L["Saved as"], own), hint }
end

--- The run in flight that Saved.Run started, or nil.
--- @return number|nil
function S.Pending() return pending and pending.id or nil end

-- ── the terms and the filters ───────────────────────────────────────────────────────────────

local function validTerm(t)
    if isSecret(t) or type(t) ~= "string" then return nil end
    t = trim(t)
    if t == "" or NS.WhoQuery.Format(NS.WhoQuery.Parse(t)) == "" then return nil end
    return t
end

--- The terms in `input`: text with the terms joined by " + ", or a list of texts. Blanks are dropped,
--- the rest trimmed; a secret is nothing.
--- @param input string|table
--- @return string[]
function S.Terms(input)
    local raw = {}
    if type(input) == "string" and not isSecret(input) then
        for part in (input .. S.SEP):gmatch("(.-)%s+%+%s+") do raw[#raw + 1] = part end
    elseif type(input) == "table" then
        raw = input
    end
    local out = {}
    for _, t in ipairs(raw) do
        t = validTerm(t)
        if t then out[#out + 1] = t end
    end
    return out
end

--- /who terms in words: "Guild: RUNT", "Priest, Druid · 55-60" (NS.WhoQuery.Words), the words that fill themselves in
--- with their values of now.
--- @param terms string[]
--- @return string
function S.WordsOf(terms)
    return NS.WhoQuery.Words((NS.SearchWords.FillTerms(terms)))
end

local FILTER_KEYS = { "level", "class", "race", "zone", "guild", "noGuild", "seen", "info" }

-- A copy of the Search tab's filter set `f`, nil when it filters nothing.
local function copyFilters(f)
    if type(f) ~= "table" then return nil end
    local out
    for _, k in ipairs(FILTER_KEYS) do
        local v = f[k]
        if v ~= nil and v ~= false and not isSecret(v) then
            out = out or {}
            out[k] = type(v) == "table" and { v[1], v[2] } or v
        end
    end
    return out
end

local function sameFilters(a, b)
    a, b = a or {}, b or {}
    for _, k in ipairs(FILTER_KEYS) do
        local va, vb = a[k], b[k]
        if type(va) == "table" and type(vb) == "table" then
            if va[1] ~= vb[1] or va[2] ~= vb[2] then return false end
        elseif va ~= vb then
            return false
        end
    end
    return true
end

local function forgetRun(e)
    e.lastRun, e.found, e.queries, e.last, e.delta, e.partial, e.ran, e.ranAt = nil, nil, nil, nil, nil, nil, nil, nil
end

local function levelWords(v)
    if type(v) ~= "table" then return nil end
    return v[1] == v[2] and L["Lvl %d"]:format(v[1]) or L["Lvl %d-%d"]:format(v[1], v[2])
end

-- Filter `k`'s value `v` in words; the race, the zone and the guild are their own.
local function filterWords(k, v)
    if k == "level" then return levelWords(v) end
    if k == "class" then return NS.Compat.ClassName(v) or v end
    if k == "noGuild" then return L["No guild"] end
    if k == "seen" then return NS.SearchTab.SeenLabel(v) end
    if k == "info" then return NS.SearchTab.InfoLabel(v) end
    return tostring(v)
end

--- Saved filters in words: "Lvl 55-60, Priest, Orgrimmar", or nil with none.
--- @param f table|nil
--- @return string|nil
function S.FiltersText(f)
    if type(f) ~= "table" then return nil end
    local parts = {}
    for _, k in ipairs(FILTER_KEYS) do
        local v = f[k]
        if v then parts[#parts + 1] = filterWords(k, v) end
    end
    if #parts == 0 then return nil end
    return table.concat(parts, ", ")
end

--- What search `e` finds, in words: its terms, then the filters it was saved with.
--- @param e table
--- @return string
function S.WhatText(e)
    local s, rest = S.WordsOf(e.terms), copyFilters(e.filters)
    if rest and rest.noGuild then
        s, rest.noGuild = s .. " · " .. L["only without a guild"], nil
    end
    local f = S.FiltersText(rest)
    if f then s = s .. " · " .. L["filtered: %s"]:format(f) end
    return s
end

-- ── the recent searches ─────────────────────────────────────────────────────────────────────

--- The recent searches, newest first (see RECENT): { { text, t, found|nil, partial|nil }, ... },
--- read, never write.
--- @return table[]
function S.Recent() return NS.Store.RecentSearches() end

--- Note a search that has just started. Test mode's sample world notes nothing.
--- @param text string the search's text, its terms joined by " + "
--- @param t number|nil when, now by default
function S.NoteRecent(text, t)
    if type(text) ~= "string" or text == "" or NS.TestData.IsShown() then return end
    local list = NS.Store.RecentSearches(true)
    for i = #list, 1, -1 do
        if list[i].text == text then table.remove(list, i) end
    end
    table.insert(list, 1, { text = text, t = t or time() })
    for i = #list, S.RECENT_CAP + 1, -1 do list[i] = nil end
end

--- WHO_DONE: keep on the search's recent entry how many players it found (see RECENT).
function S.StampRecent()
    local st = NS.WhoRunner.State()
    if st.sample or not st.search or NS.TestData.IsShown() then return end
    if st.stopped and st.found == 0 then return end
    for _, r in ipairs(S.Recent()) do
        if r.text == st.asSent then
            r.found, r.partial = st.found, (st.stopped or st.floorHit) and true or nil
            return
        end
    end
end

--- Drop the recent search `text`. False when it is not listed.
--- @param text string
--- @return boolean
function S.RemoveRecent(text)
    local list = S.Recent()
    for i, r in ipairs(list) do
        if r.text == text then
            table.remove(list, i)
            changed()
            return true
        end
    end
    return false
end

--- Drop every recent search.
function S.ClearRecent()
    local list = S.Recent()
    for i = #list, 1, -1 do list[i] = nil end
    changed()
end

-- ── making and changing ─────────────────────────────────────────────────────────────────────

-- A new entry at the end of `d`, the saved searches' table.
local function add(d, name, terms, filters)
    local e = { id = d.nextId, name = name, terms = terms, filters = copyFilters(filters), remind = false,
        pin = false, created = time() }
    d.nextId = d.nextId + 1
    d.list[#d.list + 1] = e
    return e
end

--- Save a search: `terms` (see Saved.Terms) and the Search tab's filters `filters` (optional). A blank
--- name is the search itself. Nil, with nothing saved, when no term is left.
--- @param name string|nil
--- @param terms string|table
--- @param filters table|nil
--- @return table|nil entry
function S.Create(name, terms, filters)
    local list = S.Terms(terms)
    if #list == 0 then return nil end
    name = not isSecret(name) and trim(name) or ""
    if name == "" then name = table.concat(list, S.SEP) end
    local e = add(data(), name, list, filters)
    if NS.State.debug and not NS.TestData.IsBuilding() then NS.Debug("Saved", "#%s made", e.id) end   -- its name is the player's own
    changed()
    return e
end

local DEFAULTS = {
    { L["My guild"], 'g-"$myguild$"' },
    { L["My zone"], 'z-"$myzone$"' },
    { L["No guild, in my zone"], 'z-"$myzone$"', { noGuild = true } },
    { L["Around my level"], "$mylevel-3$-$mylevel+3$" },
    { L["No guild, around my level"], "$mylevel-3$-$mylevel+3$", { noGuild = true } },
}

--- Put the default searches at the end of `saved`, a history root's saved searches, once (see THE DEFAULTS). Nothing
--- there is touched.
--- @param saved table
function S.AddDefaults(saved)
    if saved.defaults then return end
    saved.defaults = true
    for _, d in ipairs(DEFAULTS) do add(saved, d[1], { d[2] }, d[3]) end
end

--- Give the search new terms and filters (Edit). New terms or filters forget the last run (see EDIT).
--- False, with nothing changed, for no such search or no term left.
--- @param id number
--- @param terms string|table
--- @param filters table|nil
--- @return boolean
function S.Edit(id, terms, filters)
    local e, list = S.Get(id), S.Terms(terms)
    if not e or #list == 0 then return false end
    filters = copyFilters(filters)
    local other = table.concat(list, "\n") ~= table.concat(e.terms, "\n") or not sameFilters(filters, e.filters)
    if other then forgetRun(e) end
    NS.Debug("Saved", other and "#%s edited, its last run forgotten" or "#%s edited", id)
    e.terms, e.filters = list, filters
    changed()
    return true
end

--- Rename the search; a blank (or secret) name is refused.
--- @param id number
--- @param name string
--- @return boolean
function S.Rename(id, name)
    local e = S.Get(id)
    name = not isSecret(name) and trim(name) or ""
    if not e or name == "" then return false end
    e.name = name
    NS.Debug("Saved", "#%s renamed", id)
    changed()
    return true
end

--- Delete the search.
--- @param id number
--- @return boolean
function S.Delete(id)
    local list = data().list
    for i, e in ipairs(list) do
        if e.id == id then
            table.remove(list, i)
            if pending and pending.id == id then pending = nil end
            NS.Debug("Saved", "#%s deleted", id)
            NS.SearchBuilder.SavedDeleted(id)
            changed()
            return true
        end
    end
    return false
end

--- Turn one of the search's options on or off: `remind` (*Remind me on login*) or `pin` (*Pin to the
--- Filter menu*).
--- @param id number
--- @param opt string
--- @param on boolean
--- @return boolean
function S.SetOption(id, opt, on)
    local e = S.Get(id)
    if not (e and S.OPTIONS[opt]) then return false end
    e[opt] = on == true
    changed()
    return true
end

-- ── the delta ───────────────────────────────────────────────────────────────────────────────

local function byKey(a, b) return a < b end

-- A row's level for the delta: its own when known, else the last run's (when above 0), else 0.
local function rowLevel(r, was)
    if type(r.level) == "number" then return r.level end
    if was and was > 0 then return was end
    return 0
end

-- The delta's entries for one row `key` at level `lv` that the last run had at `was` (nil: unseen).
local function noteDelta(d, key, was, lv, kept)
    if kept and was == nil then d.new[#d.new + 1] = key end
    if was ~= nil and was > 0 and lv > was then
        d.ups[#d.ups + 1] = { key = key, from = was, to = lv }
    end
end

-- The delta's gone list (last run's people not online now) and every list sorted.
local function finishDelta(d, last, online)
    for key in pairs(last) do
        if not online[key] then d.gone[#d.gone + 1] = key end
    end
    table.sort(d.new, byKey)
    table.sort(d.gone, byKey)
    table.sort(d.ups, function(a, b) return a.key < b.key end)
end

--- What changed since the last run (see THE DELTA), pure: `last` the last run's { [key] = level } (nil
--- for a first run), `rows` this run's results (each with `key` and `level`), `filters` the saved ones.
--- Answers the delta (nil for a first run), the new { [key] = level } and how many people passed.
--- @param last table|nil
--- @param rows table[]
--- @param filters table|nil
--- @return table|nil delta, table last, number found
function S.Delta(last, rows, filters)
    local now, online, found = {}, {}, 0
    local d = last and { new = {}, gone = {}, ups = {} } or nil
    for _, r in ipairs(rows or {}) do
        local key = r.key
        if key and not online[key] then
            online[key] = true
            local was = last and last[key]
            local lv = rowLevel(r, was)
            local kept = not filters or NS.SearchTab.Matches(r, filters)
            if kept then found, now[key] = found + 1, lv end
            if d then noteDelta(d, key, was, lv, kept) end
        end
    end
    if d then finishDelta(d, last, online) end
    return d, now, found
end

-- `d` with each list kept to DELTA_CAP people and the whole number of a cut one in `counts`.
local function capped(d)
    for _, k in ipairs({ "new", "gone", "ups" }) do
        local list = d[k]
        if #list > S.DELTA_CAP then
            d.counts = d.counts or {}
            d.counts[k] = #list
            for i = #list, S.DELTA_CAP + 1, -1 do list[i] = nil end
        end
    end
    return d
end

--- What changed at the last run of search `e`, or nil: nothing to compare, or a run of something else (see THE SAME
--- SEARCH ONLY).
--- @param e table|nil
--- @return table|nil
function S.DeltaOf(e)
    if not (e and e.delta) or S.IsElsewhere(e) then return nil end
    return e.delta
end

--- How many people the last run's delta has in `which`: new, gone or ups.
--- @param e table
--- @param which string
--- @return number
function S.DeltaCount(e, which)
    local d = S.DeltaOf(e)
    if not d then return 0 end
    return d.counts and d.counts[which] or #(d[which] or {})
end

--- Stamp a finished run on the search: the delta against its last run, the people found, when, and how
--- many queries it took. A `partial` run (a floor hit, see A FLOOR HIT IS PARTIAL) is stamped with no
--- delta and keeps the last full run's people. `asSent` is what the run sent; people found by anything else are not
--- compared with (see THE SAME SEARCH ONLY).
--- @param id number
--- @param rows table[]
--- @param now number
--- @param queries number|nil
--- @param partial boolean|nil
--- @param asSent string|nil
--- @return boolean
function S.Commit(id, rows, now, queries, partial, asSent)
    local e = S.Get(id)
    if not e then return false end
    local ran = NS.SearchWords.In(e.terms) and asSent or nil
    local at = ran and NS.SearchWords.Side() or nil
    if ran ~= e.ran or (e.ranAt ~= nil and at ~= e.ranAt) then e.last = nil end
    e.ran, e.ranAt = ran, at
    local d, last, found = S.Delta(e.last, rows, e.filters)
    if partial then
        e.delta, e.partial = nil, true
    else
        e.delta, e.last, e.partial = d and capped(d), last, nil
    end
    e.found, e.lastRun, e.queries = found, now, queries
    NS.Debug("Saved", "run of #%s: %s found, partial=%s%s", id, found, partial == true, d and "" or ", compared with nothing")
    changed()
    return true
end

-- ── the lines ───────────────────────────────────────────────────────────────────────────────

--- A person's name for the delta lines: the stored name, else the key's name part.
--- @param key string
--- @return string
function S.NameOf(key)
    local p = NS.Store.Person(key)
    if p and type(p.name) == "string" then return p.name end
    return (tostring(key):match("^([^-]+)")) or tostring(key)
end

local function nameList(keys, total, fmt)
    local parts = {}
    for i = 1, math.min(#keys, S.NAMES_SHOWN) do parts[i] = fmt(keys[i]) end
    local text = table.concat(parts, ", ")
    if total > S.NAMES_SHOWN then text = L["%s and %d more"]:format(text, total - S.NAMES_SHOWN) end
    return text
end

-- Why the last run of `e` is not compared with here, when it was another search (IsElsewhere).
local function elsewhereWords(e)
    if e.ran == S.AsSent(e) then return L["Its last run was on another realm or faction, so nothing is compared."] end
    return L["Its last run was another search (%s), so nothing is compared."]:format(e.ran)
end

--- What changed on search `e` in words, naming the first NAMES_SHOWN (the detail's tooltips): { new,
--- gone, ups }, each nil when empty; or { first }, the reason there is nothing to compare.
--- @param e table
--- @return table
function S.DeltaLines(e)
    local d = e and e.delta
    if e and S.IsElsewhere(e) then return { first = elsewhereWords(e) } end
    if e and e.partial then
        return { first = L["Partial run: a part over %d could not be split, so nothing is compared."]:format(
            NS.WhoRunner.CAP) }
    end
    if not d then
        if e and e.lastRun then return { first = L["First run: nothing to compare with yet."] } end
        return { first = L["Not run yet."] }
    end
    local out = {}
    local new, gone, ups = S.DeltaCount(e, "new"), S.DeltaCount(e, "gone"), S.DeltaCount(e, "ups")
    if new > 0 then out.new = L["+%d new: %s"]:format(new, nameList(d.new, new, S.NameOf)) end
    if gone > 0 then out.gone = L["%d not online now: %s"]:format(gone, nameList(d.gone, gone, S.NameOf)) end
    if ups > 0 then
        out.ups = L["%d leveled up: %s"]:format(ups, nameList(d.ups, ups, function(u)
            return L["%s %d to %d"]:format(S.NameOf(u.key), u.from, u.to)
        end))
    end
    if not (out.new or out.gone or out.ups) then out.first = L["No change since the last run."] end
    return out
end

--- How many players the last run of a saved or a recent search found: "143", "50+" for a partial run, ""
--- when it is not known, or was the count of another search (see THE SAME SEARCH ONLY).
--- @param e table
--- @return string
function S.FoundText(e)
    if not (e and e.found) or (e.ran and S.IsElsewhere(e)) then return "" end
    if e.partial then return L["%d+"]:format(e.found) end
    return tostring(e.found)
end

--- How many of them the run before had not: "+4 new", or nil for none.
--- @param e table
--- @return string|nil
function S.NewText(e)
    local n = S.DeltaCount(e, "new")
    return n > 0 and L["+%d new"]:format(n) or nil
end

--- How long ago `t` was, for a Last run cell: "10 min", "now" or "never" (nil).
--- @param t number|nil
--- @param now number|nil
--- @return string
function S.SinceText(t, now)
    if not t then return L["never"] end
    local secs = (now or time()) - t
    if secs < 60 then return L["now"] end
    return NS.CardData.Span(secs)
end

--- A saved search's Last run cell.
--- @param e table
--- @param now number|nil
--- @return string
function S.LastRunText(e, now) return S.SinceText(e and e.lastRun, now) end

-- ── running ─────────────────────────────────────────────────────────────────────────────────

local function applyFilters(f)
    local ST = NS.SearchTab
    ST.ClearFilters()
    for k, v in pairs(f or {}) do
        ST.SetFilter(k, type(v) == "table" and { v[1], v[2] } or v)
    end
end

--- Run the search (see A RUN IS A CLICK): MUST be called from a hardware-event path. False for no such
--- search, a stood-down addon, a query the client refuses or a word with nothing to fill in, which chat says.
--- @param id number
--- @return boolean
function S.Run(id)
    local e = S.Get(id)
    if not e or NS.IsStoodDown() then
        NS.Debug("Saved", "#%s not run: %s", id, e and "stood down" or "no such search")
        return false
    end
    local sent, why = NS.WhoRunner.Start(e.terms)
    if why then NS.Print(why) end
    if not sent then
        NS.Debug("Saved", "#%s not run: the search was refused", id)
        return false
    end
    NS.Debug("Saved", "#%s runs", id)
    -- the root the search lives in: test mode's sample root or the real one (BW-RVW-02)
    pending = { id = id, run = NS.WhoRunner.State().run, root = data() }
    applyFilters(e.filters)
    NS.MainWindow.Open("search")
    NS.SearchTab.ShowSearch()
    return true
end

--- WHO_DONE: stamp the run Saved.Run started, when it is that search's and it ran to the end; a floor
--- hit is stamped partial.
function S.OnDone()
    local p = pending
    pending = nil
    if not p then return end
    local st = NS.WhoRunner.State()
    if st.run ~= p.run or st.stopped then
        NS.Debug("Saved", "run of #%s not kept: %s", p.id, st.stopped and "stopped" or "another search took over")
        return
    end
    -- test mode came or went since the run started: the search it ran is not in the list shown now, and
    -- the same id there names another search (BW-RVW-02)
    if p.root ~= data() then return NS.Debug("Saved", "run of #%s not kept: test mode came or went", p.id) end
    S.Commit(p.id, NS.WhoRunner.Results(), time(), st.i, st.floorHit == true, st.asSent)
end

-- ── the login reminder ──────────────────────────────────────────────────────────────────────

local LINK_PREFIX = "addon:" .. addonName .. ":saved:"

--- The reminder's chat link for search `e`: a click runs it.
--- @param e table
--- @return string
function S.Link(e)
    return ("|cff4fc3f7|H%s%d|h[%s]|h|r"):format(LINK_PREFIX, e.id, L["Run"])
end

--- Print the login reminder (see THE LOGIN REMINDER), once a session. Answers the lines printed.
--- @return number
function S.Remind()
    if reminded then return 0 end
    reminded = true
    local n = 0
    for _, e in ipairs(data().list) do
        if e.remind then
            NS.Print(L["Saved search %s: %s"]:format(e.name, S.Link(e)))
            n = n + 1
        end
    end
    return n
end

--- SetItemRef's post-hook (modules/Hooks.lua's, which hands every link here): a click on a reminder's
--- link runs its search.
--- @param link string
function S.OnItemRef(link)
    if type(link) ~= "string" or isSecret(link) or NS.IsStoodDown() then return end
    if link:sub(1, #LINK_PREFIX) ~= LINK_PREFIX then return end
    local id = tonumber(link:sub(#LINK_PREFIX + 1))
    if id then S.Run(id) end
end

-- ── the pin ─────────────────────────────────────────────────────────────────────────────────

--- The Search tab's Filter menu rows: each pinned search (a click runs it), then Save this search. A
--- pinned row holds the menu open until its /who is sent: WoW Forever blocks one sent from a button
--- already hidden (docs/forever-quirks.md).
--- @return table[]
function S.MenuRows()
    local rows = {}
    for _, e in ipairs(data().list) do
        if e.pin then
            local id, why = e.id, S.WhyNot(e)
            rows[#rows + 1] = { label = e.name, keepOpen = true, disabled = why ~= nil,
                tooltip = why or L["Runs this search now."], onClick = function()
                S.Run(id)
                NS.CloseMenu()
            end }
        end
    end
    local off = not NS.SearchTab.CanSave()
    rows[#rows + 1] = { label = L["Save this search"], disabled = off,
        tooltip = off and NS.SearchTab.NO_SAVE_TIP or L["Keep this search to run again."],
        onClick = function() NS.SearchTab.SaveSearch() end }
    return rows
end

NS.SearchTab.AddMenuSource(S.MenuRows)

--- Forget the session state: the pending run and the reminder's once (the suites).
function S.ResetState()
    pending, reminded = nil, false
end

-- The runner's WHO_DONE stamps a saved run. On this file's own bus target (architecture-§4), which the
-- bus record takes down with the addon and replays on the stand-up (core/Bus.lua).
S.__ev = NS.NewBusTarget()
if S.__ev then S.__ev:RegisterMessage(NS.MSG.WHO_DONE, function()
    S.OnDone()
    S.StampRecent()
end) end

NS.STAND_UP[#NS.STAND_UP + 1] = function() S.Remind() end
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() pending = nil end
