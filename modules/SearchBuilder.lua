local addonName, NS = ...
-- modules/SearchBuilder.lua — NS.SearchBuilder, the *Build a search* window: a form for the /who syntax,
-- opened over the Better Who window by the Search tab's Build… and Save and a saved search's Edit.
--
-- `Open({ spec, name, savedId, saving, filters })`: `spec` is what the fields start from, a spec
-- (NS.WhoQuery's), /who text or a list of texts, and the Search tab's box when it is left out. `savedId`
-- edits that saved search, its name included; `saving` opens it asking for a name, `name` that name's
-- first text, and `filters` the Search tab's filters a new saved search keeps.
--
-- ONE TERM, ONE FORM. A field per filter /who takes (Name, Guild, Class, Race, Zone, Level from and to,
-- Other words), and under them the text the form sends, rewritten on every key (NS.WhoQuery.Format).
-- THE WORDS THAT FILL THEMSELVES IN (NS.SearchWords: `$myguild$`, `$mylevel-3$`) stand in the fields as they are
-- written, and *My class* and *My race* head their menus; what is kept has the words. The line under the form shows
-- the values a press would send, or why it cannot: Search is then off, and so is Save for a word that is not known.
-- SEVERAL TERMS joined by " + " (a saved search run in turn) have no one form: they are edited as text,
-- in one box, so none is lost.
--
-- THE SEARCH IS A CLICK. Search and Enter call NS.WhoRunner.Start straight from their handler (a /who
-- needs a hardware event, P-WHO1), and only then close the window: WoW Forever refuses a send made after
-- the pressed button is hidden. An edited saved search still in its saved terms runs as that search
-- (NS.Saved.Run), so its last run is stamped.
--
-- SAVE asks for the name in this same window: the first press shows *Save as* (filled with the search in
-- words), the next one keeps it. While the name is asked for, Save is the primary button and Enter
-- presses it. An edit that leaves the search as it was keeps the term's own text, so a new name alone
-- does not forget the last run (modules/Saved.lua's EDIT).
--
-- THE SUGGESTIONS (Guild and Zone, LibKa0s's Autocomplete) are what the store knows: every person's guild
-- and last zone, the most common first, counted when the window opens, a step a frame. Only one marked
-- with the arrow keys is taken: Tab and Enter with none marked keep what was typed, since part of a name
-- is a search of its own.
--
-- ONE WORLD. The searches it edits belong to the store's root it was opened on. Test mode and a
-- simulation bring another, where the same id names another search, so it closes as either comes or goes,
-- and a press that still reaches it then keeps and sends nothing. It closes too when the saved search it
-- edits is deleted (NS.Saved.Delete calls SavedDeleted: the question can be answered over it).
--
-- THE LAYER (frame-layering-§1, §4, C.LAYERS): a child of the Better Who window in the modal tier,
-- toplevel and clamped, over a shade that takes the clicks meant for the body; the tabs and the title bar
-- stay live. A question already on screen is raised over it as it opens. A companion window
-- (standalone-windows): its title bar has the close alone, in the shared strip. It closes with
-- the window, on a fold, a tab pick (modules/MainWindow.lua) and the stand-down. ESCAPE closes it alone:
-- the client hides every name in UISpecialFrames at once, so while it is open its name stands in the
-- Better Who window's place there, and the window's is put back as it closes.
--
-- LOAD ORDER. After core/BetterWho.lua (NS.STAND_DOWN), which it appends a step to at FILE SCOPE, and
-- core/Bus.lua (NS.MSG, NS.NewBusTarget), its bus target's maker; everything else is reached at call time.

NS.SearchBuilder = NS.SearchBuilder or {}
local B = NS.SearchBuilder
local L, C = NS.L, NS.Constants
local M, WIN = C.BUILDER, C.WINDOW

local PAD, GAP, ROW_H, LABEL_W, LEVEL_W = 14, 8, 22, 84, 84
B.MY_LEVEL = 5      -- *My level*: this many levels either side of the player's
B.SUGGESTIONS = 8   -- names one suggestion list shows
B.WORDS_TIP = L["Words that fill themselves in: $myguild$, $myzone$, $mylevel$, $myclass$, $myrace$, $mylevel-3$, $mylevel+3$."]

local frame         -- built on the first Open
local state = {}    -- root (the saved searches' table it was opened on), savedId, entryTerms, original (the one term as it was), multi, naming, class, race, name, filters
local known         -- { guild = { [name] = people }, zone = {...} }, counted since the window opened
local walker, timer -- the count under way

local trim = NS.Shared.Trim

-- ── what the store knows ────────────────────────────────────────────────────────────────────

local function countPerson(_, p)
    local g, z = p.guild, p.lastZone
    if g and g ~= "" then known.guild[g] = (known.guild[g] or 0) + 1 end
    if z and z ~= "" then known.zone[z] = (known.zone[z] or 0) + 1 end
end

local function countStep()
    timer = nil
    if not walker then return end
    if walker.Step(NS.Store.CHUNK_MS, countPerson) then
        walker = nil
    else
        timer = NS.addon:ScheduleTimer(countStep, 0)
    end
end

local function stopCount()
    if timer then NS.addon:CancelTimer(timer) end
    walker, timer = nil, nil
end

local function startCount()
    stopCount()
    known = { guild = {}, zone = {} }
    walker = NS.Store.PeopleWalker()
    countStep()
end

--- The names of `kind` ("guild" or "zone") the store knows that hold `text`: those starting with it
--- first, then the most common, then by name. Nothing for the whole name itself.
--- @param kind string
--- @param text string
--- @return string[]
function B.Suggest(kind, text)
    local want, out, at = trim(text):lower(), {}, {}
    if want == "" or not known then return out end
    for name in pairs(known[kind]) do
        local pos = name:lower():find(want, 1, true)
        if pos and name:lower() ~= want then
            out[#out + 1], at[name] = name, pos == 1 and 0 or 1
        end
    end
    local n = known[kind]
    table.sort(out, function(a, b)
        if at[a] ~= at[b] then return at[a] < at[b] end
        if n[a] ~= n[b] then return n[a] > n[b] end
        return a < b
    end)
    for i = #out, B.SUGGESTIONS + 1, -1 do out[i] = nil end
    return out
end

-- ── the fields as a search ──────────────────────────────────────────────────────────────────

local function field(key)
    local v = trim(frame.boxes[key]:GetText())
    return v ~= "" and v or nil
end

-- A level field as a spec holds it: a number from 1 up, or a word that fills itself in; nil for anything else.
local function level(key)
    local text = field(key)
    local v = text and text:match("^%d%d?%d?$") and tonumber(text)
    if v then return v > 0 and v or nil end
    return NS.SearchWords.LevelOffset(text) and text or nil
end

-- The first level field that holds what is no level.
local function notALevel()
    for _, key in ipairs({ "minLevel", "maxLevel" }) do
        local text = field(key)
        if text and not level(key) then return text end
    end
    return nil
end

--- The spec the form reads as now (NS.WhoQuery's shape), the levels put in order.
--- @return table
function B.Spec()
    local lo, hi = level("minLevel"), level("maxLevel")
    if type(lo) == "number" and type(hi) == "number" and lo > hi then lo, hi = hi, lo end
    return { name = field("name"), guild = field("guild"), class = state.class, race = state.race,
        zone = field("zone"), minLevel = lo, maxLevel = hi, free = field("free") }
end

local function canonical(text) return NS.WhoQuery.Format(NS.WhoQuery.Parse(text)) end

--- The /who terms the window holds now, none for an empty form.
--- @return string[]
function B.Terms()
    if state.multi then return NS.Saved.Terms(frame.boxes.terms:GetText()) end
    local text = NS.WhoQuery.Format(B.Spec())
    if text == "" then return {} end
    if state.original and canonical(state.original) == text then return { state.original } end
    return { text }
end

--- The text the window sends, its terms joined by " + ".
--- @return string
function B.Text()
    local out = B.Terms()
    for i, t in ipairs(out) do out[i] = canonical(t) end
    return table.concat(out, NS.Saved.SEP)
end

local function specsOf(terms)
    local out = {}
    for i, t in ipairs(terms) do out[i] = NS.WhoQuery.Parse(t) end
    return out
end

-- What a press of Search would send, in the text's form; why it cannot, else nil; and whether it never could.
local function asSent()
    local odd = not state.multi and notALevel()
    if odd then return "", L["%s is not a level."]:format(odd), true end
    local specs, why, unknown = NS.SearchWords.Fill(specsOf(B.Terms()))
    for i, spec in ipairs(specs) do specs[i] = NS.WhoQuery.Format(spec) end
    return table.concat(specs, NS.Saved.SEP), why, unknown
end

-- ── the paint ───────────────────────────────────────────────────────────────────────────────

local FORM_ROWS = { "name", "guild", "class", "race", "zone", "level", "free" }

-- `text` in the color r, g, b, as markup: a button's own label color is the skin's to repaint.
local function colored(text, r, g, b)
    if not r then return text end
    return ("|cff%02x%02x%02x%s|r"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5, text)
end

local function classToken(name)
    for _, token in ipairs(NS.Compat.Classes()) do
        if (NS.Compat.ClassName(token) or ""):lower() == name:lower() then return token end
    end
    return nil
end

-- What the menu row for the player's own class or race says, and the word it picks.
local MINE = {
    class = { word = "$myclass$", plain = L["My class"], named = L["My class (%s)"] },
    race = { word = "$myrace$", plain = L["My race"], named = L["My race (%s)"] },
}

local function mineLabel(key)
    local v = NS.SearchWords.Value(key)
    return v and MINE[key].named:format(v) or MINE[key].plain
end

local function isMine(key) return state[key] ~= nil and state[key]:lower() == MINE[key].word end

local function pickedLabel(key)
    if isMine(key) then return mineLabel(key) end
    return state[key]
end

local function paintPickers()
    local r, g, b = NS.SkinColor("text.muted")
    local class, race = pickedLabel("class"), pickedLabel("race")
    frame.classButton.text:SetText(class and colored(class, NS.Compat.ClassColor(classToken(class)))
        or colored(L["Any class"], r, g, b))
    frame.raceButton.text:SetText(race or colored(L["Any race"], r, g, b))
end

-- The rows on show, top to bottom, and the window's height with them.
local function layRows()
    local y = PAD
    local function lay(row, on)
        row:SetShown(on)
        if not on then return end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", frame.body, "TOPLEFT", PAD, -y)
        row:SetPoint("TOPRIGHT", frame.body, "TOPRIGHT", -PAD, -y)
        y = y + row.bwHeight + GAP
    end
    for _, key in ipairs(FORM_ROWS) do lay(frame.rows[key], not state.multi) end
    lay(frame.rows.terms, state.multi == true)
    lay(frame.rows.sends, true)
    lay(frame.rows.saveAs, state.naming == true)
    lay(frame.rows.buttons, true)
    frame:SetHeight(frame.barHeight + 2 + y - GAP + PAD)
end

-- What follows every key: the text it sends, and whether there is anything to search for or save.
local function paintText()
    if not frame.searchButton then return end   -- still being built
    local text, why, never = asSent()
    frame.whyNot, frame.neverRuns = why, never
    local ready = text ~= "" and not why
    frame.sends:SetText(why or ready and text or L["Fill in at least one field."])
    NS.Skin.Text(frame.sends, ready and "text.heading" or "text.muted")
    frame.searchButton:SetEnabled(ready)
    frame.saveButton:SetEnabled(text ~= "" and not never)
end

local function paint()
    -- the bare name, then the view (standalone-windows, *Title text*)
    frame.title:SetText(C.BRAND_SHORT .. " · " .. (state.savedId and L["Edit a saved search"] or L["Build a search"]))
    frame.saveButton.text:SetText(state.naming and L["Save"] or L["Save…"])
    NS.UI.SetPrimary(frame.saveButton, state.naming == true)
    NS.UI.SetPrimary(frame.searchButton, not state.naming)
    paintPickers()
    layRows()
    paintText()
end

-- ── the acts ────────────────────────────────────────────────────────────────────────────────

local function focus(key)
    local box = frame.boxes[key]
    if box.SetFocus then box:SetFocus() end
    if box.HighlightText then box:HighlightText() end
end

-- Whether the saved searches it was opened on, or the one it edits, are gone from under it (see ONE WORLD);
-- closes it when so.
local function orphaned()
    if state.root == NS.Store.SavedSearches() and not (state.savedId and not NS.Saved.Get(state.savedId)) then
        return false
    end
    B.Close()
    return true
end

--- Search for what the window holds and close it. MUST run from a hardware-event path (see THE SEARCH IS
--- A CLICK). False, the window kept, for an empty form, a word with nothing to fill in or a search the client refuses; false, closed, once
--- its searches are gone (see ONE WORLD).
--- @return boolean
function B.Search()
    if orphaned() then return false end
    local terms = B.Terms()
    if #terms == 0 or select(2, asSent()) then return false end
    local sent
    if state.savedId and table.concat(terms, "\n") == state.entryTerms then
        sent = NS.Saved.Run(state.savedId)
    else
        sent = NS.WhoRunner.Start(terms)
        if sent then NS.SearchTab.ShowSearch() end
    end
    if sent then B.Close() end
    return sent
end

-- Put the name's row up, filled with the search in words.
local function askName()
    state.naming = true
    local box = frame.boxes.saveAs
    if trim(box:GetText()) == "" then box:SetText(state.name or NS.WhoQuery.Words(specsOf(B.Terms()))) end
    paint()
    focus("saveAs")
end

--- Save: the first press asks for the name, the next one keeps the search and closes the window (see
--- SAVE). Answers the saved search's id once it is kept, its detail then in the right pane.
--- @return number|nil
function B.Save()
    if orphaned() then return nil end
    local terms = B.Terms()
    if #terms == 0 or select(3, asSent()) then return nil end
    if not state.naming then
        askName()
        return nil
    end
    local name, id = trim(frame.boxes.saveAs:GetText()), state.savedId
    if id then
        NS.Saved.Rename(id, name)   -- a blank one keeps the old
        NS.Saved.Edit(id, terms, NS.Saved.Get(id).filters)
    else
        id = NS.Saved.Create(name, terms, state.filters).id
    end
    B.Close()
    NS.SavedDetail.Select(id)
    return id
end

-- Enter: the primary button's press.
local function accept()
    if state.naming then B.Save() else B.Search() end
end

--- Empty every field (a saved search keeps its name).
function B.Clear()
    state.class, state.race = nil, nil
    for key, box in pairs(frame.boxes) do
        if key ~= "saveAs" then box:SetText("") end
    end
    paint()
    focus(state.multi and "terms" or "name")
end

--- Level from and to around the player's own level: MY_LEVEL either side, within 1 and the cap.
function B.MyLevel()
    local cap = NS.Compat.MaxLevel()
    local lv = math.min(NS.Compat.PlayerLevel() or cap, cap)
    frame.boxes.minLevel:SetText(tostring(math.max(1, lv - B.MY_LEVEL)))
    frame.boxes.maxLevel:SetText(tostring(math.min(cap, lv + B.MY_LEVEL)))
    paintText()
end

--- Pick the class (its name as /who takes it) or the race, nil for any.
--- @param key string "class" or "race"
--- @param value string|nil
function B.Pick(key, value)
    state[key] = value
    paintPickers()
    paintText()
end

-- What the first two rows of a picker's menu do.
local ANY_TIP = { class = L["Search for any class."], race = L["Search for any race."] }
local MINE_TIP = { class = L["The class of the character you are on, at each run."],
    race = L["The race of the character you are on, at each run."] }

local function pickRows(key, any, names, colorOf)
    local now, only = state[key], NS.FilterBar.LabelTip(L["Search only for %s players."])
    local rows = { { label = any, radio = true, selected = now == nil, tooltip = ANY_TIP[key], onClick = function() B.Pick(key, nil) end },
        { label = mineLabel(key), radio = true, selected = isMine(key),
            tooltip = MINE_TIP[key], onClick = function() B.Pick(key, MINE[key].word) end } }
    for _, name in ipairs(names) do
        rows[#rows + 1] = { label = name, radio = true, selected = now ~= nil and now:lower() == name:lower(),
            color = colorOf and colorOf(name) or nil, tooltip = only, onClick = function() B.Pick(key, name) end }
    end
    return rows
end

--- The Class menu's rows: any class, the player's own at each run, then this client's, each in its color.
--- @return table[]
function B.ClassRows()
    local names, colors = {}, {}
    for i, token in ipairs(NS.Compat.Classes()) do
        names[i] = NS.Compat.ClassName(token)
        local r, g, b = NS.Compat.ClassColor(token)
        colors[names[i]] = r and { r, g, b } or nil
    end
    return pickRows("class", L["Any class"], names, function(name) return colors[name] end)
end

--- The Race menu's rows: any race, the player's own at each run, then the ones the player's /who can return.
--- @return table[]
function B.RaceRows() return pickRows("race", L["Any race"], NS.Compat.Races()) end

-- ── construction ────────────────────────────────────────────────────────────────────────────

local function text(parent, token, template)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    NS.Skin.Font(fs)
    NS.Skin.Text(fs, token)
    return fs
end

local function newRow(key, label, height)
    local row = CreateFrame("Frame", nil, frame.body)
    row.bwHeight = height or ROW_H
    row:SetHeight(row.bwHeight)
    if label then
        row.label = text(row, "text.muted")
        row.label:SetPoint("LEFT", row, "LEFT", 0, 0)
        row.label:SetWidth(LABEL_W)
        row.label:SetText(label)
    end
    frame.rows[key] = row
    return row
end

-- The boxes Tab walks, in order; the ones out of sight are passed over.
local TAB_ORDER = { "name", "guild", "zone", "minLevel", "maxLevel", "free", "terms", "saveAs" }
local ROW_OF = { minLevel = "level", maxLevel = "level" }

local function nextBox(key, back)
    local n, at = #TAB_ORDER, 1
    for i, k in ipairs(TAB_ORDER) do if k == key then at = i end end
    for i = 1, n do
        local k = TAB_ORDER[(at - 1 + (back and -i or i)) % n + 1]
        if frame.rows[ROW_OF[k] or k]:IsShown() then return k end
    end
    return key
end

-- Suggestions under a box. Enter on a suggestion picks it and must not search as well: the pick is
-- noted between the two hooks round the library's own. The library's Tab takes the first row when none is
-- marked, so the arrows are counted here (`mark`, the marked row) and the hook before its own shuts the
-- list on a Tab with none. A pick takes the focus back, on which the library asks for the list again: the
-- name just picked (`bwTaken`) has none until the player types.
local function suggest(box, kind)
    local W = NS.Widgets
    if type(W.Autocomplete) ~= "function" then return end
    local mark, rows = 0, 0
    box:HookScript("OnTextChanged", function(self, typed)
        mark = 0
        if typed then self.bwTaken = nil end
    end)
    box:HookScript("OnArrowPressed", function(self, key)
        if not self.bwSuggest:IsShown() then return end
        if key == "DOWN" then mark = math.min(mark + 1, rows) elseif key == "UP" then mark = math.max(mark - 1, 0) end
    end)
    box:HookScript("OnTabPressed", function(self) if mark == 0 then self.bwSuggest:Close() end end)
    box:HookScript("OnEnterPressed", function(self) self.bwEntering = true end)
    box.bwSuggest = W.Autocomplete(box, {
        owner = addonName, maxRows = B.SUGGESTIONS,
        provider = function(typed)
            local names = trim(typed) == box.bwTaken and {} or B.Suggest(kind, typed)
            mark, rows = 0, #names
            return names
        end,
        onPick = function(item)
            local name = type(item) == "table" and item.text or item
            box.bwPicked, box.bwTaken = box.bwEntering, name
            box:SetText(name)
            if box.SetFocus then box:SetFocus() end
            paintText()
        end,
    })
end

-- One edit box: the library's search box (its hint, its clear mark), a bare one without it. `opts`:
-- { hint, clear, tip, title, suggest (a kind) }.
local function editBox(parent, key, opts)
    local box = NS.MakeSearchBox(parent, nil, { hint = opts.hint, clear = opts.clear ~= false, debounce = 0,
        onChange = function() paintText() end })
    if not box then
        box = CreateFrame("EditBox", nil, parent)
        box:SetAutoFocus(false)
        box:SetFontObject("GameFontHighlightSmall")
        box:SetScript("OnTextChanged", function() paintText() end)
    end
    box:SetHeight(ROW_H)
    if opts.suggest then suggest(box, opts.suggest) end
    box:HookScript("OnEnterPressed", function(self)
        local picked = self.bwPicked
        self.bwEntering, self.bwPicked = nil, nil
        if not picked then accept() end
    end)
    box:HookScript("OnTabPressed", function(self)
        self:ClearFocus()
        focus(nextBox(key, IsShiftKeyDown and IsShiftKeyDown() == true))
    end)
    box:HookScript("OnEscapePressed", function() B.Close() end)
    NS.Tip.Attach(box, opts.tip, opts.title, "chrome")
    frame.boxes[key] = box
    return box
end

local function boxRow(key, label, opts)
    local row = newRow(key, label)
    opts.title = label
    local box = editBox(row, key, opts)
    box:SetPoint("LEFT", row, "LEFT", LABEL_W, 0)
    box:SetPoint("RIGHT", row, "RIGHT", 0, 0)
end

local function pickerRow(key, label, tip, rowsOf)
    local row = newRow(key, label)
    local b = NS.UI.Button(row, 100, "", function(self) NS.ContextMenu(self, rowsOf()) end,
        { height = ROW_H, tip = tip, tipTitle = label, tipPlace = "chrome" })
    b:SetPoint("LEFT", row, "LEFT", LABEL_W, 0)
    b:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    b.text:ClearAllPoints()
    b.text:SetPoint("LEFT", b, "LEFT", 6, 0)
    b.text:SetPoint("RIGHT", b, "RIGHT", -20, 0)
    b.text:SetJustifyH("LEFT")
    b.arrow = b:CreateTexture(nil, "OVERLAY")
    b.arrow:SetSize(12, 12)
    b.arrow:SetPoint("RIGHT", b, "RIGHT", -5, 0)
    b.arrow:SetTexture(NS.Icon("chevron-down"))
    NS.SkinPaint(b.arrow, function(t) t:SetVertexColor(NS.SkinColor("icon.tint")) end)
    return b
end

-- A Level box's tooltip: `first`, then the words it takes.
local function levelTip(first)
    return { first, NS.Tip.Fact("$mylevel$", L["Your own level at each run."]),
        NS.Tip.Fact("$mylevel-3$, $mylevel+3$", L["Levels around your own."]) }
end

local function levelRow()
    local row = newRow("level", L["Level"])
    local lo = editBox(row, "minLevel", { hint = L["Any"], clear = false, title = L["Level"],
        tip = levelTip(L["The lowest level to find. Leave it empty for any."]) })
    local hi = editBox(row, "maxLevel", { hint = L["Any"], clear = false, title = L["Level"],
        tip = levelTip(L["The highest level to find. Leave it empty for any."]) })
    for _, box in ipairs({ lo, hi }) do
        box:SetWidth(LEVEL_W)
        box:SetMaxLetters(14)
    end
    local to = text(row, "text.muted")
    to:SetText(L["to"])
    lo:SetPoint("LEFT", row, "LEFT", LABEL_W, 0)
    to:SetPoint("LEFT", lo, "RIGHT", 6, 0)
    hi:SetPoint("LEFT", to, "RIGHT", 6, 0)
    frame.myLevel = NS.UI.Button(row, 80, L["My level"], function() B.MyLevel() end,
        { height = ROW_H, tip = L["Five levels either side of yours."], tipPlace = "chrome" })
    frame.myLevel:SetPoint("LEFT", hi, "RIGHT", 6, 0)
end

local function buttonRow()
    local row = newRow("buttons")
    local function make(label, width, onClick, tip, primary)
        return NS.UI.Button(row, width, label, onClick,
            { height = ROW_H, primary = primary, tip = tip, tipPlace = "chrome" })
    end
    -- the words of a button that waits for a field, off until then
    local function filled(b, words)
        return b:IsEnabled() and words or frame.whyNot or L["Fill in at least one field first."]
    end
    frame.searchButton = make(L["Search"], 80, function() B.Search() end,
        function(b) return filled(b, L["Closes this window and searches. Enter does the same."]) end, true)
    frame.saveButton = make(L["Save…"], 80, function() B.Save() end, function(b)
        return filled(b, state.naming and L["Keeps the search under this name."] or L["Names this search and keeps it."])
    end)
    frame.clearButton = make(L["Clear"], 70, function() B.Clear() end, L["Empties every field."])
    frame.searchButton:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    frame.saveButton:SetPoint("RIGHT", frame.searchButton, "LEFT", -6, 0)
    frame.clearButton:SetPoint("RIGHT", frame.saveButton, "LEFT", -6, 0)
end

local function buildRows()
    boxRow("name", L["Name"], { hint = L["Any name"], tip = L["Part of a character's name."] })
    boxRow("guild", L["Guild"], { hint = L["Any guild"], suggest = "guild",
        tip = { L["Part of a guild's name. Guilds you have seen are suggested as you type."],
            NS.Tip.Fact("$myguild$", L["Your own guild at each run."]) } })
    frame.classButton = pickerRow("class", L["Class"], L["Pick a class, or any."], B.ClassRows)
    frame.raceButton = pickerRow("race", L["Race"], L["Pick a race, or any."], B.RaceRows)
    boxRow("zone", L["Zone"], { hint = L["Any zone"], suggest = "zone",
        tip = { L["Part of a zone's name. Zones you have seen players in are suggested as you type."],
            NS.Tip.Fact("$myzone$", L["The zone you are in at each run."]) } })
    levelRow()
    boxRow("free", L["Other words"], { hint = L["Optional"],
        tip = L["Extra words /who should match, in a name, a guild, a class, a race or a zone."] })
    boxRow("terms", L["Searches"], { tip =
        L["This saved search runs several /who searches in turn. Keep a + with a space on each side between them."] })
    local sends = newRow("sends", L["This sends"], 28)
    frame.sends = text(sends, "text.heading")
    frame.sends:SetPoint("TOPLEFT", sends, "TOPLEFT", LABEL_W, 0)
    frame.sends:SetPoint("BOTTOMRIGHT", sends, "BOTTOMRIGHT", 0, 0)
    frame.sends:SetJustifyV("MIDDLE")
    frame.sends:SetWordWrap(true)
    -- a form that is empty or cannot run has its reason there, and nothing to say about it
    NS.UI.HoverText(sends, frame.sends, function()
        local words, why = asSent()
        if words == "" or why then return nil end
        return { L["Your search as /who gets it. $words$ are filled in with your own."], NS.Tip.Line(words) }
    end, nil, "chrome")
    boxRow("saveAs", L["Save as"], { tip = L["The name it has in your saved searches."] })
    buttonRow()
end

-- ── opening and closing ─────────────────────────────────────────────────────────────────────

-- Put the name `to` in `from`'s place in UISpecialFrames (see ESCAPE). In place, so the client's own
-- walk over the list, which is what closed this window, goes on past it.
local function swapEscape(from, to)
    if type(UISpecialFrames) ~= "table" then return end
    NS.Modal.StandBack()
    for i, name in ipairs(UISpecialFrames) do
        if name == from then
            UISpecialFrames[i] = to
            return
        end
    end
end

-- Off the screen by any way: the button, Escape, the window or its body hidden.
local function onClosed()
    swapEscape(M.NAME, WIN.NAME)
    stopCount()
    NS.CloseMenu()
    frame.shade:Hide()
end

-- The close alone, where every window's is; with no library, a plain close through the one wrapper.
local function buildMarks(f, bar)
    local hb = NS.Widgets.HeaderButtons(bar, {
        owner = addonName, frame = f, point = "RIGHT", y = 0, companion = true,
        makeClose = NS.MakeCloseButton, close = function() B.Close() end,
    })
    if not hb then
        local close = NS.MakeCloseButton(bar, function() B.Close() end)
        if close then close:SetPoint("RIGHT", bar, "RIGHT", -6, 0) end
        hb = { close = close, right = {} }
    end
    f.headerButtons, f.closeButton = hb, hb.close
    local lv = f:GetFrameLevel() + C.LAYERS.LEVEL.CHROME
    for _, e in ipairs(hb.right or {}) do e.frame:SetFrameLevel(lv) end
end

local function buildTitle(f)
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    f.barHeight = tonumber(NS.Skin.Token("title.height")) or 30
    bar:SetHeight(f.barHeight)
    f.titleBar = bar
    f.title = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("CENTER", bar, "CENTER", 0, 0)
    NS.Skin.TitleBar(bar, { text = f.title })
    buildMarks(f, bar)
end

local function build(win)
    local shade = CreateFrame("Frame", nil, win)
    shade:SetFrameStrata(C.LAYERS.STRATA.MODAL)
    shade:SetPoint("TOPLEFT", win.tabStrip, "BOTTOMLEFT", -WIN.INSET, 0)
    shade:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", 0, 0)
    shade:EnableMouse(true)
    local dim = shade:CreateTexture(nil, "BACKGROUND")
    dim:SetAllPoints(shade)
    NS.Skin.Cover(dim)

    local f = CreateFrame("Frame", M.NAME, win, "BackdropTemplate")
    f:SetFrameStrata(C.LAYERS.STRATA.MODAL)
    f:SetFrameLevel(shade:GetFrameLevel() + C.LAYERS.LEVEL.OVERLAY)
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetWidth(M.WIDTH)
    f:SetPoint("TOP", win.tabStrip, "BOTTOM", 0, -40)
    f:Hide()
    frame, f.shade, f.rows, f.boxes = f, shade, {}, {}
    buildTitle(f)
    f.body = CreateFrame("Frame", nil, f)
    f.body:SetPoint("TOPLEFT", f.titleBar, "BOTTOMLEFT", 0, 0)
    f.body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    buildRows()
    NS.ApplySkin(f)
    NS.Skin.Shell(f, { noTopBar = true })
    NS.Skin.Header(f, { bars = { f.titleBar } })
    -- hidden by its own Hide, or with the window it is a child of: it does not come back with that window
    f:SetScript("OnHide", function(self)
        self:Hide()
        onClosed()
    end)
    f.fader = NS.Fader(f, 1)
    win.split:HookScript("OnHide", function() B.Close() end)   -- the fold, and the window's own hide
    return f
end

-- The fields from `texts` (a search's terms) or, with none, from the spec table `spec`.
local function fill(texts, spec)
    state.multi = #texts > 1
    state.original = #texts == 1 and texts[1] or nil
    frame.boxes.terms:SetText(table.concat(texts, NS.Saved.SEP))
    spec = state.original and NS.WhoQuery.Parse(state.original) or spec or {}
    if state.multi then spec = {} end
    state.class, state.race = spec.class, spec.race
    for _, key in ipairs({ "name", "guild", "zone", "minLevel", "maxLevel", "free" }) do
        frame.boxes[key]:SetText(spec[key] and tostring(spec[key]) or "")
    end
end

--- The window's frame, or nil before the first Open (the suites read it).
function B.Frame() return frame end

--- Whether it is on screen: the LOGICAL state, false from the start of a fade-out.
--- @return boolean
function B.IsShown() return frame ~= nil and NS.FadeShown(frame) == true end

-- Whether the Search tab is on show, opened when it was not.
local function overSearchTab()
    return NS.Window.IsShown() and NS.MainWindow.ActiveTab() == "search" or NS.MainWindow.Open("search")
end

-- What the form starts from (fill's two arguments): what it was handed, then the saved search `e`, then the
-- Search tab's box. A table with no list in it is a spec, and has no texts.
local function startOf(opts, e)
    local spec = opts.spec or (e and e.terms) or NS.SearchTab.BoxText()
    if type(spec) == "table" and spec[1] == nil then return {}, spec end
    return NS.Saved.Terms(spec), nil
end

-- The state of a window just opened, on the saved search `e` or on none.
local function newState(opts, e)
    local new = { root = NS.Store.SavedSearches(), filters = opts.filters, name = opts.name, naming = e ~= nil }
    if e then
        new.savedId, new.entryTerms = e.id, table.concat(e.terms, "\n")
        new.name = opts.name or e.name
    end
    return new
end

-- Where typing starts: the name to keep it under when Save opened it with something to keep, else the first box.
local function focusFirst(saving)
    if saving and #B.Terms() > 0 then return askName() end
    focus(state.multi and "terms" or "name")
end

--- Open the window over the Search tab (see the header). Refused while stood down, and for a `savedId`
--- that names no search.
--- @param opts table|nil { spec, name, savedId, saving, filters }
--- @return boolean
function B.Open(opts)
    opts = opts or {}
    local e = opts.savedId and NS.Saved.Get(opts.savedId)
    if opts.savedId and not e then return false end
    if not overSearchTab() then return false end
    local f = frame or build(NS.Window.Frame())
    state = newState(opts, e)
    fill(startOf(opts, e))
    NS.Modal.Close()   -- a window over the cards holds the window's place for Escape
    f.boxes.saveAs:SetText(state.name or "")
    startCount()
    swapEscape(WIN.NAME, M.NAME)
    f.shade:Show()
    NS.FadeShow(f)
    NS.RaiseStaticPopups()
    paint()
    focusFirst(opts.saving)
    return true
end

--- The saved search `id` was deleted: closes the window when it is the one being edited.
--- @param id number
function B.SavedDeleted(id)
    if B.IsShown() and state.savedId == id then B.Close() end
end

--- Close it, nothing kept.
function B.Close()
    if not B.IsShown() then return end
    onClosed()
    for _, box in pairs(frame.boxes) do box:ClearFocus() end
    NS.FadeHide(frame)
end

-- A skin switch repaints it open: the muted and class colors are markup.
if NS.Skin and NS.Skin.OnLooksChanged then
    NS.Skin.OnLooksChanged(function() if B.IsShown() then paint() end end)
end

-- Test mode and a simulation say everyone changed (a nil key) once they have swapped the store's root (see
-- ONE WORLD); a prune or a purge says the same over the same root and leaves the window be. On this file's
-- own bus target (architecture-§4), which the bus record takes down with the addon (core/Bus.lua).
B.__ev = NS.NewBusTarget()
if B.__ev then
    B.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, function(_, key)
        if key == nil and B.IsShown() then orphaned() end
    end)
end

-- The stand-down: it comes down with the addon (slash-commands-§7).
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() B.Close() end
