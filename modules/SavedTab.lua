local addonName, NS = ...
-- modules/SavedTab.lua — NS.SavedTab, the window's Saved tab (BW-SAVED, spec §4.3 and §8; approved in
-- inputs/mockups/guilds-saved.html). The left pane lists the saved searches (Name, Search, Last run,
-- Found with the new names since the last run, a Run button on each row) over **+ Save current search**.
-- The right pane is the selected search's detail: its name, its terms (and how many queries the last run
-- took, and its filters), what changed since the last run (new names, names not online now, level-ups),
-- the two options (*Remind me on login*, *Pin to the Search tab's dropdown*) and Run ›, Edit, Rename and
-- Delete. Edit and Rename open one small form in the detail (the name and the terms joined by " + ");
-- Delete asks first (BETTERWHO_SAVED_DELETE).
--
-- THE MODEL IS modules/Saved.lua's; this file draws it and sends nothing itself. Every Run is a click,
-- calling NS.Saved.Run straight from its OnClick (a /who needs a hardware event, P-WHO1); the run opens the
-- Search tab, where Continue is.
--
-- STATE (builder's call): session-only, the selected search and whether the form is open. The list's
-- order is the order made. **+ Save current search** saves the search in hand with the Search tab's
-- filters, selects it and opens the form on its name.
--
-- LOAD ORDER. After modules/MainWindow.lua, which it registers its body and detail into at FILE SCOPE,
-- and modules/Saved.lua (NS.Saved, read at call time). It appends nothing to the stand-down: it holds no
-- timer and no event.

NS.SavedTab = NS.SavedTab or {}
local SV = NS.SavedTab
local L = NS.L

local TAB = "saved"
SV.BAR_H, SV.HEADER_H, SV.ROW_H = 24, 20, 18
local GAP, PAD, BOX_H = 4, 8, 20

local COLUMNS = {
    { key = "name",    label = L["Name"], flex = 3 },
    { key = "search",  label = L["Search"], flex = 4 },
    { key = "last",    label = L["Last run"], width = 58 },
    { key = "found",   label = L["Found"], width = 58, justify = "RIGHT" },
    { key = "actions", label = "", width = 44 },
}

local state = { selected = nil, form = nil }   -- form: nil, "name" or "terms" (the box focused)

--- Back to stock: nothing selected, the form shut (the suites).
function SV.ResetState()
    state.selected, state.form = nil, nil
end

--- The selected search's id, or nil.
--- @return number|nil
function SV.Selected()
    if state.selected and not NS.Saved.Get(state.selected) then state.selected = nil end
    return state.selected
end

--- Select search `id` and show the tab's detail; `rename` opens the form on its name.
--- @param id number
--- @param rename boolean|nil
function SV.Select(id, rename)
    state.selected = id
    state.form = rename and "name" or nil
    if rename then NS.MainWindow.Open(TAB) else NS.MainWindow.SelectTab(TAB) end
end

--- Open the edit form on the selected search: `which` is "name" (Rename) or "terms" (Edit).
--- @param which string
function SV.OpenForm(which)
    if not SV.Selected() then return end
    state.form = which == "name" and "name" or "terms"
    NS.Window.Render()
end

--- Shut the edit form.
function SV.CloseForm()
    state.form = nil
    NS.Window.Render()
end

--- Save the form: the new name and terms (the filters kept). The form shuts when the terms took.
--- @param name string
--- @param terms string
--- @return boolean
function SV.SaveForm(name, terms)
    local e = NS.Saved.Get(SV.Selected())
    if not e then return false end
    NS.Saved.Rename(e.id, name)
    local ok = NS.Saved.Edit(e.id, terms, e.filters)
    if ok then SV.CloseForm() end
    return ok
end

--- Save the search in hand and open the form on its name. False when there is none.
--- @return boolean
function SV.SaveCurrent()
    local e = NS.Saved.SaveCurrent()
    if not e then return false end
    SV.Select(e.id, true)
    return true
end

--- The footer's line: "4 saved searches", "1 saved search", or empty with none.
--- @return string
function SV.FooterText()
    local n = NS.Saved.Count()
    if n == 0 then return "" end
    if n == 1 then return L["1 saved search"] end
    return L["%d saved searches"]:format(n)
end

StaticPopupDialogs.BETTERWHO_SAVED_DELETE = {
    text         = L["Delete the saved search %s?"],
    button1      = YES,
    button2      = NO,
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept     = function(_, id)
        NS.Saved.Delete(id)
        if state.selected == id then SV.ResetState() end
    end,
}

--- Ask before deleting the selected search.
function SV.AskDelete()
    local e = NS.Saved.Get(SV.Selected())
    if e then StaticPopup_Show("BETTERWHO_SAVED_DELETE", e.name, nil, e.id) end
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
    b:SetSize(width, height or SV.BAR_H - 2)
    b.text = text(b, "GameFontHighlightSmall")
    b.text:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.text:SetJustifyH("CENTER")
    b.text:SetText(label)
    b:SetScript("OnClick", onClick)
    NS.Skin.Button(b)
    return b
end

-- Loot History's flat toggle: the skin's Button with the skin's Checkbox inside it, the box taking no
-- mouse (the button paints the state it is handed).
local function toggle(parent, width, label, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, SV.ROW_H)
    b.box = CreateFrame("CheckButton", nil, b)
    b.box:SetSize(12, 12)
    b.box:SetPoint("LEFT", b, "LEFT", 6, 0)
    b.box:EnableMouse(false)
    NS.Skin.Checkbox(b.box)
    b.text = text(b, "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", b.box, "RIGHT", 5, 0)
    b.text:SetText(label)
    function b:SetChecked(on) self.box:SetChecked(on == true) end
    b:SetScript("OnClick", onClick)
    NS.Skin.Button(b)
    return b
end

local function editBox(parent)
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    box:SetAutoFocus(false)
    box:SetHeight(BOX_H)
    box:SetFontObject("GameFontHighlightSmall")
    box:SetTextInsets(4, 4, 0, 0)
    box:SetScript("OnEscapePressed", function() SV.CloseForm() end)
    NS.Skin.EditBox(box, { padInput = true })
    return box
end

local function barInset()
    local V = NS.Widgets.VIRTUAL_LIST
    return V and (V.BAR_W + V.BAR_GAP) or 0
end

local function buildHeader(parent, above)
    local head = CreateFrame("Frame", nil, parent)
    head:SetPoint("TOPLEFT", above, "TOPLEFT", 0, 0)
    head:SetPoint("TOPRIGHT", above, "TOPRIGHT", -barInset(), 0)
    head:SetHeight(SV.HEADER_H)
    head.cols = {}
    local texts, arrows = {}, {}
    for _, c in ipairs(COLUMNS) do
        local b = CreateFrame("Frame", nil, head)
        b:SetHeight(SV.HEADER_H)
        b.label = text(b, "GameFontNormalSmall")
        b.label:SetPoint("LEFT", b, "LEFT", 0, 0)
        b.label:SetPoint("RIGHT", b, "RIGHT", 0, 0)
        b.label:SetJustifyH(c.justify or "LEFT")
        b.label:SetText(c.label)
        b.arrow = b:CreateTexture(nil, "OVERLAY")
        b.arrow:SetSize(10, 10)
        b.arrow:Hide()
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
    head.layoutW, head.layout = w, NS.GuildsTab.ColumnLayout(COLUMNS, w)
    for key, b in pairs(head.cols) do
        local at = head.layout[key]
        b:ClearAllPoints()
        b:SetPoint("LEFT", head, "LEFT", at.x, 0)
        b:SetWidth(at.w)
    end
    return head.layout
end

-- ── the list ────────────────────────────────────────────────────────────────────────────────

local function selected(row) return row.item ~= nil and row.item.id == state.selected end

local function rowState(row)
    return { stripe = row.stripe == true, hover = row.hot == true and row.item ~= nil, selected = selected(row) }
end

local function createRow(row)
    row.cells = {}
    for _, c in ipairs(COLUMNS) do
        if c.key ~= "actions" then
            local fs = text(row, "GameFontHighlightSmall", c.key == "name" and "text.heading"
                or (c.key == "search" and "text.muted" or "text.body"))
            fs:SetJustifyH(c.justify or "LEFT")
            row.cells[c.key] = fs
        end
    end
    row.run = button(row, 40, L["Run"], function(self)
        local it = self:GetParent().item
        if it then NS.Saved.Run(it.id) end
    end, SV.ROW_H - 2)
    row:SetScript("OnClick", function(self) if self.item then SV.Select(self.item.id) end end)
    row:SetScript("OnEnter", function(self) self.hot = true NS.Skin.ListRow(self, rowState(self)) end)
    row:SetScript("OnLeave", function(self) self.hot = false NS.Skin.ListRow(self, rowState(self)) end)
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
    row.run:ClearAllPoints()
    row.run:SetPoint("LEFT", row, "LEFT", layout.actions.x, 0)
end

local function bindRow(pane)
    return function(row, index)
        local e = pane.items[index]
        row.item, row.stripe = e, index % 2 == 0
        layRow(row, pane.layout)
        local c = row.cells
        c.name:SetText(e and e.name or "")
        c.search:SetText(e and NS.Saved.SearchText(e) or "")
        c.last:SetText(e and NS.Saved.LastRunText(e) or "")
        c.found:SetText(e and NS.Saved.FoundText(e) or "")
        row.run:SetShown(e ~= nil)
        NS.Skin.ListRow(row, rowState(row))
    end
end

--- Build the tab's body into its pane (MainWindow's build, on the tab's first show).
--- @param pane table
function SV.Build(pane)
    pane.saveButton = button(pane, 170, L["+ Save current search"], function() SV.SaveCurrent() end)
    pane.saveButton:SetPoint("BOTTOMLEFT", pane, "BOTTOMLEFT", 0, 2)
    pane.header = buildHeader(pane, pane)
    local host = CreateFrame("Frame", nil, pane)
    host:SetPoint("TOPLEFT", pane.header, "BOTTOMLEFT", 0, -1)
    host:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", 0, SV.BAR_H + GAP)
    pane.listHost, pane.items = host, {}
    if type(NS.Widgets.VirtualList) == "function" then
        pane.list = NS.Widgets.VirtualList(host, {
            rowHeight = SV.ROW_H, owner = addonName,
            count = function() return #pane.items end,
            create = createRow, bind = bindRow(pane),
        })
    end
    local empty = text(host, "GameFontHighlight", "text.muted")
    empty:SetPoint("TOPLEFT", host, "TOPLEFT", 12, -24)
    empty:SetPoint("TOPRIGHT", host, "TOPRIGHT", -12, -24)
    empty:SetJustifyH("CENTER")
    empty:SetWordWrap(true)
    empty:SetText(L["No saved searches yet. Run a search on the Search tab, then press + Save current search."])
    pane.empty = empty
end

--- One paint of the tab (MainWindow's paint while Saved is the active tab).
--- @param pane table
function SV.Refresh(pane)
    pane.layout = layHeader(pane.header)
    pane.saveButton:SetEnabled(NS.WhoRunner.State().search ~= nil)
    local key = NS.Saved.Version() .. ":" .. math.floor(time() / 60) .. ":" .. tostring(state.selected)
    if pane.cacheKey ~= key then
        pane.cacheKey = key
        local items = {}
        for i, e in ipairs(NS.Saved.List()) do items[i] = e end
        pane.items = items
    end
    pane.empty:SetShown(#pane.items == 0)
    if pane.list then pane.list:Refresh() end
end

-- ── the detail ──────────────────────────────────────────────────────────────────────────────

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

local function line(host, anchor, token, y)
    local fs = text(host, "GameFontHighlightSmall", token)
    fs:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, y or -2)
    fs:SetPoint("RIGHT", host, "RIGHT", -PAD, 0)
    return fs
end

local function selectedEntry() return NS.Saved.Get(SV.Selected()) end

local function buildForm(host, anchor)
    local form = CreateFrame("Frame", nil, host)
    form:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -10)
    form:SetPoint("RIGHT", host, "RIGHT", -PAD, 0)
    form:SetHeight(2 * (BOX_H + GAP) + SV.ROW_H + GAP)
    local nameLabel = text(form, "GameFontHighlightSmall", "text.muted")
    nameLabel:SetPoint("TOPLEFT", form, "TOPLEFT", 0, -4)
    nameLabel:SetWidth(56)
    nameLabel:SetText(L["Name"])
    host.nameBox = editBox(form)
    host.nameBox:SetPoint("LEFT", nameLabel, "RIGHT", GAP, 0)
    host.nameBox:SetPoint("RIGHT", form, "RIGHT", 0, 0)
    local termsLabel = text(form, "GameFontHighlightSmall", "text.muted")
    termsLabel:SetPoint("TOPLEFT", nameLabel, "BOTTOMLEFT", 0, -(BOX_H + GAP - 12))
    termsLabel:SetWidth(56)
    termsLabel:SetText(L["Search"])
    host.termsBox = editBox(form)
    host.termsBox:SetPoint("LEFT", termsLabel, "RIGHT", GAP, 0)
    host.termsBox:SetPoint("RIGHT", form, "RIGHT", 0, 0)
    local function save() SV.SaveForm(host.nameBox:GetText(), host.termsBox:GetText()) end
    host.nameBox:SetScript("OnEnterPressed", save)
    host.termsBox:SetScript("OnEnterPressed", save)
    host.save = button(form, 70, L["Save"], save, SV.ROW_H)
    host.save:SetPoint("BOTTOMLEFT", form, "BOTTOMLEFT", 0, 0)
    host.cancel = button(form, 70, L["Cancel"], function() SV.CloseForm() end, SV.ROW_H)
    host.cancel:SetPoint("LEFT", host.save, "RIGHT", GAP, 0)
    host.formHint = text(form, "GameFontHighlightSmall", "text.muted")
    host.formHint:SetPoint("LEFT", host.cancel, "RIGHT", GAP * 2, 0)
    host.formHint:SetPoint("RIGHT", form, "RIGHT", 0, 0)
    host.formHint:SetText(L["Join several /who searches with +"])
    host.form = form
end

--- Build the detail view into the right pane's host (MainWindow's detail build).
--- @param host table
function SV.BuildDetail(host)
    host.title = text(host, "GameFontNormalLarge", "text.heading")
    host.title:SetPoint("TOPLEFT", host, "TOPLEFT", PAD, -PAD)
    host.title:SetPoint("RIGHT", host, "RIGHT", -PAD, 0)
    host.sub = line(host, host.title, "text.muted", -4)
    local since = sectionTitle(host, L["Since last run"], host.sub, -10)
    host.newLine = line(host, since, "text.accent", -6)
    host.goneLine = line(host, host.newLine, "text.muted")
    host.upsLine = line(host, host.goneLine, "text.muted")
    local opts = sectionTitle(host, L["Options"], host.upsLine, -10)
    host.remind = toggle(host, 300, L["Remind me on login (a chat line with a link that runs it)"], function()
        local e = selectedEntry()
        if e then NS.Saved.SetOption(e.id, "remind", not e.remind) end
    end)
    host.remind:SetPoint("TOPLEFT", opts, "BOTTOMLEFT", 0, -6)
    host.pin = toggle(host, 300, L["Pin to the Search tab's Filter menu"], function()
        local e = selectedEntry()
        if e then NS.Saved.SetOption(e.id, "pin", not e.pin) end
    end)
    host.pin:SetPoint("TOPLEFT", host.remind, "BOTTOMLEFT", 0, -2)
    host.run = button(host, 70, L["Run ›"], function()
        local e = selectedEntry()
        if e then NS.Saved.Run(e.id) end
    end, SV.ROW_H)
    host.run:SetPoint("TOPLEFT", host.pin, "BOTTOMLEFT", 0, -10)
    host.edit = button(host, 60, L["Edit"], function() SV.OpenForm("terms") end, SV.ROW_H)
    host.edit:SetPoint("LEFT", host.run, "RIGHT", GAP, 0)
    host.rename = button(host, 70, L["Rename"], function() SV.OpenForm("name") end, SV.ROW_H)
    host.rename:SetPoint("LEFT", host.edit, "RIGHT", GAP, 0)
    host.delete = button(host, 60, L["Delete"], function() SV.AskDelete() end, SV.ROW_H)
    host.delete:SetPoint("LEFT", host.rename, "RIGHT", GAP, 0)
    buildForm(host, host.run)
    host.note = text(host, "GameFontHighlightSmall", "text.muted")
    host.note:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", PAD, 4)
    host.note:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -PAD, 4)
    host.note:SetWordWrap(true)
    host.note:SetText(L["Running always takes a click: the game only allows /who from a click or a key press."])
    host.placeholder = text(host, "GameFontHighlight", "text.muted")
    host.placeholder:SetPoint("LEFT", host, "LEFT", 12, 0)
    host.placeholder:SetPoint("RIGHT", host, "RIGHT", -12, 0)
    host.placeholder:SetJustifyH("CENTER")
    host.placeholder:SetWordWrap(true)
    host.placeholder:SetText(L["Pick a saved search to see what changed since its last run."])
