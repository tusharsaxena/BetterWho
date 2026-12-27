local _, NS = ...
-- modules/CardSections.lua — NS.CardSections, the one list of a card's sections and their painter: the full
-- card (modules/Card.lua) and the popup card (modules/Popup.lua) show the same ones in the same order, each
-- laid out for its own width. A section the model (modules/CardData.lua) leaves out is hidden.
--
-- THE LAYOUT is a run of CardView.Place calls: every height is counted, none waits on a font string's
-- measure. The header, the tags and the figures stand first, then CS.ORDER.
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

--- The sections under the header, the tags and the figures, in order, on both cards.
CS.ORDER = { "gear", "talents", "professions", "statistics", "pve", "pvp", "whereabouts", "raiderio", "interactions", "note",
    "actions" }

-- ── the painters: each fills its part from the model's section and answers its height ────────

local PAINT = { gear = CV.PaintGear, talents = CV.PaintTalents, whereabouts = CV.PaintWhereabouts }

function PAINT.professions(sec, s, width)
    CV.PaintAge(sec, s)
    return CV.PaintLines(sec, s.rows, KEY_W, width)
end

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
--- `opts.onOpen` Open full card's; `opts.onPopOut`, when there is one, gives the header its Pop out button;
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

--- Paint `key`'s `model` on `card` for a body `width` wide. `card.tagLine` (the full card's line that adds a
--- tag) stands under the tags while `card.tagLineOpen`. Answers the height.
--- @param card table
--- @param key string
--- @param model table
--- @param width number
--- @return number
function CS.Paint(card, key, model, width)
    card.model = model
    local y = CV.Place(card.header, 0, CV.PaintHeader(card.header, model.verdict, width))
    y = CV.Place(card.tags, y, CV.PaintTags(card.tags, key, model.verdict.tags, width))
    if card.tagLine then y = CV.Place(card.tagLine, y, card.tagLineOpen and CV.BOX_H + 6 or 0) end
    y = CV.Place(card.stats, y, CV.PaintStats(card.stats, model.stats, width))
    for _, id in ipairs(CS.ORDER) do
        local sec, s = card.sections[id], CD.Section(model, id)
        y = CV.Place(sec, y, s and PAINT[id](sec, s, width, key, card) or 0)
    end
    return y
end
