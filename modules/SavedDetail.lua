local addonName, NS = ...
-- modules/SavedDetail.lua — NS.SavedDetail, a saved search in the Search tab's right pane: its name, what it
-- finds in words, Run now, Edit (NS.SearchBuilder) and Delete (it asks, BETTERWHO_SAVED_DELETE), three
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
-- LOAD ORDER. Conventional: NS.SearchTab registers it as the tab's detail, and everything here runs, at
-- call time.

NS.SavedDetail = NS.SavedDetail or {}
local D = NS.SavedDetail
local L = NS.L

local PAD, GAP = 8, 6
D.ROW_H = 18
D.ROWS = 12        -- new names on screen before the list scrolls
local STAT_H, STAT_GAP = 40, 4

local selected     -- the selected search's id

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

StaticPopupDialogs.BETTERWHO_SAVED_DELETE = {
    text         = L["Delete the saved search %s?"],
    button1      = YES,
    button2      = NO,
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept     = function(_, id) NS.Saved.Delete(id) end,
}

--- Ask before deleting the selected search.
function D.AskDelete()
    local e = NS.Saved.Get(D.Selected())
    if e then StaticPopup_Show("BETTERWHO_SAVED_DELETE", e.name, nil, e.id) end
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
    end, { tone = "good", tip = L["Runs this search now."] })
    host.run:SetPoint("TOPLEFT", host.sub, "BOTTOMLEFT", 0, -8)
    host.edit = NS.UI.Button(host, 60, L["Edit"], function()
        NS.SearchBuilder.Open({ savedId = D.Selected() })
    end, { tip = L["Change its name or what it searches for."] })
    host.edit:SetPoint("LEFT", host.run, "RIGHT", GAP, 0)
    host.delete = NS.UI.Button(host, 66, L["Delete"], function() D.AskDelete() end, { tip = L["Asks before deleting."] })
    host.delete:SetPoint("LEFT", host.edit, "RIGHT", GAP, 0)
end

