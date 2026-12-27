local addonName, NS = ...
-- modules/SavedDetail.lua — NS.SavedDetail, a saved search in the Search tab's right pane: its name, what it
-- finds in words, Run now, Edit (NS.SearchBuilder) and Delete (it asks), three
-- figures since its last run (new, not online, leveled up; a hover names them), the new names in their
-- class colors, each opening that player's card, and the two options (*Remind me on login*, *Pin to the
-- Filter menu*).
--
-- THE MODEL IS modules/Saved.lua's; this file draws it. Run now is a click that calls NS.Saved.Run straight
-- from its handler (a /who needs a hardware event, P-WHO1).
--
-- STATE: the selected search, session-only. A click on its row (modules/SearchStart.lua) and a save pick
-- it; a tab left, a search started and its own deletion drop it (NS.SearchTab, NS.MainWindow's detail
-- `clear`). With none selected the right pane is the tab's pick text (`has`, modules/MainWindow.lua). A
-- card asked for shows over it.
--
-- THE QUESTIONS (BETTERWHO_SAVED_DELETE before a delete, here and on the start page's rows, and
-- BETTERWHO_RECENT_CLEAR before the recent searches are cleared) belong to the lists they were asked over:
-- test mode and a simulation bring others, where the same id names another search, so a question is taken
-- down as either comes or goes, and a Yes that still arrives changes nothing.
--
-- THE ROOM. The new names take the height the other parts leave them (D.NamesHeight) and scroll past it,
-- so the two options stay inside the pane at every window size.
--
-- LOAD ORDER. After core/Bus.lua (NS.MSG, NS.NewBusTarget), its bus target's maker, and core/UI.lua, whose
-- heights D.FIXED_H reads at FILE SCOPE; NS.SearchTab registers it as the tab's detail, and everything else
-- here runs, at call time.

NS.SavedDetail = NS.SavedDetail or {}
local D = NS.SavedDetail
local L = NS.L

local PAD, GAP = 8, 6
D.ROW_H = 18
D.ROWS, D.MIN_ROWS = 12, 2   -- new names on screen before the list scrolls: the most, and the least in a short pane
local STAT_H, STAT_GAP = 40, 4
local BIG, SMALL, OPTIONS_GAP = 12, 4, 14   -- under a block, under a line of text, over the options
-- What stands above and below the names but for the lines of text: the margins, the gaps, the buttons, the
-- figures and the two options.
D.FIXED_H = 2 * PAD + SMALL + 8 + NS.UI.BUTTON_H + BIG + STAT_H + BIG + SMALL + OPTIONS_GAP + SMALL
    + 2 * NS.UI.CHECK_H + 2

local selected     -- the selected search's id
local asked = {}   -- [question] = the saved searches' table it was asked over, until it is answered

--- The selected search's id, or nil.
--- @return number|nil
function D.Selected()
    if selected and not NS.Saved.Get(selected) then selected = nil end
    return selected
end

--- Whether a search is selected: whether the right pane is this file's.
--- @return boolean
function D.Has() return D.Selected() ~= nil end

--- Show search `id` in the right pane, over any card.
--- @param id number
function D.Select(id)
    selected = id
    NS.MainWindow.ClearCard()
end

--- Drop the selection; the next paint shows the pick text.
function D.Clear() selected = nil end

-- Ask `which` with `words` in its text; `answered` is true once, over the lists it was asked for.
local function ask(which, words, data)
    asked[which] = NS.Store.SavedSearches()
    StaticPopup_Show(which, words, nil, data)
end

local function answered(which)
    local root = asked[which]
    asked[which] = nil
    return root == NS.Store.SavedSearches()
end

local function question(which, text, onYes)
    StaticPopupDialogs[which] = {
        text         = text,
        button1      = YES,
        button2      = NO,
        timeout      = 0,
        whileDead    = true,
        hideOnEscape = true,
        OnAccept     = function(_, data) if answered(which) then onYes(data) end end,
    }
end
question("BETTERWHO_SAVED_DELETE", L["Delete the saved search %s?"], function(id) NS.Saved.Delete(id) end)
question("BETTERWHO_RECENT_CLEAR", L["Clear the recent searches (%s)? Your saved searches stay."],
    function() NS.Saved.ClearRecent() end)

