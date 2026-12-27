local _, NS = ...
-- modules/FilterBar.lua — NS.FilterBar, the filter bar the History and Insights tabs share (spec §7:
-- "the same filter bar; every figure follows it"). Two rows: Group by (History only), Date, the search
-- box, Save, Reset, Clear and Export; then the nine dimension menus (Source, Zone, Class, Level, Guild,
-- Seen by, Seen, Info, Rating). It draws a view of modules/HistoryView.lua's and changes it only through the tab's own
-- `set`, so each tab keeps its own live and saved view.
--
-- A FILTER IN FORCE (a dimension, or a period) shows: its button is outlined and lettered in the skin's
-- accent, and a class or a character of the player's own reads in its class color (FB.Tint). The
-- class colors come from NS.Compat.ClassColor; a character's class from NS.Store.CharClass, nil until
-- it has logged in once. The Class and Seen by menus color their rows the same way, and the Guild and
-- Zone menus open by letter once they are long (NS.LetterMenu).
--
-- A BAR SPEC is { tab, group = boolean, set = fn(field, value), options = fn() -> the last gather's
-- or tally's `options` (or nil), save, reset, clear, export = fn(), exportTip }. FilterBar.Build makes the bar
-- into a pane (fields `pane.groupButton` when grouped, `dateButton`, `box`, `saveButton`,
-- `resetButton`, `clearButton`, `dims[dim]`, `exportButton`, `dimRow`) and answers its frame;
-- FilterBar.Paint writes the buttons' words and keeps the box in step with the view.
--
-- LOAD ORDER. Before modules/HistoryTab.lua and modules/InsightsTab.lua, which call it at call time;
-- it reads modules/HistoryView.lua, modules/LetterMenu.lua and core/UI.lua at call time. No file-scope dependency.

NS.FilterBar = NS.FilterBar or {}
local FB = NS.FilterBar
local L = NS.L

FB.BAR_H = 22
FB.GAP = 4
-- The second row's menus, left to right.
FB.DIMS = { "source", "zone", "class", "level", "guild", "by", "seen", "info", "rating" }
FB.DIM_LABEL = { source = L["Source"], zone = L["Zone"], class = L["Class"], level = L["Level"],
    guild = L["Guild"], by = L["Seen by"], seen = L["Seen"], info = L["Info"], rating = L["Rating"] }

local DIM_TIP = {
    source = L["Only sightings from one source. The outline means this filter is on."],
    zone   = L["Only sightings in one zone. The outline means this filter is on."],
    class  = L["Only players of one class. The outline means this filter is on."],
    level  = L["Only players in one level range. The outline means this filter is on."],
    guild  = L["Only one guild, or players without one. The outline means this filter is on."],
    by     = L["Only what one of your characters saw. The outline means this filter is on."],
    seen   = L["Only players you have seen this many times in all. The outline means this filter is on."],
    info   = L["Only players you have inspected, or only the others. The outline means this filter is on."],
    rating = L["Only players you gave this many stars or more, or the ones you have not rated. The outline means this filter is on."],
}
local MENU_W = 124   -- the Group and Date buttons
-- The look of a filter in force: the plain button with its edge and words in the accent.
local ON_LOOK = { tokens = { border = "text.accent", text = "text.accent" } }

local GAP = FB.GAP

-- A bar button; `tip` its tooltip. The tooltip's title is `tipTitle` (the menus: the button's own words,
-- which a narrow window cuts).
local function button(parent, width, text, onClick, tip, tipTitle)
    return NS.UI.Button(parent, width, text, onClick,
        { height = FB.BAR_H - 2, tip = tip, tipTitle = tipTitle, tipPlace = "chrome" })
end

local function ownWords(b) return b.text:GetText() end

--- `text` wrapped in a color, for one part of a line.
--- @param text string
--- @param r number|nil nil leaves the text as it is
--- @return string
function FB.Tint(text, r, g, b)
    if not r then return text end
    local function hex(x) return math.floor(math.max(0, math.min(1, x)) * 255 + 0.5) end
    return ("|cff%02x%02x%02x%s|r"):format(hex(r), hex(g), hex(b), text)
end

--- The class behind a Class or Seen by value: the token itself, or the character's class (nil when not
--- known, and for every other dimension).
--- @param dim string
--- @param value any
--- @return string|nil
function FB.ClassOf(dim, value)
    if dim == "class" then return value end
    if dim == "by" then return NS.Store.CharClass(value) end
    return nil
end

-- ── what a choice does ──────────────────────────────────────────────────────────────────────

