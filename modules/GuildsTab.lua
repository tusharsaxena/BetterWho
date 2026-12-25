local addonName, NS = ...
-- modules/GuildsTab.lua — NS.GuildsTab, the window's Guilds tab (BW-GUILDS, spec §8; approved in
-- inputs/mockups/guilds-saved.html). The left pane has two views. THE GUILD LIST: a name filter, the Seen
-- window, and every guild seen (Guild, Seen, the level-cap count, Active 7 d, Last seen; a header click
-- sorts), with No guild on top. THE RECRUITING VIEW (No guild's row opens it, "‹ Guilds" goes back):
-- Level, Class (several at once), Seen and Contacted menus and a name search over the unguilded players
-- (Name, Lvl, Class, Seen ×, Last seen, Where, Last guild, Your note), each row with Whisper and, when
-- the player's rank may invite, Guild invite. The right pane is the selected guild's detail (members
-- seen, first seen, /who all of <guild> ›, class mix, levels, usual zones, online-most hours, joined and
-- left, the members seen); a member's row, like a recruit's, opens that person's card.
--
-- THE MODEL IS modules/Guilds.lua's. The tally walks the people a step a frame (NS.Guilds.Run) and only
-- the last result is kept; the list, the detail and the recruits are read from it a step a frame once a
-- paint asks (NS.Guilds.NewList, NewRecruits, NewDetail; what is on show stays until the read lands), so a
-- filter change, the Seen window or a contacted mark needs no new tally. A store change
-- (NS.MSG.PERSON_UPDATED) repaints the views at once and marks the tally stale: while the tab is on
-- show it is read again at most once every RELOAD_S seconds, and when the tab is next shown otherwise.
-- Nothing is computed while the tab is not on show.
--
-- STATE (builder's call): session-only, all of it (the view, the selected guild, the list's filter,
-- window and sort, the recruiting filters). The stock list window is the last 30 days (the mockup's);
-- the stock recruiting view hides contacted players. Only the recruit message is saved
-- (`profile.recruit.message`, modules/Guilds.lua).
--
-- /who all of <guild> › opens the Search tab and starts the guild search there (NS.SearchTab.Submit,
-- which splits past the cap like any search) straight from the click: a /who must come from a hardware
-- event (P-WHO1). The query goes out BEFORE the tab switch: on WoW Forever a SendWho sent after the
-- clicked button was hidden is blocked.
--
-- LOAD ORDER. After modules/MainWindow.lua, which it registers its body into at FILE SCOPE, core/Bus.lua
-- (NS.MSG, NS.NewBusTarget), its bus target's maker, and core/BetterWho.lua (NS.STAND_DOWN), which it
-- appends a step to at FILE SCOPE.

NS.GuildsTab = NS.GuildsTab or {}
local GT = NS.GuildsTab
local L = NS.L

local TAB = "guilds"
GT.RELOAD_S = 2
GT.BAR_H, GT.HEADER_H, GT.ROW_H, GT.LINE = 24, 20, 18, 14
local GAP, PAD = 4, 8

GT.WINDOWS = { 0, 1, 7, 30, 90 }
local WINDOW_LABEL = { [0] = L["Any time"], [1] = L["Today"], [7] = L["Last 7 days"], [30] = L["Last 30 days"],
    [90] = L["Last 90 days"] }

local LIST_COLUMNS = {
    { key = "name",   label = L["Guild"], flex = 1 },
    { key = "seen",   label = L["Seen"], width = 44, justify = "RIGHT" },
    { key = "max",    label = "", width = 52, justify = "RIGHT" },
    { key = "active", label = L["Active 7 d"], width = 66, justify = "RIGHT" },
    { key = "last",   label = L["Last seen"], width = 66, justify = "RIGHT" },
}
local RECRUIT_COLUMNS = {
    { key = "name",      label = L["Name"], flex = 2 },
    { key = "level",     label = L["Lvl"], width = 28, justify = "RIGHT" },
    { key = "class",     label = L["Class"], width = 58 },
    { key = "seen",      label = L["Seen"], width = 34, justify = "RIGHT" },
    { key = "last",      label = L["Last seen"], width = 54 },
    { key = "zone",      label = L["Where"], flex = 2 },
    { key = "lastGuild", label = L["Last guild"], flex = 2 },
    { key = "note",      label = L["Your note"], flex = 1 },
    { key = "actions",   label = "", width = 108 },
}
local MEMBER_COLUMNS = {
    { key = "name",  label = L["Name"], flex = 3 },
    { key = "level", label = L["Lvl"], width = 28, justify = "RIGHT" },
    { key = "class", label = L["Class"], width = 58 },
    { key = "last",  label = L["Last seen"], width = 54 },
    { key = "zone",  label = L["Where"], flex = 2 },
}

local function stockState()
    return {
        handle = nil, serial = 0, result = nil, resultSerial = 0, stale = false, lastLoad = 0, timerPending = false,
        mode = "list", selected = nil,
        list = { text = "", within = 30, sort = "seen", desc = true },
        recruit = { level = nil, classes = {}, within = 0, showContacted = false, text = "" },
    }
end
local state = stockState()
local version = 0   -- one more per filter, sort, view or store change (the views' cache key)
-- The views read in steps (NS.Guilds.NewList, NewRecruits and NewDetail; BW-PERF, BetterWho#2): per view
-- the job in flight and the cache key it is for, and the last result landed (`items`, and the recruiting
-- view's `total`) and its key. What is on show stays until the next lands.
local function newSlot() return { key = nil, job = nil, done = nil, items = nil, total = nil } end
local slots = { list = newSlot(), recruit = newSlot(), detail = newSlot() }
local list = slots.list
local pumping = false   -- a step is timed for the next frame (see pump)
local pumpGen = 0       -- one more per Cancel, so a step timed before it never runs
-- A store change while a read is in flight is held here rather than put in the views' key, so a busy store
-- (a capital's nameplates) never restarts the reads before they land; it is folded in by the timed
-- re-read, at most once every RELOAD_S (review of BetterWho#2).
local storeDirty = false

-- ── the tally ───────────────────────────────────────────────────────────────────────────────

local function shownOnTab()
    return NS.Window.IsShown() and NS.MainWindow.ActiveTab() == TAB
end

-- One timed re-read RELOAD_S seconds on, unless one is already timed: it folds a held store change in
-- when no read is in flight, then repaints the tab if it is on show.
local function timeReload()
    if state.timerPending or not (C_Timer and C_Timer.After) then return end
    state.timerPending = true
    C_Timer.After(GT.RELOAD_S, function()
        state.timerPending = false
        if storeDirty and not GT.Loading() then storeDirty, version = false, version + 1 end
        if shownOnTab() then NS.Window.Render() end
    end)
end

--- Tally the people again: the first step now, the rest a step a frame. The views on show stay until
--- it lands.
function GT.Reload()
    if state.handle then state.handle.Cancel() end
    state.serial = state.serial + 1
    local serial, sync, landed = state.serial, true, false
    state.stale, state.lastLoad = false, time()
    local handle = NS.Guilds.Run(time(), function(r)
        if serial ~= state.serial then return end
        landed = true
        state.handle, state.result = nil, r
        state.resultSerial, version = state.resultSerial + 1, version + 1
        -- no repaint from inside the paint that started it
        if not sync and NS.Window.IsShown() then NS.Window.Render() end
    end)
    sync = false
    if not landed then state.handle = handle end
end

--- Stop the tally in flight (the stand-down, the suites).
function GT.Cancel()
    if state.handle then state.handle.Cancel() end
    state.serial = state.serial + 1
    state.handle = nil
    for _, slot in pairs(slots) do slot.key, slot.job = nil, nil end
    pumping, pumpGen = false, pumpGen + 1
end

--- Back to the stock state, the tally dropped (the suites).
function GT.ResetState()
    GT.Cancel()
    local serial = state.serial
    state = stockState()
    state.serial = serial
    storeDirty = false
    for _, slot in pairs(slots) do slot.items, slot.total, slot.done = nil, nil, nil end
    version = version + 1
end

--- Whether a tally, or a view read after it (the guild list, the recruiting view, a guild's detail), is in
--- flight.
--- @return boolean
function GT.Loading()
    if state.handle ~= nil then return true end
    for _, slot in pairs(slots) do
        if slot.job ~= nil then return true end
    end
    return false
end

--- The last tally (NS.Guilds' result), or nil before the first.
--- @return table|nil
function GT.Result() return state.result end

-- ── the actions ─────────────────────────────────────────────────────────────────────────────

local function changed()
    version = version + 1
    if NS.Window.IsShown() then NS.Window.Render() end
end

--- Select a guild (its stored name; "" is No guild, which opens the recruiting view): the right pane
--- shows its detail.
--- @param guild string
function GT.Select(guild)
    if type(guild) ~= "string" then return end
    state.selected = guild
    if guild == NS.Guilds.NO_GUILD then state.mode = "recruit" end
    version = version + 1
    NS.MainWindow.SelectTab(TAB)
end

--- Drop the selected guild (the window's call when the player leaves the tab).
function GT.ClearSelection() state.selected = nil end

--- Back from the recruiting view to the guild list.
function GT.Back()
    state.mode = "list"
    changed()
end

--- Set one of the list's fields: text, within (days, 0 any time), sort (a column; the same column
--- again turns its direction round).
function GT.SetListFilter(field, value)
    local f = state.list
    if field == "sort" then
        if f.sort == value then f.desc = not f.desc else f.sort, f.desc = value, value ~= "name" end
    else
        f[field] = value
    end
    changed()
end

--- Set one of the recruiting filters: level ({lo, hi} or nil), within (days, 0 any time),
--- showContacted, text, or class (a token toggled in or out of the set; nil clears it).
function GT.SetRecruitFilter(field, value)
    local f = state.recruit
    if field == "class" then
        if value == nil then f.classes = {} else f.classes[value] = not f.classes[value] or nil end
    else
        f[field] = value
    end
    changed()
end

--- Run /who all of `guild` on the Search tab. MUST run from a click.
--- @param guild string
--- @return boolean sent
function GT.WhoAllOf(guild)
    if type(guild) ~= "string" or guild == "" then return false end
    if NS.IsStoodDown() then return false end
    -- send first, then switch tabs: the switch hides this click's own button, and WoW Forever refuses a
    -- SendWho sent after that (ADDON_ACTION_BLOCKED, the owner's report 2026-12-25)
    local sent = NS.SearchTab.Submit(NS.Guilds.WhoText(guild))
    NS.MainWindow.Open("search")
    return sent
end

-- ── the views (read from the tally at paint time) ───────────────────────────────────────────

local function listOpts()
    local f = state.list
    return { now = time(), within = f.within, text = f.text, sort = f.sort, desc = f.desc }
end

-- The reads share one step a frame (NS.Store.CHUNK_MS), the first with a job in this order, so two
-- views opened by one click (No guild's recruiting view and its detail) never double a frame's work.
local ORDER = { "list", "recruit", "detail" }

local function activeSlot()
    for _, name in ipairs(ORDER) do
        if slots[name].job then return slots[name] end
    end
    return nil
end

-- One step of the first read in flight; one that lands repaints (unless this is the paint that asked),
-- and while any read is left the next step is a frame on.
local function pump(sync, gen)
    if gen and gen ~= pumpGen then return end
    pumping = false
    local slot = activeSlot()
    if not slot then return end
    if slot.job.Step(NS.Store.CHUNK_MS) then
        slot.items, slot.total = slot.job.Result()
        slot.done, slot.job = slot.key, nil
        if not sync and shownOnTab() then NS.Window.Render() end
    end
    if not activeSlot() then
        -- every read landed: a store change held during them is read at the next timed re-read
        if storeDirty then timeReload() end
        return
    end
    if pumping then return end
    if C_Timer and C_Timer.After then
        pumping = true
        local g = pumpGen
        C_Timer.After(0, function() pump(false, g) end)
    else
        pump(sync)
    end
end

-- `slot`'s result for the cache key `key`: the last landed, a new read (`make(a, b)`, a job or nil)
-- started when it is for another key, its first step inside this paint when no other read waits for its
-- frame. Answers items, total.
local function slotView(slot, key, make, a, b)
    if slot.done ~= key and slot.key ~= key then
        slot.key, slot.job = key, make(a, b)
        if not slot.job then
            slot.items, slot.total, slot.done, slot.key = nil, nil, key, nil
        elseif not pumping then
            pump(true)
        end
    end
    return slot.items, slot.total
end

local function makeList() return NS.Guilds.NewList(state.result, listOpts()) end

local function makeRecruits()
    local f = state.recruit
    return NS.Guilds.NewRecruits(state.result, { level = f.level, classes = f.classes, within = f.within,
        showContacted = f.showContacted, text = f.text }, time())
end

local function makeDetail(selected, within) return NS.Guilds.NewDetail(state.result, selected, time(), within) end

local function listView(key)
    return slotView(list, key, makeList) or {}
end

local function recruitView(key)
    local items, total = slotView(slots.recruit, key, makeRecruits)
    return items or {}, total or 0
end

--- The footer's line: the list's "612 guilds · 9140 players", or the recruiting view's "3 of 402
--- unguilded players match" ("Reading your sightings..." before the first tally lands).
--- @return string
function GT.FooterText(pane)
    if not state.result then return state.handle and L["Reading your sightings..."] or "" end
    if state.mode == "recruit" then return NS.Guilds.RecruitFooter(#(pane and pane.items or {}), pane and pane.total) end
    return NS.Guilds.ListFooter(pane and pane.items or {})
end

-- ── construction: the shared pieces ─────────────────────────────────────────────────────────

local function text(parent, template, token)
    local fs = parent:CreateFontString(nil, "OVERLAY", template)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    NS.Skin.Font(fs)
    if token then NS.Skin.Text(fs, token) end
    return fs
end

-- A flat text button in the skin (the Search tab's), `onClick(b)` on a click.
local function button(parent, width, label, onClick, height)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, height or GT.BAR_H - 2)
    b.text = text(b, "GameFontHighlightSmall")
    b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.text:SetJustifyH("CENTER")
    b.text:SetText(label)
    b:SetScript("OnClick", onClick)
    NS.Skin.Button(b)
    return b
end

local function searchBox(parent, hint, onChange)
    local box = NS.MakeSearchBox(parent, nil, { hint = hint, clear = true, onChange = onChange })
    if not box then
        box = CreateFrame("EditBox", nil, parent)
        box:SetAutoFocus(false)
        box:SetFontObject("GameFontHighlightSmall")
        box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
        box:SetScript("OnTextChanged", function(self) onChange(self:GetText()) end)
    end
    box:SetHeight(GT.BAR_H - 2)
    return box
end

local function barInset()
    local V = NS.Widgets.VIRTUAL_LIST
    return V and (V.BAR_W + V.BAR_GAP) or 0
end

--- The widths of `columns` inside `total` pixels: { [key] = { x, w } }.
--- @param columns table
--- @param total number
--- @return table
function GT.ColumnLayout(columns, total)
    total = type(total) == "number" and total or 0
    local fixed, shares = 0, 0
    for _, c in ipairs(columns) do
        if c.width then fixed = fixed + c.width else shares = shares + c.flex end
        fixed = fixed + GAP
    end
    local room, out, x = math.max(0, total - fixed), {}, GAP
    for _, c in ipairs(columns) do
        local w = c.width or math.floor(room * c.flex / shares)
        out[c.key] = { x = x, w = w }
        x = x + w + GAP
    end
    return out
end

-- A header row over `columns`; `onSort(key)` on a click when given (sortable).
local function buildHeader(parent, above, columns, onSort)
    local head = CreateFrame("Frame", nil, parent)
    head:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -2)
    head:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", -barInset(), -2)
    head:SetHeight(GT.HEADER_H)
    head.cols, head.columns = {}, columns
    local texts, arrows = {}, {}
    for _, c in ipairs(columns) do
        local b = CreateFrame("Button", nil, head)
        b:SetHeight(GT.HEADER_H)
        b.label = text(b, "GameFontNormalSmall")
        b.label:SetPoint("LEFT", b, "LEFT", 0, 0)
        b.label:SetPoint("RIGHT", b, "RIGHT", -12, 0)
        b.label:SetJustifyH(c.justify or "LEFT")
        b.label:SetText(c.label)
        b.arrow = b:CreateTexture(nil, "OVERLAY")
        b.arrow:SetSize(10, 10)
        b.arrow:SetPoint("RIGHT", b, "RIGHT", 0, 0)
        b.arrow:Hide()
        if onSort then b:SetScript("OnClick", function() onSort(c.key) end) end
        head.cols[c.key] = b
        texts[#texts + 1], arrows[#arrows + 1] = b.label, b.arrow
    end
    NS.Skin.SortHeaderBar(head, { texts = texts, arrows = arrows })
    head:SetScript("OnSizeChanged", function(self) self.layoutW = nil end)
    return head
end

local function layHeader(head)
    local w = head:GetWidth()
    if head.layoutW == w and head.layout then return head.layout end
    head.layoutW, head.layout = w, GT.ColumnLayout(head.columns, w)
    for key, b in pairs(head.cols) do
        local at = head.layout[key]
        b:ClearAllPoints()
        b:SetPoint("LEFT", head, "LEFT", at.x, 0)
        b:SetWidth(at.w)
    end
    return head.layout
end

local function paintArrows(head, sort, desc)
    for key, b in pairs(head.cols) do
        local on = key == sort
        b.arrow:SetShown(on)
        if on then b.arrow:SetTexture(NS.Icon(desc and "sort-down" or "sort-up")) end
    end
end

local function rowState(row, selected)
    return { stripe = row.stripe == true, hover = row.hot == true and row.item ~= nil, selected = selected == true }
end

-- The cells of `columns` on a list row (every column but `actions`).
local function makeCells(row, columns)
    row.cells = {}
    for _, c in ipairs(columns) do
        if c.key ~= "actions" then
            local fs = text(row, "GameFontHighlightSmall", c.key == "name" and "text.heading" or "text.body")
            fs:SetJustifyH(c.justify or "LEFT")
            row.cells[c.key] = fs
        end
    end
end

local function layCells(row, layout)
    if row.layout == layout then return end
    row.layout = layout
    for key, fs in pairs(row.cells) do
        local at = layout[key]
        fs:ClearAllPoints()
        fs:SetPoint("LEFT", row, "LEFT", at.x, 0)
        fs:SetWidth(at.w)
    end
    if row.whisper and layout.actions then
        row.whisper:ClearAllPoints()
        row.whisper:SetPoint("LEFT", row, "LEFT", layout.actions.x, 0)
    end
end

local function classCell(fs, token)
    fs:SetText(token and NS.Compat.ClassName(token) or "")
    local r, g, b = NS.Compat.ClassColor(token)
    if r then fs:SetTextColor(r, g, b) else fs:SetTextColor(NS.SkinColor("text.body")) end
end

local function age(t)
    if not t then return "" end
    local secs = time() - t
    if secs < 60 then return L["now"] end
    return NS.CardData.Span(secs)
end

-- A virtual list in `host` over `itemsOf()`, rows made by `create(row)` and filled by `bind(row, item, i)`.
local function buildList(host, itemsOf, create, bind)
    if type(NS.Widgets.VirtualList) ~= "function" then return nil end
    return NS.Widgets.VirtualList(host, {
        rowHeight = GT.ROW_H, owner = addonName,
        count = function() return #itemsOf() end,
        create = create,
        bind = function(row, index)
            row.stripe = index % 2 == 0
            row.item = itemsOf()[index]
            bind(row, row.item)
        end,
    })
end

local function listHost(parent, above)
    local host = CreateFrame("Frame", nil, parent)
    host:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -1)
    host:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
    local empty = text(host, "GameFontHighlight", "text.muted")
    empty:SetPoint("TOPLEFT", host, "TOPLEFT", 12, -24)
    empty:SetPoint("TOPRIGHT", host, "TOPRIGHT", -12, -24)
    empty:SetJustifyH("CENTER")
    host.empty = empty
    return host
end

local function hover(row, selectedFn)
    row:SetScript("OnEnter", function(self) self.hot = true NS.Skin.ListRow(self, rowState(self, selectedFn(self))) end)
    row:SetScript("OnLeave", function(self) self.hot = false NS.Skin.ListRow(self, rowState(self, selectedFn(self))) end)
end

-- ── the guild list ──────────────────────────────────────────────────────────────────────────

local function guildSelected(row) return row.item ~= nil and row.item.guild == state.selected end

local function createGuildRow(row)
    makeCells(row, LIST_COLUMNS)
    row:SetScript("OnClick", function(self) if self.item then GT.Select(self.item.guild) end end)
    hover(row, guildSelected)
end

local function bindGuildRow(view)
    return function(row, it)
        layCells(row, view.layout)
        local c = row.cells
        c.name:SetText(it and (it.noGuild and L["%s (recruit)"]:format(it.name) or it.name) or "")
        c.seen:SetText(it and tostring(it.seen) or "")
        c.max:SetText(it and tostring(it.max) or "")
        c.active:SetText(it and tostring(it.active) or "")
        c.last:SetText(it and age(it.last) or "")
        NS.Skin.ListRow(row, rowState(row, guildSelected(row)))
    end
end

local function windowRows(current, set)
    local rows = {}
    for _, d in ipairs(GT.WINDOWS) do
        rows[#rows + 1] = { label = WINDOW_LABEL[d], radio = true, selected = (current or 0) == d,
            onClick = function() set(d) end }
    end
    return rows
end

local function buildListView(pane)
    local v = CreateFrame("Frame", nil, pane)
    v:SetAllPoints(pane)
    local bar = CreateFrame("Frame", nil, v)
    bar:SetPoint("TOPLEFT", v, "TOPLEFT", 0, 0)
    bar:SetPoint("TOPRIGHT", v, "TOPRIGHT", 0, 0)
    bar:SetHeight(GT.BAR_H)
    v.seenButton = button(bar, 130, "", function(b)
        NS.ContextMenu(b, windowRows(state.list.within, function(d) GT.SetListFilter("within", d) end))
    end)
    v.seenButton:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
    v.box = searchBox(bar, L["Filter guilds..."], function(t) GT.SetListFilter("text", t or "") end)
    v.box:SetPoint("LEFT", bar, "LEFT", 0, 0)
    v.box:SetPoint("RIGHT", v.seenButton, "LEFT", -GAP, 0)
    LIST_COLUMNS[3].label = L["Lvl %d"]:format(NS.Compat.MaxLevel())
    v.header = buildHeader(v, bar, LIST_COLUMNS, function(key) GT.SetListFilter("sort", key) end)
    v.host = listHost(v, v.header)
    v.items = {}
    v.list = buildList(v.host, function() return v.items end, createGuildRow, bindGuildRow(v))
    return v
end

local function paintListView(pane, v)
    v.seenButton.text:SetText(L["Seen: %s"]:format(WINDOW_LABEL[state.list.within or 0]))
    v.layout = layHeader(v.header)
    paintArrows(v.header, state.list.sort, state.list.desc)
    local key = version .. ":" .. state.resultSerial
    v.items = state.result and listView(key) or {}
    pane.items, pane.total = v.items, nil
    local reading = not state.result and state.handle or (state.result and not list.items and list.job)
    local empty = reading and L["Reading your sightings..."] or nil
    v.host.empty:SetText(empty or "")
    v.host.empty:SetShown(empty ~= nil)
    if v.list then v.list:Refresh() end
end

-- ── the recruiting view ─────────────────────────────────────────────────────────────────────

local function recruitSelected(row) return row.item ~= nil and row.item.key == NS.MainWindow.CardKey() end

local function createRecruitRow(row)
    makeCells(row, RECRUIT_COLUMNS)
    row.whisper = button(row, 56, L["Whisper"], function(b)
        local it = b:GetParent().item
        if it then NS.Guilds.Whisper(it.key) end
    end, GT.ROW_H - 2)
    row.invite = button(row, 48, L["Invite"], function(b)
        local it = b:GetParent().item
        if it then NS.Guilds.Invite(it.key) end
    end, GT.ROW_H - 2)
    row.invite:SetPoint("LEFT", row.whisper, "RIGHT", GAP, 0)
    row:SetScript("OnClick", function(self) if self.item then NS.MainWindow.ShowCard(self.item.key) end end)
    hover(row, recruitSelected)
end

-- A recruit row's cells for `it`, or blank cells for none.
local function fillRecruitCells(c, it)
    if not it then
        for _, k in ipairs({ "name", "level", "seen", "last", "zone", "lastGuild", "note" }) do c[k]:SetText("") end
        classCell(c.class, nil)
        return
    end
    c.name:SetText(it.name or "")
    c.level:SetText(it.level and tostring(it.level) or "")
    classCell(c.class, it.class)
    c.seen:SetText(L["%d×"]:format(it.seen))
    c.last:SetText(age(it.last) or "")
    c.zone:SetText(it.zone or "")
    c.lastGuild:SetText(NS.Guilds.LastGuildText(it.lastGuild, it.leftAt, time()) or "")
    c.note:SetText(it.note or "")
end

local function bindRecruitRow(view)
    return function(row, it)
        layCells(row, view.layout)
        fillRecruitCells(row.cells, it)
        row.whisper:SetShown(it ~= nil)
        row.invite:SetShown(it ~= nil and view.canInvite == true)
        NS.Skin.ListRow(row, rowState(row, recruitSelected(row)))
    end
end

local function levelLabel(band)
    if not band then return L["Any"] end
    for _, b in ipairs(NS.Guilds.LevelBands()) do
        if b.value[1] == band[1] and b.value[2] == band[2] then return b.label end
    end
    return L["%d to %d"]:format(band[1], band[2])
end

local function levelRows()
    local cur = state.recruit.level
    local rows = { { label = L["Any"], radio = true, selected = cur == nil,
        onClick = function() GT.SetRecruitFilter("level", nil) end } }
    for _, b in ipairs(NS.Guilds.LevelBands()) do
        rows[#rows + 1] = { label = b.label, radio = true,
            selected = cur ~= nil and cur[1] == b.value[1] and cur[2] == b.value[2],
            onClick = function() GT.SetRecruitFilter("level", b.value) end }
    end
    return rows
end

local function classRows()
    local set = state.recruit.classes
    local rows = { { label = L["Any"], radio = true, selected = next(set) == nil,
        onClick = function() GT.SetRecruitFilter("class", nil) end } }
    for _, token in ipairs(NS.Compat.Classes()) do
        rows[#rows + 1] = { label = NS.Compat.ClassName(token) or token, selected = set[token] == true,
            keepOpen = true, onClick = function(_, row)
                GT.SetRecruitFilter("class", token)
                -- the menu stays open and repaints its rows: tick this one and the Any row afresh
                set = state.recruit.classes
                if type(row) == "table" then row.selected = set[token] == true end
                rows[1].selected = next(set) == nil
            end }
    end
    return rows
end

local function classLabel()
    local names = {}
    for _, token in ipairs(NS.Compat.Classes()) do
        if state.recruit.classes[token] then names[#names + 1] = NS.Compat.ClassName(token) or token end
    end
    if #names == 0 then return L["Any"] end
    if #names > 2 then return L["%d classes"]:format(#names) end
    return table.concat(names, ", ")
end

local function contactedRows()
    local show = state.recruit.showContacted == true
    return {
        { label = L["Hide"], radio = true, selected = not show,
            onClick = function() GT.SetRecruitFilter("showContacted", false) end },
        { label = L["Show"], radio = true, selected = show,
            onClick = function() GT.SetRecruitFilter("showContacted", true) end },
    }
end

local function buildRecruitBars(v)
    local top = CreateFrame("Frame", nil, v)
    top:SetPoint("TOPLEFT", v, "TOPLEFT", 0, 0)
    top:SetPoint("TOPRIGHT", v, "TOPRIGHT", 0, 0)
    top:SetHeight(GT.BAR_H)
    v.back = button(top, 74, L["‹ Guilds"], function() GT.Back() end)
    v.back:SetPoint("LEFT", top, "LEFT", 0, 0)
    v.box = searchBox(top, L["Search names..."], function(t) GT.SetRecruitFilter("text", t or "") end)
    v.box:SetPoint("LEFT", v.back, "RIGHT", GAP, 0)
    v.box:SetPoint("RIGHT", top, "RIGHT", 0, 0)
    local menus = CreateFrame("Frame", nil, v)
    menus:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, -2)
    menus:SetPoint("TOPRIGHT", top, "BOTTOMRIGHT", 0, -2)
    menus:SetHeight(GT.BAR_H)
    v.level = button(menus, 110, "", function(b) NS.ContextMenu(b, levelRows()) end)
    v.level:SetPoint("LEFT", menus, "LEFT", 0, 0)
    v.class = button(menus, 150, "", function(b) NS.ContextMenu(b, classRows()) end)
    v.class:SetPoint("LEFT", v.level, "RIGHT", GAP, 0)
    v.seen = button(menus, 130, "", function(b)
        NS.ContextMenu(b, windowRows(state.recruit.within, function(d) GT.SetRecruitFilter("within", d) end))
    end)
    v.seen:SetPoint("LEFT", v.class, "RIGHT", GAP, 0)
    v.contacted = button(menus, 120, "", function(b) NS.ContextMenu(b, contactedRows()) end)
    v.contacted:SetPoint("LEFT", v.seen, "RIGHT", GAP, 0)
    return menus
end

local function buildRecruitView(pane)
    local v = CreateFrame("Frame", nil, pane)
    v:SetAllPoints(pane)
    local menus = buildRecruitBars(v)
    v.header = buildHeader(v, menus, RECRUIT_COLUMNS, nil)
    v.host = listHost(v, v.header)
    v.items = {}
    v.list = buildList(v.host, function() return v.items end, createRecruitRow, bindRecruitRow(v))
    v:Hide()
    return v
end

local function paintRecruitBars(v)
    local f = state.recruit
    v.level.text:SetText(L["Level: %s"]:format(levelLabel(f.level)))
    v.class.text:SetText(L["Class: %s"]:format(classLabel()))
    v.seen.text:SetText(L["Seen: %s"]:format(WINDOW_LABEL[f.within or 0]))
    v.contacted.text:SetText(L["Contacted: %s"]:format(f.showContacted and L["Show"] or L["Hide"]))
end

local function recruitEmpty(v)
    if not state.result then return state.handle and L["Reading your sightings..."] or nil end
    if not slots.recruit.items and slots.recruit.job then return L["Reading your sightings..."] end
    if (v.total or 0) == 0 then return L["No unguilded player seen yet."] end
    if #v.items == 0 then return L["No one matches the filters."] end
    return nil
end

local function paintRecruitView(pane, v)
    paintRecruitBars(v)
    v.layout = layHeader(v.header)
    v.canInvite = NS.Guilds.CanInvite()
    if state.result then
        v.items, v.total = recruitView(version .. ":" .. state.resultSerial)
    else
        v.items, v.total = {}, 0
    end
    pane.items, pane.total = v.items, v.total
    local empty = recruitEmpty(v)
    v.host.empty:SetText(empty or "")
    v.host.empty:SetShown(empty ~= nil)
    if v.list then v.list:Refresh() end
end

-- ── the tab's body ──────────────────────────────────────────────────────────────────────────

--- Build the tab's body into its pane (MainWindow's build, on the tab's first show).
--- @param pane table
function GT.Build(pane)
    pane.listView = buildListView(pane)
    pane.recruitView = buildRecruitView(pane)
    pane.items = {}
end

-- Whether the tally must be read again: none yet, or stale and the re-read interval has passed.
local function due()
    if state.handle then return false end
    if not state.result then return true end
    return state.stale and time() - state.lastLoad >= GT.RELOAD_S
end

--- One paint of the tab (MainWindow's paint while Guilds is the active tab).
--- @param pane table
function GT.Refresh(pane)
    if due() then GT.Reload() end
    local recruit = state.mode == "recruit"
    pane.listView:SetShown(not recruit)
    pane.recruitView:SetShown(recruit)
    if recruit then paintRecruitView(pane, pane.recruitView) else paintListView(pane, pane.listView) end
end

-- ── the detail (the right pane) ─────────────────────────────────────────────────────────────

local function memberCreate(row)
    makeCells(row, MEMBER_COLUMNS)
    row:SetScript("OnClick", function(self) if self.item then NS.MainWindow.ShowCard(self.item.key) end end)
    hover(row, recruitSelected)
end

local function memberBind(host)
    return function(row, it)
        layCells(row, host.layout)
        local c = row.cells
        c.name:SetText(it and it.name or "")
        c.level:SetText(it and it.level and tostring(it.level) or "")
        classCell(c.class, it and it.class)
        c.last:SetText(it and age(it.last) or "")
        c.zone:SetText(it and it.zone or "")
        NS.Skin.ListRow(row, rowState(row, recruitSelected(row)))
    end
end

local function sectionTitle(host, label, anchor, y)
    local fs = text(host, "GameFontNormalSmall", "text.heading")
    fs:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, y)
    fs:SetText(label)
    local rule = host:CreateTexture(nil, "ARTWORK")
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -2)
    rule:SetPoint("RIGHT", host, "RIGHT", -PAD, 0)
    NS.Skin.Divider(rule, { token = "tab.rule" })
    return fs
end

local KV_KEYS = { "levels", "zones", "hours", "grew" }
local KV_LABEL = { levels = L["Levels"], zones = L["Usually in"], hours = L["Online most"], grew = L["Grew"] }

local function buildKV(host, anchor)
    host.kv = {}
    local prev = anchor
    for i, id in ipairs(KV_KEYS) do
        local k = text(host, "GameFontHighlightSmall", "text.muted")
        k:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, i == 1 and -6 or -2)
        k:SetWidth(80)
        k:SetText(KV_LABEL[id])
        local v = text(host, "GameFontHighlightSmall", "text.body")
        v:SetPoint("LEFT", k, "RIGHT", 4, 0)
        v:SetPoint("RIGHT", host, "RIGHT", -PAD, 0)
        host.kv[id] = v
        prev = k
    end
    return prev
end

--- Build the detail view into the right pane's host (MainWindow's detail build).
--- @param host table
function GT.BuildDetail(host)
    host.title = text(host, "GameFontNormalLarge", "text.heading")
    host.title:SetPoint("TOPLEFT", host, "TOPLEFT", PAD, -PAD)
    host.title:SetPoint("RIGHT", host, "RIGHT", -PAD, 0)
    host.sub = text(host, "GameFontHighlightSmall", "text.muted")
    host.sub:SetPoint("TOPLEFT", host.title, "BOTTOMLEFT", 0, -4)
    host.sub:SetPoint("RIGHT", host, "RIGHT", -PAD, 0)
    host.who = button(host, 180, "", function()
        if state.selected then GT.WhoAllOf(state.selected) end
    end, GT.ROW_H)
    host.who:SetPoint("TOPLEFT", host.sub, "BOTTOMLEFT", 0, -4)
    local mix = sectionTitle(host, L["Class mix"], host.who, -8)
    host.mix = CreateFrame("Frame", nil, host)
    host.mix:SetPoint("TOPLEFT", mix, "BOTTOMLEFT", 0, -6)
    host.mix:SetPoint("RIGHT", host, "RIGHT", -PAD, 0)
    host.mix:SetHeight(8)
    host.mixBars = {}
    local last = buildKV(host, host.mix)
    local members = sectionTitle(host, L["Members seen"], last, -10)
    host.note = text(host, "GameFontHighlightSmall", "text.muted")
    host.note:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", PAD, 4)
    host.note:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -PAD, 4)
    host.note:SetText(L["Click a member to open their card. Left: last seen in the guild, later seen in another or in none."])
    host.header = buildHeader(host, members, MEMBER_COLUMNS, nil)
    host.header:ClearAllPoints()
    host.header:SetPoint("TOPLEFT", members, "BOTTOMLEFT", 0, -6)
    host.header:SetPoint("RIGHT", host, "RIGHT", -PAD - barInset(), 0)
    host.listHost = CreateFrame("Frame", nil, host)
    host.listHost:SetPoint("TOPLEFT", host.header, "BOTTOMLEFT", 0, -1)
    host.listHost:SetPoint("BOTTOMRIGHT", host.note, "TOPRIGHT", 0, 4)
    host.items = {}
    host.list = buildList(host.listHost, function() return host.items end, memberCreate, memberBind(host))
    host.placeholder = text(host, "GameFontHighlight", "text.muted")
    host.placeholder:SetPoint("LEFT", host, "LEFT", 12, 0)
    host.placeholder:SetPoint("RIGHT", host, "RIGHT", -12, 0)
    host.placeholder:SetJustifyH("CENTER")
    host.placeholder:SetText(L["Pick a guild to see who you have seen in it."])
end

local function paintMix(host, classes, seen)
    local w = host.mix:GetWidth() or 0
    local x = 0
    for i, c in ipairs(classes) do
        local bar = host.mixBars[i]
        if not bar then
            bar = host.mix:CreateTexture(nil, "ARTWORK")
            host.mixBars[i] = bar
        end
        local width = seen > 0 and math.max(1, math.floor(w * c.n / seen)) or 0
        bar:ClearAllPoints()
        bar:SetPoint("TOPLEFT", host.mix, "TOPLEFT", x, 0)
        bar:SetSize(width, 8)
        local r, g, b = NS.Compat.ClassColor(c.token)
        if r then bar:SetColorTexture(r, g, b) else bar:SetColorTexture(NS.SkinColor("text.muted")) end
        bar:Show()
        x = x + width
    end
    for i = #classes + 1, #host.mixBars do host.mixBars[i]:Hide() end
end

local function zonesText(zones)
    if #zones == 0 then return nil end
    return table.concat(zones, ", ")
end

local DETAIL_PARTS = { "title", "sub", "who", "mix", "header", "listHost", "note" }

local function showParts(host, on)
    for _, k in ipairs(DETAIL_PARTS) do host[k]:SetShown(on) end
    for _, v in pairs(host.kv) do v:SetShown(on) end
    host.placeholder:SetShown(not on)
end

local function subLine(d)
    local seen = L["%d members seen"]:format(d.seen)
    if not d.first then return seen end
    return L["%s · %s"]:format(seen, L["first seen %s"]:format(NS.CardData.Age(d.first, time())))
end

local function paintDetail(host, d)
    host.title:SetText(d.noGuild and d.name or L["<%s>"]:format(d.name))
    host.sub:SetText(subLine(d))
    host.who:SetShown(not d.noGuild)
    host.who.text:SetText(L["/who all of %s ›"]:format(d.name))
    paintMix(host, d.classes, d.seen)
    host.kv.levels:SetText(NS.Guilds.LevelText(d.levels))
    host.kv.zones:SetText(zonesText(d.zones) or "")
    host.kv.hours:SetText(NS.Guilds.HoursText(d.hours) or "")
    host.kv.grew:SetText(L["+%d joined, -%d left in the last 30 days"]:format(d.joined, d.left))
    host.layout = layHeader(host.header)
    host.items = d.members
    if host.list then host.list:Refresh() end
end

--- One paint of the detail view (MainWindow's paint while the tab's detail is on show).
--- @param host table
function GT.RefreshDetail(host)
    local key = version .. ":" .. state.resultSerial .. ":" .. tostring(state.selected)
    local d
    if state.result and state.selected then
        local selected, filters = state.selected, state.mode == "recruit" and state.recruit or state.list
        d = slotView(slots.detail, key, makeDetail, selected, filters.within)
        -- the last detail landed stays on show only while it is the selected guild's
        if d and d.guild ~= selected then d = nil end
    end
    host.detail = d
    showParts(host, host.detail ~= nil)
    if host.detail then paintDetail(host, host.detail) end
end

--- The drawn tab, for the suites: { pane, mode, items, list (the active view's VirtualList), rows (its
--- bound rows on screen), detail (the right pane's host) }, or nil before the tab is built.
--- @return table|nil
function GT.Drawn()
    local f = NS.Window.Frame()
    local pane = f and f.panes and f.panes[TAB]
    if not (pane and pane.listView) then return nil end
    local v = state.mode == "recruit" and pane.recruitView or pane.listView
    if NS.Window.IsShown() then NS.Window.Render() end
    local rows = {}
    for _, row in ipairs(v.list and v.list.rows or {}) do
        if row:IsShown() and row.item then rows[#rows + 1] = row end
    end
    return { pane = pane, mode = state.mode, items = v.items, list = v.list, rows = rows,
        detail = f.details and f.details[TAB] }
end

NS.MainWindow.RegisterTab(TAB, {
    build = GT.Build,
    refresh = GT.Refresh,
    footer = function(pane) return GT.FooterText(pane) end,
    detail = { build = GT.BuildDetail, refresh = GT.RefreshDetail, clear = GT.ClearSelection },
})

-- A store change repaints the views (a contacted mark, a note) and marks the tally stale; while the
-- tab is on show, one re-read is timed RELOAD_S seconds on. On this file's own bus target
-- (architecture-§4), which the bus record takes down with the addon and replays on the stand-up
-- (core/Bus.lua).
local function onPersonUpdated()
    state.stale = true
    if GT.Loading() then storeDirty = true else version = version + 1 end
    if shownOnTab() then timeReload() end
end
GT.__ev = NS.NewBusTarget()
if GT.__ev then GT.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, onPersonUpdated) end

NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() GT.Cancel() end
