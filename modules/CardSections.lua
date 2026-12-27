local _, NS = ...
-- modules/CardSections.lua — NS.CardSections, the one list of a card's sections and their painter: the window
-- card (modules/Card.lua) and the full card (modules/Popup.lua) show the same ones, each
-- laid out for its own width. A section the model (modules/CardData.lua) leaves out is hidden.
--
-- THE LAYOUT is a run of CardView.Place calls: every height is counted, none waits on a font string's
-- measure. The header, the tags and the figures stand first, then CS.ORDER, or CS.COLUMNS for a full card with
-- enough to show in two (CS.IsWide).
--
-- WHAT OPENS MORE. Talents, Statistics, PvE, Whereabouts and Interactions each have a link on their heading line that
-- opens a window over the card (modules/TalentWindow.lua, StatsWindow.lua, Whereabouts.lua, Interactions.lua) for the same person,
-- which closes with the card's own window (`opts.owner`, modules/Modal.lua).
--
-- LOAD ORDER. After modules/CardView.lua and modules/CardData.lua, its file-scope upvalues;
-- modules/Card.lua and modules/Popup.lua call it at CALL time.

NS.CardSections = NS.CardSections or {}
local CS = NS.CardSections
local CD, CV = NS.CardData, NS.CardView
local L = NS.L

local KEY_W, DAY_W = 72, 48

--- The sections under the header, the tags and the figures, in the order one column has them. A new one goes in
--- CS.COLUMNS too.
CS.ORDER = { "gear", "talents", "professions", "statistics", "pve", "pvp", "whereabouts", "raiderio", "interactions", "note",
    "actions" }

--- The same sections as the full card stands them in two columns: `top` and `foot` across, the longer column
--- deciding where `foot` starts.
CS.COLUMNS = {
    top = { "gear" },
    left = { "talents", "professions", "whereabouts" },
    right = { "statistics", "pve", "pvp", "raiderio", "interactions" },
    foot = { "note", "actions" },
}

--- Whether `model` has enough for two columns: something on each side besides the whereabouts and the
--- interactions, which everyone seen has.
--- @param model table
--- @return boolean
function CS.IsWide(model)
    local function any(ids)
        for _, id in ipairs(ids) do
            if id ~= "whereabouts" and id ~= "interactions" and CD.Section(model, id) then return true end
        end
        return false
    end
    return any(CS.COLUMNS.left) and any(CS.COLUMNS.right)
end

-- ── the painters: each fills its part from the model's section and answers its height ────────

local PAINT = { talents = CV.PaintTalents, professions = CV.PaintProfessions, whereabouts = CV.PaintWhereabouts }

function PAINT.gear(sec, s, width, _, card) return CV.PaintGear(sec, s, width, card.wide and 1 or 2) end

function PAINT.pvp(sec, s, width)
    CV.PaintAge(sec, s)
    return CV.PaintPairs(sec, s.rows, width)
end

function PAINT.statistics(sec, s, width)
    CV.ShowLink(sec, true)
    return PAINT.pvp(sec, s, width)
end
PAINT.pve = PAINT.statistics

function PAINT.raiderio(sec, s, width)
    sec.aside:SetText(L["from Raider.IO"])
    local score = s.score and (s.role and ("%d · %s"):format(s.score, s.role) or tostring(s.score))
    return CV.PaintLines(sec, {
        { L["M+ score"], score }, { L["Best run"], s.best }, { L["Raid"], s.raid },
        { L["Main"], s.main and L["M+ %d"]:format(s.main) },
    }, KEY_W, width)
end

