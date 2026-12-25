local _, NS = ...
-- modules/FilterBar.lua — NS.FilterBar, the filter bar the History and Insights tabs share (spec §7:
-- "the same filter bar; every figure follows it"). Two rows: Group by (History only), Date, the search
-- box, Save, Reset and Clear; then the six dimension menus (Source, Zone, Class, Level, Guild, Seen
-- by) and Export. It draws a view of modules/HistoryView.lua's and changes it only through the
-- tab's own `set`, so each tab keeps its own live and saved view.
--
-- A BAR SPEC is { tab, group = boolean, set = fn(field, value), options = fn() -> the last gather's
-- or tally's `options` (or nil), save, reset, clear, export = fn() }. FilterBar.Build makes the bar
-- into a pane (fields `pane.groupButton` when grouped, `dateButton`, `box`, `saveButton`,
-- `resetButton`, `clearButton`, `dims[dim]`, `exportButton`, `dimRow`) and answers its frame;
-- FilterBar.Paint writes the buttons' words and keeps the box in step with the view.
--
-- LOAD ORDER. Before modules/HistoryTab.lua and modules/InsightsTab.lua, which call it at call time;
-- it reads modules/HistoryView.lua at call time. No file-scope dependency.

NS.FilterBar = NS.FilterBar or {}
local FB = NS.FilterBar
local L = NS.L

FB.BAR_H = 22
FB.GAP = 4
-- The second row's menus, left to right.
FB.DIMS = { "source", "zone", "class", "level", "guild", "by" }
FB.DIM_LABEL = { source = L["Source"], zone = L["Zone"], class = L["Class"], level = L["Level"],
    guild = L["Guild"], by = L["Seen by"] }

local GAP = FB.GAP

--- A skinned bar button `width` wide with its label in `b.text`.
--- @return table
function FB.Button(parent, width, text, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, FB.BAR_H - 2)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    NS.Skin.Font(fs)
    fs:SetPoint("LEFT", b, "LEFT", 4, 0)
    fs:SetPoint("RIGHT", b, "RIGHT", -4, 0)
    fs:SetWordWrap(false)
    fs:SetText(text)
    b.text = fs
    b:SetScript("OnClick", onClick)
    NS.Skin.Button(b)
    return b
end

-- ── the menus ───────────────────────────────────────────────────────────────────────────────

local function radio(spec, field, options, isSel)
    local rows = { { label = L["Any"], radio = true, selected = isSel(nil),
        onClick = function() spec.set(field, nil) end } }
    for _, o in ipairs(options) do
        rows[#rows + 1] = { label = o.label, radio = true, selected = isSel(o.value),
            onClick = function() spec.set(field, o.value) end }
    end
    return rows
end

local function sameBand(a, b)
    if a == nil or b == nil then return a == b end
    return a[1] == b[1] and a[2] == b[2]
end

--- A dimension's menu rows (source, zone, class, level, guild, by), from what the store holds.
--- @param spec table a bar spec
--- @param dim string
--- @return table[]
function FB.DimRows(spec, dim)
    local HV = NS.HistoryView
    local v = HV.View(spec.tab)
    local options = HV.Options(spec.options(), dim)
    if dim == "level" then
        return radio(spec, "level", options, function(x) return sameBand(v.level, x) end)
    end
    if dim == "guild" then
        local rows = radio(spec, "guild", options, function(x) return not v.noGuild and v.guild == x end)
        table.insert(rows, 2, { label = L["No guild"], radio = true, selected = v.noGuild == true,
            onClick = function() spec.set("noGuild", true) end })
        return rows
    end
    return radio(spec, dim, options, function(x) return v[dim] == x end)
end

local function groupRows(spec)
    local HV = NS.HistoryView
    local rows, v = {}, HV.View(spec.tab)
    for _, g in ipairs(HV.GROUPS) do
        rows[#rows + 1] = { label = HV.GROUP_LABEL[g], radio = true, selected = v.groupBy == g,
            onClick = function() spec.set("groupBy", g) end }
    end
    return rows
end

local function dateRows(spec)
    local HV = NS.HistoryView
    local rows, v = {}, HV.View(spec.tab)
    for _, d in ipairs(HV.DATES) do
        rows[#rows + 1] = { label = HV.DATE_LABEL[d], radio = true, selected = v.date == d,
            onClick = function() spec.set("date", d) end }
    end
    return rows
end

-- ── construction ────────────────────────────────────────────────────────────────────────────

local function searchBox(pane, spec, row)
    local box = NS.MakeSearchBox(row, nil, { hint = L["Search names, guilds, zones..."], clear = true,
        onChange = function(text) if not pane.syncingBox then spec.set("search", text) end end })
    if not box then
        box = CreateFrame("EditBox", nil, row)
        box:SetAutoFocus(false)
        box:SetFontObject("GameFontHighlightSmall")
        box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        box:SetScript("OnEnterPressed", function(self) spec.set("search", self:GetText()) self:ClearFocus() end)
    end
    box:SetHeight(FB.BAR_H - 2)
    return box
end

local function buildTopRow(pane, spec, bar)
    local row = CreateFrame("Frame", nil, bar)
    row:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
    row:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
    row:SetHeight(FB.BAR_H)
    pane.clearButton = FB.Button(row, 46, L["Clear"], function() spec.clear() end)
    pane.clearButton:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    pane.resetButton = FB.Button(row, 46, L["Reset"], function() spec.reset() end)
    pane.resetButton:SetPoint("RIGHT", pane.clearButton, "LEFT", -GAP, 0)
    pane.saveButton = FB.Button(row, 46, L["Save"], function() spec.save() end)
    pane.saveButton:SetPoint("RIGHT", pane.resetButton, "LEFT", -GAP, 0)
    pane.dateButton = FB.Button(row, 104, "", function(b) NS.ContextMenu(b, dateRows(spec)) end)
    if spec.group then
        pane.groupButton = FB.Button(row, 104, "", function(b) NS.ContextMenu(b, groupRows(spec)) end)
        pane.groupButton:SetPoint("LEFT", row, "LEFT", 0, 0)
        pane.dateButton:SetPoint("LEFT", pane.groupButton, "RIGHT", GAP, 0)
    else
        pane.dateButton:SetPoint("LEFT", row, "LEFT", 0, 0)
    end
    local box = searchBox(pane, spec, row)
    box:SetPoint("LEFT", pane.dateButton, "RIGHT", GAP, 0)
    box:SetPoint("RIGHT", pane.saveButton, "LEFT", -GAP, 0)
    pane.box = box
    return row
end

local function buildDimRow(pane, spec, bar, above)
    local row = CreateFrame("Frame", nil, bar)
    row:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -2)
    row:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, -2)
    row:SetHeight(FB.BAR_H)
    pane.exportButton = FB.Button(row, 60, L["Export"], function() spec.export() end)
    pane.exportButton:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    pane.dims = {}
    for _, dim in ipairs(FB.DIMS) do
        pane.dims[dim] = FB.Button(row, 60, "", function(b) NS.ContextMenu(b, FB.DimRows(spec, dim)) end)
    end
    pane.dimRow = row
    return row
