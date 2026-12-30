local _, NS = ...
-- modules/CardSections.lua — NS.CardSections, the one list of a card's sections and their painter: the window
-- card (modules/Card.lua) and the full card (modules/Popup.lua) show the same ones, each
-- laid out for its own width.
--
-- WITH NOTHING TO DRAW a block that a scan fills says which it is: not read yet, or read and empty (NS.ScanState.Words).
-- Whereabouts, on the full card, says that it knows none. Any other section the model (modules/CardData.lua) leaves out
-- is hidden, and so is every one of a stranger's: the bar over their card says it for all of them.
--
-- THE LAYOUT is a run of CardView.Place calls: every height is counted, none waits on a font string's
-- measure, but for the line of the scan bar, which wraps. The header, the scan bar (modules/ScanBar.lua), the tags and
-- the figures stand first, then CS.ORDER, or CS.ROWS for the full card of
-- anyone but a stranger (CS.IsWide).
--
-- THE HEADER STAYS. It stands at the top of the card's own frame, and everything else in the part of the card's
-- scroller that scrolls, which starts under it.
--
-- THE ROWS. Both blocks of a row start at one height, and the next row under the taller. Every block has its place, and
-- each is at least as high as the most it usually holds (room), so a block stands at the same height for everyone, read
-- or not. One that holds more moves the rows under it down.
--
-- WHAT OPENS MORE. Gear, Talents, Statistics, Whereabouts and Interactions each have a link on their heading line that
-- opens a window over the card (modules/GearWindow.lua, TalentWindow.lua, StatsWindow.lua, Whereabouts.lua, Interactions.lua) for the same person,
-- which closes with the card's own window (`opts.owner`, modules/Modal.lua).
--
-- LOAD ORDER. After modules/CardView.lua and modules/CardData.lua, its file-scope upvalues, and modules/Statistics.lua,
-- whose NONE_TIP it reads at FILE SCOPE; NS.ScanBar and NS.ScanState are read at CALL time. modules/Card.lua and modules/Popup.lua call it at CALL time.

NS.CardSections = NS.CardSections or {}
local CS = NS.CardSections
local CD, CV = NS.CardData, NS.CardView
local L = NS.L

local KEY_W, DAY_W = 72, 48

--- The sections under the header, the tags and the figures, in the order one column has them. A new one goes in
--- CS.ROWS too.
CS.ORDER = { "gear", "talents", "professions", "statistics", "pve", "pvp", "whereabouts", "raiderio", "interactions", "note",
    "actions" }

--- The same sections as the full card stands them: each row its blocks from left to right, two of about one height, a
--- block one section or several under each other.
CS.ROWS = {
    { { "gear" } },
    { { "talents" }, { "professions" } },
    { { "statistics" }, { "pve" } },
    { { "whereabouts" }, { "pvp" } },
    { { "interactions" } },
    { { "raiderio" } },
    { { "note" } },
    { { "actions" } },
}

-- The line a block with nothing has under its words: a client can hide a player's kills.
local NONE_TIP = { pve = NS.Statistics.NONE_TIP }

-- The lines or the rows of bars each block has room for: the most it holds for nearly everyone.
local LINES = { statistics = 4, pvp = 3, whereabouts = 4, interactions = CD.INTERACTION_ROWS + 1 }
local TREES, SKILLS, PVE = 3, 5, 5