--- Ask before deleting search `id`, the selected one when none is given.
--- @param id number|nil
function D.AskDelete(id)
    local e = NS.Saved.Get(id or D.Selected())
    if e then ask("BETTERWHO_SAVED_DELETE", e.name, e.id) end
end

--- Ask before clearing the recent searches.
function D.AskClearRecent()
    local n = #NS.Saved.Recent()
    if n > 0 then ask("BETTERWHO_RECENT_CLEAR", tostring(n)) end
end

-- Test mode and a simulation say everyone changed (a nil key) once they have swapped the store's root (see
-- THE QUESTIONS). On this file's own bus target (architecture-§4; core/Bus.lua).
D.__ev = NS.NewBusTarget()
if D.__ev then
    D.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, function(_, key)
        if key ~= nil then return end
        local now = NS.Store.SavedSearches()
        for which, root in pairs(asked) do
            if root ~= now then
                asked[which] = nil
                StaticPopup_Hide(which)
            end
        end
    end)
end

local function entry() return NS.Saved.Get(D.Selected()) end

-- ── construction ────────────────────────────────────────────────────────────────────────────

local function text(parent, template, token)
    local fs = parent:CreateFontString(nil, "OVERLAY", template)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    NS.Skin.Font(fs)
    NS.Skin.Text(fs, token)
    return fs
end

local function sectionTitle(host, label)
    local fs = text(host, "GameFontNormalSmall", "text.heading")
    fs:SetText(label)
    return fs
end

local function buildButtons(host)
    host.run = NS.UI.Button(host, 80, L["Run now"], function()
        local e = entry()
        if e then NS.Saved.Run(e.id) end
    end, { tone = "good", tip = function()
        local e = entry()
        return e and NS.Saved.WhyNot(e) or L["Runs this search now."]
    end })
    host.run:SetPoint("TOPLEFT", host.sub, "BOTTOMLEFT", 0, -8)
    host.edit = NS.UI.Button(host, 60, L["Edit"], function()
        NS.SearchBuilder.Open({ savedId = D.Selected() })
    end, { tip = L["Change its name or what it searches for."] })
    host.edit:SetPoint("LEFT", host.run, "RIGHT", GAP, 0)
    host.delete = NS.UI.Button(host, 66, L["Delete"], function() D.AskDelete() end, { tip = L["Asks before deleting."] })
    host.delete:SetPoint("LEFT", host.edit, "RIGHT", GAP, 0)
end

-- The three figures: { delta key, label, the figure's own color (nil for the usual one), the names' line, what it means,
-- that line's color in the tooltip }.
local STATS = {
    { "new", L["new"], "sem.good", "new", L["Found this time and not the time before."], "sem.good" },
    { "gone", L["not online"], nil, "gone", L["Found the time before and not online this time."] },
    { "ups", L["leveled up"], nil, "ups", L["Found both times, at a higher level this time."], "sem.good" },
}

local function buildStats(host)
    host.stats = {}
    for i, s in ipairs(STATS) do
        local c = NS.CardView.FigureBox(host, STAT_H, 5, s[2], "GameFontNormalLarge", s[3])
        NS.Tip.Attach(c, function()
            local e = entry()
            local names = e and NS.Saved.DeltaLines(e)[s[4]]
            return names and { s[5], NS.Tip.Line(names, s[6]) } or s[5]
        end)
        if i == 1 then
            c:SetPoint("TOPLEFT", host.run, "BOTTOMLEFT", 0, -BIG)
        else
            c:SetPoint("TOPLEFT", host.stats[i - 1], "TOPRIGHT", STAT_GAP, 0)
        end
        host.stats[i] = c
    end
end

-- The parts under the buttons take the pane's width, the figures a third of it each.
local function layWidths(host)
    local w = host:GetWidth()
    if type(w) ~= "number" or host.layoutW == w then return end
    host.layoutW = w
    local room = math.max(60, w - 2 * PAD)
    host.note:SetWidth(room)
    host.names:SetWidth(room)
    for _, c in ipairs(host.stats) do c:SetWidth(math.floor((room - 2 * STAT_GAP) / 3)) end
end

--- The new names' height for `n` of them in a pane `room` high whose lines of text take `texts` (see THE
--- ROOM), pure: whole rows, never fewer than MIN_ROWS nor more than ROWS.
--- @param room number|nil nil before the pane is measured
--- @param n number
--- @param texts number
--- @return number
function D.NamesHeight(room, n, texts)
    local fit = D.ROWS
    if type(room) == "number" and room > 0 then
        fit = math.max(D.MIN_ROWS, math.min(D.ROWS, math.floor((room - D.FIXED_H - texts) / D.ROW_H)))
    end
    return math.min(n, fit) * D.ROW_H