end

--- Build the bar across the top of `pane` and answer its frame (two rows tall).
--- @param pane table
--- @param spec table a bar spec
--- @return table
function FB.Build(pane, spec)
    local bar = CreateFrame("Frame", nil, pane)
    bar:SetPoint("TOPLEFT", pane, "TOPLEFT", 0, 0)
    bar:SetPoint("TOPRIGHT", pane, "TOPRIGHT", 0, 0)
    bar:SetHeight(FB.BAR_H * 2 + 2)
    local top = buildTopRow(pane, spec, bar)
    buildDimRow(pane, spec, bar, top)
    pane.bar = bar
    return bar
end

-- ── the paint ───────────────────────────────────────────────────────────────────────────────

-- Share the dimension row's width among its six menus, left of Export.
local function layDims(pane)
    local w = pane.dimRow:GetWidth()
    if pane.dimW == w then return end
    pane.dimW = w
    local room = math.max(0, (w or 0) - pane.exportButton:GetWidth() - GAP * #FB.DIMS)
    local each = math.floor(room / #FB.DIMS)
    local x = 0
    for _, dim in ipairs(FB.DIMS) do
        local b = pane.dims[dim]
        b:ClearAllPoints()
        b:SetPoint("LEFT", pane.dimRow, "LEFT", x, 0)
        b:SetWidth(each)
        x = x + each + GAP
    end
end

local function optionLabel(spec, dim, v)
    if dim == "level" then
        local band = v.level
        if not band then return L["Any"] end
        return band[1] == band[2] and tostring(band[1]) or (band[1] .. "-" .. band[2])
    end
    if dim == "guild" and v.noGuild then return L["No guild"] end
    local x = v[dim]
    if x == nil then return L["Any"] end
    local options = spec.options()
    local label = options and options[dim] and options[dim][x]
    return type(label) == "string" and label or tostring(x)
end

--- Write the bar's words from the tab's live view and keep the search box in step with it (never
--- while it has the focus).
--- @param pane table
--- @param spec table
function FB.Paint(pane, spec)
    local HV = NS.HistoryView
    local v = HV.View(spec.tab)
    if pane.groupButton then pane.groupButton.text:SetText(L["Group: %s"]:format(HV.GROUP_LABEL[v.groupBy])) end
    pane.dateButton.text:SetText(L["Date: %s"]:format(HV.DATE_LABEL[v.date]))
    for _, dim in ipairs(FB.DIMS) do
        pane.dims[dim].text:SetText(L["%s: %s"]:format(FB.DIM_LABEL[dim], optionLabel(spec, dim, v)))
    end
    layDims(pane)
    local box = pane.box
    if not (box.HasFocus and box:HasFocus()) and box:GetText() ~= v.search then
        pane.syncingBox = true
        box:SetText(v.search)
        pane.syncingBox = false
    end
end
