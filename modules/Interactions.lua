local _, NS = ...
-- modules/Interactions.lua — NS.Interactions, what the player and one other player did together: the window behind
-- both cards' Interactions, See all (modules/Modal.lua). A line each, newest first: when, what, the details, and
-- the zone and sub-zone, from CardData.Interactions; one whose place was not kept has a muted dash.
--
-- THE CHOICES. All (the groups and the contacts), Groups, Contact, and Seen: every sighting kept, by how it was
-- made, with the level and the guild it told (CardData.Seen). Seeing someone is no interaction, so Seen is never
-- under All. The count beside them is of what is listed. All again for another person.
--
-- LOAD ORDER. After modules/Modal.lua, which it makes its window from, at FILE SCOPE; everything else is reached
-- at CALL time.

NS.Interactions = NS.Interactions or {}
local I = NS.Interactions
local CD = NS.CardData
local L = NS.L

local WIDTH, HEIGHT, BAR_H = 720, 420, 22
local COLS = { { L["When"], 18, L["When it was, the newest first."] },
    { L["What"], 11, L["What it was: a group, a whisper, an invite, a trade or a duel. Under Seen, how you saw them."] },
    { L["Details"], 37, L["What is known of it: how long a group lasted, who whispered whom, or their level and guild."] },
    { L["Where"], 34, L["The zone you were in, then the place in it."] } }
local WHAT = { group = L["Grouped"], whisper = L["Whisper"], invite = L["Invite"], trade = L["Trade"], duel = L["Duel"] }

local FILTERS = {
    { id = "all", label = L["All"], width = 56, tip = L["Groups and contact, without the sightings"],
        none = L["No groups or contact with this player yet"] },
    { id = "group", label = L["Groups"], width = 66, tip = L["Groups only"], none = L["No groups with this player yet"] },
    { id = "contact", label = L["Contact"], width = 70, tip = L["Whispers, invites, trades and duels. The words are never kept."],
        none = L["No contact with this player yet"] },
    { id = "seen", label = L["Seen"], width = 56, tip = L["Every sighting kept, and how you saw them"],
        none = L["No sightings of this player kept"] },
}

local window
local filter, shownKey = FILTERS[1], nil   -- the choice, and whose it is

local function what(r) return r.how or WHAT[r.what] end

local function choose(d)
    filter = d
    if window.IsShown() then window.Open(window.Key()) end
end

local function build(f, body)
    f.filters = {}
    local x = 0
    for _, d in ipairs(FILTERS) do
        local b = NS.UI.Button(body, d.width, d.label, function() choose(d) end,
            { height = BAR_H, tip = d.tip, tipPlace = "chrome" })
        b:SetPoint("TOPLEFT", body, "TOPLEFT", x, 0)
        f.filters[d.id], x = b, x + d.width + 6
    end
    f.count = NS.CardView.Text(body, nil, "text.muted")
    f.count:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, -5)
    f.count:SetJustifyH("RIGHT")
    NS.UI.HoverText(body, f.count, L["How many are listed here. The buttons on the left choose what is."], nil, "chrome")
    f.table = NS.ModalList.New(body, { top = BAR_H + 8, width = WIDTH, cols = COLS,
        cells = function(r) return { NS.ModalList.When(r.t), what(r), r.text, r.place } end,
        tip = function(r)
            local Fact = NS.Tip.Fact
            return NS.Tip.List(Fact(L["When"], NS.ModalList.When(r.t)), Fact(L["What"], what(r), r.how and "sem.info" or nil),
                Fact(L["Details"], r.text), Fact(L["Where"], r.place))
        end })
    f.list, f.empty = f.table.list, f.table.empty
end

-- The lines the choice lists for `key`, and their count.
local function gather(key)
    if filter.id == "seen" then
        local seen = CD.Seen(key)
        return seen, #seen > 0 and I.SightingsText(#seen) or ""
    end
    local all, rows = CD.Interactions(key), {}
    for _, r in ipairs(all.rows) do
        if filter.id == "all" or r.kind == filter.id then rows[#rows + 1] = r end
    end
    return rows, NS.CardSections.CountText(filter.id ~= "contact" and all.groups or 0, filter.id ~= "group" and all.contacts or 0)
end

local function paint(f, _, key)
    local another = key ~= shownKey
    if another then filter, shownKey = FILTERS[1], key end
    for _, d in ipairs(FILTERS) do NS.UI.SetPrimary(f.filters[d.id], d == filter) end
    local rows, count = gather(key)
    f.count:SetText(count)
    NS.ModalList.Fill(f.table, rows, filter.none, another or f.listed ~= filter.id)
    f.listed = filter.id
end

window = NS.Modal.New{
    name = "BetterWhoInteractions", width = WIDTH, height = HEIGHT, build = build, paint = paint,
    title = function(key)
        local p = NS.Store.Person(key)
        return L["Interactions with %s"]:format(p and p.name or key)
    end,
}

I.Open, I.Close, I.IsShown, I.Key, I.Frame = window.Open, window.Close, window.IsShown, window.Key, window.Frame

--- "1 sighting", "12 sightings".
--- @param n number
--- @return string
function I.SightingsText(n) return n == 1 and L["1 sighting"] or L["%d sightings"]:format(n) end
