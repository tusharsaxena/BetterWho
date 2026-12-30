local addonName, NS = ...
-- settings/Pages.lua — the eight feature pages (BW-SETTINGS, spec §9), between General
-- (settings/General.lua, registered first) and Profiles (settings/Profiles.lua, last):
--
--   Capture   General (the two Record switches, In capital cities, Sighting cooldown) and Never record, a host tab
--             that edits the zone list (`capture.zones`) through NS.PageRows' writer.
--   Search    General: Replace /who output, Open beside the Who list, Reply timeout.
--   Card      Gear: Inspect automatically, Inspect nearby players, Read statistics when inspecting,
--             Re-inspect delay.
--   Hooks     Full card: shift-click, the two menu entries, the applicant button (Retail).
--   Party Summary  General: the switch and Window or Small notice, the groups it asks about and the shortest
--             one, Tag Tank, Healer and DPS.
--   Tooltip   General: the switch, Show in combat and the key it waits for, then the stars and the list of lines, which are
--             dragged into order and shown always, with Shift or never (settings/TipLinesPage.lua).
--   Recruit   Message: the recruit message.
--   Data      History: How long to keep (the three retention rows), Never delete (who the clean-up passes over, and how
--             many they are), then Stored history: the storage readout, Clean up capital nameplates and Purge history… last
--             (options-ui-§21's data-lifetime family).
--
-- Each page's Defaults resets that page's rows. The Capture page's asks first, because it empties
-- the zone list, a list the player built entry by entry (options-ui-§13). The Data page's asks first
-- when it would lower a retention, because the prune it starts deletes history. The global reset is
-- General's. The rows are settings/PageRows.lua's.

local H  = NS.Helpers
local L  = NS.L
local PR = NS.PageRows

-- Every AceGUI widget this file acquires itself, painted for this addon's skin (skinning-§3).
local function acquire(wtype)
    local w = H.AceGUI:Create(wtype)
    if NS.SkinPaintAce then NS.SkinPaintAce(w) end
    return w
end

-- ── Capture > Never record: the zone list ────────────────────────────────────────────────────

local function rebuild(ctx) H.RefreshPanel(ctx, true) end

local function addLine(ctx, scroll)
    local line = acquire("SimpleGroup")
    line:SetLayout("Flow")
    line:SetFullWidth(true)
    local box = acquire("EditBox")
    box:SetLabel(L["Add a zone"])
    box:SetRelativeWidth(H.BUTTON_PAIR_REL)
    -- a save box (options-ui-§36): a name not added yet is there again when the page is drawn again
    H.SaveBox(box, { add = true, draftKey = "capture.zones", word = L["Add"], savedWord = L["Added"], onSave = function(text)
        if not PR.AddZone(text) then return false end
        rebuild(ctx)
        return true
    end })
    H.AttachTooltip(box, L["Add a zone"], L["Type a zone's name as the game shows it. Enter or Add adds it, Escape takes it back."])
    line:AddChild(box)
    local here = acquire("Button")
    here:SetText(L["Add current zone"])
    here:SetRelativeWidth(H.BUTTON_PAIR_REL)
    here:SetCallback("OnClick", function()
        if PR.AddCurrentZone() then rebuild(ctx) end
    end)
    H.AttachTooltip(here, L["Add current zone"], L["Add the zone you are in now."])
    line:AddChild(here)
    scroll:AddChild(line)
    H.AddSpacer(scroll, H.ROW_VSPACER)
end

local function zoneLine(ctx, scroll, i, name)
    local line = acquire("SimpleGroup")
    line:SetLayout("Flow")
    line:SetFullWidth(true)
    local label = acquire("Label")
    label:SetText(name)
    label:SetRelativeWidth(H.BUTTON_PAIR_REL)
    line:AddChild(label)
    local remove = acquire("Button")
    remove:SetText(L["Remove"])
    remove:SetRelativeWidth(0.24)
    remove:SetCallback("OnClick", function()
        if PR.RemoveZone(i) then rebuild(ctx) end
    end)
    H.AttachTooltip(remove, L["Remove"], L["Record in this zone again."])
    line:AddChild(remove)
    scroll:AddChild(line)
end

--- The Never record tab: what the list does, the add line, then one line per zone with Remove.
--- @param ctx table
function PR.ZonesTab(ctx)
    local scroll = H.EnsureScroll(ctx)
    if not scroll then return end
    H.TextRow(ctx, L["Nobody is recorded in these zones: no sighting, whisper, invite, trade or duel. If you inspect a stranger there, you see their gear but nothing is kept. Groups with you are still kept, and an inspect still updates a player you already know. Names match whatever their case. Default: none."],
        { gapBelow = true })
    addLine(ctx, scroll)
    local list = NS.GetSetting("capture.zones")
    list = type(list) == "table" and list or {}
    if #list == 0 then
        H.TextRow(ctx, L["(none)"], { fontObject = "GameFontDisable" })
        return
    end
    for i, name in ipairs(list) do zoneLine(ctx, scroll, i, tostring(name)) end
end

-- ── Capture's Defaults asks first (options-ui-§13: it empties a list the player built) ───────

local captureCtx

StaticPopupDialogs.BETTERWHO_CAPTURE_DEFAULTS = {
    text         = L["Restore every Capture setting on this profile to its default? The Never record zone list is emptied."],
    button1      = YES,
    button2      = NO,
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept     = function()
        if type(H.RefuseInCombat) == "function" and H.RefuseInCombat("defaults", "capture") then return end
        H.RestoreDefaults("capture", captureCtx)
    end,
}

local function confirmCaptureDefaults()
    if type(H.RefuseInCombat) == "function" and H.RefuseInCombat("defaults", "capture") then return end
    StaticPopup_Show("BETTERWHO_CAPTURE_DEFAULTS")
end

-- ── Data's Defaults asks first when it would shorten retention (it deletes history) ──────────

local dataPageCtx

StaticPopupDialogs.BETTERWHO_DATA_DEFAULTS = {
    text         = L["Restore every Data setting to its default, for every character? History past the default limits, and players the defaults do not keep, are deleted. This cannot be undone."],
    button1      = YES,
    button2      = NO,
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept     = function()
        if type(H.RefuseInCombat) == "function" and H.RefuseInCombat("defaults", "data") then return end
        H.RestoreDefaults("data", dataPageCtx)
    end,
}

-- A Defaults that only lengthens (or keeps) every retention and keeps nobody less deletes nothing, so it asks nothing.
local function confirmDataDefaults()
    if type(H.RefuseInCombat) == "function" and H.RefuseInCombat("defaults", "data") then return end
    if PR.DefaultsShortens() then
        StaticPopup_Show("BETTERWHO_DATA_DEFAULTS")
    else
        H.RestoreDefaults("data", dataPageCtx)
    end
end

-- ── Data > History's tail: the storage readout, the clean-up, then Purge history… ─────────────

local dataCtx, readout
-- The line under *Never delete*, what it says once counted, and the page whose shows count again.
local keptLine, keptText, keptPage

-- Count who is kept again, into the line while it is drawn (NS.StoreKeep.Count, a slice a frame).
local function countKept()
    keptText = nil
    if not keptLine or keptPage and not keptPage:IsVisible() then return end   -- the next show counts
    NS.StoreKeep.Count(function(kept, people)
        keptText = PR.KeptText(kept, people)
        if keptLine then keptLine:SetText(keptText) end
    end)
end
PR.OnKeepChanged = countKept

-- The page counts at each show, never at a redraw: the count is forgotten as it hides.
local function countAtShow(panel)
    if keptPage == panel then return end
    keptPage = panel
    panel:HookScript("OnHide", function()
        keptText = nil
        NS.StoreKeep.StopCount()
    end)
    panel:HookScript("OnShow", function() if not keptText then countKept() end end)
end

--- Under *Never delete*'s rows: how many people are kept.
--- @param ctx table
function PR.KeptLine(ctx)
    local line = H.TextRow(ctx, keptText or L["Counting who is kept..."], { fontObject = "GameFontHighlight", gapBelow = true })
    if not line then return end
    keptLine = line
    countAtShow(ctx.panel)
    -- back in the pool it is another page's, whom a late answer must not reach
    line:SetCallback("OnRelease", function()
        if keptLine ~= line then return end
        keptLine = nil
        NS.StoreKeep.StopCount()
    end)
    if not keptText then countKept() end
end

PR.OnPurged = function()
    if readout then readout:SetText(PR.StorageText()) end
    countKept()
    if dataCtx then H.RefreshPanel(dataCtx, false) end
end

-- One button on a line of its own.
local function actionLine(scroll, label, tip, onClick)
    local line = acquire("SimpleGroup")
    line:SetLayout("Flow")
    line:SetFullWidth(true)
    local b = acquire("Button")
    b:SetText(label)
    b:SetRelativeWidth(H.BUTTON_PAIR_REL)
    b:SetCallback("OnClick", onClick)
    H.AttachTooltip(b, label, tip)
    line:AddChild(b)
    scroll:AddChild(line)
    H.AddSpacer(scroll, H.ROW_VSPACER)
end

--- After the History tab's rows: the readout (read once per draw), the clean-up under what it does, then
--- Purge history… last (options-ui-§21).
--- @param ctx table
function PR.HistoryTail(ctx)
    local scroll = H.EnsureScroll(ctx)
    if not scroll then return end
    dataCtx = ctx
    H.Section(ctx, L["Stored history"])
    readout = H.TextRow(ctx, PR.StorageText(), { fontObject = "GameFontHighlight", gapBelow = true })
    H.TextRow(ctx, L["Nameplates in capital cities can fill your history with people who only walked past. The clean-up removes what they saved before. It counts first, then asks."],
        { gapBelow = true })
    actionLine(scroll, L["Clean up capital nameplates"],
        L["Count the nameplate sightings recorded in capital cities, on every character, then remove them after a confirmation, with the players seen nowhere else. Players with a rating, a note, a tag you added, a group, an inspect, or a whisper or invite from you are kept, and so is everyone Never delete keeps."],
        function() PR.AskClean() end)
    actionLine(scroll, L["Purge history…"],
        L["Delete every sighting, group and inspect on every character, and the recent searches, after a confirmation. Ratings, notes, tags, the Always keep mark and saved searches are kept, unless you tick the box that deletes those players too."],
        function() PR.AskPurge() end)
end

-- ── the pages ────────────────────────────────────────────────────────────────────────────────

local PAGES = {
    { key = "capture", title = L["Capture"],
      tip = L["Restore every Capture setting on this profile to its default: the Never record zone list (emptied, after a confirmation), the two Record switches, In capital cities and Sighting cooldown."],
      tabs = { { key = PR.ZONES_TAB, label = PR.ZONES_TAB, render = function(ctx) PR.ZonesTab(ctx) end } },
      defaults = confirmCaptureDefaults },
    { key = "search", title = L["Search"],
      tip = L["Restore every Search setting on this profile to its default: Replace /who output, Open beside the Who list and Reply timeout."] },
    { key = "card", title = L["Card"],
      tip = L["Restore every Card setting on this profile to its default: Inspect automatically, Inspect nearby players, Read statistics when inspecting and Re-inspect delay."] },
    { key = "hooks", title = L["Hooks"],
      tip = L["Restore every Hooks setting on this profile to its default: the full card's ways in."] },
    { key = "party", title = L["Party Summary"],
      tip = L["Restore every Party Summary setting on this profile to its default: how the summary shows, the groups it asks about and the role tags."] },
    { key = "tooltip", title = L["Tooltip"],
      tip = L["Restore every Tooltip setting on this profile to its default: when the lines show, which ones, and their order."],
      before = function() PR.CancelLines() end,
      afterGroup = { [L["General"]] = function(ctx) PR.LinesList(ctx) end } },
    { key = "recruit", title = L["Recruit"],
      tip = L["Restore every Recruit setting on this profile to its default: the recruit message."] },
    { key = "data", title = L["Data"],
      tip = L["Restore every Data setting to its default (they are shared by every character): Keep sightings for, Maximum sightings per person, Keep people for and the choices under Never delete. When that shortens one or keeps fewer players, it asks first, then deletes the history past the new limits."],
      defaults = confirmDataDefaults,
      afterSubgroup = { [PR.NEVER] = function(ctx) PR.KeptLine(ctx) end },
      afterGroup = { [PR.HISTORY_TAB] = function(ctx) PR.HistoryTail(ctx) end } },
}

local function builder(page)
    return function(parentCategory)
        local ctx = H.CreatePanel(addonName .. page.key .. "Panel", page.title, {
            pageKey = page.key, defaultsButton = true, defaultsTooltip = page.tip,
        })
        if page.key == "capture" then captureCtx = ctx end
        if page.key == "data" then dataPageCtx = ctx end
        ctx.panel.defaultsOnClick = page.defaults or function() H.RestoreDefaults(page.key, ctx) end
        local opts = { tabs = page.tabs, afterSubgroup = page.afterSubgroup }
        H.SetRenderer(ctx, function(c)
            if page.before then page.before() end
            H.ClearScroll(c)
            H.RenderTabbedSchema(c, page.key, page.afterGroup, nil, opts)
        end)
        return Settings.RegisterCanvasLayoutSubcategory(parentCategory, ctx.panel, page.title)
    end
end

for _, page in ipairs(PAGES) do
    NS.RegisterOptionsPage(page.key, page.title, builder(page))
end