end

-- The names at their height for the pane's now, its lines of text measured (the second can wrap).
local function layNames(host)
    local n, texts = #host.newKeys, 0
    if n == 0 then return end
    for _, fs in ipairs({ host.title, host.sub, host.newTitle, host.options }) do
        local h = fs:GetStringHeight()
        texts = texts + (type(h) == "number" and h > 0 and h or 12)
    end
    host.names:SetHeight(D.NamesHeight(host:GetHeight(), n, texts))
    if host.list then host.list:Resize() end
end

local function rowState(row) return { stripe = false, hover = row.hot == true, selected = false } end

local function createRow(row)
    row.name = text(row, "GameFontHighlightSmall", "text.heading")
    row.name:SetPoint("LEFT", row, "LEFT", 4, 0)
    row.more = text(row, "GameFontHighlightSmall", "text.muted")
    row.more:SetPoint("LEFT", row.name, "RIGHT", 8, 0)
    row.more:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row:SetScript("OnClick", function(self) if self.key then NS.MainWindow.ShowCard(self.key) end end)
    row:SetScript("OnEnter", function(self) self.hot = true NS.UI.ListRow(self, rowState(self)) end)
    row:SetScript("OnLeave", function(self) self.hot = false NS.UI.ListRow(self, rowState(self)) end)
    NS.Tip.Attach(row, function(self)
        local lines = self.key and NS.Shared.PersonLines(NS.Store.Person(self.key) or {}) or {}
        lines[#lines + 1] = NS.Tip.Hint(L["Click to see their card."])
        return lines
    end, function(self) return self.key and NS.Tip.Person(NS.Saved.NameOf(self.key), (NS.Store.Person(self.key) or {}).class) end)
end

local function bindRow(host)
    return function(row, index)
        local key = host.newKeys[index]
        row.key = key
        local p = key and NS.Store.Person(key) or {}
        row.name:SetText(key and NS.Saved.NameOf(key) or "")
        local r, g, b = NS.Compat.ClassColor(p.class)
        if r then row.name:SetTextColor(r, g, b) else row.name:SetTextColor(NS.SkinColor("text.heading")) end
        local parts = {}
        if p.level then parts[1] = tostring(p.level) end
        if p.lastZone then parts[#parts + 1] = p.lastZone end
        row.more:SetText(table.concat(parts, " · "))
        NS.UI.ListRow(row, rowState(row))
    end
end

local function buildNames(host)
    host.newTitle = sectionTitle(host, L["New since last run"])
    host.newTitle:SetPoint("TOPLEFT", host.stats[1], "BOTTOMLEFT", 0, -BIG)
    host.newHint = text(host, "GameFontHighlightSmall", "text.muted")
    host.names = CreateFrame("Frame", nil, host)
    host.names:SetPoint("TOPLEFT", host.newTitle, "BOTTOMLEFT", 0, -SMALL)
    host.newHint:SetPoint("BOTTOMRIGHT", host.names, "TOPRIGHT", 0, 4)
    host.newHint:SetText(L["click to open"])
    host.newKeys = {}
    if type(NS.Widgets.VirtualList) == "function" then
        host.list = NS.Widgets.VirtualList(host.names, { rowHeight = D.ROW_H, owner = addonName,
            count = function() return #host.newKeys end, create = createRow, bind = bindRow(host) })
    end
end

local function option(host, key, label, tip)
    return NS.UI.Checkbox(host, label, function()
        local e = entry()
        if e then NS.Saved.SetOption(e.id, key, not e[key]) end
    end, { tip = tip })
end

-- How many queries the last run of `e` took when that was more than its terms, or nil.
local function splitInto(e)
    return e.queries and e.queries > #e.terms and not NS.Saved.IsElsewhere(e) and e.queries or nil
end

-- The line under the name, uncut, and why a run took more than one /who.
local function subTip()
    local e = entry()
    local n = e and splitInto(e)
    return e and NS.Tip.List(L["What this search looks for."], NS.Tip.Line(NS.Saved.WhatText(e)),
        n and NS.Tip.Line(L["One /who reply holds 50 players at most, so the last run sent %d smaller searches."]:format(n)))
end

--- Build the detail into the right pane's host (MainWindow's detail build).
--- @param host table
function D.Build(host)
    host.title = text(host, "GameFontNormalLarge", "text.heading")
    host.title:SetPoint("TOPLEFT", host, "TOPLEFT", PAD, -PAD)
    host.title:SetPoint("TOPRIGHT", host, "TOPRIGHT", -PAD, -PAD)
    host.sub = text(host, "GameFontHighlightSmall", "text.muted")
    host.sub:SetPoint("TOPLEFT", host.title, "BOTTOMLEFT", 0, -SMALL)
    host.sub:SetPoint("TOPRIGHT", host.title, "BOTTOMRIGHT", 0, -SMALL)
    host.sub:SetWordWrap(true)
    NS.UI.HoverText(host, host.title, L["The name of this saved search. Edit changes it."], function() return host.title:GetText() end)
    NS.UI.HoverText(host, host.sub, subTip)
    buildButtons(host)
    buildStats(host)
    host.note = text(host, "GameFontHighlightSmall", "text.muted")
    host.note:SetPoint("TOPLEFT", host.run, "BOTTOMLEFT", 0, -BIG)
    host.note:SetWordWrap(true)
    buildNames(host)
    host.options = sectionTitle(host, L["Options"])
    host.remind = option(host, "remind", L["Remind me on login"],
        L["Prints a chat line at login with a link that runs this search. The game only allows /who from a click or a key press, so it never runs by itself."])
    host.remind:SetPoint("TOPLEFT", host.options, "BOTTOMLEFT", 0, -SMALL)
    host.pin = option(host, "pin", L["Pin to the Filter menu"],
        L["Puts this search at the top of the Search tab's Filter menu, where a click runs it."])
    host.pin:SetPoint("TOPLEFT", host.remind, "BOTTOMLEFT", 0, -2)
    host:SetScript("OnSizeChanged", function(self)
        layWidths(self)
        layNames(self)
    end)
end

-- ── the paint ───────────────────────────────────────────────────────────────────────────────

-- The line under the name: what it finds, and how many queries the last run took when it was split.
local function subLine(e)
    local s, n = NS.Saved.WhatText(e), splitInto(e)
    return n and s .. " · " .. L["split into %d searches"]:format(n) or s
end

-- The options hang under the last part on show above them.
local function layOptions(host, above, y)
    host.options:ClearAllPoints()
    host.options:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, y)
end

-- The figures of the last run's changes, once two runs compare; before that, the one line that says why
-- there are none.
local function paintStats(host, e)
    local compared = NS.Saved.DeltaOf(e) ~= nil
    for i, s in ipairs(STATS) do
        local n = NS.Saved.DeltaCount(e, s[1])
        host.stats[i]:SetShown(compared)
        host.stats[i].value:SetText(i == 1 and n > 0 and "+" .. n or tostring(n))
    end
    host.note:SetShown(not compared)
    host.note:SetText(compared and "" or NS.Saved.DeltaLines(e).first or "")
end

--- One paint of the detail (MainWindow's paint while a search is selected).
--- @param host table
function D.Refresh(host)
    local e = entry()
    if not e then return end
    layWidths(host)
    host.title:SetText(e.name)
    host.sub:SetText(subLine(e))
    host.remind:SetChecked(e.remind)
    host.pin:SetChecked(e.pin)
    host.run:SetEnabled(NS.Saved.WhyNot(e) == nil)
    paintStats(host, e)
    local d = NS.Saved.DeltaOf(e)
    host.newKeys = d and d.new or {}
    local n = #host.newKeys
    for _, k in ipairs({ "newTitle", "newHint", "names" }) do host[k]:SetShown(n > 0) end
    layNames(host)
    if host.list then host.list:Refresh() end
    layOptions(host, n > 0 and host.names or d and host.stats[1] or host.note, -OPTIONS_GAP)
end