--- A menu row's tooltip that names the row's own label in place of the %s in `words`. The menu calls it at the hover,
--- so a menu of every guild makes no text for each.
--- @param words string
--- @return function
function FB.LabelTip(words)
    return function(row, opt) NS.Tip.Show(row, words:format(opt.label)) end
end

FB.NO_GUILD_TIP = L["Show only players without a guild."]
local ANY_TIP = L["Take this filter off."]
local LABEL_TIP = {
    class = FB.LabelTip(L["Show only %s players."]), race = FB.LabelTip(L["Show only %s players."]),
    level = FB.LabelTip(L["Show only players of level %s."]), zone = FB.LabelTip(L["Show only players seen in %s."]),
    guild = FB.LabelTip(L["Show only members of %s."]), by = FB.LabelTip(L["Show only players %s saw."]),
}
local VALUE_TIP = {
    source = { who = L["Show only players found by a /who search."], nameplate = L["Show only players whose nameplate you saw."],
        target = L["Show only players you had as your target."], mouseover = L["Show only players you pointed at."],
        group = L["Show only players who were in your group."], inspect = L["Show only players seen when you inspected them."] },
    info = { yes = L["Show only players you have inspected."], no = L["Show only players you have not inspected."] },
    seen = { once = L["Show only players you have seen one time."], new = L["Show only players you had not seen before."] },
    rating = { [5] = L["Show only players you gave 5 stars."], [1] = L["Show only players you have rated."],
        none = L["Show only players you have not rated."] },
}
local COUNT_TIP = { seen = L["Show only players you have seen %d times or more."],
    rating = L["Show only players you gave %d stars or more."] }

-- What picking `value` of the filter `dim` does, as its menu row's tooltip.
local function choiceTip(dim, value)
    local fixed = VALUE_TIP[dim]
    return fixed and fixed[value] or COUNT_TIP[dim] and COUNT_TIP[dim]:format(value) or LABEL_TIP[dim]
end

local GROUP_TIP = { none = L["List the people with no headings."], guild = L["Put people of the same guild under one heading."],
    zone = L["Put people seen in the same zone under one heading."], class = L["Put people of the same class under one heading."],
    day = L["Put people last seen on the same day under one heading."],
    source = L["Put people you saw in the same way under one heading."] }
local DATE_TIP = { all = L["Show what you saw at any time."], today = L["Show only what you saw today."],
    ["7d"] = L["Show only what you saw in the last 7 days."], ["30d"] = L["Show only what you saw in the last 30 days."] }

--- What grouping a list by `g` does, in both tabs' Group menus.
--- @param g string
--- @return string
function FB.GroupTip(g) return GROUP_TIP[g] end

-- ── the menus ───────────────────────────────────────────────────────────────────────────────

-- The dimensions whose menu opens by letter once it is long.
local BY_LETTER = { guild = true, zone = true }

