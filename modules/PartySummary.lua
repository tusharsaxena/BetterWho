local addonName, NS = ...
-- modules/PartySummary.lua: NS.PartySummary, the party summary (BetterWho#6; the look:
-- docs/superpowers/specs/2026-12-26-party-summary-mockups.html): a window to rate, tag and note the people of
-- the group that just ended. modules/PartyRun.lua decides when and calls Ask; `/bwho party` opens the last one
-- again. What a click, Enter or Save says is stored at once, and nothing else is. A note or a tag not saved yet
-- stays with its person, in view or not, until it is, or until a logout (modules/Drafts.lua).
--
-- WINDOW OR NOTICE. profile.party.show: "window" opens it, "notice" shows a small notice (LibKa0s-Toast-1.0) for
-- NOTICE_SECS that opens it at a click. It can be dragged by any part of it, and the next one comes where it was dropped. With no library to show one, the window opens. The notice goes when test
-- mode or a simulation starts or stops: its people are not in the history that comes.
--
-- ONE AT A TIME. While a summary or a notice is up, one that would come by itself waits (`waiting`, the newest
-- alone): twice a second it looks whether the player has closed the window, the notice is gone, and no combat or
-- death is on. One whose people another history hides (test mode, a simulation) waits for that to end.
--
-- THE ROWS. One per member, those with no rating first, then by name. The order, and what stands under the
-- stars, are read when the window opens and stay: a row never moves as it gets its stars. Someone forgotten
-- meanwhile drops out; with nobody left the window closes. The rows are LibKa0s-Widgets-1.0's VirtualList, at
-- most C.SUMMARY.ROWS in view, so forty people cost four frames.
--
-- A RECYCLED ROW keeps nothing of the one before: the note and the line that adds a tag are the cards' own, bound to
-- the person the row shows at every paint, whichever way the list moved.
--
-- THE FOOTER counts the people listed who have something not saved, in view or not, for as long as there are any.
-- Close keeps it, as its tooltip says.
--
-- ITS PLACE is core/Place.lua's: the center until it is dragged, then the drop, `profile.party.point`. This file
-- is its named owner and only writer (architecture-§5); it has no default, and Master controls' Reset position
-- clears it (ResetPosition). The notice's is the library's: `profile.party.noticePoint` in the screen's units, this file's
-- alone too, and with none the library's own place under the top of the screen.
--
-- THE MARKS. It opens by itself, not from a control on a Better Who window, so like the full card it is no
-- companion window: settings and close, no lock and no minimize. Escape closes it.
--
-- A NAME'S CLICK opens the full card with NS.Popup.Show, as NS.Hooks.Open does for a real player. Hooks.Open
-- itself would end test mode or the simulation, and the people listed with it.
--
-- LOAD ORDER. After modules/CardView.lua, modules/CardData.lua, modules/Drafts.lua and modules/Card.lua, its file-scope upvalues, core/Bus.lua (NS.MSG,
-- NS.NewBusTarget), which it makes its bus target from, and core/BetterWho.lua (NS.STAND_DOWN), all at FILE
-- SCOPE.

NS.PartySummary = NS.PartySummary or {}
local PS = NS.PartySummary
local L, C = NS.L, NS.Constants
local CD, CV, Card, Drafts = NS.CardData, NS.CardView, NS.Card, NS.Drafts
local S = C.SUMMARY

local MARGIN, HEAD_H, FOOT_H = 12, 56, 42
local ROW_H, ROW_GAP = 62, 6
local PAD_X, PAD_Y, SUB_Y = 10, 9, 33        -- a row's edges, and its second line
local NAME_W, STAR_X, STAR = 200, 222, 17
local PART_X = STAR_X + 112                  -- the tags and the note, their own inset past the gap
local INNER_W = S.WIDTH - 2 - 2 * MARGIN
local NOTICE_SECS, NOTICE_W, NOTICE_H = 15, 330, 52
local WAIT = 0.5                             -- seconds between two looks at a summary that waits

local KIND = { dungeon = L["Dungeon"], raid = L["Raid"], battleground = L["Battleground"], world = L["Open world"] }
-- the header's figures: where each stands, and what is under it
local FIGURES = { { 0 }, { 262, L["started"] }, { 392, L["together"] }, { 522, L["players"] }, { 612, L["not rated yet"] } }

