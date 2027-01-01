local _, NS = ...
-- modules/MainWindow.lua — NS.MainWindow, the Better Who window's body (BW-WIN): the tab strip under the
-- title bar (Who · Guilds · Search · Insights), the two panes under it
-- (modules/SplitPane.lua: the tab's list on the left, the card on the right; owner layout A), the
-- remembered tab, and the openers every way in calls: MainWindow.Open(tab), MainWindow.ShowCard(key)
-- and MainWindow.Toggle().
--
-- THE SHELL STAYS modules/Window.lua's: the frame, the chrome, the fold, the fade, the show decision
-- and the repaint pass (NS.Window.Render, which calls MainWindow.Paint). This file builds into the
-- frame the shell hands it (MainWindow.Build) and keeps no second copy of it. Frame fields:
-- `f.tabStrip`, `f.tabs[key]` (each with its `label`), `f.split` (its `left` and `right`),
-- `f.panes[key]` (one per tab in the left pane, each with its `placeholder` and, once its body is
-- built, `built`), `f.cardHost` (the right pane's card, with its `placeholder`) and `f.details[key]`
-- (a tab's own right-pane view, built on demand).
--
-- THE TAB BODIES register here (MainWindow.RegisterTab), each `{ build(pane), refresh(pane),
-- footer(pane)|nil, footerTip(side)|nil, detail = { build(host), refresh(host), clear()|nil, has()|nil }|nil, wide|nil, pick|nil }`:
-- built on the tab's first show, refreshed on every paint while it is the active tab. `footer` answers the footer's status line while
-- the tab is active (the Who tab's "143 people found"), and may answer a second string for the
-- footer's right line (the Search tab's database size); a tab without one leaves both lines empty. A
-- tab with no body keeps its placeholder line, so the window is never blank. The card registers once (MainWindow.RegisterCard, `{ build(host), show(host, key), hide(host) }`).
--
-- THE RIGHT PANE shows the card of the person last asked for (ShowCard, a row click in any tab) until
-- a tab is picked. Picking a tab, the active one too, drops the card: the pane shows the tab's own
-- detail view when it has one (Guilds: the selected guild; Who: the selected saved search, while its
-- `has` says there is one), else its one centered line, the tab's `pick`, a string or a function. LEAVING a tab also calls its detail's `clear`, which drops what was selected
-- there, so a tab is come back to with its pick text. A `wide` tab (Insights) has no right pane: its
-- list pane spans the window, and a card asked for from it opens on the Search tab. The card is taken down
-- (RegisterCard's `hide`) whenever something else has its place; a note typed on it and not saved stays with its person (modules/Drafts.lua).
--
-- ASKED FOR IS ON SHOW. ShowCard, and Open with a tab, expand a window folded to its title bar; ShowCard closes
-- the search builder, whose shade would cover the card.
-- The shown card repaints on NS.MSG.PERSON_UPDATED for its person, or for everyone (a nil key), and on
-- NS.MSG.FACTS_READY (modules/PersonFacts.lua).
--
-- STATE. The active tab is `profile.window.tab` (written here alone, by a tab click and Open(tab);
-- docs/schema.md). The card's key is session-only.
--
-- LOAD ORDER. After modules/SplitPane.lua and before modules/Window.lua (whose build and paint call
-- this file at call time); every tab body file registers after it. Its bus target is made at FILE
-- SCOPE (core/Bus.lua).

NS.MainWindow = NS.MainWindow or {}
local MW = NS.MainWindow
local L, K = NS.L, NS.Constants.WINDOW

-- The stored keys: `search` is the Who tab and `history` the Search tab (renamed 2027-01-02; the keys, the settings paths and
-- the files modules/SearchTab.lua and modules/HistoryTab.lua keep the older names).
MW.TABS = { "search", "guilds", "history", "insights" }
local WIDE_CARD_TAB = "history"   -- where a card asked for from a wide tab opens
local TAB_SET = {}
for _, key in ipairs(MW.TABS) do TAB_SET[key] = true end
local TAB_LABEL = { search = L["Who"], guilds = L["Guilds"], history = L["Search"], insights = L["Insights"] }
-- What a tab with no body yet says.
local TAB_PLACEHOLDER = {
    search   = L["Search /who here, past the 50-player cap."],
    guilds   = L["Every guild you have seen appears here."],
    history  = L["Every sighting appears here."],
    insights = L["Figures over your sightings appear here."],
}

-- What each tab is for, its tooltip.
local TAB_TIP = {
    search   = L["Find players with /who, past the game's 50-player cap, and keep the searches you run often."],
    guilds   = L["Every guild you have seen, its members, and players without a guild."],
    history  = L["Everyone you have seen, once each, at their newest sighting: filter, group and export."],
    insights = L["Charts over your sightings: classes, levels, zones, guilds and busy hours."],
}

local tabSpecs = {}   -- [tab] = the spec RegisterTab was handed
local cardSpec        -- { build, show }
local cardKey         -- the person the right pane shows, or nil

-- ── state ───────────────────────────────────────────────────────────────────────────────────

local function window()
    local p = NS.db and NS.db.profile
    if not p then return {} end
    p.window = p.window or {}
    return p.window
end

--- Whether `key` names a tab.
--- @param key any
--- @return boolean
function MW.Known(key) return TAB_SET[key] == true end

--- A tab's label: `Who`, `Guilds`, `Search` or `Insights`.
--- @param key string
--- @return string
function MW.Label(key) return TAB_LABEL[key] or tostring(key) end

--- The active tab: the remembered one, else Who.
--- @return string
function MW.ActiveTab()
    local key = window().tab
    return TAB_SET[key] and key or "search"
end

--- The person whose card the right pane shows, or nil.
--- @return string|nil
function MW.CardKey() return cardKey end

-- ── the registry ────────────────────────────────────────────────────────────────────────────

--- Keep a tab's body (see the header).
--- @param key string one of MW.TABS
--- @param spec table { build = fn(pane), refresh = fn(pane), footer = fn(pane)|nil, footerTip = fn(side)|nil (what the
---   footer's "left" or "right" line is, its tooltip; nil for none now),
---   detail = { build, refresh, clear = fn()|nil, has = fn() -> boolean|nil }|nil, wide = true|nil (no
---   right pane), pick = string|fn() -> string|nil (the empty right pane's text) }
function MW.RegisterTab(key, spec)
    assert(TAB_SET[key], "unknown tab " .. tostring(key))
    tabSpecs[key] = spec
end

--- What RegisterTab was handed for `key`, or nil: a suite puts a borrowed tab back with it.
--- @param key string
--- @return table|nil
function MW.TabSpec(key) return tabSpecs[key] end

--- Drop a tab's body (the suites); its built frames stay until the next /reload, hidden.
--- @param key string
function MW.UnregisterTab(key)
    tabSpecs[key] = nil
    local f = NS.Window.Frame()
    local pane = f and f.panes and f.panes[key]
    if pane then pane.built = nil end
end

--- Keep the card (BW-CARD): `{ build(host), show(host, key), hide(host)|nil }` (`hide` takes the built
--- card down while no person is picked), or nil to drop it (the suites).
--- @param spec table|nil
function MW.RegisterCard(spec)
    cardSpec = spec
    local f = NS.Window and NS.Window.Frame()   -- nil at load: modules/Window.lua loads after
    if f and f.cardHost then f.cardHost.built = nil end
end

-- ── construction ────────────────────────────────────────────────────────────────────────────

local function buildTab(strip, key, i)
    local tab = CreateFrame("Button", nil, strip)
    tab:SetSize(K.TAB_W, K.TAB_H)
    tab:SetPoint("LEFT", strip, "LEFT", (i - 1) * (K.TAB_W + K.TAB_GAP), 0)
    tab.label = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tab.label:SetPoint("CENTER", tab, "CENTER", 0, 0)
    tab.label:SetText(TAB_LABEL[key])
    NS.Skin.Tab(tab, { text = tab.label, selected = false })
    tab:SetScript("OnClick", function() MW.SelectTab(key) end)
    NS.Tip.Attach(tab, TAB_TIP[key], TAB_LABEL[key], "chrome")
    return tab
end

-- The empty right pane's line on tab `key`.
local function pickText(key)
    local pick = tabSpecs[key] and tabSpecs[key].pick
    if type(pick) == "function" then pick = pick() end
    return pick or L["Pick a player to see their card."]
end

local function fill(child, host)
    child:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
    child:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
end

-- The hovers over the footer's two lines: the active tab says what they are.
local function hoverFooter(foot)
    for _, side in ipairs({ "left", "right" }) do
        NS.UI.HoverText(foot, foot[side], function()
            local spec = tabSpecs[MW.ActiveTab()]
            return spec and spec.footerTip and spec.footerTip(side)
        end, nil, "chrome")
    end
end

--- Build the strip, the panes and the card host into the shell's frame `f` (modules/Window.lua's
--- build): the strip hangs from `f.top` (which follows the mode strips), the panes fill down to the
--- footer `f.foot`.
--- @param f table
function MW.Build(f)
    local strip = CreateFrame("Frame", nil, f)
    strip:SetPoint("TOPLEFT", f.top, "BOTTOMLEFT", K.INSET, -4)
    strip:SetPoint("TOPRIGHT", f.top, "BOTTOMRIGHT", -K.INSET, -4)
    strip:SetHeight(K.TAB_H)
    f.tabStrip, f.tabs = strip, {}
    for i, key in ipairs(MW.TABS) do f.tabs[key] = buildTab(strip, key, i) end

    local split = NS.SplitPane.New(f)
    -- no line under the tabs (the owner's rule): a little air parts them from the panes' first row,
    -- as it does the panes' last row from the footer
    split:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, -4)
    split:SetPoint("BOTTOMRIGHT", f.foot, "TOPRIGHT", -K.INSET, 4)
    f.split = split

    f.panes = {}
    for _, key in ipairs(MW.TABS) do
        local pane = CreateFrame("Frame", nil, split.left)
        fill(pane, split.left)
        pane.placeholder = NS.UI.PickText(pane, TAB_PLACEHOLDER[key])
        pane:Hide()
        f.panes[key] = pane
    end

    local card = CreateFrame("Frame", nil, split.right)
    fill(card, split.right)
    card.placeholder = NS.UI.PickText(card, pickText(MW.ActiveTab()))
    f.cardHost, f.details = card, {}
    hoverFooter(f.foot)
end

-- ── the paint ───────────────────────────────────────────────────────────────────────────────

local function paintTabs(f, active)
    for key, tab in pairs(f.tabs) do
        local on = key == active
        if tab.bwOn ~= on then
            tab.bwOn = on
            NS.Skin.SetTabSelection(tab, on)
        end
    end
end

-- The footer's two lines: the active tab's `footer` (its left line, and its right one when it
-- answers two), else empty.
local function paintFooter(f, spec, pane)
    local foot = f.foot
    if not (foot and foot.SetLeft) then return end
    local text, right
    if spec and pane.built and spec.footer then text, right = spec.footer(pane) end
    foot:SetLeft(type(text) == "string" and text or "")
    if foot.SetRight then foot:SetRight(type(right) == "string" and right or "") end
end

local function paintPane(f, active)
    for key, pane in pairs(f.panes) do
        pane:SetShown(key == active)
        pane.placeholder:SetShown(tabSpecs[key] == nil)
    end
    local spec, pane = tabSpecs[active], f.panes[active]
    if spec then
        if not pane.built then
            pane.built = true
            if spec.build then spec.build(pane) end
        end
        if spec.refresh then spec.refresh(pane) end
    end
    paintFooter(f, spec, pane)
end

-- The active tab's own detail view, built on its first show; nil when it has none to show.
local function detailFor(f, active)
    local spec = tabSpecs[active] and tabSpecs[active].detail
    if not spec or (spec.has and not spec.has()) then return nil end
    local host = f.details[active]
    if not host then
        host = CreateFrame("Frame", nil, f.split.right)
        fill(host, f.split.right)
        f.details[active] = host
        if spec.build then spec.build(host) end
    end
    return host, spec
end

local function paintCard(card, active)
    if not (cardKey and cardSpec) then
        local p = cardKey and NS.Store.Person(cardKey)
        card.placeholder:SetText(cardKey and (p and p.name or cardKey) or pickText(active))
        card.placeholder:Show()
        return
    end
    card.placeholder:Hide()
    if not card.built then
        card.built = true
        if cardSpec.build then cardSpec.build(card) end
    end
    cardSpec.show(card, cardKey)
end

local function paintRight(f, active)
    if not cardKey and f.cardHost.built and cardSpec and cardSpec.hide then cardSpec.hide(f.cardHost) end
    if f.split.wide then return end   -- the whole pane is hidden
    local host, spec = detailFor(f, active)
    local showDetail = host ~= nil and not cardKey
    for key, d in pairs(f.details) do d:SetShown(showDetail and key == active) end
    f.cardHost:SetShown(not showDetail)
    if showDetail then
        if spec.refresh then spec.refresh(host) end
    else
        paintCard(f.cardHost, active)
    end
end

--- One paint of the body (modules/Window.lua's paint, inside its windowRender bracket): the tabs'
--- selection, the active tab's pane (built on its first show) and the right pane.
--- @param f table
function MW.Paint(f)
    if not f.tabs then return end
    local active = MW.ActiveTab()
    paintTabs(f, active)
    -- before the pane, whose body measures itself
    f.split:SetWide(tabSpecs[active] ~= nil and tabSpecs[active].wide == true)
    paintPane(f, active)
    paintRight(f, active)
end

-- ── the openers ─────────────────────────────────────────────────────────────────────────────

-- Remember `key` as the active tab, first dropping what was selected on a tab being left.
local function moveTo(key)
    local from = MW.ActiveTab()
    window().tab = key
    if from == key then return end
    NS.Debug("UI", "tab %s -> %s", from, key)
    local detail = tabSpecs[from] and tabSpecs[from].detail
    if detail and detail.clear then detail.clear() end
end

--- Make `key` the active tab and remember it. The card is dropped: the right pane shows the tab's own
--- detail view when it has one, else its pick text. An unknown key changes nothing.
--- @param key string
--- @return boolean
function MW.SelectTab(key)
    if not TAB_SET[key] then return false end
    NS.SearchBuilder.Close()   -- it stands over the tab it was opened on
    moveTo(key)
    cardKey = nil
    NS.Window.Render()
    return true
end

-- Expand a folded window, which paints it. Answers whether it was folded.
local function unfold()
    if not NS.Window.IsFolded() then return false end
    NS.Window.ToggleFold()
    return true
end

--- Show the window, on `tab` when it names one (else the remembered tab, a folded window left folded). Refused while stood down
--- (NS.Window.Show's one refusal line).
--- @param tab string|nil
--- @return boolean shown
function MW.Open(tab)
    if not NS.Window.Show() then return false end
    if TAB_SET[tab] then
        MW.SelectTab(tab)
        unfold()
    end
    return true
end

--- Show the window with `key`'s card in the right pane, on `tab` when it names one, else on the tab it is on
--- (from a wide tab, on the Search tab).
--- @param key string
--- @param tab string|nil
--- @return boolean shown
function MW.ShowCard(key, tab)
    if type(key) ~= "string" or key == "" then return false end
    if not NS.Window.Show() then return false end
    NS.SearchBuilder.Close()
    if TAB_SET[tab] then moveTo(tab) end
    local spec = tabSpecs[MW.ActiveTab()]
    if spec and spec.wide then moveTo(WIDE_CARD_TAB) end
    cardKey = key
    NS.Debug("UI", "card of %s", key)
    if not unfold() then NS.Window.Render() end
    return true
end

--- The right pane back to its empty line (or the tab's detail view).
function MW.ClearCard()
    cardKey = nil
    NS.Window.Render()
end

--- Show or hide the window (NS.Window.Toggle: the `toggle` verb, the launcher, the key binding).
--- @return boolean shown
function MW.Toggle() return NS.Window.Toggle() end

-- The shown card follows its person. On this file's own bus target (architecture-§4), which the bus
-- record takes down with the addon and replays on the stand-up (core/Bus.lua).
MW.__ev = NS.NewBusTarget()
if MW.__ev then
    MW.__ev:RegisterMessage(NS.MSG.PERSON_UPDATED, function(_, key)
        if cardKey and (key == nil or key == cardKey) then NS.Window.Render() end
    end)
    MW.__ev:RegisterMessage(NS.MSG.FACTS_READY, function() if cardKey then NS.Window.Render() end end)
end
