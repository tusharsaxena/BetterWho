-- tests/test_everytip.lua: every piece of data on both cards and in the statistics, talents and gear windows says
-- something on hover, walked over test mode's people, whose records hold every kind of figure there is.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local Tip = NS.Tip

local function shown(f) return f ~= nil and f:IsShown() == true end
local function words(fs) return shown(fs) and fs:GetText() or "" end

-- Note in `bare` that `frame` says nothing on hover; `items`: an item's or a spell's own tooltip counts.
local function check(bare, name, frame, seen)
    seen.n = seen.n + 1
    if frame and (frame.link or frame.spell) then return end
    if not (shown(frame) and Tip.Read(frame)) then bare[name] = true end
end

local function rowTips(bare, name, sec, seen)
    for _, kind in ipairs({ "kv", "pairs", "rows", "figures", "cells" }) do
        for _, r in ipairs(sec[kind] or {}) do
            if shown(r) then check(bare, ("%s.%s %s"):format(name, kind, r.k and r.k:GetText() or ""), r, seen) end
        end
    end
end

local function sectionTips(bare, where, id, sec, seen)
    local name = where .. "." .. id
    rowTips(bare, name, sec, seen)
    if words(sec.aside) ~= "" then check(bare, name .. ".aside " .. words(sec.aside), id == "gear" and sec.gapTip or sec.asideTip, seen) end
    if words(sec.lead) ~= "" then check(bare, name .. ".lead", sec.leadTip, seen) end
    if shown(sec.head) then check(bare, name .. ".head", sec.head, seen) end
end

local function cardTips(bare, where, card, seen)
    check(bare, where .. ".header", card.header, seen)
    for id, c in pairs(card.stats.cells) do if shown(c) then check(bare, where .. ".stats." .. id, c, seen) end end
    for id, sec in pairs(card.sections) do if shown(sec) then sectionTips(bare, where, id, sec, seen) end end
end

local function windowTips(bare, key, seen)
    if NS.StatsWindow.Open(key) then
        local f = NS.StatsWindow.Frame()
        for id, sec in pairs(f.sections) do if shown(sec) then sectionTips(bare, "statistics", id, sec, seen) end end
        check(bare, "statistics.age", f.age.over, seen)
    end
    if NS.TalentWindow.Open(key) then
        local f = NS.TalentWindow.Frame()
        for i, t in ipairs(f.trees) do if shown(t) then check(bare, "talents.tree" .. i, t.head, seen) end end
        for _, c in ipairs(f.cells) do if shown(c) then check(bare, "talents.cell", c, seen) end end
        check(bare, "talents.age", f.age.over, seen)
    end
    if NS.GearWindow.Open(key) then
        local f = NS.GearWindow.Frame()
        for slot, r in pairs(f.rows) do if shown(r) then check(bare, "gear.slot" .. slot, r, seen) end end
        for _, id in ipairs({ "level", "gaps", "age" }) do if words(f[id]) ~= "" then check(bare, "gear." .. id, f[id].over, seen) end end
        check(bare, "gear.picture", f.middle, seen)
    end
    NS.Modal.Close()
end

test("everytip: no figure, line, heading's note or age on the cards and in their windows is without a tooltip", function()
    local bare, seen = {}, { n = 0 }
    NS.ToggleTestMode()
    local ok, err = pcall(function()
        for key in pairs(NS.TestData.Root().people) do
            NS.MainWindow.ShowCard(key)
            NS.Popup.Show(key)
            cardTips(bare, "card", NS.Window.Frame().cardHost.card, seen)
            cardTips(bare, "full card", NS.Popup.Frame(), seen)
            windowTips(bare, key, seen)
            if seen.n > 4000 then break end
        end
    end)
    NS.Popup.Hide()
    NS.ToggleTestMode()
    NS.MainWindow.ClearCard()
    NS.Window.Hide()
    if not ok then error(err, 0) end
    local list = {}
    for name in pairs(bare) do list[#list + 1] = name end
    table.sort(list)
    assertTrue(seen.n > 500, "looked at " .. seen.n)
    -- red under: a figure whose words are shown only where they are cut short
    assertEqual(table.concat(list, "\n"), "")
end)

test("everytip: a line says its whole value, a figure its name, and neither shows color codes as words", function()
    local CV = NS.CardView
    local sec = CV.BuildSection(M.UIParent, "Sample")
    CV.PaintLines(sec, { { "Last in", "Durotar" }, { "", "left Sample Vanguard 2 d ago" } }, 72, 300)
    assertEqual(Tip.Read(sec.kv[1]), "Last in: Durotar")
    assertEqual(Tip.Read(sec.kv[2]), "left Sample Vanguard 2 d ago", "a line with no name")
    CV.PaintPairs(sec, { { label = CV.Tinted("text.body", "Rank"), text = "5", tail = " · 2 more" } }, 300)
    assertEqual(Tip.Read(sec.pairs[1]), "Rank: 5 · 2 more")
end)