--- A dimension's radio rows: Any, then `options`, each setting `field` through `spec.set`. The Search
--- tab's Filter menu draws its own with it.
--- @param spec table { set = fn(field, value) }
--- @param field string
--- @param options table[] { value, label } each
--- @param isSel function isSel(value) -> boolean, nil for Any
--- @return table[]
function FB.Radio(spec, field, options, isSel)
    local function row(o)
        local r, g, b = NS.Compat.ClassColor(FB.ClassOf(field, o.value))
        return { label = o.label, radio = true, selected = isSel(o.value), color = r and { r, g, b } or nil,
            tooltip = choiceTip(field, o.value), onClick = function() spec.set(field, o.value) end }
    end
    local rows = { { label = L["Any"], radio = true, selected = isSel(nil), tooltip = ANY_TIP,
        onClick = function() spec.set(field, nil) end } }
    if BY_LETTER[field] then
        for _, r in ipairs(NS.LetterMenu.Rows(options, row)) do rows[#rows + 1] = r end
    else
        for _, o in ipairs(options) do rows[#rows + 1] = row(o) end
    end
    return rows
end

local function sameBand(a, b)
    if a == nil or b == nil then return a == b end
    return a[1] == b[1] and a[2] == b[2]
end

--- A dimension's menu rows (source, zone, class, level, guild, by, seen, info, rating), from what the store holds.
--- @param spec table a bar spec
--- @param dim string
--- @return table[]
function FB.DimRows(spec, dim)
    local HV = NS.HistoryView
    local v = HV.View(spec.tab)
    local options = HV.Options(spec.options(), dim)
    if dim == "level" then
        return FB.Radio(spec, "level", options, function(x) return sameBand(v.level, x) end)
    end
    if dim == "guild" then
        local rows = FB.Radio(spec, "guild", options, function(x) return not v.noGuild and v.guild == x end)
        table.insert(rows, 2, { label = L["No guild"], radio = true, selected = v.noGuild == true,
            tooltip = FB.NO_GUILD_TIP, onClick = function() spec.set("noGuild", true) end })
        return rows
    end
    return FB.Radio(spec, dim, options, function(x) return v[dim] == x end)
end

local function groupRows(spec)
    local HV = NS.HistoryView
    local rows, v = {}, HV.View(spec.tab)
    for _, g in ipairs(HV.GROUPS) do
        rows[#rows + 1] = { label = HV.GROUP_LABEL[g], radio = true, selected = v.groupBy == g,
            tooltip = FB.GroupTip(g), onClick = function() spec.set("groupBy", g) end }
    end
    return rows
end

local function dateRows(spec)
    local HV = NS.HistoryView
    local rows, v = {}, HV.View(spec.tab)
    for _, d in ipairs(HV.DATES) do
        rows[#rows + 1] = { label = HV.DATE_LABEL[d], radio = true, selected = v.date == d,
            tooltip = DATE_TIP[d], onClick = function() spec.set("date", d) end }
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
    NS.Tip.Attach(box, L["Only sightings whose player, guild, zone or sub-zone holds this text."], nil, "chrome")
    box:SetHeight(FB.BAR_H - 2)
    return box
end

local function buildTopRow(pane, spec, bar)
    local row = CreateFrame("Frame", nil, bar)
    row:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
    row:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
    row:SetHeight(FB.BAR_H)
    pane.exportButton = button(row, 60, L["Export"], function() spec.export() end,
        spec.exportTip or L["Copy the rows as CSV or TSV."])
    pane.exportButton:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    pane.clearButton = button(row, 50, L["Clear"], function() spec.clear() end,
        L["Go back to your saved view, or to every sighting when none is saved."])
    pane.clearButton:SetPoint("RIGHT", pane.exportButton, "LEFT", -GAP, 0)
    pane.resetButton = button(row, 50, L["Reset"], function() spec.reset() end,
        L["Forget the saved view and show every sighting."])
    pane.resetButton:SetPoint("RIGHT", pane.clearButton, "LEFT", -GAP, 0)
    pane.saveButton = button(row, 50, L["Save"], function() spec.save() end,
        L["Make this view the one the tab opens with."])
    pane.saveButton:SetPoint("RIGHT", pane.resetButton, "LEFT", -GAP, 0)
    pane.dateButton = button(row, MENU_W, "", function(b) NS.ContextMenu(b, dateRows(spec)) end,
        L["Only sightings from this period. The outline means this filter is on."], ownWords)
    if spec.group then
        pane.groupButton = button(row, MENU_W, "", function(b) NS.ContextMenu(b, groupRows(spec)) end,
            L["Group the players by guild, zone, day or source."], ownWords)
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
    pane.dims = {}
    for _, dim in ipairs(FB.DIMS) do
        pane.dims[dim] = button(row, 60, "", function(b) NS.ContextMenu(b, FB.DimRows(spec, dim)) end,
            DIM_TIP[dim], ownWords)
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

-- Share the dimension row's width among its menus.
local function layDims(pane)
    local w = pane.dimRow:GetWidth()
    if pane.dimW == w then return end
    pane.dimW = w
    local room = math.max(0, (w or 0) - GAP * (#FB.DIMS - 1))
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
    local fixed = NS.HistoryView.FixedLabel(dim, x)
    if fixed then return fixed end
    local options = spec.options()
    local label = options and options[dim] and options[dim][x]
    return FB.Tint(type(label) == "string" and label or tostring(x), NS.Compat.ClassColor(FB.ClassOf(dim, x)))
end

-- Outline a menu's button while its filter is in force (the skin replays the look on a switch).
local function paintInForce(b, on)
    if (b.inForce == true) == on then return end
    b.inForce = on
    NS.Skin.Button(b, on and ON_LOOK or nil)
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
    paintInForce(pane.dateButton, v.date ~= "all")
    for _, dim in ipairs(FB.DIMS) do
        pane.dims[dim].text:SetText(L["%s: %s"]:format(FB.DIM_LABEL[dim], optionLabel(spec, dim, v)))
        paintInForce(pane.dims[dim], v[dim] ~= nil or dim == "guild" and v.noGuild == true)
    end
    layDims(pane)
    local box = pane.box
    if not (box.HasFocus and box:HasFocus()) and box:GetText() ~= v.search then
        pane.syncingBox = true
        box:SetText(v.search)
        pane.syncingBox = false
    end
end