-- The three figures: { delta key, label, value token, the names' line, what it means }.
local STATS = {
    { "new", L["new"], "sem.good", "new", L["Found this time and not the time before."] },
    { "gone", L["not online"], "text.heading", "gone", L["Found the time before and not online this time."] },
    { "ups", L["leveled up"], "text.heading", "ups", L["Found both times, at a higher level this time."] },
}

local function buildStats(host)
    host.stats = {}
    for i, s in ipairs(STATS) do
        local c = CreateFrame("Frame", nil, host, "BackdropTemplate")
        c:SetHeight(STAT_H)
        NS.Skin.Panel(c, { inset = true })
        c.value = text(c, "GameFontNormalLarge", s[3])
        c.value:SetPoint("TOP", c, "TOP", 0, -5)
        c.label = text(c, "GameFontHighlightSmall", "text.muted")
        c.label:SetPoint("BOTTOM", c, "BOTTOM", 0, 5)
        c.label:SetText(s[2])
        NS.Tip.Attach(c, function()
            local e = entry()
            local names = e and NS.Saved.DeltaLines(e)[s[4]]
            return names and (s[5] .. "\n" .. names) or s[5]
        end)
        if i == 1 then
            c:SetPoint("TOPLEFT", host.run, "BOTTOMLEFT", 0, -12)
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

local function rowState(row) return { stripe = false, hover = row.hot == true, selected = false } end

local function createRow(row)
    row.name = text(row, "GameFontHighlightSmall", "text.heading")
    row.name:SetPoint("LEFT", row, "LEFT", 4, 0)
    row.more = text(row, "GameFontHighlightSmall", "text.muted")
    row.more:SetPoint("LEFT", row.name, "RIGHT", 8, 0)
    row.more:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row:SetScript("OnClick", function(self) if self.key then NS.MainWindow.ShowCard(self.key) end end)
    row:SetScript("OnEnter", function(self) self.hot = true NS.Skin.ListRow(self, rowState(self)) end)
    row:SetScript("OnLeave", function(self) self.hot = false NS.Skin.ListRow(self, rowState(self)) end)
    NS.Tip.Attach(row, L["Click to see their card."])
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
        NS.Skin.ListRow(row, rowState(row))
    end
end

local function buildNames(host)
    host.newTitle = sectionTitle(host, L["New since last run"])
    host.newTitle:SetPoint("TOPLEFT", host.stats[1], "BOTTOMLEFT", 0, -12)
    host.newHint = text(host, "GameFontHighlightSmall", "text.muted")
    host.names = CreateFrame("Frame", nil, host)
    host.names:SetPoint("TOPLEFT", host.newTitle, "BOTTOMLEFT", 0, -4)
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

--- Build the detail into the right pane's host (MainWindow's detail build).
--- @param host table
function D.Build(host)
    host.title = text(host, "GameFontNormalLarge", "text.heading")
    host.title:SetPoint("TOPLEFT", host, "TOPLEFT", PAD, -PAD)
    host.title:SetPoint("TOPRIGHT", host, "TOPRIGHT", -PAD, -PAD)
    host.sub = text(host, "GameFontHighlightSmall", "text.muted")
    host.sub:SetPoint("TOPLEFT", host.title, "BOTTOMLEFT", 0, -4)
    host.sub:SetPoint("TOPRIGHT", host.title, "BOTTOMRIGHT", 0, -4)
    host.sub:SetWordWrap(true)
    buildButtons(host)
    buildStats(host)
    host.note = text(host, "GameFontHighlightSmall", "text.muted")
    host.note:SetPoint("TOPLEFT", host.run, "BOTTOMLEFT", 0, -12)
    host.note:SetWordWrap(true)
    buildNames(host)
    host.options = sectionTitle(host, L["Options"])
    host.remind = option(host, "remind", L["Remind me on login"],
        L["Prints a chat line at login with a link that runs this search. The game only allows /who from a click or a key press, so it never runs by itself."])
    host.remind:SetPoint("TOPLEFT", host.options, "BOTTOMLEFT", 0, -4)
    host.pin = option(host, "pin", L["Pin to the Filter menu"],
        L["Puts this search at the top of the Search tab's Filter menu, where a click runs it."])
    host.pin:SetPoint("TOPLEFT", host.remind, "BOTTOMLEFT", 0, -2)
    host:SetScript("OnSizeChanged", layWidths)
end

-- ── the paint ───────────────────────────────────────────────────────────────────────────────

-- The line under the name: what it finds, and how many queries the last run took when it was split.
local function subLine(e)
    local s = NS.Saved.WhatText(e)
    if e.queries and e.queries > #e.terms then s = s .. " · " .. L["split into %d searches"]:format(e.queries) end
    return s
end

-- The options hang under the last part on show above them.
local function layOptions(host, above, y)
    host.options:ClearAllPoints()
    host.options:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, y)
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
    -- figures once two runs compare; before that, the one line that says why there are none
    local d = e.delta
    for i, s in ipairs(STATS) do
        local n = NS.Saved.DeltaCount(e, s[1])
        host.stats[i]:SetShown(d ~= nil)
        host.stats[i].value:SetText(i == 1 and n > 0 and "+" .. n or tostring(n))
    end
    host.note:SetShown(d == nil)
    host.note:SetText(d == nil and NS.Saved.DeltaLines(e).first or "")
    host.newKeys = d and d.new or {}
    local n = #host.newKeys
    for _, k in ipairs({ "newTitle", "newHint", "names" }) do host[k]:SetShown(n > 0) end
    if n > 0 then
        host.names:SetHeight(math.min(n, D.ROWS) * D.ROW_H)
        if host.list then host.list:Resize() end
    end
    if host.list then host.list:Refresh() end
    layOptions(host, n > 0 and host.names or d and host.stats[1] or host.note, -14)
end