end

local FILTER_ORDER = { "level", "class", "race", "zone", "guild", "noGuild" }

--- The saved filters in words: "Lvl 55-60, Priest, Orgrimmar", or nil with none.
--- @param f table|nil
--- @return string|nil
function SV.FiltersText(f)
    if type(f) ~= "table" then return nil end
    local parts = {}
    for _, k in ipairs(FILTER_ORDER) do
        local v = f[k]
        if k == "level" and type(v) == "table" then
            parts[#parts + 1] = v[1] == v[2] and L["Lvl %d"]:format(v[1]) or L["Lvl %d-%d"]:format(v[1], v[2])
        elseif k == "class" and v then
            parts[#parts + 1] = NS.Compat.ClassName(v) or v
        elseif k == "noGuild" and v then
            parts[#parts + 1] = L["No guild"]
        elseif v and k ~= "level" then
            parts[#parts + 1] = tostring(v)
        end
    end
    if #parts == 0 then return nil end
    return table.concat(parts, ", ")
end

local function subLine(e)
    local parts = { NS.Saved.SearchText(e) }
    if e.queries and e.queries > #e.terms then parts[#parts + 1] = L["split into %d searches"]:format(e.queries) end
    local f = SV.FiltersText(e.filters)
    if f then parts[#parts + 1] = L["filtered: %s"]:format(f) end
    return table.concat(parts, " · ")
end

local DETAIL_PARTS = { "title", "sub", "newLine", "goneLine", "upsLine", "remind", "pin", "run", "edit", "rename",
    "delete", "note" }

local function paintDetail(host, e)
    host.title:SetText(e.name)
    host.sub:SetText(subLine(e))
    local lines = NS.Saved.DeltaLines(e)
    host.newLine:SetText(lines.first or lines.new or "")
    host.goneLine:SetText(lines.first and "" or (lines.gone or ""))
    host.upsLine:SetText(lines.first and "" or (lines.ups or ""))
    host.remind:SetChecked(e.remind)
    host.pin:SetChecked(e.pin)
end

local function paintForm(host, e)
    local open = e ~= nil and state.form ~= nil
    if open and host.formFor ~= (e.id .. ":" .. state.form) then
        host.formFor = e.id .. ":" .. state.form
        host.nameBox:SetText(e.name)
        host.termsBox:SetText(table.concat(e.terms, NS.Saved.SEP))
        local box = state.form == "name" and host.nameBox or host.termsBox
        if box.SetFocus then box:SetFocus() end
    elseif not open then
        host.formFor = nil
    end
    host.form:SetShown(open)
end

--- One paint of the detail view (MainWindow's paint while the tab's detail is on show).
--- @param host table
function SV.RefreshDetail(host)
    local e = selectedEntry()
    for _, k in ipairs(DETAIL_PARTS) do host[k]:SetShown(e ~= nil) end
    host.placeholder:SetShown(e == nil)
    if e then paintDetail(host, e) end
    paintForm(host, e)
end

--- The drawn tab, for the suites: { pane, items, list, rows (the bound rows on screen), detail }, or nil
--- before the tab is built.
--- @return table|nil
function SV.Drawn()
    local f = NS.Window.Frame()
    local pane = f and f.panes and f.panes[TAB]
    if not (pane and pane.header) then return nil end
    if NS.Window.IsShown() then NS.Window.Render() end
    local rows = {}
    for _, row in ipairs(pane.list and pane.list.rows or {}) do
        if row:IsShown() and row.item then rows[#rows + 1] = row end
    end
    return { pane = pane, items = pane.items, list = pane.list, rows = rows, detail = f.details and f.details[TAB] }
end

--- Register the tab's body and detail with the window (at load; the suites put it back with this after
--- borrowing the tab).
function SV.Register()
    NS.MainWindow.RegisterTab(TAB, {
        build = SV.Build,
        refresh = SV.Refresh,
        footer = function() return SV.FooterText() end,
        detail = { build = SV.BuildDetail, refresh = SV.RefreshDetail },
    })
end
SV.Register()