--- "3 groups · 1 contact", without the one there is none of; "" for neither.
--- @param groups number
--- @param contacts number
--- @return string
function CS.CountText(groups, contacts)
    local parts = {}
    if groups > 0 then parts[1] = groups == 1 and L["1 group"] or L["%d groups"]:format(groups) end
    if contacts > 0 then parts[#parts + 1] = contacts == 1 and L["1 contact"] or L["%d contacts"]:format(contacts) end
    return table.concat(parts, " · ")
end

function PAINT.interactions(sec, s, width)
    local any = #s.rows > 0
    sec.aside:SetText(CS.CountText(s.groups, s.contacts))
    CV.ShowLink(sec, any)
    sec.none:SetShown(not any)
    local list = {}
    for i, r in ipairs(s.rows) do list[i] = { r.day, r.line } end
    local h = CV.PaintLines(sec, list, DAY_W, width)
    return any and h or h + CV.LINE
end

function PAINT.note(sec, s, _, key) return CV.PaintNote(sec, key, s.text) end

function PAINT.actions(sec, _, width, _, card)
    return NS.Card.PaintActions(sec, card.shortForm and card.model.stranger and card.shortForm or nil, width)
end

-- ── build and paint ─────────────────────────────────────────────────────────────────────────

local function linked(parent, title, words, tip, onClick)
    local sec = CV.BuildSection(parent, title)
    CV.AddLink(sec, words, tip, onClick)
    return sec
end

local function buildInteractions(parent, onClick)
    local sec = linked(parent, L["Interactions"], L["See all"],
        L["Every group, whisper, invite, trade and duel with this player, with time and place"], onClick)
    sec.none = CV.Text(sec, nil, "text.muted")
    sec.none:SetPoint("TOPLEFT", sec, "TOPLEFT", CV.PAD, -CV.TITLE)
    sec.none:SetText(L["No groups or contact with this player yet"])
    return sec
end

--- Build every part of a card into `parent`, kept on `card`: `header`, `tags`, `stats` and `sections` by id.
--- `opts.key()` answers the person a click is for; `opts.actions` are the buttons' ids (Card.BuildActions) and
--- `opts.onOpen` Open in History's; `opts.onPopOut`, when there is one, gives the header its Pop out button;
--- `opts.shortForm` are the actions left out for a stranger; `opts.owner` is the card's window, NS.Window or
--- NS.Popup.
--- @param card table
--- @param parent table
--- @param opts table
function CS.Build(card, parent, opts)
    local function on(fn)
        return function()
            local key = opts.key()
            if key then fn(key) end
        end
    end
    card.shortForm = opts.shortForm
    card.header = CV.BuildHeader(parent, opts.onPopOut and on(opts.onPopOut), function(stars)
        on(function(key) NS.Store.SetRating(key, stars) end)()
    end)
    card.tags, card.stats = CV.BuildTags(parent), CV.BuildStats(parent)
    local function openStatistics() on(function(key) NS.StatsWindow.Open(key, opts.owner) end)() end
    card.sections = {
        gear         = CV.BuildGear(parent),
        talents      = CV.BuildTalents(parent, on(function(key) NS.Card.Run("talents", key) end),
            on(function(key) NS.TalentWindow.Open(key, opts.owner) end)),
        professions  = CV.BuildSection(parent, L["Professions"]),
        statistics   = linked(parent, L["Statistics"], L["See all"],
            L["Every statistic read, boss kills included"], openStatistics),
        pve          = linked(parent, L["PvE"], L["See all"],
            L["Every statistic read, boss kills included"], openStatistics),
        pvp          = CV.BuildSection(parent, L["PvP"]),
        whereabouts  = CV.BuildWhereabouts(parent, on(function(key) NS.Whereabouts.Open(key, opts.owner) end)),
        raiderio     = CV.BuildSection(parent, L["Raider.IO"]),
        interactions = buildInteractions(parent, on(function(key) NS.Interactions.Open(key, opts.owner) end)),
        note         = CV.BuildNote(parent),
        actions      = NS.Card.BuildActions(parent, opts.actions, opts.key, opts.onOpen),
    }
end

--- Paint `key`'s `model` on `card` for a body `width` wide. `card.tagLine` (the window card's line that adds a
--- tag) stands under the tags while `card.tagLineOpen`. Answers the height.
--- @param card table
--- @param key string
--- @param model table
--- @param width number
--- @param wide boolean|nil in two columns (CS.COLUMNS)
--- @return number
function CS.Paint(card, key, model, width, wide)
    card.model, card.wide = model, wide == true
    local y = CV.Place(card.header, 0, CV.PaintHeader(card.header, model.verdict, width))
    y = CV.Place(card.tags, y, CV.PaintTags(card.tags, key, model.verdict.tags, width))
    if card.tagLine then y = CV.Place(card.tagLine, y, card.tagLineOpen and CV.BOX_H + 6 or 0) end
    y = CV.Place(card.stats, y, CV.PaintStats(card.stats, model.stats, width))
    -- `ids` one under the other from `top`, in a column when `w` is given
    local function run(ids, top, x, w)
        for _, id in ipairs(ids) do
            local sec, s = card.sections[id], CD.Section(model, id)
            top = CV.Place(sec, top, s and PAINT[id](sec, s, w or width, key, card) or 0, x, w)
        end
        return top
    end
    if not wide then return run(CS.ORDER, y) end
    local half = width / 2
    y = run(CS.COLUMNS.top, y)
    y = math.max(run(CS.COLUMNS.left, y, 0, half), run(CS.COLUMNS.right, y, half, half))
    return run(CS.COLUMNS.foot, y)
end