local FIGURE_H = 36   -- a figure and what is under it, for the hover

local frame, spot
local shownRun
local items = {}      -- the people listed, in order: { key, rated, past }
local shownHeight = 0
local waiting, look   -- the run that comes once nothing is up, and the timer that looks, or nil
local paint
local place = { paint = function() paint() end, shown = function() return PS.IsShown() end }   -- of the rows' tag lines

local function eachRow(fn)
    for _, row in ipairs(frame and frame.list and frame.list.rows or {}) do fn(row) end
end

-- ── who is listed ───────────────────────────────────────────────────────────────────────────

local function ordinal(n)
    local two, one = n % 100, n % 10
    if two > 10 and two < 14 then one = 0 end
    local words = one == 1 and L["%dst group"] or one == 2 and L["%dnd group"] or one == 3 and L["%drd group"]
        or L["%dth group"]
    return words:format(n)
end

local function pastOf(key, rated)
    if rated then return L["rated before"] end
    local n = NS.Groups.Count(key)
    return n > 1 and ordinal(n) or L["first group"]
end

-- `run`'s people who are still known, in the order they are shown.
local function listed(run)
    local out = {}
    for _, m in ipairs(run.members) do
        local p = NS.Store.Person(m.key)
        if p then
            local rated = NS.Store.Rating(m.key) ~= nil
            out[#out + 1] = { key = m.key, rated = rated, past = pastOf(m.key, rated), name = (p.name or m.key):lower() }
        end
    end
    table.sort(out, function(a, b)
        if a.rated ~= b.rated then return b.rated end
        if a.name ~= b.name then return a.name < b.name end
        return a.key < b.key
    end)
    return out
end

local function unrated(list)
    local n = 0
    for _, it in ipairs(list) do if not NS.Store.Rating(it.key) then n = n + 1 end end
    return n
end

-- How many of those listed have a note or a tag typed and not saved.
local function unsaved()
    local n = 0
    for _, it in ipairs(items) do
        local p = NS.Store.Person(it.key)
        if Drafts.Unsaved(it.key, p and p.note) then n = n + 1 end
    end
    return n
end

-- ── a row ───────────────────────────────────────────────────────────────────────────────────

-- "58 Warrior · <Night Ferry>", each part only when known.
local function whoText(p)
    local class = NS.Compat.ClassName(p.class)
    local who = p.level and class and L["%d %s"]:format(p.level, class) or class or p.level and tostring(p.level) or ""
    if not p.guild or p.guild == "" then return who end
    return (who ~= "" and who .. " · " or "") .. "<" .. p.guild .. ">"
end

-- The row goes from view: its boxes let go of the keys.
local function leaveRow(row)
    row.tagLine.box:ClearFocus()
    CV.LeaveNote(row.note)
end

-- The people listed go from view: the keys are let go, and a tag's line with no words in it is shut.
local function leave()
    eachRow(leaveRow)
    for _, it in ipairs(items) do Card.LeaveTag(it.key, place) end
end

local function personOf(row) return NS.Store.Person(row.item.key) or {} end

-- A name's tooltip: what is known of them, and what a click does.
local function nameTip(p)
    local lines = NS.Shared.PersonLines(p)
    lines[#lines + 1] = NS.Tip.Hint(L["Click to open their card."])
    return lines
end

-- What the words under a row's stars mean.
local function pastTip(row)
    if row.item.rated then return L["You had rated them before this group with them. Those you have not rated come first."] end
    return L["Which group with them this was, of all the ones you have had."]
end

local function buildName(row, p)
    local b = CreateFrame("Button", nil, p)
    b:SetHeight(18)
    b:SetPoint("TOPLEFT", p, "TOPLEFT", PAD_X, -PAD_Y)
    b.text = CV.Text(b, "GameFontNormalLarge", "text.heading")
    b.text:SetPoint("LEFT", b, "LEFT", 0, 0)
    b:SetScript("OnClick", function() NS.Popup.Show(row.item.key) end)
    NS.Tip.Attach(b, function() return nameTip(personOf(row)) end, function()
        return NS.Tip.Person(b.text:GetText() or "", personOf(row).class)
    end)
    row.name = b
end

local function createRow(row)
    local p = CreateFrame("Frame", nil, row, "BackdropTemplate")
    p:SetAllPoints(row)
    NS.Skin.Panel(p, { inset = true })
    buildName(row, p)
    row.who, row.past = CV.Text(p, nil, "text.muted"), CV.Text(p, nil, "text.muted")
    row.who:SetPoint("TOPLEFT", p, "TOPLEFT", PAD_X, -SUB_Y)
    row.who:SetWidth(NAME_W)
    row.past:SetPoint("TOPLEFT", p, "TOPLEFT", STAR_X, -SUB_Y)
    NS.UI.HoverText(p, row.who, function() return NS.Shared.PersonLines(personOf(row)) end, function()
        return NS.Tip.Person(row.name.text:GetText() or "", personOf(row).class)
    end)
    NS.UI.HoverText(p, row.past, function() return pastTip(row) end)
    row.stars = NS.Stars.New(p, STAR, function(n) NS.Store.SetRating(row.item.key, n) end)
    row.stars:SetPoint("TOPLEFT", p, "TOPLEFT", STAR_X, -PAD_Y)

    local part = CreateFrame("Frame", nil, p)
    part:SetPoint("TOPLEFT", p, "TOPLEFT", PART_X, 0)
    part:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 0, 0)
    row.tags, row.note = CV.BuildTags(part), CreateFrame("Frame", nil, part)
    row.addTag = Card.AddTagButton(row.tags, function() Card.OpenTagLine(row.tagLine) end)
    row.tagLine = Card.BuildTagLine(part, place)
    row.note:SetPoint("TOPLEFT", part, "TOPLEFT", 0, 0)
    row.note:SetPoint("TOPRIGHT", part, "TOPRIGHT", 0, 0)
    row.note:SetHeight(1)
    CV.AddNoteBox(row.note, SUB_Y)
    row:SetScript("OnHide", leaveRow)
end

local function paintName(row, p)
    local fs = row.name.text
    fs:SetText(p.name or row.item.key)
    local r, g, b = NS.Compat.ClassColor(p.class)
    if r then fs:SetTextColor(r, g, b) else NS.Skin.Text(fs, "text.heading") end
    fs:SetWidth(0)   -- as wide as its words
    local w = math.min(NAME_W, math.max(1, math.ceil(fs:GetStringWidth())))
    fs:SetWidth(w)
    row.name:SetWidth(w)
end

local function bindRow(row, index)
    local it = items[index]
    row.item = it
    local p = NS.Store.Person(it.key) or {}
    paintName(row, p)
    row.who:SetText(whoText(p))
    row.stars:Set(NS.Store.Rating(it.key))
    row.past:SetText(it.past)
    local tagsH = CV.PaintTags(row.tags, it.key, CD.OwnTags(p), frame.rowW - PART_X, true)
    local lineH = Card.PaintTagLine(row.tagLine, it.key)
    CV.Place(row.tags, 3, lineH == 0 and tagsH or 0)
    CV.Place(row.tagLine, 4, lineH)
    CV.PaintNote(row.note, it.key, p.note)
end

-- ── the window ──────────────────────────────────────────────────────────────────────────────

-- What each of the header's figures is, its hover, and the place's title.
local FIGURE_TIP = {
    function() return L["Where your group was."] end,
    function()
        return { NS.Tip.Fact(L["Started"], date("%d %b %Y, %H:%M", shownRun.start)), NS.Tip.Fact(L["Ended"], date("%d %b %Y, %H:%M", shownRun.stop)) }
    end,
    function() return L["How long the group lasted."] end,
    function() return L["The players who were in the group with you, listed below."] end,
    function() return L["How many of the players listed have no stars from you."] end,
}

local function buildHead(f)
    f.figures = {}
    for i, d in ipairs(FIGURES) do
        local value, under = CV.Text(f, "GameFontNormalLarge", "text.heading"), CV.Text(f, nil, "text.muted")
        value:SetPoint("TOPLEFT", f.top, "TOPLEFT", MARGIN + d[1], -10)
        under:SetPoint("TOPLEFT", f.top, "TOPLEFT", MARGIN + d[1], -32)
        value:SetWidth(((FIGURES[i + 1] or { INNER_W })[1]) - d[1] - 10)
        under:SetText(d[2] or "")
        local hover = CreateFrame("Frame", nil, f)
        hover:SetPoint("TOPLEFT", value, "TOPLEFT", 0, 0)
        hover:SetSize(value:GetWidth(), FIGURE_H)
        NS.Tip.Attach(hover, FIGURE_TIP[i], i == 1 and function() return value:GetText() end or nil)
        f.figures[i] = { value = value, under = under, hover = hover }
    end
end

local function buildList(f)
    local host = CreateFrame("Frame", nil, f)
    host:SetPoint("TOPLEFT", f.top, "TOPLEFT", MARGIN, -HEAD_H)
    host:SetPoint("TOPRIGHT", f.top, "TOPRIGHT", -MARGIN, -HEAD_H)
    host:SetHeight(1)
    f.listHost = host
    if type(NS.Widgets.VirtualList) ~= "function" then return end
    f.list = NS.Widgets.VirtualList(host, { rowHeight = ROW_H, gap = ROW_GAP, wheel = 1, owner = addonName,
        rowType = "Frame", count = function() return #items end, create = createRow, bind = bindRow })
end

local function build()
    local f = CreateFrame("Frame", S.NAME, UIParent, "BackdropTemplate")
    f:SetFrameStrata(C.LAYERS.STRATA.WINDOW_PERSISTENT)
    f:SetToplevel(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetWidth(S.WIDTH)
    f:Hide()
    frame = f
    spot = NS.Place.New(f, S.WIDTH, function() return NS.db and NS.db.profile.party.point end,
        function(point) NS.db.profile.party.point = point end)
    NS.UI.TitleBar(f, { close = PS.Hide, repaint = place.paint, dropped = spot.Save })
    f.title:SetText(L["Party summary"])
    buildHead(f)
    buildList(f)
    f.footer = NS.MakeFooter(f) or NS.BareFooter(f)
    f.footer:SetHeight(FOOT_H)
    f.done = NS.UI.Button(f.footer, 84, L["Close"], PS.Hide, { height = 24, primary = true,
        tip = function()
            return unsaved() > 0 and L["Closing keeps the unsaved text for next time, still unsaved"] or L["Everything is already saved"]
        end })
    f.done:SetPoint("RIGHT", f.footer, "RIGHT", -MARGIN, 0)
    NS.ApplySkin(f)
    NS.Skin.Shell(f, { noTopBar = true })
    NS.Skin.Header(f, { bars = { f.titleBar } })
    NS.Modal.AddUnder(S.NAME)   -- Escape's list, with a window over the cards left open
    f:SetScript("OnHide", function(self)
        if not self:IsShown() then leave() end   -- hidden with the whole interface it is still open
    end)
    f.fader = NS.Fader(f, function() return NS.GetSetting("alpha") or 1 end)
    return f
end

local function paintHead(f, scrolls)
    local values = { shownRun.place or L["Unknown zone"], date("%d %b %H:%M", shownRun.start),
        CD.SpanFine(shownRun.stop - shownRun.start), tostring(#items), scrolls and tostring(unrated(items)) or "" }
    for i, v in ipairs(values) do f.figures[i].value:SetText(v) end
    f.figures[1].under:SetText(KIND[shownRun.kind] or "")
    f.figures[5].under:SetShown(scrolls)
    f.figures[5].hover:SetShown(scrolls)
end

-- The footer's line (THE FOOTER).
local function paintFoot()
    local foot, n, left = frame.footer, math.min(#items, S.ROWS), unsaved()
    foot:SetLeft(left > 0 and L["%d not saved yet"]:format(left)
        or #items > n and L["%d of %d shown, scroll for more"]:format(n, #items)
        or L["Reopen the last one with /bwho party"])
    NS.Skin.Text(foot.left, left > 0 and "sem.warn" or "text.muted")
end

function paint()
    local f, n = frame, math.min(#items, S.ROWS)
    local scrolls = #items > n
    paintHead(f, scrolls)
    paintFoot()
    local listH = n * (ROW_H + ROW_GAP) - ROW_GAP
    f.listHost:SetHeight(listH)
    shownHeight = NS.UI.TitleHeight() + 2 + NS.Window.ShowStrips(f) + HEAD_H + listH + MARGIN + FOOT_H
    f:SetHeight(shownHeight)
    local list = f.list
    if not list then return end
    local bar = scrolls and NS.Widgets.VIRTUAL_LIST.BAR_W + NS.Widgets.VIRTUAL_LIST.BAR_GAP or 0
    f.rowW = INNER_W - bar
    list.bar:SetShown(scrolls)
    list.content:SetPoint("BOTTOMRIGHT", list.frame, "BOTTOMRIGHT", -bar, 0)   -- no bar, no room kept for it
    list:Resize()
    list:Refresh()
end

-- ── the notice ──────────────────────────────────────────────────────────────────────────────

local toast

local function openFromNotice(self)
    if self.dragged then return end   -- the press was a drag
    local run = self.run
    toast:Clear()
    PS.Open(run)
end

local function drawNotice(f, run)
    local b = f.bwOpen
    if not b then
        b = CreateFrame("Button", nil, f)
        b:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
        b:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -26, 0)   -- clear of the close mark
        b.title, b.line = CV.Text(b, "GameFontNormal", "text.accent"), CV.Text(b)
        b.title:SetPoint("TOPLEFT", b, "TOPLEFT", MARGIN, -10)
        b.title:SetText(L["Rate your group"])
        b.line:SetPoint("TOPLEFT", b, "TOPLEFT", MARGIN, -29)
        b.line:SetPoint("RIGHT", b, "RIGHT", 0, 0)
        b:SetScript("OnClick", openFromNotice)
        -- the button covers the notice, so it hands a drag on to the toast under it
        b:RegisterForDrag("LeftButton")
        b:SetScript("OnMouseDown", function(self) self.dragged = nil end)
        b:SetScript("OnDragStart", function(self)
            self.dragged = true
            f:GetScript("OnDragStart")(f)
        end)
        b:SetScript("OnDragStop", function() f:GetScript("OnDragStop")(f) end)
        NS.Tip.Attach(b, L["Click to open the party summary, drag to move this notice"])
        toast:Attach(b)
        f.bwOpen = b
    end
    local list = listed(run)
    local n, left = #list, unrated(list)
    local who = n == 1 and L["1 player"] or L["%d players"]:format(n)
    if left > 0 then who = L["%s, %d not rated yet"]:format(who, left) end
    b.run = run
    b.line:SetText((run.place or L["Unknown zone"]) .. " · " .. who)
    return NOTICE_W, NOTICE_H
end

local function notice()
    local Lib = LibStub and LibStub("LibKa0s-Toast-1.0", true)
    if not toast and Lib then
        toast = Lib:New({ owner = addonName, name = "BetterWhoPartyNotice", build = drawNotice, duration = NOTICE_SECS,
            width = NOTICE_W, height = NOTICE_H, maxQueue = 1, scale = function() return NS.GetSetting("scale") end,
            alpha = function() return NS.GetSetting("alpha") end, draggable = true,
            getPosition = function() return NS.db.profile.party.noticePoint end,
            setPosition = function(point) NS.db.profile.party.noticePoint = point end,
            debug = function(_, fmt, ...) NS.Debug("Party", fmt, ...) end })
    end
    return toast
end

-- ── opening and closing ─────────────────────────────────────────────────────────────────────

--- The window's frame, or nil before it first opened (the suites read it).
function PS.Frame() return frame end

--- The notice, or nil before the first (the suites read it).
function PS.Notice() return toast end

--- The keys listed, top to bottom (the suites read them).
--- @return string[]
function PS.Keys()
    local out = {}
    for i, it in ipairs(items) do out[i] = it.key end
    return out
end

--- Whether the window is on screen: the LOGICAL state, false from the start of a fade-out.
--- @return boolean
function PS.IsShown() return frame ~= nil and NS.FadeShown(frame) end

--- Show the summary of `run` (NS.PartyRun.Last's shape). The run on show now is only brought forward. Refused
--- while stood down and when nobody of it is known any more.
--- @param run table
--- @return boolean
function PS.Open(run)
    local refusal = NS.StoodDownRefusal()
    if refusal then NS.Print(refusal) return false end
    local open = PS.IsShown()
    if open and run == shownRun then
        frame:Raise()
        return true
    end
    local list = listed(run)
    if #list == 0 then
        NS.DebugChanged("Party.open", "Party", "summary not opened: nobody of it is known")
        return false
    end
    if toast then toast:Clear() end
    if run == waiting then waiting = nil end
    local f = frame or build()
    leave()
    shownRun, items = run, list
    NS.Debug("Party", "summary opened: %s people", #list)
    f:SetScale(NS.GetSetting("scale") or 1)
    paint()
    if f.list then f.list:SetOffset(0) end
    if not open then
        spot.Apply(shownHeight)
        NS.FadeShow(f)
    end
    f:Raise()
    return true
end

--- A save box somewhere went from saved to unsaved or back: the footer counts again.
function PS.DraftsChanged()
    if PS.IsShown() then paintFoot() end
end

--- Close it. What is not saved yet stays with its person, still unsaved.
function PS.Hide()
    if not frame then return end
    leave()
    NS.FadeHide(frame)
end

--- The history in view is about to be another (CardView.LeaveWorld: test mode and a simulation, starting and
--- stopping): the keys are let go, and a notice about its people goes.
function PS.LeaveWorld()
    leave()
    if toast then toast:Clear() end
end

local function busy() return PS.IsShown() or toast ~= nil and #toast:Visible() > 0 end

-- The window or the notice for `run`; false when nobody of it is known in the history in view.
local function show(run)
    local shell = NS.db.profile.party.show == "notice" and notice()
    if not shell then return PS.Open(run) end
    if #listed(run) == 0 then return false end
    NS.Debug("Party", "summary shown as a notice")
    shell:Show(run)
    return true
end

-- Show the run that waits, or look again a little later (ONE AT A TIME).
local function openWaiting()
    look = nil
    if not waiting then return end
    local Compat = NS.Compat
    local held = Compat.InCombatLockdown() or Compat.PlayerDead() or busy()
    if not held and (show(waiting) or not (NS.IsTestMode() or NS.Sim:IsActive())) then
        waiting = nil
        return
    end
    look = NS.addon:ScheduleTimer(openWaiting, WAIT)
end

--- A group is done (modules/PartyRun.lua): the window or the notice, as profile.party.show has it. It waits
--- while another one is up. Nothing comes up while stood down.
--- @param run table
function PS.Ask(run)
    if NS.IsStoodDown() then return false end
    if not busy() then return show(run) end
    NS.Debug("Party", "summary waits: another is on show")
    waiting, look = run, look or NS.addon:ScheduleTimer(openWaiting, WAIT)
end

--- `/bwho party`: the last summary of this session again, test mode's sample one while it is on.
function PS.Reopen()
    local run
    if NS.IsTestMode() then run = NS.TestData.PartyRun() else run = NS.PartyRun.Last() end
    if not run then NS.Debug("Party", "no summary to open again") end
    if not (run and PS.Open(run)) then
        NS.Print(L["No party summary yet: one opens when a group you were in ends."])
    end
end

--- *Master scale* and *Master opacity* on the notice and an open window at once. The window stays where it was dropped;
--- with `switched`, another profile's settings, it goes where that profile has it.
--- @param switched boolean|nil
function PS.ApplySettings(switched)
    if toast then toast:Refresh() end
    if not PS.IsShown() then return end
    spot.Scale(NS.GetSetting("scale") or 1, not switched)
    NS.ApplyOpacity(frame)
    spot.Apply(shownHeight)
end

--- Master controls' Reset position: both saved places forgotten, an open window back at the center and the notice under
--- the top of the screen.
function PS.ResetPosition()
    if not NS.db then return end
    NS.db.profile.party.point, NS.db.profile.party.noticePoint = nil, nil
    if toast then toast:Refresh() end
    if PS.IsShown() then spot.Apply(shownHeight) end
end

-- `key` changed, or many people did (nil): someone no longer known drops out, and the rows are painted
-- again. Test mode and a simulation send nil at both ends, each after CardView.LeaveWorld: the people of the
-- other history all drop out, and the window closes.
local function changed(_, key)
    if not PS.IsShown() then return end
    local left, concerns = {}, key == nil
    for _, it in ipairs(items) do
        if it.key == key then concerns = true end
        if NS.Store.Person(it.key) then left[#left + 1] = it end
    end
    if not concerns then return end
    if #left == 0 then return PS.Hide() end
    items = left
    paint()
end

PS.__ev = NS.NewBusTarget()
if PS.__ev then PS.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, changed) end

if NS.Skin and NS.Skin.OnLooksChanged then
    NS.Skin.OnLooksChanged(function() if PS.IsShown() then paint() end end)
end

NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    waiting, look = nil, nil   -- the stand-down cancels every timer
    PS.Hide()
    if toast then toast:Clear() end
end
