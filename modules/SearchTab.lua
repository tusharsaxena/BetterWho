local addonName, NS = ...
-- modules/SearchTab.lua — NS.SearchTab, the window's Search tab (BW-SEARCH, spec §4.1 and §4.2; the UX
-- redesign of 2026-12-26): the search box with the full /who syntax and its row (Search, Clear, Build…,
-- Save, the Filter and Group menus), the progress line with Continue, Stop and its thin bar, the results list
-- with its sortable columns (Name, Lvl, Race, Class, Guild, Zone, Seen, Info) and the footer's count. A row
-- click shows that person's card in the right pane (NS.MainWindow.ShowCard).
--
-- THE START PAGE. With no search in hand the list area is modules/SearchStart.lua's: the saved searches
-- and the recent ones; a search puts its results there. Enter on an empty box, the Search button on one,
-- or the box's clear mark goes back to it (ST.ToStart), dropping the results and their filters. Never
-- while a search is running: it goes on until it is done or Stop ends it. A saved search clicked there
-- shows in the right pane (modules/SavedDetail.lua, this tab's detail). Test mode's sample search goes back
-- alone: the runner's own under it is left as it was (NS.WhoRunner.HidePreview). The Clear button
-- (ST.ClearSearch) goes back from anywhere: it stops a running search as Stop does and empties the box first.
--
-- THE SEARCH IS THE RUNNER'S (modules/WhoRunner.lua). This file sends nothing itself: the Search
-- button, Enter in the box and Continue are clicks and key presses (hardware events), and each calls
-- NS.WhoRunner.Start or NS.WhoRunner.Continue straight from its handler (P-WHO1). While a search can
-- go on, Search and Enter on the search's own text continue it (spec §4.2: Continue is "also bound to
-- the Search key and Enter in the search box"); other text starts a new search, terms joined by " + " run
-- in turn (NS.Saved.Terms). The results are NS.WhoRunner.Results(); a typed /who (modules/WhoHook.lua)
-- runs in the same runner, so its text shows in the box and its people in the list. A search that starts,
-- from any way in, clears the right pane.
--
-- THE WAIT (feedback round 4). The game answers one /who every few seconds (NS.WhoRunner.GAP), so Continue counts
-- down ("Continue in 4 s") and lights up at 0; the press is what sends. The figure is repainted when it changes, by
-- one timer that lives only while there is something to count and this tab is on show. A part that got no answer
-- is named on the line (whole in the line's tooltip when it is cut short) and the button says Try again; one's own guild is read from the guild list, and when that
-- does not come the button offers /who.
--
-- THE BOX SAYS WHAT RAN. A search a control here started (a saved or recent row, Run now, a pinned search, the
-- login reminder's link, the builder) is written into the box, which lets go of the keys (ST.ShowSearch). A
-- typed /who is written too, but never into a box being typed in. When that search goes with nothing in its
-- place (test mode or a simulation over), the box is emptied while it still holds what was written.
--
-- THE BAR'S ROOM (ST.BarLayout). The box keeps BOX_MIN pixels: a pane too narrow for it beside all six buttons
-- puts Build…, Save, Filter and Group on a second row, the box, Search and Clear keeping the first.
--
-- THE NEXT STEP. Search is the primary button while nothing is running or the box holds another search;
-- while one runs it is Continue (green) or Stop (red), each on show only while a press does something.
--
-- THE VIEW (pure, ST.View): the results narrowed by the filters, sorted, then grouped. The filters
-- narrow what the search found without a new /who (spec §4.1): a level band, a class, a race, a zone,
-- a guild or "no guild", each picked in the Filter menu from what the results hold. The sort is one
-- column, ascending or descending, ties by name then key, a blank value last either way. Group None,
-- Guild, Zone or Class heads each group with its name and count, groups in name order and the blank
-- group (No guild, the unknown zone) last; the rows inside keep the sort.
--
-- KNOWN is the card's *New to you* tag (ST.Known, spec §5): first seen before today, or a note, a rating,
-- a tag you typed or a group with you. A /who result is recorded as a sighting the moment it arrives, so "is in the store"
-- cannot be it.
--
-- SEEN is the lifetime count (NS.Store.SeenCount, this search's own sighting in it), or "new" for someone
-- never met before this search: no note, rating, typed tag or group, and first seen after it started (`since`), or not in
-- the store at all (recording off). INFO is the eye of a person with an inspect. Both are read from the store
-- at each view, and by the filters through the row's key, so a saved search's delta can ask them too.
--
-- THE NAME COLUMN is as wide as its widest name (measured once a view, never narrower while one search
-- shows), within NAME_MIN and NAME_MAX; Guild and Zone share what is left.
--
-- STATE. The sort column, its direction and the grouping are `profile.search` (sort, desc, groupBy),
-- written by this file alone (docs/schema.md). The filters are session-only: they belong to the
-- results in hand, so a search that starts, from any way in, drops them (a saved one then puts its own
-- on), and so does a world taking another's place (ST.WorldChanged). Test mode's sample search starts with
-- none; the real search's under it are set aside and come back with it (followSearch). The list draws
-- through LibKa0s-Widgets-1.0's VirtualList, a fixed pool of rows, so a long result costs the rows on screen.
--
-- SAVED SEARCHES (BW-SAVED) pin rows to the Filter menu through ST.AddMenuSource; this file draws them
-- at the top of the menu and knows nothing else of them.
--
-- LOAD ORDER. After modules/MainWindow.lua, which it registers its body into at FILE SCOPE, and
-- core/Bus.lua (NS.MSG, NS.NewBusTarget), its bus target's maker.

NS.SearchTab = NS.SearchTab or {}
local ST = NS.SearchTab
local L = NS.L

ST.BAR_H, ST.LINE_H, ST.TRACK_H, ST.HEADER_H, ST.ROW_H = 24, 22, 3, 20, 18
ST.BOX_MIN = 140
local GAP = 4
-- The bar's buttons, right to left.
local BAR_BUTTONS = { { "groupButton", 100 }, { "filterButton", 60 }, { "saveButton", 54 }, { "buildButton", 62 },
    { "clearButton", 54 }, { "searchButton", 68 } }
local FIRST_ROW = 2   -- the last so many stay beside the box when the others take a second row
ST.NAME_MIN, ST.NAME_MAX = 84, 190
local NAME_SHARE, NAME_PAD = 0.45, 6   -- the name's largest share of the room, and its air

-- The columns, left to right: a fixed width, the measured one (THE NAME COLUMN), or a share of what those
-- leave. `desc` sorts the largest first on the first click.
ST.COLUMNS = {
    { key = "name",  label = L["Name"],  measured = true,
        tip = L["The player, in their class's color."] },
    { key = "level", label = L["Lvl"],   width = 34, justify = "RIGHT",
        tip = L["Their level."] },
    { key = "race",  label = L["Race"],  width = 78,
        tip = L["Their race."] },
    { key = "class", label = L["Class"], width = 78,
        tip = L["Their class."] },
    { key = "guild", label = L["Guild"], flex = 3,
        tip = L["Their guild, empty for none."] },
    { key = "zone",  label = L["Zone"],  flex = 3,
        tip = L["Where they are now."] },
    { key = "seen",  label = L["Seen"],  width = 48, justify = "RIGHT", desc = true,
        tip = L["How many times you have seen them, ever. New means never before this search."] },
    { key = "info",  label = L["Info"],  width = 42, justify = "CENTER", desc = true,
        tip = L["An eye marks a player you have inspected: their card has more."] },
}
local COLUMN_SET = {}
for _, c in ipairs(ST.COLUMNS) do COLUMN_SET[c.key] = c end

ST.GROUPS = { "none", "guild", "zone", "class" }
local GROUP_LABEL = { none = L["None"], guild = L["Guild"], zone = L["Zone"], class = L["Class"] }
-- The blank group's name per grouping: shown last.
local DIM_LABEL = { class = L["Class"], race = L["Race"], zone = L["Zone"] }
local GROUP_BLANK = { guild = L["No guild"], zone = L["Unknown zone"], class = L["Unknown class"] }

local filters = {}      -- level = {min, max}, class (token), race, zone, guild, noGuild, seen, info
local version = 0       -- one more for every filter, sort or grouping change (the paint's cache key)
local storeVersion = 0  -- one more for every PERSON_UPDATED: a note, tag, group or inspect changes a row
local menuSources = {}  -- BW-SAVED's pinned rows
local seenSerial        -- the runner's search the right pane was last cleared for
local seenRun           -- the runner's own search the filters belong to (State().run)
local since             -- when that search started (SEEN)
local aside             -- { run, filters }: that search's filters while test mode's sample lies over it

-- ── state ───────────────────────────────────────────────────────────────────────────────────

local function store()
    local p = NS.db and NS.db.profile
    if not p then return {} end
    p.search = p.search or {}
    return p.search
end

local function changed()
    version = version + 1
    NS.Window.Render()
end

--- The sort: { col, desc }. One kept on a column that is gone is by name, A to Z.
--- @return table
function ST.Sort()
    local s = store()
    if not COLUMN_SET[s.sort] then return { col = "name", desc = false } end
    return { col = s.sort, desc = s.desc == true }
end

--- Sort by `col`: a new column ascending (Seen and Info descending), the same column turned round, or
--- `desc` when given. An unknown column changes nothing.
--- @param col string one of ST.COLUMNS' keys
--- @param desc boolean|nil
--- @return boolean
function ST.SetSort(col, desc)
    if not COLUMN_SET[col] then return false end
    local s, cur = store(), ST.Sort()
    if desc == nil then
        if cur.col == col then desc = not cur.desc else desc = COLUMN_SET[col].desc end
    end
    s.sort, s.desc = col, desc == true
    changed()
    return true
end

--- The grouping: none, guild, zone or class.
--- @return string
function ST.GroupBy()
    local g = store().groupBy
    return GROUP_LABEL[g] and g or "none"
end

--- Group the results by `g` (ST.GROUPS); an unknown one changes nothing.
--- @param g string
--- @return boolean
function ST.SetGroupBy(g)
    if not GROUP_LABEL[g] then return false end
    store().groupBy = g
    changed()
    return true
end

--- The filters in force (a copy): level = {min, max}, class (a token), race, zone, guild, noGuild, seen (a
--- least count, or "new"), info ("yes" or "no").
--- @return table
function ST.Filters()
    local out = {}
    for k, v in pairs(filters) do out[k] = v end
    return out
end

local FILTER_KEYS = { level = true, class = true, race = true, zone = true, guild = true, noGuild = true,
    seen = true, info = true }

--- Set one filter, nil to drop it. A guild and "no guild" replace each other.
--- @param key string level|class|race|zone|guild|noGuild|seen|info
--- @param value any
--- @return boolean
function ST.SetFilter(key, value)
    if not FILTER_KEYS[key] then return false end
    if value == false then value = nil end
    filters[key] = value
    if key == "noGuild" and value then filters.guild = nil end
    if key == "guild" and value then filters.noGuild = nil end
    changed()
    return true
end

--- Drop every filter.
function ST.ClearFilters()
    filters = {}
    changed()
end

--- Add a source of rows for the top of the Filter menu (BW-SAVED's pinned searches): `fn()` answers
--- W.ContextMenu rows, each running its search from its onClick (a click: a hardware event).
--- @param fn function
function ST.AddMenuSource(fn)
    if type(fn) == "function" then menuSources[#menuSources + 1] = fn end
end

-- ── the view (pure over the runner's results) ───────────────────────────────────────────────

local function blank(v) return v == nil or v == "" end

-- Whether person `p` carries a note, a rating, a tag you typed or a group with you.
local function hasRecord(p)
    return NS.Store.OwnWords(p) or (p.groups and #p.groups > 0) or false
end

--- Whether `key` has history (see KNOWN in the header): first seen before today, or a note, a
--- rating, a tag you typed or a group with you.
--- @param key string
--- @param now number|nil
--- @return boolean
function ST.Known(key, now)
    local p = NS.Store.Person(key)
    if not p then return false end
    if hasRecord(p) then return true end
    now = now or time()
    return type(p.firstSeen) == "number" and p.firstSeen < NS.Shared.DayStart(now)
end

--- What Seen says of `key` (see SEEN in the header): the lifetime count, and whether they are new.
--- @param key string
--- @return number count, boolean new
function ST.Seen(key)
    local p = NS.Store.Person(key)
    if not p then return 0, true end
    local n = NS.Store.SeenCount(key)
    if hasRecord(p) then return n, false end
    -- over test mode's sample no search of the player's own started
    local from = not aside and since
    if from and type(p.firstSeen) == "number" then return n, p.firstSeen >= from end
    return n, n == 0
end

--- Whether `key` has an inspect (the Info column).
--- @param key string
--- @return boolean
function ST.Inspected(key)
    local p = NS.Store.Person(key)
    return p ~= nil and p.inspect ~= nil
end

local SEEN_STEPS = { "new", 2, 5, 10, 20 }

--- A Times seen filter's words: "New to you", "5 or more".
--- @param v string|number
--- @return string
function ST.SeenLabel(v)
    if v == "new" then return L["New to you"] end
    return L["%d or more"]:format(v)
end

--- An Inspected filter's words.
--- @param v string "yes" or "no"
--- @return string
function ST.InfoLabel(v) return v == "yes" and L["Inspected"] or L["Not inspected"] end

local function levelOk(r, band)
    if not band then return true end
    local lv = r.level
    return type(lv) == "number" and lv >= band[1] and lv <= band[2]
end

local function guildOk(r, f)
    if f.noGuild then return blank(r.guild) end
    return not f.guild or r.guild == f.guild
end

local function seenOk(r, want)
    if not want then return true end
    local n, new = ST.Seen(r.key)
    if want == "new" then return new end
    return not new and n >= want
end

local function infoOk(r, want) return not want or ST.Inspected(r.key) == (want == "yes") end

--- Whether result `r` passes filter set `f`.
--- @param r table
--- @param f table
--- @return boolean
function ST.Matches(r, f)
    if not levelOk(r, f.level) or not guildOk(r, f) then return false end
    if f.class and r.classToken ~= f.class then return false end
    if f.race and r.race ~= f.race then return false end
    if f.zone and r.zone ~= f.zone then return false end
    return seenOk(r, f.seen) and infoOk(r, f.info)
end

local function sortValue(r, col)
    if col == "seen" then return r.new and 0 or r.seen end
    if col == "info" then return r.info and 1 or 0 end
    local v = r[col]
    if blank(v) then return nil end
    return type(v) == "string" and v:lower() or v
end

-- Whether `a` goes before `b` under the sort (see THE VIEW).
local function before(a, b, col, desc)
    local va, vb = sortValue(a, col), sortValue(b, col)
    if va ~= vb then
        if va == nil or vb == nil then return vb == nil end
        if desc then return va > vb end
        return va < vb
    end
    local na, nb = (a.name or ""):lower(), (b.name or ""):lower()
    if na ~= nb then return na < nb end
    return (a.key or "") < (b.key or "")
end

local function groupName(r, g)
    local v = g == "class" and r.class or r[g]
    if blank(v) then return nil end
    return v
end

-- The groups of `rows` (already sorted) as display items: a head per group, its rows under it.
local function grouped(rows, g)
    local byName, names, blanks = {}, {}, {}
    for _, r in ipairs(rows) do
        local name = groupName(r, g)
        if name then
            if not byName[name] then
                byName[name] = {}
                names[#names + 1] = name
            end
            local list = byName[name]
            list[#list + 1] = r
        else
            blanks[#blanks + 1] = r
        end
    end
    table.sort(names, function(a, b) return a:lower() < b:lower() end)
    local out = {}
    local function add(label, list)
        out[#out + 1] = { kind = "group", label = ("%s (%d)"):format(label, #list), name = label, n = #list }
        for _, r in ipairs(list) do out[#out + 1] = { kind = "row", row = r } end
    end
    for _, name in ipairs(names) do add(name, byName[name]) end
    if #blanks > 0 then add(GROUP_BLANK[g], blanks) end
    return out
end

--- The display items for the results now: `{ kind = "row", row }` and, when grouped, `{ kind =
--- "group", label, name, n }` heads. Each row is a copy of the runner's with `seen`, `new` and `info` set (SEEN, INFO). Also
--- answers the rows shown, the results in all and how many of the shown are new.
--- @return table items, number shown, number total, number new
function ST.View()
    local results, rows, new = NS.WhoRunner.Results(), {}, 0
    for _, r in ipairs(results) do
        if ST.Matches(r, filters) then
            r.seen, r.new = ST.Seen(r.key)
            r.info = ST.Inspected(r.key)
            if r.new then new = new + 1 end
            rows[#rows + 1] = r
        end
    end
    local s = ST.Sort()
    table.sort(rows, function(a, b) return before(a, b, s.col, s.desc) end)
    local g = ST.GroupBy()
    if g ~= "none" then return grouped(rows, g), #rows, #results, new end
    local items = {}
    for i, r in ipairs(rows) do items[i] = { kind = "row", row = r } end
    return items, #rows, #results, new
end

--- The rows the filters leave, and the results in all.
--- @return number shown, number total
function ST.Counts()
    local _, shown, total = ST.View()
    return shown, total
end

--- How many results filter set `f` leaves (nothing kept).
--- @param f table
--- @return number
function ST.MatchCount(f)
    local n = 0
    for _, r in ipairs(NS.WhoRunner.Results()) do
        if ST.Matches(r, f) then n = n + 1 end
    end
    return n
end

-- The level bands the results hold: each ten (1-9, 10-19, ...) and the level cap on its own.
local function levelOptions(results)
    local cap, seen, out = NS.Compat.MaxLevel(), {}, {}
    for _, r in ipairs(results) do
        local lv = r.level
        if type(lv) == "number" then
            local lo = lv == cap and cap or math.max(1, lv - lv % 10)
            local hi = lv == cap and cap or math.min(lo - lo % 10 + 9, cap - 1)
            local k = lo .. "-" .. hi
            if not seen[k] then
                seen[k] = true
                out[#out + 1] = { value = { lo, hi }, label = lo == hi and tostring(lo) or k, order = lo }
            end
        end
    end
    table.sort(out, function(a, b) return a.order < b.order end)
    return out
end

--- What the Filter menu offers for `dim` (level, class, race, zone, guild): the values the results
--- hold, each `{ value, label }`, in order.
--- @param dim string
--- @return table[]
function ST.Options(dim)
    local results = NS.WhoRunner.Results()
    if dim == "level" then return levelOptions(results) end
    local field = dim == "class" and "classToken" or dim
    local seen, out = {}, {}
    for _, r in ipairs(results) do
        local v = r[field]
        if not blank(v) and not seen[v] then
            seen[v] = true
            out[#out + 1] = { value = v, label = dim == "class" and (r.class or v) or v }
        end
    end
    table.sort(out, function(a, b) return a.label:lower() < b.label:lower() end)
    return out
end

-- ── the lines ───────────────────────────────────────────────────────────────────────────────

-- The parts missing, or nil for a search with none to name (NS.WhoRunner's NOT COMPLETE).
local function missingLine(st)
    local rest = st.notAsked ~= "" and st.notAsked or nil
    if not (st.noAnswer or rest) then return nil end
    local line = L["Not complete: %d found"]:format(st.found or 0)
    if st.noAnswer then
        line = line .. " · " .. (st.noAnswer == "" and L["no answer came"] or L["%s got no answer"]:format(st.noAnswer))
    end
    return rest and line .. " · " .. L["%s not finished"]:format(rest) or line
end

-- The line of a search still running.
local function runningLine(st)
    if st.asking then return L["Reading your guild's list"] end
    if st.lost then return L["Your guild's list did not come · /who can look instead"] end
    if not st.ready then return L["Searching %d of %d · %d found"]:format(st.i, st.n, st.found) end
    if st.i == 0 then return L["Ready to search · the game answers one /who every few seconds"] end
    return L["%d found so far · more to find"]:format(st.found)
end

-- The line of a search that is over, or nil for nothing to say.
local function endedLine(st)
    if st.stopped then return L["Stopped after %d of %d · %d found"]:format(st.i, st.n, st.found) end
    if st.fromRoster == "all" then return L["%d found · everyone online in your guild"]:format(st.found) end
    if st.fromRoster then return L["%d found · everyone online in your guild who matches"]:format(st.found) end
    return st.floorHit and L["%d found"]:format(st.found) or nil
end

--- The progress line for runner state `st` (NS.WhoRunner.State's shape), or nil when there is
--- nothing to say: no search, or one that finished cleanly. A floor hit is said in every state
--- (Review Focus 4).
--- @param st table
--- @return string|nil
function ST.ProgressLine(st)
    local line = missingLine(st) or (st.running and runningLine or endedLine)(st)
    if line and st.floorHit then line = line .. " · " .. L["50+ (could not split further)"] end
    return line
end

--- What the green button says for runner state `st`: what a press does, and how long until it can (THE WAIT).
--- @param st table
--- @return string
function ST.NextLabel(st)
    local secs = math.ceil(st.wait or 0)
    if st.lost then return secs > 0 and L["Use /who in %d s"]:format(secs) or L["Use /who"] end
    if st.timedOut then return secs > 0 and L["Try again in %d s"]:format(secs) or L["Try again"] end
    return secs > 0 and L["Continue in %d s"]:format(secs) or L["Continue"]
end

-- Whether the start page is on show: no search in hand.
local function atStart(st) return not (st.search or st.running) end

--- The footer's status line: on the start page how many searches are saved, else "143 people found",
--- "12 of 143 people shown" while the filters narrow it. `shown` and `total` are the paint's counts;
--- without them the view is counted now.
--- @param shown number|nil
--- @param total number|nil
--- @return string
function ST.FooterText(shown, total)
    if NS.WhoRunner.IsIdle() then return NS.SearchStart.FooterText() end
    if not (shown and total) then shown, total = ST.Counts() end
    if shown < total then return L["%d of %d people shown"]:format(shown, total) end
    if total == 1 then return L["1 person found"] end
    return L["%d people found"]:format(total)
end

--- What the footer's lines are, by side (MainWindow's footerTip).
--- @param side string "left" or "right"
--- @return string
function ST.FooterTip(side)
    if side == "right" then return L["People shown here you had not seen before this search."] end
    if NS.WhoRunner.IsIdle() then return L["How many searches you have saved."] end
    return L["The people this search found. A filter hides those who do not match it."]
end

--- The footer's right line: how many of the shown are new, "" for none or on the start page.
--- @param new number|nil
--- @return string
function ST.FooterRight(new)
    if not new or new == 0 or NS.WhoRunner.IsIdle() then return "" end
    return L["%d new to you"]:format(new)
end

-- What the list says when it shows no row.
local function emptyText(st, shown, total)
    if total > 0 and shown == 0 then return L["No one matches the filters."] end
    if total > 0 then return nil end
    if st.waiting or st.asking then return L["Waiting for the reply."] end
    if st.running then return L["Nobody found so far."] end
    return L["No one matched that search."]
end

-- ── the actions (each from a click or a key press: a hardware event) ────────────────────────

local trim = NS.Shared.Trim

-- The tab's pane, or nil before the window is built.
local function thePane()
    local f = NS.Window.Frame()
    return f and f.panes.search
end

--- What the search box holds now, trimmed ("" before the tab is built).
--- @return string
function ST.BoxText()
    local pane = thePane()
    return pane and pane.box and trim(pane.box:GetText()) or ""
end

--- Back to the start page (see THE START PAGE): the results, their filters and the right pane dropped.
--- False, with nothing changed, while a search is running.
--- @return boolean
function ST.ToStart()
    local st = NS.WhoRunner.State()
    if st.running then return false end
    if not atStart(st) then
        if not NS.WhoRunner.HidePreview() then NS.WhoRunner.Clear() end
        filters = {}
        version = version + 1
    end
    local pane = thePane()
    if pane then pane.ranText = nil end
    NS.SavedDetail.Clear()
    NS.MainWindow.ClearCard()
    return true
end

--- Whether the Clear button has anything to clear: text in the box, or a search in hand.
--- @return boolean
function ST.CanClear() return ST.BoxText() ~= "" or not NS.WhoRunner.IsIdle() end

--- The Clear button: a running search stopped as Stop does it, the box emptied, and back to the start page.
function ST.ClearSearch()
    if NS.WhoRunner.State().running then NS.WhoRunner.Stop() end
    local pane = thePane()
    if pane and pane.box then
        pane.box:ClearFocus()
        pane.box:SetText("")
    end
    ST.ToStart()
end

-- Whether `text` is the search in hand `st`: its own text, or what was typed for it. The typed text goes by
-- `run`, which test mode's sample leaves alone (`serial` moves with it); over the sample it is not its text.
local function isInHand(text, st, pane)
    return st.search ~= nil
        and (text == st.search or (pane ~= nil and not st.sample and pane.ranRun == st.run and pane.ranText == text))
end

-- What Save would keep: the box's text, else the search in hand; nil for neither.
local function toSave()
    local text = ST.BoxText()
    if text == "" then text = NS.WhoRunner.SearchText() or "" end
    return text ~= "" and text or nil
end

-- Why Save is off, on the bar and in the Filter menu.
ST.NO_SAVE_TIP = L["Nothing to save yet. Type a search or run one first."]

--- Whether there is a search to save.
--- @return boolean
function ST.CanSave() return toSave() ~= nil end

--- Save: the box's search (else the one in hand) in the builder, asking for its name. The filters in
--- force are kept with the search in hand, never with another one.
function ST.SaveSearch()
    local text = toSave()
    if not text then return end
    local mine = isInHand(text, NS.WhoRunner.State(), thePane())
    NS.SearchBuilder.Open({ spec = text, saving = true, filters = mine and ST.Filters() or nil })
end

--- Write the search in hand into the box and take the keys from it (see THE BOX SAYS WHAT RAN): each control
--- that starts a search calls it once the search has started.
function ST.ShowSearch()
    local pane, st = thePane(), NS.WhoRunner.State()
    if not (pane and pane.box and st.search) then return end
    pane.ranText, pane.boxSerial, pane.boxRun, pane.syncedText = nil, st.serial, st.run, st.search
    pane.sampleBox = nil
    pane.box:ClearFocus()
    pane.box:SetText(st.search)
    ST.PaintBar(pane)
end

--- Search for `text`, or continue the search in hand when it can go on and `text` is its own (or the
--- text this tab last ran). No text goes back to the start page. MUST run from a hardware-event path.
--- Answers whether a search was started (one inside the runner's gap waits for Continue) or a query sent.
--- @param text string
--- @param pane table|nil the tab's pane when `text` is its box's (it remembers what it ran); nil from any
---   other control, whose text the box then takes
--- @return boolean
function ST.Submit(text, pane)
    text = trim(text)
    local st = NS.WhoRunner.State()
    if text == "" then
        ST.ToStart()
        return false
    end
    if st.running and isInHand(text, st, pane) then
        -- the search in hand: on when it can go on, nothing while its reply is outstanding (spec §4.2)
        if st.canContinue then return NS.WhoRunner.Continue() end
        return false
    end
    local terms = NS.Saved.Terms(text)
    local sent, why = NS.WhoRunner.Start(#terms > 1 and terms or text)
    if why then NS.Print(why) end
    if not sent then return false end
    if pane then
        pane.ranText, pane.ranRun = text, NS.WhoRunner.State().run
        ST.PaintBar(pane)   -- the start's own paint did not know the text yet
    else
        ST.ShowSearch()
    end
    return true
end

-- ── construction ────────────────────────────────────────────────────────────────────────────

--- The widths of the columns inside `total` pixels, the widest name `nameW` pixels (THE NAME COLUMN):
--- { [key] = { x, w } }, pure.
--- @param total number|nil
--- @param nameW number|nil
--- @return table
function ST.ColumnLayout(total, nameW)
    total = type(total) == "number" and total or 0
    local fixed, shares = 0, 0
    for _, c in ipairs(ST.COLUMNS) do
        fixed, shares = fixed + (c.width or 0) + GAP, shares + (c.flex or 0)
    end
    local room = math.max(0, total - fixed)
    local name = math.max(ST.NAME_MIN, math.min(ST.NAME_MAX, math.ceil((nameW or 0) + NAME_PAD)))
    name = math.min(name, math.floor(room * NAME_SHARE))
    local out, x = {}, GAP
    for _, c in ipairs(ST.COLUMNS) do
        local w = c.width or c.measured and name or math.floor((room - name) * c.flex / shares)
        out[c.key] = { x = x, w = w }
        x = x + w + GAP
    end
    return out
end

-- A dimension's rows are the filter bar's own (by letter once long, a class in its color).
local MENU_SPEC = { set = function(dim, value) ST.SetFilter(dim, value) end }
local function radioRows(dim, options, isSel) return NS.FilterBar.Radio(MENU_SPEC, dim, options, isSel) end

local function sameBand(a, b)
    if a == nil or b == nil then return a == b end
    return a[1] == b[1] and a[2] == b[2]
end

-- The rows of a filter with set choices.
local function choiceRows(key, values, labelOf)
    local options = {}
    for i, v in ipairs(values) do options[i] = { value = v, label = labelOf(v) } end
    return radioRows(key, options, function(v) return filters[key] == v end)
end

-- The Filter menu: the pinned saved searches, then a submenu per dimension, then Clear filters.
local function filterRows()
    local rows = {}
    for _, src in ipairs(menuSources) do
        for _, r in ipairs(src() or {}) do rows[#rows + 1] = r end
    end
    if #rows > 0 then rows[#rows + 1] = { divider = true } end
    rows[#rows + 1] = { label = L["Level"], submenu = radioRows("level", ST.Options("level"),
        function(v) return sameBand(filters.level, v) end) }
    for _, dim in ipairs({ "class", "race", "zone" }) do
        rows[#rows + 1] = { label = DIM_LABEL[dim],
            submenu = radioRows(dim, ST.Options(dim), function(v) return filters[dim] == v end) }
    end
    local guilds = radioRows("guild", ST.Options("guild"), function(v)
        return not filters.noGuild and filters.guild == v
    end)
    table.insert(guilds, 2, { label = L["No guild"], radio = true, selected = filters.noGuild == true,
        tooltip = NS.FilterBar.NO_GUILD_TIP, onClick = function() ST.SetFilter("noGuild", true) end })
    rows[#rows + 1] = { label = L["Guild"], submenu = guilds }
    rows[#rows + 1] = { label = L["Times seen"], submenu = choiceRows("seen", SEEN_STEPS, ST.SeenLabel) }
    rows[#rows + 1] = { label = L["Inspected"], submenu = choiceRows("info", { "yes", "no" }, ST.InfoLabel) }
    rows[#rows + 1] = { divider = true }
    rows[#rows + 1] = { label = L["Clear filters"], disabled = next(filters) == nil,
        tooltip = next(filters) == nil and L["No filter is on."] or L["Take every filter off and show all the results again."],
        onClick = function() ST.ClearFilters() end }
    return rows
end

local function groupRows()
    local rows = {}
    for _, g in ipairs(ST.GROUPS) do
        rows[#rows + 1] = { label = GROUP_LABEL[g], radio = true, selected = ST.GroupBy() == g,
            tooltip = NS.FilterBar.GroupTip(g), onClick = function() ST.SetGroupBy(g) end }
    end
    return rows
end

--- How the bar fits a pane `width` pixels wide (see THE BAR'S ROOM), pure: the rows it takes, the box's width
--- and the second row's (0 with one). An unmeasured width reads as one row.
--- @param width number|nil
--- @return number rows, number box, number second
function ST.BarLayout(width)
    local all, first = 0, 0
    for i, b in ipairs(BAR_BUTTONS) do
        all = all + b[2] + GAP
        if i > #BAR_BUTTONS - FIRST_ROW then first = first + b[2] + GAP end
    end
    if type(width) ~= "number" or width <= 0 then return 1, ST.BOX_MIN, 0 end
    if width - all >= ST.BOX_MIN then return 1, width - all, 0 end
    return 2, math.max(0, width - first), all - first - GAP
end

-- The buttons right to left, and the box in what they leave it.
local function layBar(pane)
    local bar = pane.bar
    local rows = ST.BarLayout(bar:GetWidth())
    if bar.rows == rows then return end
    bar.rows = rows
    local y, after = rows == 2 and -(ST.BAR_H + GAP) or 0, nil
    for i, spec in ipairs(BAR_BUTTONS) do
        local b = pane[spec[1]]
        if rows == 2 and i == #BAR_BUTTONS - FIRST_ROW + 1 then after, y = nil, 0 end   -- the first row again
        b:ClearAllPoints()
        if after then b:SetPoint("RIGHT", after, "LEFT", -GAP, 0) else b:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, y - 1) end
        after = b
    end
    pane.box:ClearAllPoints()
    pane.box:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, -1)
    pane.box:SetPoint("RIGHT", pane.searchButton, "LEFT", -GAP, 0)
    bar:SetHeight(rows * ST.BAR_H + (rows - 1) * GAP)
end

-- The bar's button `key` (BAR_BUTTONS has its width), its tooltip above it.
local function barButton(pane, key, text, onClick, tip)
    local width
    for _, b in ipairs(BAR_BUTTONS) do if b[1] == key then width = b[2] end end
    pane[key] = NS.UI.Button(pane.bar, width, text, onClick, { height = ST.BAR_H - 2, tip = tip, tipPlace = "chrome" })
end

-- The box's tooltip: what can be typed, a fact for each part of the /who syntax.
local function syntaxTip()
    local Fact = NS.Tip.Fact
    return { L["Type a name, a guild, a zone or levels like 10-20. The full /who syntax works too:"],
        Fact(L["Name"], 'n-"..."'), Fact(L["Guild"], 'g-"..."'), Fact(L["Class"], 'c-"..."'), Fact(L["Race"], 'r-"..."'),
        Fact(L["Zone"], 'z-"..."'), Fact(L["Level"], "10-20"), NS.SearchBuilder.WORDS_TIP }
end

-- The search box, its Enter and its clear mark.
local function buildBox(pane, bar)
    local box = NS.MakeSearchBox(bar, nil, { hint = L["Name, guild, zone or level range"], clear = true, debounce = 0,
        clearTip = L["Empty the box and go back to your saved searches"], onChange = function() ST.PaintBar(pane) end })
    if not box then
        box = CreateFrame("EditBox", nil, bar)
        box:SetAutoFocus(false)
        box:SetFontObject("GameFontHighlightSmall")
        box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
        box:SetScript("OnTextChanged", function() ST.PaintBar(pane) end)
    end
    box:HookScript("OnEnterPressed", function(self) ST.Submit(self:GetText(), pane) end)
    if box.clear then box.clear:HookScript("OnClick", function() ST.ToStart() end) end
    NS.Tip.Attach(box, syntaxTip, nil, "chrome")
    return box
end

local function buildBar(pane)
    local bar = CreateFrame("Frame", nil, pane)
    bar:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, 0)
    bar:SetPoint("TOPRIGHT", pane, "TOPRIGHT", 0, 0)
    pane.bar = bar
    barButton(pane, "groupButton", "", function(b) NS.ContextMenu(b, groupRows()) end,
        L["Group the results by guild, zone or class."])
    barButton(pane, "filterButton", L["Filter"], function(b) NS.ContextMenu(b, filterRows()) end,
        L["Narrow the results you already have. Your pinned searches are here too."])
    barButton(pane, "saveButton", L["Save"], function() ST.SaveSearch() end, function()
        return ST.CanSave() and L["Keep this search to run again."] or ST.NO_SAVE_TIP
    end)
    barButton(pane, "buildButton", L["Build…"], function() NS.SearchBuilder.Open() end,
        L["Fill in a form instead of typing the syntax."])
    barButton(pane, "clearButton", L["Clear"], function() ST.ClearSearch() end,
        L["Empty the box and the results, stop a running search, and go back to your saved and recent searches."])
    barButton(pane, "searchButton", L["Search"], function() ST.Submit(pane.box:GetText(), pane) end,
        L["Send this search. Enter does the same."])
    pane.box = buildBox(pane, bar)
    pane.box:SetHeight(ST.BAR_H - 2)
    layBar(pane)
    bar:SetScript("OnSizeChanged", function() layBar(pane) end)
    return bar
end

-- A flat fill in the skin's `token` over the whole of `frame`, repainted on a skin switch.
local function fillOf(frame, layer, token)
    local t = frame:CreateTexture(nil, layer)
    NS.SkinPaint(t, function() t:SetColorTexture(NS.SkinColor(token)) end)
    return t
end

-- The line's words, uncut, and how much of the search is done.
local function progressTip(pane)
    local share = pane.track.share or 0
    return NS.Tip.List(pane.progress:GetText(), NS.Tip.Fact(L["Done"], share > 0 and L["%d%%"]:format(share * 100 + 0.5) or nil))
end

local function buildProgress(pane)
    local line = CreateFrame("Frame", nil, pane.results)
    line:SetPoint("TOPLEFT", pane.results, "TOPLEFT", 0, 0)
    line:SetPoint("TOPRIGHT", pane.results, "TOPRIGHT", 0, 0)
    line:SetHeight(ST.LINE_H)
    pane.stopButton = NS.UI.Button(line, 56, L["Stop"], function() NS.WhoRunner.Stop() end,
        { height = ST.LINE_H - 2, tone = "bad", tip = L["Keep what was found and stop here."], tipPlace = "chrome" })
    pane.stopButton:SetPoint("RIGHT", line, "RIGHT", 0, 0)
    pane.continueButton = NS.UI.Button(line, 116, L["Continue"], function() NS.WhoRunner.Continue() end,
        { height = ST.LINE_H - 2, tone = "good", tipPlace = "chrome",
          tip = L["The game allows one /who per click, and answers one every few seconds. This sends the next one."] })
    pane.continueButton:SetPoint("RIGHT", pane.stopButton, "LEFT", -GAP, 0)
    local fs = line:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    NS.Skin.Font(fs)
    NS.Skin.Text(fs, "text.accent")
    pane.progress, pane.progressLine = fs, line
    NS.Tip.Attach(line, function() return progressTip(pane) end, nil, "chrome")
    local track = CreateFrame("Frame", nil, line)
    track:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 0, -2)
    track:SetPoint("TOPRIGHT", line, "BOTTOMRIGHT", 0, -2)
    track:SetHeight(ST.TRACK_H)
    track:SetHitRectInsets(0, 0, -2, -3)   -- a thin bar, easier to point at
    NS.Tip.Attach(track, function() return progressTip(pane) end, nil, "chrome")
    fillOf(track, "BACKGROUND", "divider"):SetAllPoints(track)
    track.fill = fillOf(track, "ARTWORK", "text.accent")
    track.fill:SetPoint("TOPLEFT", track, "TOPLEFT", 0, 0)
    track.fill:SetPoint("BOTTOMLEFT", track, "BOTTOMLEFT", 0, 0)
    track:SetScript("OnSizeChanged", function() ST.LayTrack(track) end)
    pane.track = track
end

--- The bar's fill over its track: `track.share` of its width, none at 0.
--- @param track table
function ST.LayTrack(track)
    local w, share = track:GetWidth(), track.share or 0
    track.fill:SetShown(share > 0)
    if share > 0 and type(w) == "number" then track.fill:SetWidth(math.max(1, w * share)) end
end

-- The header's place: under the progress line and its bar, or at the top while they have nothing to say.
local function placeHeader(pane, lineShown)
    if pane.lineShown == lineShown then return end
    pane.lineShown = lineShown
    local y = lineShown and -(ST.LINE_H + ST.TRACK_H + 6) or 0
    pane.header:ClearAllPoints()
    pane.header:SetPoint("TOPLEFT", pane.results, "TOPLEFT", 0, y)
    pane.header:SetPoint("TOPRIGHT", pane.results, "TOPRIGHT", -NS.Shared.BarInset(), y)
end

local function buildHeader(pane)
    local head = CreateFrame("Frame", nil, pane.results)
    head:SetHeight(ST.HEADER_H)
    pane.columns = {}
    local texts, arrows = {}, {}
    for _, c in ipairs(ST.COLUMNS) do
        local b = CreateFrame("Button", nil, head)
        b:SetHeight(ST.HEADER_H)
        b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        b.label:SetPoint("LEFT", b, "LEFT", 0, 0)
        b.label:SetPoint("RIGHT", b, "RIGHT", -12, 0)
        b.label:SetJustifyH(c.justify or "LEFT")
        b.label:SetText(c.label)
        NS.Skin.Font(b.label)
        b.arrow = b:CreateTexture(nil, "OVERLAY")
        b.arrow:SetSize(10, 10)
        b.arrow:SetPoint("RIGHT", b, "RIGHT", 0, 0)
        b.arrow:Hide()
        b:SetScript("OnClick", function() ST.SetSort(c.key) end)
        NS.Tip.Attach(b, { c.tip, NS.Tip.Hint(L["Click to sort by it, and again to turn the order round."]) }, c.label)
        pane.columns[c.key] = b
        texts[#texts + 1], arrows[#arrows + 1] = b.label, b.arrow
    end
    NS.Skin.SortHeaderBar(head, { texts = texts, arrows = arrows })
    head:SetScript("OnSizeChanged", function() pane.layoutW = nil end)
    return head
end

local function layHeader(pane)
    local w = pane.header:GetWidth()
    if pane.layoutW == w and pane.layoutName == pane.nameW then return end
    pane.layoutW, pane.layoutName, pane.layout = w, pane.nameW, ST.ColumnLayout(w, pane.nameW)
    for key, b in pairs(pane.columns) do
        local at = pane.layout[key]
        b:ClearAllPoints()
        b:SetPoint("LEFT", pane.header, "LEFT", at.x, 0)
        b:SetWidth(at.w)
    end
end

local function paintHeader(pane)
    layHeader(pane)
    local s = ST.Sort()
    for key, b in pairs(pane.columns) do
        local on = key == s.col
        b.arrow:SetShown(on)
        if on then b.arrow:SetTexture(NS.Icon(s.desc and "sort-down" or "sort-up")) end
    end
end

-- ── the rows ────────────────────────────────────────────────────────────────────────────────

local function rowState(row)
    local it = row.item
    local key = it and it.kind == "row" and it.row.key
    return { stripe = row.stripe == true, hover = row.hot == true and key ~= nil,
        selected = key ~= nil and key == NS.MainWindow.CardKey() }
end

local function seenText(r) return r.new and L["new"] or L["%d×"]:format(r.seen) end

-- A row's tooltip: every cell in full, how old their inspect is, your rating of them, and what a click does. A heading's:
-- how many are under it.
local function rowTip(row)
    local it, Fact = row.item, NS.Tip.Fact
    if not it then return nil end
    if it.kind ~= "row" then return { Fact(L["People shown"], tostring(it.n)) } end
    local r, p = it.row, NS.Store.Person(it.row.key)
    local age = r.info and p and p.inspect and NS.CardData.Age(p.inspect.t)
    return NS.Tip.List(Fact(L["Level"], r.level and tostring(r.level)), Fact(L["Race"], r.race),
        Fact(L["Class"], r.class, NS.Tip.Class(r.classToken)), Fact(L["Guild"], r.guild), Fact(L["Zone"], r.zone),
        Fact(L["Seen"], seenText(r), r.new and "sem.good" or nil), Fact(L["Inspected"], age or nil),
        NS.Stars.Line(NS.Store.RatingOf(p)), NS.Tip.Hint(L["Click to see their card."]))
end

local function rowTipTitle(row)
    local it = row.item
    if not it then return nil end
    return it.kind == "row" and NS.Tip.Person(it.row.name or "", it.row.classToken) or it.name
end

local function createRow(pane)
    return function(row)
        row.cells = {}
        for _, c in ipairs(ST.COLUMNS) do
            if c.key ~= "info" then
                local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                fs:SetJustifyH(c.justify or "LEFT")
                fs:SetWordWrap(false)
                NS.Skin.Font(fs)
                -- the name and the class wear the class's color and Seen its own, written by the bind
                if c.key ~= "class" and c.key ~= "name" and c.key ~= "seen" then NS.Skin.Text(fs, "text.body") end
                row.cells[c.key] = fs
            end
        end
        row.info = row:CreateTexture(nil, "OVERLAY")
        row.info:SetSize(14, 14)
        row.info:SetTexture(NS.Icon("eye"))
        NS.SkinPaint(row.info, function() row.info:SetVertexColor(NS.SkinColor("text.accent")) end)
        row.group = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        row.group:SetPoint("LEFT", row, "LEFT", GAP, 0)
        row.group:SetJustifyH("LEFT")
        NS.Skin.Font(row.group)
        NS.Skin.Text(row.group, "text.heading")
        row:SetScript("OnClick", function(self)
            local it = self.item
            if it and it.kind == "row" then NS.MainWindow.ShowCard(it.row.key) end
        end)
        row:SetScript("OnEnter", function(self) self.hot = true NS.UI.ListRow(self, rowState(self)) end)
        row:SetScript("OnLeave", function(self) self.hot = false NS.UI.ListRow(self, rowState(self)) end)
        NS.Tip.Attach(row, rowTip, rowTipTitle)
        row.pane = pane
    end
end

local function layRow(row, layout)
    if row.layout == layout then return end
    row.layout = layout
    for key, fs in pairs(row.cells) do
        local at = layout[key]
        fs:ClearAllPoints()
        fs:SetPoint("LEFT", row, "LEFT", at.x, 0)
        fs:SetWidth(at.w)
    end
    local k = layout.info
    row.info:ClearAllPoints()
    row.info:SetPoint("CENTER", row, "LEFT", k.x + k.w / 2, 0)
end

local function bindPerson(row, r)
    local c = row.cells
    c.name:SetText(r.name or "")
    c.level:SetText(r.level and tostring(r.level) or "")
    c.race:SetText(r.race or "")
    c.class:SetText(r.class or "")
    local cr, cg, cb = NS.Compat.ClassColor(r.classToken)
    if cr then
        c.name:SetTextColor(cr, cg, cb)
        c.class:SetTextColor(cr, cg, cb)
    else
        c.name:SetTextColor(NS.SkinColor("text.heading"))
        c.class:SetTextColor(NS.SkinColor("text.body"))
    end
    c.guild:SetText(r.guild or "")
    c.zone:SetText(r.zone or "")
    c.seen:SetText(seenText(r))
    c.seen:SetTextColor(NS.SkinColor(r.new and "sem.good" or "text.body"))
    row.info:SetShown(r.info == true)
end

local function bindRow(pane)
    return function(row, index)
        local it = pane.items[index]
        row.item, row.stripe = it, index % 2 == 0
        layRow(row, pane.layout)
        local isRow = it ~= nil and it.kind == "row"
        for _, fs in pairs(row.cells) do fs:SetShown(isRow) end
        row.group:SetShown(not isRow)
        if isRow then
            bindPerson(row, it.row)
        else
            row.info:Hide()
            row.group:SetText(it and it.label or "")
        end
        NS.UI.ListRow(row, rowState(row))
    end
end

local function buildList(pane)
    local host = CreateFrame("Frame", nil, pane.results)
    host:SetPoint("TOPLEFT", pane.header, "BOTTOMLEFT", 0, -1)
    host:SetPoint("BOTTOMRIGHT", pane.results, "BOTTOMRIGHT", 0, 0)
    pane.listHost, pane.items = host, {}
    if type(NS.Widgets.VirtualList) == "function" then
        pane.list = NS.Widgets.VirtualList(host, {
            rowHeight = ST.ROW_H, owner = addonName,
            count = function() return #pane.items end,
            create = createRow(pane), bind = bindRow(pane),
        })
    end
    local empty = host:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    empty:SetPoint("TOPLEFT", host, "TOPLEFT", 12, -24)
    empty:SetPoint("TOPRIGHT", host, "TOPRIGHT", -12, -24)
    empty:SetJustifyH("CENTER")
    NS.Skin.Font(empty)
    NS.Skin.Text(empty, "text.muted")
    pane.empty = empty
end

--- Build the tab's body into its pane (MainWindow's build, on the tab's first show).
--- @param pane table
function ST.Build(pane)
    local bar = buildBar(pane)
    -- the list area: the results or the start page, one at a time
    for _, key in ipairs({ "results", "start" }) do
        pane[key] = CreateFrame("Frame", nil, pane)
        pane[key]:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -4)
        pane[key]:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", 0, 0)
    end
    buildProgress(pane)
    pane.header = buildHeader(pane)
    placeHeader(pane, false)
    buildList(pane)
    NS.SearchStart.Build(pane.start)
end

-- ── the paint ───────────────────────────────────────────────────────────────────────────────

local countdown      -- the timer until the button's figure changes (THE WAIT), nil while nothing counts
local paintProgress

--- The countdown's timer, or nil while nothing is counted (the suites).
--- @return any
function ST.CountdownTimer() return countdown end

local function stopCountdown()
    if countdown then NS.addon:CancelTimer(countdown) end
    countdown = nil
end

local function onCountdown()
    countdown = nil
    if NS.IsStoodDown() or not (NS.Window.IsShown() and NS.MainWindow.ActiveTab() == "search") then return end
    paintProgress(thePane(), NS.WhoRunner.State())
end

-- Count on for state `st`: the next repaint a moment after the whole seconds left change.
local function setCountdown(st)
    stopCountdown()
    local wait = st.wait or 0
    if wait > 0 then
        countdown = NS.addon:ScheduleTimer(onCountdown, wait - math.ceil(wait) + 1.05)
    end
end

-- The line's words end at the first button on show, or at the line's own edge.
local function placeWords(pane, st)
    local to = st.ready and pane.continueButton or st.running and pane.stopButton or pane.progressLine
    if pane.wordsTo == to then return end
    pane.wordsTo = to
    pane.progress:ClearAllPoints()
    pane.progress:SetPoint("LEFT", pane.progressLine, "LEFT", 2, 0)
    pane.progress:SetPoint("RIGHT", to, to == pane.progressLine and "RIGHT" or "LEFT", -GAP, 0)
end

paintProgress = function(pane, st)
    setCountdown(st)
    placeWords(pane, st)
    local text = ST.ProgressLine(st)
    pane.progress:SetText(text or "")
    pane.progress:SetShown(text ~= nil)
    pane.progressLine:SetShown(text ~= nil)
    pane.stopButton:SetShown(st.running == true)
    pane.continueButton:SetShown(st.ready == true)
    pane.continueButton.text:SetText(ST.NextLabel(st))
    pane.continueButton:SetEnabled(st.canContinue == true)
    pane.track.share = (st.n or 0) > 0 and math.min(1, (st.i or 0) / st.n) or 0
    ST.LayTrack(pane.track)
    placeHeader(pane, text ~= nil)
end

--- What follows every key in the box: which button is the next step, and whether there is a search to
--- save (see THE NEXT STEP).
--- @param pane table
--- @param st table|nil the runner's state, when the caller has it
function ST.PaintBar(pane, st)
    if not pane.box then return end   -- still being built
    st = st or NS.WhoRunner.State()
    local text = trim(pane.box:GetText())
    NS.UI.SetPrimary(pane.searchButton, not st.running or (text ~= "" and not isInHand(text, st, pane)))
    pane.saveButton:SetEnabled(ST.CanSave())
    pane.clearButton:SetEnabled(ST.CanClear())
end

-- The sample is gone; `shows` is what the box held then. True when the text now in the box stands: the search
-- under the sample is the one the box already knew, so what the player typed, before the sample or over it,
-- is theirs. A search started over the sample leaves the box as it is, also when it ran the sample's text.
local function liftSample(pane, sample, st, shows)
    local same = sample.run == st.run
    local back = shows == sample.text and (same or not st.search)
    if back then
        pane.box:SetText(sample.before)
        pane.syncedText = sample.synced
    end
    return same and sample.known and (back or shows ~= "")
end

-- Note what the box held when the sample search came, and give it back once the sample is gone. `known`: the
-- box knew the search before. Answers true when the text now in the box stands (liftSample).
local function followSample(pane, st, known)
    local box, sample = pane.box, pane.sampleBox
    if st.sample and st.search and not sample then
        pane.sampleBox = { text = st.search, before = box:GetText(), synced = pane.syncedText,
            run = st.run, known = known }
    elseif sample and not st.sample then
        pane.sampleBox = nil
        return liftSample(pane, sample, st, trim(box:GetText()))
    end
    return false
end

-- The box shows the search the runner started (a typed /who), once per search, never while typed in; with
-- none in hand it lets go of the one it showed. Test mode's sample search is shown the same way; once the
-- sample is gone, a box that still holds its text gets back what it held before (liftSample).
local function syncBox(pane, st)
    if pane.boxSerial == st.serial then return end
    pane.boxSerial = st.serial
    local known = pane.boxRun == st.run
    if not st.sample then pane.boxRun = st.run end
    if followSample(pane, st, known) then return end
    local box = pane.box
    local shows = trim(box:GetText())
    if not st.search then
        if pane.syncedText and shows == pane.syncedText then box:SetText("") end
        pane.syncedText = nil
        return
    end
    if shows ~= st.search and not (box.HasFocus and box:HasFocus()) then
        box:SetText(st.search)
        shows = st.search
    end
    pane.syncedText = shows == st.search and shows or nil
end

-- The widest of the names in hand, kept while the same search shows (THE NAME COLUMN).
local function measureNames(pane, st)
    local ruler, widest = pane.ruler, pane.nameSerial == st.serial and pane.nameW or 0
    if not ruler then
        ruler = pane.results:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        ruler:Hide()
        NS.Skin.Font(ruler)
        pane.ruler = ruler
    end
    for _, it in ipairs(pane.items) do
        if it.kind == "row" then
            ruler:SetText(it.row.name or "")
            local w = ruler:GetStringWidth()
            if type(w) == "number" and w > widest then widest = w end
        end
    end
    pane.nameSerial, pane.nameW = st.serial, widest
end

local function paintResults(pane, st)
    paintProgress(pane, st)
    local cacheKey = st.serial .. ":" .. st.found .. ":" .. version .. ":" .. storeVersion
    if pane.cacheKey ~= cacheKey then
        pane.cacheKey = cacheKey
        pane.items, pane.shown, pane.total, pane.fresh = ST.View()
        measureNames(pane, st)
    end
    paintHeader(pane)
    local text = emptyText(st, pane.shown, pane.total)
    pane.empty:SetText(text or "")
    pane.empty:SetShown(text ~= nil)
    if pane.list then pane.list:Refresh() end
end

-- Another search shows: the right pane's selection goes, and the filters are the new one's, none for a
-- search just started. Test mode's sample puts the real search's aside, and the same search back in hand
-- takes them again.
local function followSearch(st)
    seenSerial = st.serial
    if st.sample then
        aside = aside or { run = st.run, filters = filters }
        filters = {}
    else
        if aside and aside.run == st.run then
            filters = aside.filters
        elseif st.run ~= seenRun then
            filters = {}
        end
        if st.run ~= seenRun then since = NS.Capture.now() end
        seenRun, aside = st.run, nil
    end
    version = version + 1
    NS.SavedDetail.Clear()
end

--- One paint of the tab (MainWindow's paint while Search is the active tab).
--- @param pane table
function ST.Refresh(pane)
    local st = NS.WhoRunner.State()
    if aside and not st.sample then followSearch(st) end   -- test mode ended by the stand-down, which sends nothing
    syncBox(pane, st)
    ST.PaintBar(pane, st)
    pane.groupButton.text:SetText(L["Group: %s"]:format(GROUP_LABEL[ST.GroupBy()]))
    local start = atStart(st)
    pane.start:SetShown(start)
    pane.results:SetShown(not start)
    if start then
        stopCountdown()
        NS.SearchStart.Refresh(pane.start)
    else
        paintResults(pane, st)
    end
end

-- The empty right pane's line: on a start page with saved searches, what their rows show there.
local function pickText()
    if NS.WhoRunner.IsIdle() and NS.Saved.Count() > 0 then
        return L["Pick a saved search to see what changed since its last run."]
    end
    return L["Pick a player to see their card."]
end

NS.MainWindow.RegisterTab("search", {
    build = ST.Build,
    refresh = ST.Refresh,
    footer = function(pane) return ST.FooterText(pane.shown, pane.total), ST.FooterRight(pane.fresh) end,
    footerTip = ST.FooterTip,
    pick = pickText,
    detail = {
        build = function(host) NS.SavedDetail.Build(host) end,
        refresh = function(host) NS.SavedDetail.Refresh(host) end,
        clear = function() NS.SavedDetail.Clear() end,
        has = function() return NS.SavedDetail.Has() end,
    },
})

-- The runner's messages repaint an open window on this tab (the progress line, Continue, the list).
-- On this file's own bus target (architecture-§4), which the bus record takes down with the addon and
-- replays on the stand-up (core/Bus.lua).
--- Another history took the store's place (a simulation starting or stopping), the runner cleared with it:
--- the filters and the selected saved search belonged to the one before. Repaints an open window.
function ST.WorldChanged()
    filters, aside = {}, nil
    followSearch(NS.WhoRunner.State())
    NS.Window.Render()
end

local function onRunner()
    local st = NS.WhoRunner.State()
    local started = st.serial ~= seenSerial
    if started then followSearch(st) end
    if not (NS.Window.IsShown() and NS.MainWindow.ActiveTab() == "search") then return end
    if started then NS.MainWindow.ClearCard() else NS.Window.Render() end
end
ST.__ev = NS.NewBusTarget()
if ST.__ev then
    ST.__ev:RegisterMessage(NS.MSG.WHO_PROGRESS, onRunner)
    ST.__ev:RegisterMessage(NS.MSG.WHO_RESULTS, onRunner)
    ST.__ev:RegisterMessage(NS.MSG.WHO_DONE, onRunner)
    ST.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, function(_, key)
        storeVersion = storeVersion + 1
        -- everyone changed (a purge takes the recent searches too): the page on show is read again, unless
        -- the shown card's own listener does it (modules/MainWindow.lua)
        if key == nil and not NS.MainWindow.CardKey() and NS.Window.IsShown() and NS.MainWindow.ActiveTab() == "search" then
            NS.Window.Render()
        end
    end)
end

-- The stand-down cancels every timer after its steps run; the handle only needs forgetting.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() countdown = nil end
