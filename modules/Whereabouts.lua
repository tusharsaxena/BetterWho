local _, NS = ...
-- modules/Whereabouts.lua: NS.Whereabouts, every kept sighting of one player: the window behind both cards'
-- Whereabouts, See all (modules/Modal.lua). A line each, newest first, from CardData.Seen: when, the zone, the
-- sub-zone, how they were seen, and the level where it differs from the one before. The foot says how many are kept
-- and since when: the retention and the cap a person let older ones go. With none kept it does not open.
--
-- LOAD ORDER. After modules/Modal.lua, which it makes its window from, at FILE SCOPE; everything else is reached
-- at CALL time.

NS.Whereabouts = NS.Whereabouts or {}
local W = NS.Whereabouts
local L = NS.L

local WIDTH, HEIGHT, FOOT_H = 720, 420, 20
local COLS = { { L["When"], 20, L["When you saw them, the newest first."] }, { L["Zone"], 28, L["The zone they were in."] },
    { L["Sub-zone"], 28, L["The place in that zone."] },
    { L["How"], 14, L["How you saw them: /who, a nameplate, your target, a mouseover, your group or an inspect."] },
    { L["Level"], 10, L["Their level then, where it is not the one of the sighting before."] } }

local shownKey

local function build(f, body)
    f.table = NS.ModalList.New(body, { top = 0, bottom = FOOT_H, width = WIDTH, cols = COLS,
        cells = function(r) return { NS.ModalList.When(r.t), r.zone, r.sub, r.how, r.level and tostring(r.level) or false } end,
        tip = function(r)
            local Fact = NS.Tip.Fact
            return NS.Tip.List(Fact(L["When"], NS.ModalList.When(r.t)), Fact(L["Zone"], r.zone), Fact(L["Sub-zone"], r.sub),
                Fact(L["How"], r.how, "sem.info"), Fact(L["Details"], r.text))
        end })
    f.list = f.table.list
    f.kept = NS.CardView.Text(body, nil, "text.muted")
    f.kept:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", 6, 0)
    NS.UI.HoverText(body, f.kept, L["Every sighting of them still in your history. Older ones may have been deleted: the settings say how long one is kept."])
end

local function paint(f, _, key)
    local seen = NS.CardData.Seen(key)
    if #seen == 0 then return false end
    local since = date("%d %b %Y", seen[#seen].t)
    f.kept:SetText(#seen == 1 and L["1 sighting kept, from %s"]:format(since)
        or L["%d sightings kept, since %s"]:format(#seen, since))
    NS.ModalList.Fill(f.table, seen, nil, key ~= shownKey)
    shownKey = key
end

local window = NS.Modal.New{
    name = "BetterWhoWhereabouts", width = WIDTH, height = HEIGHT, build = build, paint = paint,
    title = function(key)
        local p = NS.Store.Person(key)
        return L["Whereabouts of %s"]:format(p and p.name or key)
    end,
}

W.Open, W.Close, W.IsShown, W.Key, W.Frame = window.Open, window.Close, window.IsShown, window.Key, window.Frame