-- The least height of the full card's block `id`, `width` wide.
local function room(id, width)
    if id == "gear" then return CV.GearHeight(width) end
    if id == "talents" then return CV.BarsHeight(TREES, CV.TreesTop(NS.Compat.ForClient({ "retail" }) == true)) end
    if id == "professions" then return CV.BarsHeight(SKILLS, CV.TITLE) end
    local lines = id == "pve" and math.min(PVE, #NS.Statistics.Config().pve) or LINES[id]
    return lines and CV.LinesHeight(lines) or 0
end

--- Whether the full card of `model` is wide, its blocks two abreast (CS.ROWS): everyone's but a stranger's.
--- @param model table
--- @return boolean
function CS.IsWide(model) return not model.stranger end

-- ── the painters: each fills its part from the model's section and answers its height ────────

local PAINT = { talents = CV.PaintTalents, professions = CV.PaintProfessions, whereabouts = CV.PaintWhereabouts }

function PAINT.gear(sec, s, width, _, card) return CV.PaintGear(sec, s, width, card.wide and 1 or 2) end

function PAINT.pvp(sec, s, width)
    CV.PaintAge(sec, s)
    return CV.PaintPairs(sec, s.rows, width)
end

function PAINT.statistics(sec, s, width)
    CV.ShowLink(sec, true)
    local h = PAINT.pvp(sec, s, width)
    return #s.rows > 0 and h or CV.ShowNone(sec, L["See all has every figure read"])
end
PAINT.pve = PAINT.pvp

function PAINT.raiderio(sec, s, width)
    CV.PaintAside(sec, L["from Raider.IO"], L["What the Raider.IO addon knows about them"])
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
    CV.PaintAside(sec, CS.CountText(s.groups, s.contacts), { NS.Tip.Fact(L["Groups together"], tostring(s.groups)),
        NS.Tip.Fact(L["Whispers, trades, invites and duels"], tostring(s.contacts)) })
    CV.ShowLink(sec, any)
    CV.PaintLead(sec, s.lead, s.lead and { s.lead, L["From every sighting, group and contact kept."] })
    local list = {}
    for i, r in ipairs(s.rows) do list[i] = { r.day, r.line, tip = NS.Tip.List(NS.Tip.Fact(r.day, r.text), NS.Tip.Fact(L["Place"], r.place)) } end
    local h = CV.PaintLines(sec, list, DAY_W, width)
    return any and h or CV.ShowNone(sec, L["No groups or contact with this player yet"])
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

--- Build every part of a card, kept on `card`: `header` into `host`, and `scan`, `tags`, `stats` and `sections` by id into
--- the content of `card.scroller`, the host's own (CardView.Scroller).
--- `opts.key()` answers the person a click is for; `opts.actions` are the buttons' ids (Card.BuildActions) and
--- `opts.onOpen` Open in History's; `opts.onPopOut`, when there is one, gives the header its Pop out button;
--- `opts.shortForm` are the actions left out for a stranger; `opts.owner` is the card's window, NS.Window or
--- NS.Popup; `opts.repaint` paints the whole card again (NS.ScanBar).
--- @param card table
--- @param host table
--- @param opts table
function CS.Build(card, host, opts)
    local parent = card.scroller.content
    local function on(fn)
        return function()
            local key = opts.key()
            if key then fn(key) end
        end
    end
    card.shortForm = opts.shortForm
    card.header = CV.BuildHeader(host, opts.onPopOut and on(opts.onPopOut), function(stars)
        on(function(key) NS.Store.SetRating(key, stars) end)()
    end)
    card.scan = NS.ScanBar.Build(parent, opts.owner.IsShown, opts.repaint)
    card.tags, card.stats = CV.BuildTags(parent), CV.BuildStats(parent)
    card.sections = {
        gear         = CV.BuildGear(parent, on(function(key) NS.GearWindow.Open(key, opts.owner) end)),
        talents      = CV.BuildTalents(parent, on(function(key) NS.Card.Run("talents", key) end),
            on(function(key) NS.TalentWindow.Open(key, opts.owner) end)),
        professions  = CV.BuildSection(parent, L["Professions"]),
        statistics   = linked(parent, L["Statistics"], L["See all"],
            L["Every statistic read, boss kills included"],
            on(function(key) NS.StatsWindow.Open(key, opts.owner) end)),
        pve          = CV.BuildSection(parent, L["PvE"]),
        pvp          = CV.BuildSection(parent, L["PvP"]),
        whereabouts  = CV.BuildWhereabouts(parent, on(function(key) NS.Whereabouts.Open(key, opts.owner) end)),
        raiderio     = CV.BuildSection(parent, L["Raider.IO"]),
        interactions = linked(parent, L["Interactions"], L["See all"],
            L["Every group, whisper, invite, trade and duel with this player, with time and place"], on(function(key) NS.Interactions.Open(key, opts.owner) end)),
        note         = CV.BuildNote(parent),
        actions      = NS.Card.BuildActions(parent, opts.actions, opts.key, opts.onOpen),
    }
end

-- What the block `sec` of `id` says with nothing to draw (WITH NOTHING TO DRAW). Answers its height, 0 for one left out.
local function paintEmpty(card, sec, id)
    if card.model.stranger then return 0 end
    local words, token = NS.ScanState.Words(card.model.scan, id)
    if not words and id == "whereabouts" and card.wide then words = L["No whereabouts known"] end
    if not words then return 0 end
    return CV.PaintNone(sec, words, token, card.model.scan.parts[id] == "none" and NONE_TIP[id] or nil)
end

-- Paint the section `id` of `card` and place it `y` down, `x` in and `w` wide in a column, else across the card. On the
-- full card it has its place whatever it holds (THE ROWS). Answers the `y` under it.
local function place(card, id, y, x, w)
    local sec, s, width = card.sections[id], CD.Section(card.model, id), w or card.width
    CV.ShowNone(sec, nil)
    local h
    if s then h = PAINT[id](sec, s, width, card.model.key, card) else h = paintEmpty(card, sec, id) end
    if card.wide and h > 0 then h = math.max(h, room(id, width)) end
    return CV.Place(sec, y, h, x, w)
end

-- The blocks `ids` one under the other from `y`.
local function run(card, ids, y, x, w)
    for _, id in ipairs(ids) do y = place(card, id, y, x, w) end
    return y
end

-- One of CS.ROWS from `y`.
local function paintRow(card, row, y)
    local left, right, half = row[1], row[2], card.width / 2
    if not right then return run(card, left, y) end
    return math.max(run(card, left, y, 0, half), run(card, right, y, half, half))
end

--- Paint `key`'s `model` on `card` for a body `width` wide. `card.tagLine` (the window card's line that adds a
--- tag) stands under the tags while it is open for them (modules/Drafts.lua). Answers the height of what scrolls and the header's.
--- @param card table
--- @param key string
--- @param model table
--- @param width number
--- @param wide boolean|nil two abreast (CS.ROWS)
--- @return number, number
function CS.Paint(card, key, model, width, wide)
    card.model, card.wide, card.width = model, wide == true, width
    local top = CV.Place(card.header, 0, CV.PaintHeader(card.header, model.verdict, width))
    card.scroller:SetHead(card.header, top)
    local y = CV.Place(card.scan, 0, NS.ScanBar.Paint(card.scan, key, model.scan, width))
    y = CV.Place(card.tags, y, CV.PaintTags(card.tags, key, model.verdict.tags, width))
    if card.tagLine then y = CV.Place(card.tagLine, y, NS.Card.PaintTagLine(card.tagLine, key)) end
    y = CV.Place(card.stats, y, CV.PaintStats(card.stats, model.stats, width))
    if not wide then return run(card, CS.ORDER, y), top end
    for _, row in ipairs(CS.ROWS) do y = paintRow(card, row, y) end
    return y, top
end
