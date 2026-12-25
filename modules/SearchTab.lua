local addonName, NS = ...
-- modules/SearchTab.lua — NS.SearchTab, the window's Search tab (BW-SEARCH, spec §4.1 and §4.2; owner
-- layout A, inputs/mockups/layout.html): the search box with the full /who syntax, the Search button,
-- the Filter and Group by menus, the progress line with Continue › and Stop, the results list with its
-- sortable columns (Name, Lvl, Race, Class, Guild, Zone, Known) and the footer's count. A row click
-- shows that person's card in the right pane (NS.MainWindow.ShowCard).
--
-- THE SEARCH IS THE RUNNER'S (modules/WhoRunner.lua). This file sends nothing itself: the Search
-- button, Enter in the box and Continue › are clicks and key presses (hardware events), and each calls
-- NS.WhoRunner.Start or NS.WhoRunner.Continue straight from its handler (P-WHO1). While a search can
-- go on, Search and Enter on the search's own text continue it (spec §4.2: Continue is "also bound to
-- the Search key and Enter in the search box"); other text starts a new search. The results are
-- NS.WhoRunner.Results(); a typed /who (modules/WhoHook.lua) runs in the same runner, so its text
-- shows in the box and its people in the list.
--
-- THE VIEW (pure, ST.View): the results narrowed by the filters, sorted, then grouped. The filters
-- narrow what the search found without a new /who (spec §4.1): a level band, a class, a race, a zone,
-- a guild or "no guild", each picked in the Filter menu from what the results hold. The sort is one
-- column, ascending or descending, ties by name then key, a blank value last either way. Group by None,
-- Guild, Zone or Class heads each group with its name and count, groups in name order and the blank
-- group (No guild, the unknown zone) last; the rows inside keep the sort.
--
-- KNOWN (builder's call). A /who result is recorded as a sighting the moment it arrives, so "has
-- history" cannot mean "is in the store". A person is known when they were first seen before today,
-- or carry a note, a tag or a group with you: the same day line as the card's *New to you* tag
-- (spec §5), read through NS.Store.Person.
--
-- STATE. The sort column, its direction and the grouping are `profile.search` (sort, desc, groupBy),
-- written by this file alone (docs/schema.md). The filters are session-only: they belong to the
-- results in hand. The list draws through LibKa0s-Widgets-1.0's VirtualList, a fixed pool of rows,
-- so a long result costs the rows on screen.
--
-- SAVED SEARCHES (BW-SAVED) pin rows to the Filter menu through ST.AddMenuSource; this file draws them
-- at the top of the menu and knows nothing else of them.
--
-- LOAD ORDER. After modules/MainWindow.lua, which it registers its body into at FILE SCOPE, and
-- core/Bus.lua (NS.MSG, NS.NewBusTarget), its bus target's maker.

NS.SearchTab = NS.SearchTab or {}
local ST = NS.SearchTab
local L = NS.L

ST.BAR_H, ST.LINE_H, ST.HEADER_H, ST.ROW_H = 24, 20, 20, 18
local GAP = 4

-- The columns, left to right: a fixed width, or a share of what the fixed ones leave.
ST.COLUMNS = {
    { key = "name",  label = L["Name"],  flex = 4 },
    { key = "level", label = L["Lvl"],   width = 34, justify = "RIGHT" },
    { key = "race",  label = L["Race"],  width = 78 },
    { key = "class", label = L["Class"], width = 78 },
    { key = "guild", label = L["Guild"], flex = 3 },
    { key = "zone",  label = L["Zone"],  flex = 3 },
    { key = "known", label = L["Known"], width = 44, justify = "CENTER" },
}
local COLUMN_SET = {}
for _, c in ipairs(ST.COLUMNS) do COLUMN_SET[c.key] = c end

ST.GROUPS = { "none", "guild", "zone", "class" }
local GROUP_LABEL = { none = L["None"], guild = L["Guild"], zone = L["Zone"], class = L["Class"] }
-- The blank group's name per grouping: shown last.
local DIM_LABEL = { class = L["Class"], race = L["Race"], zone = L["Zone"] }
local GROUP_BLANK = { guild = L["No guild"], zone = L["Unknown zone"], class = L["Unknown class"] }

local filters = {}      -- level = {min, max}, class (token), race, zone, guild, noGuild
local version = 0       -- one more for every filter, sort or grouping change (the paint's cache key)
local storeVersion = 0  -- one more for every PERSON_UPDATED: a note, tag or group changes Known
local menuSources = {}  -- BW-SAVED's pinned rows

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

--- The sort: { col, desc }.
--- @return table
function ST.Sort()
    local s = store()
    return { col = COLUMN_SET[s.sort] and s.sort or "name", desc = s.desc == true }
end

--- Sort by `col`: a new column ascending, the same column turned round, or `desc` when given. An
--- unknown column changes nothing.
--- @param col string one of ST.COLUMNS' keys
--- @param desc boolean|nil
--- @return boolean
function ST.SetSort(col, desc)
    if not COLUMN_SET[col] then return false end
    local s, cur = store(), ST.Sort()
    if desc == nil then desc = cur.col == col and not cur.desc or false end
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

--- The filters in force (a copy): level = {min, max}, class (a token), race, zone, guild, noGuild.
--- @return table
function ST.Filters()
    local out = {}
    for k, v in pairs(filters) do out[k] = v end
    return out
end

local FILTER_KEYS = { level = true, class = true, race = true, zone = true, guild = true, noGuild = true }

--- Set one filter, nil to drop it. A guild and "no guild" replace each other.
--- @param key string level|class|race|zone|guild|noGuild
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

local function dayStart(now)
    local d = date("*t", now)
    d.hour, d.min, d.sec = 0, 0, 0
    return time(d)
end

--- Whether `key` has history (see KNOWN in the header): first seen before today, or a note, a tag or
--- a group with you.
--- @param key string
--- @param now number|nil
--- @return boolean
function ST.Known(key, now)
    local p = NS.Store.Person(key)
    if not p then return false end
    if not blank(p.note) or (p.tags and #p.tags > 0) or (p.groups and #p.groups > 0) then return true end
    now = now or time()
    return type(p.firstSeen) == "number" and p.firstSeen < dayStart(now)
end

local function levelOk(r, band)
    if not band then return true end
    local lv = r.level
    return type(lv) == "number" and lv >= band[1] and lv <= band[2]
end

local function guildOk(r, f)
    if f.noGuild then return blank(r.guild) end
    return not f.guild or r.guild == f.guild
end

--- Whether result `r` passes filter set `f`.
--- @param r table
--- @param f table
--- @return boolean
function ST.Matches(r, f)
    if not levelOk(r, f.level) or not guildOk(r, f) then return false end
    if f.class and r.classToken ~= f.class then return false end
    if f.race and r.race ~= f.race then return false end
    return not f.zone or r.zone == f.zone
end

local function sortValue(r, col)
    if col == "known" then return r.known and 1 or 0 end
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
        out[#out + 1] = { kind = "group", label = ("%s (%d)"):format(label, #list) }
        for _, r in ipairs(list) do out[#out + 1] = { kind = "row", row = r } end
    end
    for _, name in ipairs(names) do add(name, byName[name]) end
    if #blanks > 0 then add(GROUP_BLANK[g], blanks) end
    return out
end

--- The display items for the results now: `{ kind = "row", row }` and, when grouped, `{ kind =
--- "group", label }` heads. Each row is a copy of the runner's with `known` set. Also answers the
--- rows shown and the results in all.
--- @return table items, number shown, number total
function ST.View()
    local results, now = NS.WhoRunner.Results(), time()
    local rows = {}
    for _, r in ipairs(results) do
        if ST.Matches(r, filters) then
            r.known = ST.Known(r.key, now)
            rows[#rows + 1] = r
        end
    end
    local s = ST.Sort()
    table.sort(rows, function(a, b) return before(a, b, s.col, s.desc) end)
    local g = ST.GroupBy()
    if g ~= "none" then return grouped(rows, g), #rows, #results end
    local items = {}
    for i, r in ipairs(rows) do items[i] = { kind = "row", row = r } end
    return items, #rows, #results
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

--- The progress line for runner state `st` (NS.WhoRunner.State's shape), or nil when there is
--- nothing to say: no search, or one that finished cleanly. A floor hit is said in every state
--- (Review Focus 4).
--- @param st table
--- @return string|nil
function ST.ProgressLine(st)
    local line
    local i, n, found = st.i or 0, st.n or 0, st.found or 0
    if st.running and st.timedOut then
        line = L["No reply to search %d of %d · %d found · press Continue to try again"]:format(i, n, found)
    elseif st.running and st.canContinue then
        line = L["Searching %d of %d (needs a click to continue) · %d found"]:format(i + 1, n, found)
    elseif st.running then
        line = L["Searching %d of %d · %d found"]:format(i, n, found)
    elseif st.stopped then
        line = L["Stopped after %d of %d · %d found"]:format(i, n, found)
    elseif st.floorHit then
        line = L["%d found"]:format(found)
    end
    if line and st.floorHit then line = line .. " · " .. L["50+ (could not split further)"] end
    return line
end

--- The footer's status line: "143 people found", "12 of 143 people shown" while the filters narrow
--- it, or empty before any search. `shown` and `total` are the paint's counts; without them the view
--- is counted now.
--- @param shown number|nil
--- @param total number|nil
--- @return string
function ST.FooterText(shown, total)
    if not (shown and total) then shown, total = ST.Counts() end
    if not NS.WhoRunner.State().search and total == 0 then return "" end
    if shown < total then return L["%d of %d people shown"]:format(shown, total) end
    if total == 1 then return L["1 person found"] end
    return L["%d people found"]:format(total)
end

-- What the list says when it shows no row.
local function emptyText(st, shown, total)
    if total > 0 and shown == 0 then return L["No one matches the filters."] end
    if total > 0 then return nil end
    if st.running then return L["Waiting for the reply."] end
    if st.search then return L["No one matched that search."] end
    return L["Type a /who search above and press Search: a name, a guild, a class, a zone or a level range."]
end

-- ── the actions (each from a click or a key press: a hardware event) ────────────────────────

local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

--- What the search box holds now, trimmed ("" before the tab is built).
--- @return string
function ST.BoxText()
    local f = NS.Window.Frame()
    local pane = f and f.panes.search
    return pane and pane.box and trim(pane.box:GetText()) or ""
end

--- Search for `text`, or continue the search in hand when it can go on and `text` is its own (or the
--- text this tab last ran). MUST run from a hardware-event path. Answers whether a query was sent.
--- @param text string
--- @param pane table|nil the tab's pane (remembers what it ran)
--- @return boolean
function ST.Submit(text, pane)
    text = trim(text)
    local st = NS.WhoRunner.State()
    if st.running and (text == st.search or (pane and text == pane.ranText)) then
        -- the search in hand: on when it can go on, nothing while its reply is outstanding (spec §4.2)
        if st.canContinue then return NS.WhoRunner.Continue() end
        return false
    end
    if text == "" then return false end
    if pane then pane.ranText = text end
    return NS.WhoRunner.Start(text)
end

-- ── construction ────────────────────────────────────────────────────────────────────────────

-- A flat text button in the skin (the filter bar's), `onClick(b)` on a click.
local function button(parent, width, text, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, ST.BAR_H - 2)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    NS.Skin.Font(fs)
    fs:SetPoint("CENTER", b, "CENTER", 0, 0)
    fs:SetText(text)
    b.text = fs
    b:SetScript("OnClick", onClick)
    NS.Skin.Button(b)
    return b
end

-- The widths of the columns inside `total` pixels: { [key] = { x, w } }.
function ST.ColumnLayout(total)
    total = type(total) == "number" and total or 0
    local fixed, shares = 0, 0
    for _, c in ipairs(ST.COLUMNS) do
        if c.width then fixed = fixed + c.width else shares = shares + c.flex end
        fixed = fixed + GAP
    end
    local room = math.max(0, total - fixed)
    local out, x = {}, GAP
    for _, c in ipairs(ST.COLUMNS) do
        local w = c.width or math.floor(room * c.flex / shares)
        out[c.key] = { x = x, w = w }
        x = x + w + GAP
    end
    return out
end

local function radioRows(dim, options, isSel)
    local rows = { { label = L["Any"], radio = true, selected = isSel(nil),
        onClick = function() ST.SetFilter(dim, nil) end } }
    for _, o in ipairs(options) do
        rows[#rows + 1] = { label = o.label, radio = true, selected = isSel(o.value),
            onClick = function() ST.SetFilter(dim, o.value) end }
    end
    return rows
end

local function sameBand(a, b)
    if a == nil or b == nil then return a == b end
    return a[1] == b[1] and a[2] == b[2]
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
        onClick = function() ST.SetFilter("noGuild", true) end })
    rows[#rows + 1] = { label = L["Guild"], submenu = guilds }
    rows[#rows + 1] = { divider = true }
    rows[#rows + 1] = { label = L["Clear filters"], disabled = next(filters) == nil,
        onClick = function() ST.ClearFilters() end }
    return rows
end

local function groupRows()
    local rows = {}
    for _, g in ipairs(ST.GROUPS) do
        rows[#rows + 1] = { label = GROUP_LABEL[g], radio = true, selected = ST.GroupBy() == g,
            onClick = function() ST.SetGroupBy(g) end }
    end
    return rows
end

local function buildBar(pane)
    local bar = CreateFrame("Frame", nil, pane)
    bar:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, 0)
    bar:SetPoint("TOPRIGHT", pane, "TOPRIGHT", 0, 0)
    bar:SetHeight(ST.BAR_H)
    pane.groupButton = button(bar, 118, "", function(b) NS.ContextMenu(b, groupRows()) end)
    pane.groupButton:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
    pane.filterButton = button(bar, 70, L["Filter"], function(b) NS.ContextMenu(b, filterRows()) end)
    pane.filterButton:SetPoint("RIGHT", pane.groupButton, "LEFT", -GAP, 0)
    pane.searchButton = button(bar, 70, L["Search"], function() ST.Submit(pane.box:GetText(), pane) end)
    pane.searchButton:SetPoint("RIGHT", pane.filterButton, "LEFT", -GAP, 0)
    local hint = L["A /who search: n-\"name\" g-\"guild\" c-\"class\" r-\"race\" z-\"zone\" 10-20"]
    local box = NS.MakeSearchBox(bar, nil, { hint = hint, clear = true })
    if not box then
        box = CreateFrame("EditBox", nil, bar)
        box:SetAutoFocus(false)
        box:SetFontObject("GameFontHighlightSmall")
        box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    end
    box:SetHeight(ST.BAR_H - 2)
    box:SetPoint("LEFT", bar, "LEFT", 0, 0)
    box:SetPoint("RIGHT", pane.searchButton, "LEFT", -GAP, 0)
    box:HookScript("OnEnterPressed", function(self) ST.Submit(self:GetText(), pane) end)
    pane.box = box
    return bar
end

local function buildProgress(pane, bar)
    local line = CreateFrame("Frame", nil, pane)
    line:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -2)
    line:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -2)
    line:SetHeight(ST.LINE_H)
    pane.stopButton = button(line, 56, L["Stop"], function() NS.WhoRunner.Stop() end)
    pane.stopButton:SetHeight(ST.LINE_H - 2)
    pane.stopButton:SetPoint("RIGHT", line, "RIGHT", 0, 0)
    pane.continueButton = button(line, 84, L["Continue ›"], function() NS.WhoRunner.Continue() end)
    pane.continueButton:SetHeight(ST.LINE_H - 2)
    pane.continueButton:SetPoint("RIGHT", pane.stopButton, "LEFT", -GAP, 0)
    local fs = line:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", line, "LEFT", 2, 0)
    fs:SetPoint("RIGHT", pane.continueButton, "LEFT", -GAP, 0)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    NS.Skin.Font(fs)
    NS.Skin.Text(fs, "text.accent")
    pane.progress = fs
    return line
end

local function barInset()
    local V = NS.Widgets.VIRTUAL_LIST
    return V and (V.BAR_W + V.BAR_GAP) or 0
end

local function buildHeader(pane, above)
    local head = CreateFrame("Frame", nil, pane)
    head:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -2)
    head:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", -barInset(), -2)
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
        pane.columns[c.key] = b
        texts[#texts + 1], arrows[#arrows + 1] = b.label, b.arrow
    end
    NS.Skin.SortHeaderBar(head, { texts = texts, arrows = arrows })
    head:SetScript("OnSizeChanged", function() pane.layoutW = nil end)
    return head
end

local function layHeader(pane)
    local w = pane.header:GetWidth()
    if pane.layoutW == w then return end
    pane.layoutW, pane.layout = w, ST.ColumnLayout(w)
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

local function createRow(pane)
    return function(row)
        row.cells = {}
        for _, c in ipairs(ST.COLUMNS) do
            if c.key ~= "known" then
                local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                fs:SetJustifyH(c.justify or "LEFT")
                fs:SetWordWrap(false)
                NS.Skin.Font(fs)
                if c.key ~= "class" then NS.Skin.Text(fs, c.key == "name" and "text.heading" or "text.body") end
                row.cells[c.key] = fs
            end
        end
        row.known = row:CreateTexture(nil, "OVERLAY")
        row.known:SetSize(12, 12)
        row.known:SetTexture(NS.Icon("confirm"))
        NS.SkinPaint(row.known, function() row.known:SetVertexColor(NS.SkinColor("text.accent")) end)
        row.group = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        row.group:SetPoint("LEFT", row, "LEFT", GAP, 0)
        row.group:SetJustifyH("LEFT")
        NS.Skin.Font(row.group)
        NS.Skin.Text(row.group, "text.heading")
        row:SetScript("OnClick", function(self)
            local it = self.item
            if it and it.kind == "row" then NS.MainWindow.ShowCard(it.row.key) end
        end)
        row:SetScript("OnEnter", function(self) self.hot = true NS.Skin.ListRow(self, rowState(self)) end)
        row:SetScript("OnLeave", function(self) self.hot = false NS.Skin.ListRow(self, rowState(self)) end)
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
    local k = layout.known
    row.known:ClearAllPoints()
    row.known:SetPoint("CENTER", row, "LEFT", k.x + k.w / 2, 0)
end

local function bindPerson(row, r)
    local c = row.cells
    c.name:SetText(r.name or "")
    c.level:SetText(r.level and tostring(r.level) or "")
    c.race:SetText(r.race or "")
    c.class:SetText(r.class or "")
    local cr, cg, cb = NS.Compat.ClassColor(r.classToken)
    if cr then c.class:SetTextColor(cr, cg, cb) else c.class:SetTextColor(NS.SkinColor("text.body")) end
    c.guild:SetText(r.guild or "")
    c.zone:SetText(r.zone or "")
    row.known:SetShown(r.known == true)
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
            row.known:Hide()
            row.group:SetText(it and it.label or "")
        end
        NS.Skin.ListRow(row, rowState(row))
    end
end

local function buildList(pane, above)
    local host = CreateFrame("Frame", nil, pane)
    host:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -1)
    host:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", 0, 0)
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
    local line = buildProgress(pane, bar)
    pane.header = buildHeader(pane, line)
    buildList(pane, pane.header)
end

-- ── the paint ───────────────────────────────────────────────────────────────────────────────

local function paintProgress(pane, st)
    local text = ST.ProgressLine(st)
    pane.progress:SetText(text or "")
    pane.progress:SetShown(text ~= nil)
    pane.stopButton:SetShown(st.running == true)
    pane.continueButton:SetShown(st.running == true)
    pane.continueButton:SetEnabled(st.canContinue == true)
end

-- The box shows the search the runner started (a typed /who), once per search, never while typed in.
local function syncBox(pane, st)
    if pane.boxSerial == st.serial then return end
    pane.boxSerial = st.serial
    local box = pane.box
    if st.search and not (box.HasFocus and box:HasFocus()) and trim(box:GetText()) ~= st.search
        and st.search ~= pane.ranText then
        box:SetText(st.search)
    end
end

--- One paint of the tab (MainWindow's paint while Search is the active tab).
--- @param pane table
function ST.Refresh(pane)
    local st = NS.WhoRunner.State()
    syncBox(pane, st)
    paintProgress(pane, st)
    pane.groupButton.text:SetText(L["Group by: %s"]:format(GROUP_LABEL[ST.GroupBy()]))
    paintHeader(pane)
    local cacheKey = st.serial .. ":" .. st.found .. ":" .. version .. ":" .. storeVersion
    if pane.cacheKey ~= cacheKey then
        pane.cacheKey = cacheKey
        pane.items, pane.shown, pane.total = ST.View()
    end
    local text = emptyText(st, pane.shown, pane.total)
    pane.empty:SetText(text or "")
    pane.empty:SetShown(text ~= nil)
    if pane.list then pane.list:Refresh() end
end

NS.MainWindow.RegisterTab("search", {
    build = ST.Build,
    refresh = ST.Refresh,
    footer = function(pane) return ST.FooterText(pane.shown, pane.total) end,
})

-- The runner's messages repaint an open window on this tab (the progress line, Continue, the list).
-- On this file's own bus target (architecture-§4), which the bus record takes down with the addon and
-- replays on the stand-up (core/Bus.lua).
local function onRunner()
    if NS.Window.IsShown() and NS.MainWindow.ActiveTab() == "search" then NS.Window.Render() end
end
ST.__ev = NS.NewBusTarget()
if ST.__ev then
    ST.__ev:RegisterMessage(NS.MSG.WHO_PROGRESS, onRunner)
    ST.__ev:RegisterMessage(NS.MSG.WHO_RESULTS, onRunner)
    ST.__ev:RegisterMessage(NS.MSG.WHO_DONE, onRunner)
    ST.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, function() storeVersion = storeVersion + 1 end)
end
