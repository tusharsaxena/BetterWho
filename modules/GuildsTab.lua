local addonName, NS = ...
-- modules/GuildsTab.lua — NS.GuildsTab, the window's Guilds tab (BW-GUILDS, spec §8; approved in
-- inputs/mockups/guilds-saved.html). The left pane has two views. THE GUILD LIST: a name filter, the Seen
-- window, and every guild seen (Guild, Seen, the level-cap count, Active 7 d, Grouped, Usual zone, Last
-- seen; a header click sorts), with No guild on top. THE RECRUITING VIEW (No guild's row opens it, the Guilds button goes back):
-- Level, Class (several at once), Seen and Contacted menus and a name search over the unguilded players
-- (Name, Lvl, Class, Seen ×, Last seen, Where, Last guild, Your note), each row with Whisper and, when
-- the player's rank may invite, Guild invite. The right pane is the selected guild's detail (members
-- seen, first seen, /who all of <guild>, class mix, levels, usual zones, online-most hours, joined and
-- left, the members seen); a member's row, like a recruit's, opens that person's card. With no guild
-- selected it is the pick text alone: every part of the detail hangs from one frame, `host.body`, shown
-- only with a detail to draw. LEAVING THE TAB drops the selection, and with it the recruiting view (No
-- guild's), so the tab is come back to on the guild list with that text beside it.
--
-- NAMES wear their class color, in both lists. Every control has a tooltip (NS.Tip): the bars' controls
-- above themselves, the rest beside the window. A row's names what its cells had no room for.
--
-- THE MODEL IS modules/Guilds.lua's. The tally walks the people a step a frame (NS.Guilds.NewWalk) and only
-- the last result is kept; the list, the detail and the recruits are read from it a step a frame once a
-- paint asks (NS.Guilds.NewList, NewRecruits, NewDetail; what is on show stays until the read lands), so a
-- filter change, the Seen window or a contacted mark needs no new tally. A store change
-- (NS.MSG.PERSON_UPDATED) repaints the views at once and marks the tally stale: while the tab is on
-- show it is read again at most once every RELOAD_S seconds, and when the tab is next shown otherwise.
-- Nothing is computed while the tab is not on show. The tally and the views share one stepped read (NS.Reads,
-- LibKa0s-Stepper-1.0); what fits one step, such as one small guild's detail, is read at once.
--
-- IN A FIGHT the large reads wait for its end (modules/Reads.lua). What is on show stays: the guild list still
-- sorts, and a recruit just whispered or forgotten still leaves the recruits. A view with nothing to show for the
-- filters on it says that it waits.
--
-- STATE (builder's call): session-only, all of it (the view, the selected guild, the list's filter,
-- window and sort, the recruiting filters). The stock list window is the last 30 days (the mockup's);
-- the stock recruiting view hides contacted players. Only the recruit message is saved
-- (`profile.recruit.message`, modules/Guilds.lua).
--
-- /who all of <guild> opens the Search tab and starts the guild search there (NS.SearchTab.Submit,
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
local GAP, PAD, MIX_H = 4, 8, 10
local PAUSED = {
    list    = L["Paused while you are in combat. Your guilds show when the fight ends."],
    recruit = L["Paused while you are in combat. The players without a guild show when the fight ends."],
    detail  = L["Paused while you are in combat. This guild shows when the fight ends."],
}

GT.WINDOWS = { 0, 1, 7, 30, 90 }
local WINDOW_LABEL = { [0] = L["Any time"], [1] = L["Today"], [7] = L["Last 7 days"], [30] = L["Last 30 days"],
    [90] = L["Last 90 days"] }

-- `fact` is what a row's tooltip calls the cell, where that is not the head's own label
local LIST_COLUMNS = {
    { key = "name",   label = L["Guild"], flex = 6, max = 230,
      tip = L["The guild's name. No guild holds the players you saw without one."] },
    { key = "seen",   label = L["Seen"], width = 44, justify = "RIGHT", fact = L["Players seen"],
      tip = L["How many of its members you saw in the period the Seen button names."] },
    { key = "max",    label = "", width = 52, justify = "RIGHT", fact = L["At the level cap"],
      tip = L["How many of them are at the level cap."] },
    { key = "active", label = L["Active 7 d"], width = 66, justify = "RIGHT", fact = L["Seen in the last 7 days"],
      tip = L["How many of them you saw in the last 7 days."] },
    { key = "grouped", label = L["Grouped"], width = 58, justify = "RIGHT", fact = L["Grouped with you"],
      tip = L["How many of them you have grouped with."] },
    { key = "zone",   label = L["Usual zone"], flex = 5, max = 230,
      tip = L["The zone most of them were last seen in."] },
    { key = "last",   label = L["Last seen"], width = 66, justify = "RIGHT",
      tip = L["When you last saw any of them."] },
}
-- the columns the recruits and a guild's members share
local PERSON_TIP = { name = L["The player's name, in their class color."],
    level = L["Their level when you last saw them."], class = L["Their class."],
    last = L["When you last saw them."], zone = L["The zone you last saw them in."] }
local RECRUIT_COLUMNS = {
    { key = "name",      label = L["Name"], flex = 2, tip = PERSON_TIP.name },
    { key = "level",     label = L["Lvl"], fact = L["Level"], width = 28, justify = "RIGHT", tip = PERSON_TIP.level },
    { key = "class",     label = L["Class"], width = 58, tip = PERSON_TIP.class },
    { key = "seen",      label = L["Seen"], width = 34, justify = "RIGHT",
      tip = L["How many times you have seen them."] },
    { key = "last",      label = L["Last seen"], width = 54, tip = PERSON_TIP.last },
    { key = "zone",      label = L["Where"], flex = 2, tip = PERSON_TIP.zone },
    { key = "lastGuild", label = L["Last guild"], flex = 2,
      tip = L["The last guild you saw them in, and when they left it."] },
    { key = "note",      label = L["Your note"], flex = 1, tip = L["The note you wrote on their card."] },
    { key = "actions",   label = "", width = 108,
      tip = L["Whisper them, or invite them to your guild when your rank allows it."] },
}
local MEMBER_COLUMNS = {
    { key = "name",  label = L["Name"], flex = 3, tip = PERSON_TIP.name },
    { key = "level", label = L["Lvl"], fact = L["Level"], width = 28, justify = "RIGHT", tip = PERSON_TIP.level },
    { key = "class", label = L["Class"], width = 58, tip = PERSON_TIP.class },
    { key = "last",  label = L["Last seen"], width = 54, tip = PERSON_TIP.last },
    { key = "zone",  label = L["Where"], flex = 2, tip = PERSON_TIP.zone },
}

local function stockState()
    return {
        job = nil, world = nil, result = nil, resultSerial = 0, stale = false, lastLoad = 0, timerPending = false,
        mode = "list", selected = nil, reveal = nil,
        list = { text = "", within = 30, sort = "seen", desc = true },
        recruit = { level = nil, classes = {}, within = 0, showContacted = false, text = "" },
    }
end
local state = stockState()
local version = 0   -- one more per filter, sort, view or store change (the views' cache key)
-- The views read in steps (NS.Guilds.NewList, NewRecruits and NewDetail; BW-PERF, BetterWho#2): per view
-- the job in flight and the cache key it is for, and the last result landed (`items`, and the recruiting
-- view's `total`), its key and the filter it was read for (`have`; the job's is `want`). What is on show stays
-- until the next lands.
local function newSlot() return { key = nil, job = nil, want = nil, done = nil, have = nil, items = nil, total = nil } end
local slots = { list = newSlot(), recruit = newSlot(), detail = newSlot() }
local list = slots.list
local filters = { list = 0, recruit = 0 }   -- one more per change of that view's filters, the sort apart
-- A store change while a read is in flight is held here rather than put in the views' key, so a busy store
-- (a capital's nameplates) never restarts the reads before they land; it is folded in by the timed
-- re-read, at most once every RELOAD_S (review of BetterWho#2).
local storeDirty = false

-- ── the tally ───────────────────────────────────────────────────────────────────────────────

local function shownOnTab()
    return NS.Window.IsShown() and NS.MainWindow.ActiveTab() == TAB
end

-- One timed re-read RELOAD_S seconds on, unless one is already timed: it folds a held store change in
-- when no read is in flight, then repaints the tab if it is on show. The addon's own timer, so the
-- stand-down cancels it (slash-commands-§7); a change that comes in the middle of a stand-down times none.
local function timeReload()
    if state.timerPending or NS.IsStoodDown() then return end
    state.timerPending = true
    NS.addon:ScheduleTimer(function()
        state.timerPending = false
        if storeDirty and not GT.Loading() then storeDirty, version = false, version + 1 end
        if shownOnTab() then NS.Window.Render() end
    end, GT.RELOAD_S)
end

-- The reads share one step a frame (NS.Store.CHUNK_MS): the tally, then the first view with a job in this order,
-- so two views opened by one click (No guild's recruiting view and its detail) never double a frame's work.
local ORDER = { "list", "recruit", "detail" }

local function activeSlot()
    for _, name in ipairs(ORDER) do
        if slots[name].job then return slots[name] end
    end
    return nil
end

-- What just landed is painted, but not from inside the paint that asked for it.
local function landed(now)
    if not now and shownOnTab() then NS.Window.Render() end
end

local function stepTally(budgetMs, now)
    if not state.job.Step(budgetMs) then return false end
    state.result, state.job = state.job.Result(), nil
    state.resultSerial, version = state.resultSerial + 1, version + 1
    NS.Reads.Trace(state, state.world, "Guilds: %s players in a guild", state.result.players)
    landed(now)
    return true
end

local function stepSlot(slot, budgetMs, now)
    if not slot.job.Step(budgetMs) then return false end
    slot.items, slot.total = slot.job.Result()
    slot.done, slot.have, slot.job = slot.key, slot.want, nil
    landed(now)
    return true
end

-- One step of the first read in flight (NS.Reads.New's; a nil budget, with no library to step it, runs every
-- one to its end). Answers whether none is left.
local function step(budgetMs)
    repeat
        local slot = activeSlot()
        if state.job then stepTally(budgetMs, budgetMs == nil) elseif slot then stepSlot(slot, budgetMs, budgetMs == nil) end
    until budgetMs or not GT.Loading()
    return not GT.Loading()
end

local reader = NS.Reads.New({ name = "Guilds", step = step, done = function()
    -- every read landed: a store change held during them is read at the next timed re-read
    if storeDirty then timeReload() end
end })

-- Go on with the reads in flight.
local function resume()
    if GT.Loading() and not reader.IsRunning() then reader.Start() end
end

--- Tally the people again: at once when they fit one step, else a step a frame from the next one. The views on
--- show stay until it lands.
function GT.Reload()
    state.stale, state.lastLoad, state.world = false, time(), NS.Store.World()
    state.job = NS.Guilds.NewWalk(time())
    if not (NS.Reads.FitsOneStep((NS.Store.RosterStats())) and stepTally(NS.Store.CHUNK_MS, true)) then resume() end
end

--- Stop the reads in flight (the stand-down, the suites).
function GT.Cancel()
    reader.Cancel()
    state.job = nil
    for _, slot in pairs(slots) do slot.key, slot.job = nil, nil end
end

-- Drop what was read: the tally and every view of it.
local function forget()
    GT.Cancel()
    state.result, storeDirty = nil, false
    for _, slot in pairs(slots) do slot.items, slot.total, slot.done, slot.have = nil, nil, nil, nil end
    version = version + 1
end

--- Back to the stock state, the tally dropped (the suites).
function GT.ResetState()
    forget()
    state = stockState()
end

--- Whether a tally, or a view read after it (the guild list, the recruiting view, a guild's detail), is in
--- flight.
--- @return boolean
function GT.Loading()
    if state.job ~= nil then return true end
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

-- Take the words out of the list's filter box: they may leave the guild out.
local function unfilter()
    local f = NS.Window.Frame()
    local pane = f and f.panes and f.panes[TAB]
    if state.list.text == "" then return end
    GT.SetListFilter("text", "")
    if pane and pane.listView then pane.listView.box:SetText("") end
end

--- Show the window on `guild`'s detail, from a card, its row in view in the list: the full card and a gear window would stand over it, so they shut.
--- @param guild string
--- @return boolean shown
function GT.Open(guild)
    if type(guild) ~= "string" or not NS.MainWindow.Open(TAB) then return false end
    NS.Popup.Hide()
    NS.GearWindow.Close()
    unfilter()
    state.mode, state.reveal = "list", guild
    GT.Select(guild)
    return true
end

--- Drop the selected guild (the window's call when the player leaves the tab), and the recruiting view,
--- which is No guild's: its filters stand for the next time it is opened.
function GT.ClearSelection() state.selected, state.mode = nil, "list" end

--- Back from the recruiting view to the guild list.
function GT.Back()
    state.mode = "list"
    changed()
end

--- Set one of the list's fields: text, within (days, 0 any time), sort (a column; the same column
--- again turns its direction round). A sort puts the rows in hand in order and reads nothing again.
function GT.SetListFilter(field, value)
    local f = state.list
    if field ~= "sort" then
        f[field], filters.list = value, filters.list + 1
        return changed()
    end
    if f.sort == value then f.desc = not f.desc else f.sort, f.desc = value, value ~= "name" and value ~= "zone" end
    if list.items then list.items = NS.Guilds.SortList(list.items, f.sort, f.desc) end
    if list.job then return changed() end   -- the list being read was asked for in the old order
    if NS.Window.IsShown() then NS.Window.Render() end
end

--- Set one of the recruiting filters: level ({lo, hi} or nil), within (days, 0 any time),
--- showContacted, text, or class (a token toggled in or out of the set; nil clears it).
function GT.SetRecruitFilter(field, value)
    local f = state.recruit
    filters.recruit = filters.recruit + 1
    if field == "class" then
        if value == nil then f.classes = {} else f.classes[value] = not f.classes[value] or nil end
    else
        f[field] = value
    end
    changed()
end

--- Run /who all of `guild` on the Search tab (one's own guild comes from the guild list instead, modules/WhoRunner.lua).
--- MUST run from a click.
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

-- `slot`'s result for the cache key `key`: the last landed, a new read (`make(a, b)`, a job or nil) started when
-- it is for another key. One small enough is read inside this paint, when no other read waits for its frame or a
-- fight holds the rest. `want` is the filter asked for: in a fight, rows of another one are dropped. Answers
-- items, total.
local function slotView(slot, key, want, make, a, b)
    if slot.done ~= key and slot.key ~= key then
        slot.key, slot.want, slot.job = key, want, make(a, b)
        if not slot.job then
            slot.items, slot.total, slot.done, slot.key = nil, nil, key, nil
        elseif not (NS.Reads.FitsOneStep(slot.job.size) and (NS.Reads.Held() or not reader.IsRunning())
            and stepSlot(slot, NS.Store.CHUNK_MS, true)) then
            resume()
        end
    end
    if slot.job and slot.have ~= want and NS.Reads.Held() then slot.items, slot.total, slot.have = nil, nil, nil end
    return slot.items, slot.total
end

local function makeList() return NS.Guilds.NewList(state.result, listOpts()) end

local function makeRecruits()
    local f = state.recruit
    return NS.Guilds.NewRecruits(state.result, { level = f.level, classes = f.classes, within = f.within,
        showContacted = f.showContacted, text = f.text }, time())
end

local function makeDetail(selected, within) return NS.Guilds.NewDetail(state.result, selected, time(), within) end

-- Whether `slot`'s view has nothing to show while it, or the tally before it, is read.
local function waiting(slot)
    if not state.result then return state.job ~= nil end
    return slot.job ~= nil and slot.items == nil
end

local function listView(key)
    return slotView(list, key, filters.list, makeList) or {}
end

local function recruitView(key)
    local items, total = slotView(slots.recruit, key, filters.recruit, makeRecruits)
    return items or {}, total or 0
end

--- The footer's line: the list's "612 guilds · 9140 players", or the recruiting view's "3 of 402
--- unguilded players match"; or that it reads, or waits out a fight, while the view has no rows to show.
--- @return string
function GT.FooterText(pane)
    if waiting(state.mode == "recruit" and slots.recruit or list) then return NS.Reads.WaitText() end
    if not state.result then return "" end
    if state.mode == "recruit" then return NS.Guilds.RecruitFooter(#(pane and pane.items or {}), pane and pane.total) end
    return NS.Guilds.ListFooter(pane and pane.items or {})
end

--- What the footer's line is (MainWindow's footerTip); nil while it says what is waited for.
--- @return string|nil
function GT.FooterTip()
    local recruits = state.mode == "recruit"
    if waiting(recruits and slots.recruit or list) then return nil end
    return recruits and L["The players without a guild your choices above keep, of all you have seen."]
        or L["The guilds listed, and the players you have seen in them or without a guild."]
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

-- A bar's button: its tooltip `tip` opens above it, `mark` an icon before its words.
local function barButton(parent, width, label, onClick, tip, mark)
    return NS.UI.Button(parent, width, label, onClick, { height = GT.BAR_H - 2, tip = tip, tipPlace = "chrome", mark = mark })
end

local function searchBox(parent, hint, onChange, tip)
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
    NS.Tip.Attach(box, tip, nil, "chrome")
    return box
end

-- The flexible columns' widths inside `room` pixels, by their shares: one that reaches its `max` stops
-- there and the rest share what it leaves. Answers the widths by key and the pixels nobody took.
local function flexWidths(columns, room)
    local widths, open = {}, true
    while open do
        local shares, left = 0, room
        for _, c in ipairs(columns) do
            if widths[c.key] then left = left - widths[c.key] elseif c.flex then shares = shares + c.flex end
        end
        open = false
        if shares == 0 then return widths, left end
        for _, c in ipairs(columns) do
            if c.max and not widths[c.key] and left * c.flex / shares >= c.max then widths[c.key], open = c.max, true end
        end
        if not open then
            for _, c in ipairs(columns) do
                if c.flex and not widths[c.key] then widths[c.key] = math.floor(left * c.flex / shares) end
            end
            return widths, 0
        end
    end
end

--- The widths of `columns` inside `total` pixels: { [key] = { x, w } }. A column has a `width`, or a `flex`
--- share of the room left, up to its `max`. Once every flexible column is at its max, the columns with a
--- width share the rest evenly.
--- @param columns table
--- @param total number
--- @return table
function GT.ColumnLayout(columns, total)
    total = type(total) == "number" and total or 0
    local fixed, count = 0, 0
    for _, c in ipairs(columns) do
        if c.width then fixed, count = fixed + c.width, count + 1 end
        fixed = fixed + GAP
    end
    local flex, left = flexWidths(columns, math.max(0, total - fixed))
    local extra = count > 0 and math.floor(left / count) or 0
    local out, x = {}, GAP
    for _, c in ipairs(columns) do
        local w = c.width and c.width + extra or flex[c.key]
        out[c.key] = { x = x, w = w }
        x = x + w + GAP
    end
    return out
end

-- A header row over `columns`; `onSort(key)` on a click when given (sortable).
local function buildHeader(parent, above, columns, onSort)
    local head = CreateFrame("Frame", nil, parent)
    head:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -2)
    head:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", -NS.Shared.BarInset(), -2)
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
        if c.tip then NS.Tip.Attach(b, onSort and { c.tip, NS.Tip.Hint(L["Click to sort."]) } or c.tip, c.label) end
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

-- `words` in class `token`'s color; an unknown class wears the skin's `fallback`.
local function classText(fs, words, token, fallback)
    fs:SetText(words)
    local r, g, b = NS.Compat.ClassColor(token)
    if r then fs:SetTextColor(r, g, b) else fs:SetTextColor(NS.SkinColor(fallback)) end
end

local function nameCell(fs, it) classText(fs, it and it.name or "", it and it.class, "text.heading") end

local function classCell(fs, token)
    classText(fs, token and NS.Compat.ClassName(token) or "", token, "text.body")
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
    row:SetScript("OnEnter", function(self) self.hot = true NS.UI.ListRow(self, rowState(self, selectedFn(self))) end)
    row:SetScript("OnLeave", function(self) self.hot = false NS.UI.ListRow(self, rowState(self, selectedFn(self))) end)
end

-- A list row's tooltip: the name in full, a person's in class color, every cell of `columns`, `more(item)`'s fact and what
-- a click does.
local function rowTip(row, columns, hintOf, more)
    NS.Tip.Attach(row, function(self)
        if not self.item then return nil end
        local lines = {}
        for _, c in ipairs(columns) do
            local fs = c.key ~= "name" and self.cells[c.key]
            lines[#lines + 1] = fs and NS.Tip.Fact(c.fact or c.label, fs:GetText(), c.key == "class" and NS.Tip.Class(self.item.class) or nil) or nil
        end
        lines[#lines + 1] = more and more(self.item) or nil
        lines[#lines + 1] = NS.Tip.Hint(hintOf(self.item))
        return lines
    end, function(self) return self.item and NS.Tip.Person(self.item.name, self.item.class) end)
end

local function openCardHint() return L["Click to open their card."] end

-- A recruit's row has your note on them: your rating too.
local function ratingOf(it) return NS.Stars.Line(NS.Store.Rating(it.key)) end

-- ── the guild list ──────────────────────────────────────────────────────────────────────────

local function guildSelected(row) return row.item ~= nil and row.item.guild == state.selected end

local function createGuildRow(row)
    makeCells(row, LIST_COLUMNS)
    row:SetScript("OnClick", function(self) if self.item then GT.Select(self.item.guild) end end)
    hover(row, guildSelected)
    rowTip(row, LIST_COLUMNS, function(it)
        return it.noGuild and L["Click to list the players without a guild, to recruit from."]
            or L["Click to see who you have seen in it."]
    end)
end

local COUNTS = { "seen", "max", "active", "grouped" }

-- A guild row's cells for `it`, or blank cells for none; nobody grouped with is a muted 0.
local function fillGuildCells(c, it)
    if not it then
        for _, fs in pairs(c) do fs:SetText("") end
        return
    end
    c.name:SetText(it.noGuild and L["%s (recruit)"]:format(it.name) or it.name)
    for _, key in ipairs(COUNTS) do c[key]:SetText(tostring(it[key])) end
    c.grouped:SetTextColor(NS.SkinColor(it.grouped > 0 and "text.body" or "text.muted"))
    c.zone:SetText(it.zone or "")
    c.last:SetText(age(it.last))
end

local function bindGuildRow(view)
    return function(row, it)
        layCells(row, view.layout)
        fillGuildCells(row.cells, it)
        NS.UI.ListRow(row, rowState(row, guildSelected(row)))
    end
end

-- What a period of a Seen menu does, on the guild list and on the recruits.
local LIST_WINDOW_TIP = { [0] = L["Count members whenever you saw them."], [1] = L["Count only members you saw in the last 24 hours."],
    [7] = L["Count only members you saw in the last 7 days."], [30] = L["Count only members you saw in the last 30 days."],
    [90] = L["Count only members you saw in the last 90 days."] }
local RECRUIT_WINDOW_TIP = { [0] = L["List players whenever you saw them."], [1] = L["List only players you saw in the last 24 hours."],
    [7] = L["List only players you saw in the last 7 days."], [30] = L["List only players you saw in the last 30 days."],
    [90] = L["List only players you saw in the last 90 days."] }

local function windowRows(current, tips, set)
    local rows = {}
    for _, d in ipairs(GT.WINDOWS) do
        rows[#rows + 1] = { label = WINDOW_LABEL[d], radio = true, selected = (current or 0) == d,
            tooltip = tips[d], onClick = function() set(d) end }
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
    v.seenButton = barButton(bar, 130, "", function(b)
        NS.ContextMenu(b, windowRows(state.list.within, LIST_WINDOW_TIP, function(d) GT.SetListFilter("within", d) end))
    end, L["Only count members seen in this period."])
    v.seenButton:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
    v.box = searchBox(bar, L["Filter guilds..."], function(t) GT.SetListFilter("text", t or "") end,
        L["Only list guilds with this in their name."])
    v.box:SetPoint("LEFT", bar, "LEFT", 0, 0)
    v.box:SetPoint("RIGHT", v.seenButton, "LEFT", -GAP, 0)
    LIST_COLUMNS[3].label = L["Lvl %d"]:format(NS.Compat.MaxLevel())
    v.header = buildHeader(v, bar, LIST_COLUMNS, function(key) GT.SetListFilter("sort", key) end)
    v.host = listHost(v, v.header)
    v.items = {}
    v.list = buildList(v.host, function() return v.items end, createGuildRow, bindGuildRow(v))
    return v
end

-- Bring the guild a card opened (`state.reveal`) into view, in the middle, once the list has it. One the period hides is
-- looked for at any time instead: answers true then, for the list to be read again. A tally on its way may bring it still.
local function reveal(v, key)
    local guild = state.reveal
    if not guild or not v.list then return false end
    if guild ~= state.selected then state.reveal = nil return false end   -- another was picked since
    for i, it in ipairs(v.items) do
        if it.guild == guild then
            state.reveal = nil
            local first, last = v.list:Visible()
            if not first or i <= first or i >= last then v.list:SetOffset(i - math.ceil((v.list:Stats().capacity or 0) / 2)) end
            return false
        end
    end
    if list.done ~= key or state.job or state.stale then return false end
    if state.list.within == 0 or not state.result.guilds[guild] then state.reveal = nil return false end
    state.list.within, filters.list, version = 0, filters.list + 1, version + 1
    return true
end

local function paintListView(pane, v)
    v.seenButton.text:SetText(L["Seen: %s"]:format(WINDOW_LABEL[state.list.within or 0]))
    v.layout = layHeader(v.header)
    paintArrows(v.header, state.list.sort, state.list.desc)
    local key = version .. ":" .. state.resultSerial
    v.items = state.result and listView(key) or {}
    pane.items, pane.total = v.items, nil
    NS.SetLoading(v.host, waiting(list) and NS.Reads.WaitText(PAUSED.list) or nil)
    if v.list then v.list:Refresh() end
    if reveal(v, key) then return paintListView(pane, v) end
end

-- ── the recruiting view ─────────────────────────────────────────────────────────────────────

local function recruitSelected(row) return row.item ~= nil and row.item.key == NS.MainWindow.CardKey() end

local function createRecruitRow(row)
    makeCells(row, RECRUIT_COLUMNS)
    row.whisper = NS.UI.Button(row, 56, L["Whisper"], function(b)
        local it = b:GetParent().item
        if it then NS.Guilds.Whisper(it.key) end
    end, { height = GT.ROW_H - 2,
        tip = L["Open the chat box with your recruit message to them typed in. Nothing is sent until you press Enter."] })
    row.invite = NS.UI.Button(row, 48, L["Invite"], function(b)
        local it = b:GetParent().item
        if it then NS.Guilds.Invite(it.key) end
    end, { height = GT.ROW_H - 2, tip = L["Invite them to your guild."] })
    row.invite:SetPoint("LEFT", row.whisper, "RIGHT", GAP, 0)
    row:SetScript("OnClick", function(self) if self.item then NS.MainWindow.ShowCard(self.item.key) end end)
    hover(row, recruitSelected)
    rowTip(row, RECRUIT_COLUMNS, openCardHint, ratingOf)
end

-- A recruit row's cells for `it`, or blank cells for none.
local function fillRecruitCells(c, it)
    if not it then
        for _, fs in pairs(c) do fs:SetText("") end
        return
    end
    nameCell(c.name, it)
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
        NS.UI.ListRow(row, rowState(row, recruitSelected(row)))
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
    local cur, only = state.recruit.level, NS.FilterBar.LabelTip(L["List only players of level %s."])
    local rows = { { label = L["Any"], radio = true, selected = cur == nil, tooltip = L["List players of any level."],
        onClick = function() GT.SetRecruitFilter("level", nil) end } }
    for _, b in ipairs(NS.Guilds.LevelBands()) do
        rows[#rows + 1] = { label = b.label, radio = true, tooltip = only,
            selected = cur ~= nil and cur[1] == b.value[1] and cur[2] == b.value[2],
            onClick = function() GT.SetRecruitFilter("level", b.value) end }
    end
    return rows
end

local function classRows()
    local set, pick = state.recruit.classes, NS.FilterBar.LabelTip(L["List %s players. Pick it again to leave them out."])
    local rows = { { label = L["Any"], radio = true, selected = next(set) == nil, tooltip = L["List players of any class."],
        onClick = function() GT.SetRecruitFilter("class", nil) end } }
    for _, token in ipairs(NS.Compat.Classes()) do
        local r, g, b = NS.Compat.ClassColor(token)
        rows[#rows + 1] = { label = NS.Compat.ClassName(token) or token, selected = set[token] == true,
            color = r and { r, g, b } or nil, tooltip = pick, keepOpen = true, onClick = function(_, row)
                GT.SetRecruitFilter("class", token)
                -- the menu stays open and repaints its rows: tick this one and the Any row afresh
                set = state.recruit.classes
                if type(row) == "table" then row.selected = set[token] == true end
                rows[1].selected = next(set) == nil
            end }
    end
    return rows
end

local function pickedClasses()
    local names = {}
    for _, token in ipairs(NS.Compat.Classes()) do
        if state.recruit.classes[token] then names[#names + 1] = NS.Compat.ClassName(token) or token end
    end
    return names
end

-- The Class button's tooltip names every class picked: its label has room for two.
local function classTip()
    local tip, names = L["Only list these classes. You can pick more than one."], pickedClasses()
    if #names == 0 then return tip end
    return { tip, NS.Tip.Fact(L["Picked"], table.concat(names, ", ")) }
end

local function classLabel()
    local names = pickedClasses()
    if #names == 0 then return L["Any"] end
    if #names > 2 then return L["%d classes"]:format(#names) end
    return table.concat(names, ", ")
end

local function contactedRows()
    local show = state.recruit.showContacted == true
    return {
        { label = L["Hide"], radio = true, selected = not show,
            tooltip = L["Leave out players you already whispered or invited from here."],
            onClick = function() GT.SetRecruitFilter("showContacted", false) end },
        { label = L["Show"], radio = true, selected = show,
            tooltip = L["List them too, the ones you already whispered or invited from here."],
            onClick = function() GT.SetRecruitFilter("showContacted", true) end },
    }
end

local function buildRecruitBars(v)
    local top = CreateFrame("Frame", nil, v)
    top:SetPoint("TOPLEFT", v, "TOPLEFT", 0, 0)
    top:SetPoint("TOPRIGHT", v, "TOPRIGHT", 0, 0)
    top:SetHeight(GT.BAR_H)
    v.back = barButton(top, 74, L["Guilds"], function() GT.Back() end, L["Go back to the guild list."], "chevron-left")
    v.back:SetPoint("LEFT", top, "LEFT", 0, 0)
    v.box = searchBox(top, L["Search names..."], function(t) GT.SetRecruitFilter("text", t or "") end,
        L["Only list players with this in their name."])
    v.box:SetPoint("LEFT", v.back, "RIGHT", GAP, 0)
    v.box:SetPoint("RIGHT", top, "RIGHT", 0, 0)
    local menus = CreateFrame("Frame", nil, v)
    menus:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, -2)
    menus:SetPoint("TOPRIGHT", top, "BOTTOMRIGHT", 0, -2)
    menus:SetHeight(GT.BAR_H)
    v.level = barButton(menus, 110, "", function(b) NS.ContextMenu(b, levelRows()) end,
        L["Only list players in this level range."])
    v.level:SetPoint("LEFT", menus, "LEFT", 0, 0)
    v.class = barButton(menus, 150, "", function(b) NS.ContextMenu(b, classRows()) end, classTip)
    v.class:SetPoint("LEFT", v.level, "RIGHT", GAP, 0)
    v.seen = barButton(menus, 130, "", function(b)
        NS.ContextMenu(b, windowRows(state.recruit.within, RECRUIT_WINDOW_TIP, function(d) GT.SetRecruitFilter("within", d) end))
    end, L["Only list players seen in this period."])
    v.seen:SetPoint("LEFT", v.class, "RIGHT", GAP, 0)
    v.contacted = barButton(menus, 120, "", function(b) NS.ContextMenu(b, contactedRows()) end,
        L["Whether to list players you already whispered or invited from here."])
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
    if not state.result or waiting(slots.recruit) then return nil end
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
    NS.SetLoading(v.host, waiting(slots.recruit) and NS.Reads.WaitText(PAUSED.recruit) or nil)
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
    NS.Reads.FollowPane(pane, reader.Cancel, resume)
end

-- Whether the tally must be read again: none yet, or stale, the re-read interval passed and no fight holding it.
local function due()
    if state.job then return false end
    if not state.result then return true end
    if NS.Reads.Held() then return false end
    return state.stale and time() - state.lastLoad >= GT.RELOAD_S
end

-- A tally of another world (test mode, a simulation) is not this one's; and while a fight holds the reads a tally read again is put
-- off until after it, the one in hand standing meanwhile.
local function heedWorld()
    if state.world ~= NS.Store.World() then forget() end
    if state.job and state.result and NS.Reads.Held() then
        NS.Debug("Reads", "Guilds: a tally is put off until after the fight")
        state.job, state.stale, state.lastLoad = nil, true, 0
    end
end

--- One paint of the tab (MainWindow's paint while Guilds is the active tab).
--- @param pane table
function GT.Refresh(pane)
    heedWorld()
    if due() then GT.Reload() end
    resume()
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
    rowTip(row, MEMBER_COLUMNS, openCardHint)
end

local function memberBind(host)
    return function(row, it)
        layCells(row, host.layout)
        local c = row.cells
        nameCell(c.name, it)
        c.level:SetText(it and it.level and tostring(it.level) or "")
        classCell(c.class, it and it.class)
        c.last:SetText(it and age(it.last) or "")
        c.zone:SetText(it and it.zone or "")
        NS.UI.ListRow(row, rowState(row, recruitSelected(row)))
    end
end

local function sectionTitle(host, label, anchor, y)
    local fs = text(host, "GameFontNormalSmall", "text.heading")
    fs:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, y)
    fs:SetText(label)
    local rule = NS.UI.Rule(host)
    rule:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -2)
    rule:SetPoint("RIGHT", host, "RIGHT", -PAD, 0)
    return fs
end

local KV_KEYS = { "levels", "zones", "hours", "grew" }
local KV_LABEL = { levels = L["Levels"], zones = L["Usually in"], hours = L["Online most"], grew = L["Grew"] }
local KV_TIP = {
    levels = L["The levels of the members you have seen."],
    zones  = L["The zones you see its members in most."],
    hours  = L["The hours you see its members most."],
    grew   = L["Players seen joining or leaving it in the last 30 days. One already in it when you first saw them does not count as joined."],
}

-- The key lines under `anchor`: `host.kv[id]` the value, `host.kvRows[id]` the line, which takes the
-- hover; its tooltip has the value in full.
local function buildKV(host, body, anchor)
    host.kv, host.kvRows = {}, {}
    local prev = anchor
    for i, id in ipairs(KV_KEYS) do
        local row = CreateFrame("Frame", nil, body)
        row:SetHeight(GT.LINE)
        row:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, i == 1 and -6 or 0)
        row:SetPoint("RIGHT", body, "RIGHT", -PAD, 0)
        local k = text(row, "GameFontHighlightSmall", "text.muted")
        k:SetPoint("LEFT", row, "LEFT", 0, 0)
        k:SetWidth(80)
        k:SetText(KV_LABEL[id])
        local v = text(row, "GameFontHighlightSmall", "text.body")
        v:SetPoint("LEFT", k, "RIGHT", 4, 0)
        v:SetPoint("RIGHT", row, "RIGHT", 0, 0)
        NS.Tip.Attach(row, function()
            local words = v:GetText()
            return words and words ~= "" and { KV_TIP[id], NS.Tip.Line(words) } or KV_TIP[id]
        end, KV_LABEL[id])
        host.kv[id], host.kvRows[id] = v, row
        prev = row
    end
    return prev
end

-- "38 of 210 (18%)": `n` of the members seen, in the class mix's tooltips.
local function shareText(n, seen)
    local share = math.floor(100 * n / seen + 0.5)
    return L["%d of %d (%s)"]:format(n, seen, share < 1 and L["under 1%"] or L["%d%%"]:format(share))
end

-- The hovers over the detail's name, its line and the class mix's words.
local function hoverDetail(host, body)
    NS.UI.HoverText(body, host.title, function()
        return host.detail and (host.detail.noGuild and L["The players you saw without a guild."]
            or L["The guild you picked. Everything here is about its members you have seen."])
    end, function() return host.detail and host.detail.name end)
    NS.UI.HoverText(body, host.sub, function()
        local d, Fact = host.detail, NS.Tip.Fact
        return d and NS.Tip.List(Fact(L["Members seen"], tostring(d.seen)), Fact(L["First seen"], d.first and date("%d %b %Y", d.first)))
    end)
    NS.UI.HoverText(body, host.mixText, function()
        local lines, d = {}, host.detail
        for i, c in ipairs(d and d.classes or {}) do
            lines[i] = NS.Tip.Fact(NS.Compat.ClassName(c.token) or c.token, shareText(c.n, d.seen), NS.Tip.Class(c.token))
        end
        return lines
    end, L["Class mix"])
end

--- Build the detail view into the right pane's host (MainWindow's detail build): the pick text on the
--- host, everything else in `host.body`.
--- @param host table
function GT.BuildDetail(host)
    host.placeholder = NS.UI.PickText(host, L["Pick a guild to see who you have seen in it."])
    local body = CreateFrame("Frame", nil, host)
    body:SetAllPoints(host)
    body:Hide()
    host.body = body
    host.title = text(body, "GameFontNormalLarge", "text.heading")
    host.title:SetPoint("TOPLEFT", body, "TOPLEFT", PAD, -PAD)
    host.title:SetPoint("RIGHT", body, "RIGHT", -PAD, 0)
    host.sub = text(body, "GameFontHighlightSmall", "text.muted")
    host.sub:SetPoint("TOPLEFT", host.title, "BOTTOMLEFT", 0, -4)
    host.sub:SetPoint("RIGHT", body, "RIGHT", -PAD, 0)
    host.who = NS.UI.Button(body, 240, "", function()
        if state.selected then GT.WhoAllOf(state.selected) end
    end, { primary = true, mark = "chevron-right", markSide = "RIGHT", tipTitle = function(b) return b.text:GetText() end,
        tip = L["Search for every member online now, on the Search tab."] })
    host.who:SetPoint("TOPLEFT", host.sub, "BOTTOMLEFT", 0, -6)
    local mix = sectionTitle(body, L["Class mix"], host.who, -8)
    host.mix = CreateFrame("Frame", nil, body)
    host.mix:SetPoint("TOPLEFT", mix, "BOTTOMLEFT", 0, -6)
    host.mix:SetPoint("RIGHT", body, "RIGHT", -PAD, 0)
    host.mix:SetHeight(MIX_H)
    host.mixBars = {}
    host.mixText = text(body, "GameFontHighlightSmall", "text.muted")
    host.mixText:SetPoint("TOPLEFT", host.mix, "BOTTOMLEFT", 0, -4)
    host.mixText:SetPoint("RIGHT", body, "RIGHT", -PAD, 0)
    host.mixText:SetWordWrap(true)
    hoverDetail(host, body)
    local last = buildKV(host, body, host.mixText)
    local members = sectionTitle(body, L["Members seen"], last, -10)
    host.note = text(body, "GameFontHighlightSmall", "text.muted")
    host.note:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", PAD, 4)
    host.note:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -PAD, 4)
    host.note:SetWordWrap(true)
    host.note:SetText(L["Click a member to open their card. Left: last seen in the guild, later seen in another or in none."])
    host.header = buildHeader(body, members, MEMBER_COLUMNS, nil)
    host.header:ClearAllPoints()
    host.header:SetPoint("TOPLEFT", members, "BOTTOMLEFT", 0, -6)
    host.header:SetPoint("RIGHT", body, "RIGHT", -PAD - NS.Shared.BarInset(), 0)
    host.listHost = CreateFrame("Frame", nil, body)
    host.listHost:SetPoint("TOPLEFT", host.header, "BOTTOMLEFT", 0, -1)
    host.listHost:SetPoint("BOTTOMRIGHT", host.note, "TOPRIGHT", 0, 4)
    host.items = {}
    host.list = buildList(host.listHost, function() return host.items end, memberCreate, memberBind(host))
end

-- One class's part of the mix bar: its tooltip is the class, its count and its share.
local function mixPart(host, i)
    local part = host.mixBars[i]
    if part then return part end
    part = CreateFrame("Frame", nil, host.mix)
    part.fill = part:CreateTexture(nil, "ARTWORK")
    part.fill:SetAllPoints(part)
    NS.Tip.Attach(part, function(self)
        return { NS.Tip.Fact(L["Members seen"], shareText(self.n, self.seen)) }
    end, function(self) return NS.Tip.Person(NS.Compat.ClassName(self.token) or self.token, self.token) end)
    host.mixBars[i] = part
    return part
end

-- "Warrior 38" in the class's color, for the line under the bar.
local function mixWords(c)
    local words = L["%s %d"]:format(NS.Compat.ClassName(c.token) or c.token, c.n)
    local r, g, b = NS.Compat.ClassColor(c.token)
    if not r then return words end
    return ("|cff%02x%02x%02x%s|r"):format(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5),
        math.floor(b * 255 + 0.5), words)
end

local function paintMix(host, classes, seen)
    local w = host.mix:GetWidth() or 0
    local x, words = 0, {}
    for i, c in ipairs(classes) do
        local part = mixPart(host, i)
        local width = seen > 0 and math.max(1, math.floor(w * c.n / seen)) or 0
        part.token, part.n, part.seen = c.token, c.n, seen
        part:ClearAllPoints()
        part:SetPoint("TOPLEFT", host.mix, "TOPLEFT", x, 0)
        part:SetSize(width, MIX_H)
        local r, g, b = NS.Compat.ClassColor(c.token)
        if r then part.fill:SetColorTexture(r, g, b) else part.fill:SetColorTexture(NS.SkinColor("text.muted")) end
        part:Show()
        words[i] = mixWords(c)
        x = x + width
    end
    for i = #classes + 1, #host.mixBars do host.mixBars[i]:Hide() end
    host.mixText:SetText(table.concat(words, " · "))
end

local function zonesText(zones)
    if #zones == 0 then return nil end
    return table.concat(zones, ", ")
end

-- The empty pane's words: beside the recruits (No guild picked, no detail of it) the thing to pick is a player.
local function pickWords()
    if state.mode == "recruit" then return L["Pick a player to see their card."] end
    return L["Pick a guild to see who you have seen in it."]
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
    host.who.text:SetText(L["/who all of %s"]:format(d.name))
    paintMix(host, d.classes, d.seen)
    host.kv.levels:SetText(NS.Guilds.LevelText(d.levels))
    host.kv.zones:SetText(zonesText(d.zones) or "")
    host.kv.hours:SetText(NS.Guilds.HoursText(d.hours) or "")
    host.kv.grew:SetText(L["+%d joined, -%d left in the last 30 days"]:format(d.joined, d.left))
    host.layout = layHeader(host.header)
    host.items = d.members
    if host.list then host.list:Refresh() end
end

-- What the right pane says while the guild picked is still being read, or nil.
local function detailWait()
    if not state.selected then return nil end
    if not slots.detail.job and (state.result or not state.job) then return nil end
    return NS.Reads.WaitText(state.selected == NS.Guilds.NO_GUILD and PAUSED.recruit or PAUSED.detail)
end

--- One paint of the detail view (MainWindow's paint while the tab's detail is on show).
--- @param host table
function GT.RefreshDetail(host)
    local key = version .. ":" .. state.resultSerial .. ":" .. tostring(state.selected)
    local d
    if state.result and state.selected then
        local selected, within = state.selected, (state.mode == "recruit" and state.recruit or state.list).within
        d = slotView(slots.detail, key, selected .. ":" .. tostring(within), makeDetail, selected, within)
        -- the last detail landed stays on show only while it is the selected guild's
        if d and d.guild ~= selected then d = nil end
    end
    host.detail = d
    host.body:SetShown(d ~= nil)
    local words = d == nil and detailWait() or nil
    NS.SetLoading(host, words)
    host.placeholder:SetShown(d == nil and words == nil)
    if d then paintDetail(host, d) else host.placeholder:SetText(pickWords()) end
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
    footerTip = GT.FooterTip,
    detail = { build = GT.BuildDetail, refresh = GT.RefreshDetail, clear = GT.ClearSelection },
})

-- In a fight the recruits may wait to be read again: one just contacted (hidden unless shown) or forgotten leaves
-- the rows in hand now, so nobody is whispered twice.
local function dropRecruit(key)
    local items, p = slots.recruit.items, NS.Store.Person(key)
    if not items or (p and not (p.contacted and not state.recruit.showContacted)) then return end
    for i, row in ipairs(items) do
        if row.key == key then
            table.remove(items, i)
            if state.mode == "recruit" and shownOnTab() then NS.Window.Render() end
            return
        end
    end
end

-- A store change repaints the views (a contacted mark, a note) and marks the tally stale; while the
-- tab is on show, one re-read is timed RELOAD_S seconds on. On this file's own bus target
-- (architecture-§4), which the bus record takes down with the addon and replays on the stand-up
-- (core/Bus.lua).
local function onPersonUpdated(_, key)
    state.stale = true
    if key and NS.Reads.InFight() then dropRecruit(key) end
    if GT.Loading() then storeDirty = true else version = version + 1 end
    if shownOnTab() then timeReload() end
end
GT.__ev = NS.NewBusTarget()
if GT.__ev then GT.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, onPersonUpdated) end

-- The stand-down cancels every timer after its steps run (core/BetterWho.lua), so the timed re-read only
-- needs forgetting. What it would have read, and a tally cut short, are read at the first paint after the
-- stand-up.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    GT.Cancel()
    state.timerPending, state.stale, state.lastLoad = false, true, 0
    storeDirty, version = false, version + 1
end
