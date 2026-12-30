local _, NS = ...
-- modules/CardData.lua — NS.CardData, the character card's model (BW-CARD, spec §5; owner-approved
-- inputs/mockups/card.html), pure over the store: CardData.Build(key) answers what the card shows,
-- section by section, and modules/Card.lua draws it. The full card (BW-POPUP) reads the same model.
--
-- THE SECTIONS, in the card's order: verdict (always; what the card's header and tags draw), gear, talents,
-- professions, statistics, pve, pvp, whereabouts, raiderio, interactions, note (always), actions (always). A section with
-- no data is LEFT OUT of `model.sections`, never handed over empty; `model.scan` (NS.ScanState.Of) then says whether that
-- part was read, which modules/CardSections.lua writes in its place. The note and the actions stay for everyone, a never-seen player included (builder's
-- call): the note section is where a note is written, so hiding it while empty would leave no way to write
-- the first one, and the actions need no history. Interactions stay for everyone seen, to say there are none.
--
-- THE HEADER AND THE TAGS (`verdict`): name, `titled` (the name in its title's stored pattern, nil without
-- one), realm, "Level 60 Orc Warrior (Arms)" (no specialization when its name is the class's, as WoW
-- Forever's class-wide one is), the guild and the rank in it, `faction` (its name, only when it is not the
-- player's own), `rating` (their stars, nil for none), `kept` (their key while the clean-up never deletes them,
-- NS.StoreKeep), and the tags in this order: Grouped N× (Better Who's own group record, spec §6.6), M+
-- <score> (Raider.IO's, else the client's own rating), New to you (no history before today:
-- modules/SearchTab.lua's Known), then the player's own
-- tags with their tone (good, caution, bad), among them the ones Better Who added from a role (info). Each
-- tag has its tooltip, `tip`.
--
-- THE FIGURES, `stats` = { seen, last, known, ilvl }, each { text, tip } and nil while not known: how
-- often the person was seen (NS.Store.SeenCount), how long since, how long they have been known, and the
-- last inspect's item level.
--
-- GEAR has every slot of NS.Inspect.GEAR_SLOTS in `slots`, in that order, each { slot, state, link }:
-- "item", "empty", "pending" (not loaded yet), or "unknown", a slot an inspect stored before the states
-- were kept has no link for. `loaded` counts the slots not pending. `gaps` = { empty, bare }, nil with none, and `gap` on
-- the slots they are in, are NS.PersonFacts.Gaps' ("bare": an item without an enchant); the gear window has neither.
--
-- WHAT NS.PersonFacts KNOWS stands where it belongs, left out with nothing to say: the item level's `token` and `note`,
-- `verdict.guildMet`, the whereabouts' `left`, the PvE section's first row, and the interactions' `lead`.
--
-- EVERY `tip` is what NS.Tip.Attach takes: a sentence, or the lines of core/Tip.lua's style.
--
-- TALENTS, from an inspect: `trees` = { { name, icon, points, share, tip } } in the client's order,
-- `tip` (every tree in full), `loadout`, whether there is a
-- string to copy (Retail alone: WoW Forever's opens in the game's window and can be imported nowhere), and `open`, whether the talent window has them. The section stays for the string alone.
-- `build` = { text, level } is a stored build no older than the trees on the card, for the game's own window (modules/TalentLink.lua).
-- The trees are NS.Talents.For's, and so is WoW Forever's split (31/0/20), which ends the header's line as the
-- specialization does on Retail.
--
-- STATISTICS, PVE AND PROFESSIONS are NS.Statistics.For's. The `rows` of the first two are its `summary` and `pve`,
-- { { label, text, tip } }. Statistics has See all, the only way to the statistics window, so it is there whenever
-- anything was read, its `rows` empty with no summary line.
-- Professions' are { { key, value, tip = } }, Primary and Secondary, each on one line ("Mining 300 · Blacksmithing 285")
-- and only where there is one; the tip has a profession on each line.
--
-- INTERACTIONS: every group and contact with the person, newest first (CardData.Interactions, the interactions
-- window's rows too); the section has the first INTERACTION_ROWS. A sighting is none: CardData.Seen lists them, for
-- the window's Seen and for the whereabouts window. `seen`, on the whereabouts: whether there is one.
--
-- `age`, on the talents, the professions, the statistics, PvE and PvP: how long ago they were read, only when that was before the
-- gear was (an inspect that could not ask for them keeps the last ones); nil when they are as new as the gear.
--
-- PVP: `rows` = { { label, text, tip } }, unknown ones left out, from the inspect and from the statistics: the section
-- is there when either has something, and dated by the older of those it shows. The one number the inspect hands over is
-- the honor level on Retail and the PvP rank on WoW Forever; the ratings are Retail's. The honorable kills are one row,
-- Lifetime kills: the inspect's, or the statistic where that has none. The battlegrounds are the statistics'.
--
-- RAIDER.IO (Retail, optional). NS.Compat.RaiderIOProfile hands over Raider.IO's own profile table;
-- this file reads it DEFENSIVELY (builder's call): every field is checked for type before it is used,
-- and a profile with nothing to render, a missing field or a raise inside Raider.IO is a missing
-- source, so the section hides. The fields read are Raider.IO's public profile shape:
-- mythicKeystoneProfile (hasRenderableData, currentScore, mainCurrentScore, mplusCurrent.roles,
-- sortedDungeons[1] with dungeon, level, chests) and raidProfile (sortedProgress or progress, each
-- entry's progress with raid, difficulty, progress). The owner's smoke confirms them on a live install.
--
-- THE CLOCK is CardData.now (time()), a field so the suites can hold it still.
--
-- LOAD ORDER. After modules/Store.lua, modules/Groups.lua and modules/SearchTab.lua, which it reads at
-- CALL time; before modules/Card.lua, which draws its model.

NS.CardData = NS.CardData or {}
local CD = NS.CardData
local L = NS.L

local MIN, HOUR, DAY = 60, 3600, 86400
-- The cards list at most this many interactions.
CD.INTERACTION_ROWS = 3
-- Often in names at most this many zones.
CD.USUAL_ZONES = 3

CD.TONES = { "good", "caution", "bad" }
local TONE_SET = { good = true, caution = true, bad = true }
local ROLE_LABEL = { tank = L["Tank"], healer = L["Healer"], dps = L["DPS"] }
-- The PvP ratings an inspect can hold, in the card's order.
local RATINGS = { { "v2", L["2v2"] }, { "v3", L["3v3"] }, { "rbg", L["Rated battleground"] },
    { "shuffle", L["Solo shuffle"] }, { "blitz", L["Blitz"] } }
local DIFFICULTY_LETTER = { "N", "H", "M" }

--- The clock (seconds, time()). A field so the suites can hold it still.
--- @return number
function CD.now() return time() end

--- Whether `tone` is one of CD.TONES.
--- @param tone any
--- @return boolean
function CD.IsTone(tone) return TONE_SET[tone] == true end

-- ── text ────────────────────────────────────────────────────────────────────────────────────

--- A span of seconds as the card writes it: "12 min", "3 h", "9 d", "4 months".
--- @param secs number
--- @return string
function CD.Span(secs)
    secs = math.max(0, secs or 0)
    if secs < HOUR then return L["%d min"]:format(math.max(1, math.floor(secs / MIN))) end
    if secs < DAY then return L["%d h"]:format(math.floor(secs / HOUR)) end
    if secs < 60 * DAY then return L["%d d"]:format(math.floor(secs / DAY)) end
    return L["%d months"]:format(math.floor(secs / (30 * DAY)))
end

--- CD.Span with the minutes past the hour: "1 h 4 min".
--- @param secs number
--- @return string
function CD.SpanFine(secs)
    local m = math.floor(secs % HOUR / MIN)
    if secs < HOUR or secs >= DAY or m == 0 then return CD.Span(secs) end
    return L["%d h %d min"]:format(math.floor(secs / HOUR), m)
end

--- How long ago `t` was: "now" under a minute, else "<span> ago". Nil for a missing time.
--- @param t number|nil
--- @param now number|nil
--- @return string|nil
function CD.Age(t, now)
    if type(t) ~= "number" then return nil end
    now = now or CD.now()
    local secs = now - t
    if secs < MIN then return L["now"] end
    return L["%s ago"]:format(CD.Span(secs))
end

local function blank(v) return v == nil or v == "" end

-- A stored field as the type it should be, else nil (Raider.IO's tables too).
local function num(v) return type(v) == "number" and v or nil end
local function tbl(v) return type(v) == "table" and v or nil end
local function str(v) return type(v) == "string" and v ~= "" and v or nil end

local function day(t) return date("%d %b", t) end

-- ── the header and the tags ─────────────────────────────────────────────────────────────────

-- "Level 60 Orc Warrior (Arms)", each part only when known, and the same as the header's tooltip's facts.
local function identity(key, p)
    local parts = {}
    if p.level then parts[#parts + 1] = L["Level %d"]:format(p.level) end
    if p.race then parts[#parts + 1] = p.race end
    local class = p.class and NS.Compat.ClassName(p.class)
    if class then parts[#parts + 1] = class end
    local spec = p.inspect and NS.Compat.SpecName(p.inspect.spec)
    local read = NS.Talents.For(key)
    local build = spec and spec ~= class and spec or read and read.split
    if build then parts[#parts + 1] = "(" .. build .. ")" end
    local Fact = NS.Tip.Fact
    return table.concat(parts, " "), NS.Tip.List(Fact(L["Level"], p.level and tostring(p.level)), Fact(L["Race"], p.race),
        Fact(L["Class"], class or nil, NS.Tip.Class(p.class)), Fact(L["Talents"], build or nil))
end

-- The display name for a key with no person: the part before the realm.
local function nameFromKey(key)
    if NS.Compat.RegionalNames() then return key end
    return key:match("^([^%-]+)") or key
end

local function groupedTag(key, now)
    local n, last = NS.Groups.Count(key)
    if n == 0 then return nil end
    local newest = NS.Groups.For(key)[1]
    local when = CD.Age(last, now) or ""
    if newest and newest.where then when = when .. ", " .. newest.where end
    return { kind = "grouped", tone = "good", text = L["Grouped %d×"]:format(n),
        tip = NS.Tip.List(NS.Tip.Fact(L["Grouped with you"], NS.Shared.Times(n)), NS.Tip.Fact(L["Last time"], when)) }
end

-- `name` wearing `p`'s title (NS.Store.Titled, the one reader of a stored title), or nil with none.
local function titled(p, name)
    local whole = NS.Store.Titled(p, name)
    return whole ~= name and whole or nil
end

-- The faction's name as the client writes it, for someone not on the player's own side; else nil.
local function otherFaction(token)
    local own = NS.Compat.UnitFaction("player")
    if not (str(token) and own) or token == own then return nil end
    return str(NS.Compat.GlobalString("FACTION_" .. token:upper())) or token
end

-- The M+ tag: Raider.IO's score, else the rating the client gave when it was last read.
local function mplusTag(p, rio)
    local mine = tbl(p.mplus)
    local score, label, source, age = rio and rio.score, L["Mythic+ score"], L["Raider.IO"], nil
    if not score then
        score, label, source = mine and num(mine.score), L["Mythic+ rating"], L["The game"]
        age = mine and CD.Age(mine.t)
    end
    if not score or score <= 0 then return nil end
    score = math.floor(score + 0.5)
    local Fact = NS.Tip.Fact
    return { kind = "mplus", tone = "info", text = L["M+ %d"]:format(score),
        tip = NS.Tip.List(Fact(label, tostring(score)), Fact(L["Source"], source, "sem.info"), Fact(L["Read"], age)) }
end

--- The tags on the person `p` as chips: the ones the player added and the roles Better Who did. Each has the
--- `index` that removes it.
--- @param p table
--- @return table[]
function CD.OwnTags(p)
    local out = {}
    for i, t in ipairs(p.tags or {}) do
        out[i] = { kind = "own", index = i, tone = t.auto and "info" or TONE_SET[t.tone] and t.tone or "good", text = t.text,
            tip = t.auto and { L["Added from the role they had."], NS.Tip.Hint(L["Click to remove it, and it stays off."]) }
                or { L["A tag you added."], NS.Tip.Hint(L["Click to remove it."]) } }
    end
    return out
end

-- Whether anything keeps `p`: not a guest, whom the store does not have.
local function isKept(key, p) return NS.Store.World().people[key] == p and NS.StoreKeep.Keeps(p) end

local function verdict(key, p, rio, now)
    local v = { tags = {}, rating = NS.Store.RatingOf(p) }
    if not p then
        v.name, v.line, v.stranger = nameFromKey(key), L["Never seen"], true
        return v
    end
    v.name, v.classToken = p.name or nameFromKey(key), p.class
    if not NS.Compat.RegionalNames() then v.realm = p.realm end
    v.line, v.facts = identity(key, p)
    -- a bare record made by a note is still someone never seen
    if v.line == "" and NS.Store.SeenCount(key) == 0 then v.line, v.stranger = L["Never seen"], true end
    if not blank(p.guild) then v.guild, v.guildRank = p.guild, str(p.guildRank) end
    local met = v.guild and NS.PersonFacts.GuildMet(key)
    v.guildMet = met and met.n > 1 and met.n or nil   -- the only one you met of it is no news
    v.titled, v.faction = titled(p, v.name), otherFaction(p.faction)
    v.kept = isKept(key, p) and key or nil
    local tags = v.tags
    tags[#tags + 1] = groupedTag(key, now)
    tags[#tags + 1] = mplusTag(p, rio)
    if not NS.SearchTab.Known(key, now) then tags[#tags + 1] = { kind = "new", tone = "info", text = L["New to you"],
        tip = L["You have no record of this player from before today"] } end
    for _, t in ipairs(CD.OwnTags(p)) do tags[#tags + 1] = t end
    return v
end

-- ── Raider.IO (read defensively, see the header) ────────────────────────────────────────────

local function rioRole(mk)
    local cur = tbl(mk.mplusCurrent)
    local roles = cur and tbl(cur.roles)
    local first = roles and tbl(roles[1])
    local role = first and str(first[1])
    return role and ROLE_LABEL[role] or nil
end

local function rioBest(mk)
    local list = tbl(mk.sortedDungeons)
    local run = list and tbl(list[1])
    local level = run and num(run.level)
    if not (level and level > 0) then return nil end
    local d = tbl(run.dungeon)
    local name = d and (str(d.name) or str(d.shortName)) or "?"
    local timed = (num(run.chests) or 0) > 0
    return (timed and L["+%d %s (timed)"] or L["+%d %s"]):format(level, name)
end

local function rioRaid(rp)
    local list = tbl(rp.sortedProgress) or tbl(rp.progress)
    local e = list and tbl(list[1])
    local pr = e and (tbl(e.progress) or e)
    local raid = pr and tbl(pr.raid)
    local killed, total = pr and num(pr.progress), raid and num(raid.bossCount)
    if not (killed and total and killed > 0) then return nil end
    local letter = DIFFICULTY_LETTER[num(pr.difficulty) or 0] or ""
    local name = str(raid.name) or str(raid.shortName) or ""
    return (("%d/%d %s %s"):format(killed, total, letter, name):gsub("%s+", " "):gsub("%s$", ""))
end

--- Raider.IO's profile read into { score, role, best, raid, main }, or nil when it has nothing to show.
--- @param prof table|nil Raider.IO's profile
--- @return table|nil
function CD.ReadRaiderIO(prof)
    if type(prof) ~= "table" then return nil end
    local out = {}
    local mk = tbl(prof.mythicKeystoneProfile)
    if mk and mk.hasRenderableData ~= false then
        local score = num(mk.currentScore)
        if score and score > 0 then out.score = math.floor(score + 0.5) end
        out.role, out.best = rioRole(mk), rioBest(mk)
        local main = num(mk.mainCurrentScore)
        if main and out.score and main > out.score then out.main = math.floor(main + 0.5) end
    end
    local rp = tbl(prof.raidProfile)
    if rp then out.raid = rioRaid(rp) end
    if not (out.score or out.best or out.raid) then return nil end
    return out
end

local function raiderIO(p)
    if not (p and p.name) then return nil end
    local ok, read = pcall(CD.ReadRaiderIO, NS.Compat.RaiderIOProfile(p.name, p.realm))
    return ok and read or nil
end

-- ── the figures ─────────────────────────────────────────────────────────────────────────────

-- The person's newest sighting's sub-zone, when it was in the zone they were last seen in.
local function lastSubzone(key, p)
    local s = NS.Store.Sightings(key)()
    return s and s.zone == p.lastZone and not blank(s.subzone) and s.subzone or nil
end

-- When they were first met, as a tooltip's lines. `firstSeen` can be a contact's time: then they were met and not seen, and the
-- first level known is of a later day. Without a contact it is a sighting's.
local function metText(key, p)
    local first = (p.levels or {})[1]
    local leveled = first ~= nil and first[1] <= p.firstSeen
    local seen = NS.Store.SeenCount(key) > 0 and (leveled or p.contacts == nil)
    return NS.Tip.List(NS.Tip.Fact(seen and L["First seen"] or L["First met"], date("%d %b %Y", p.firstSeen)),
        NS.Tip.Fact(L["Level then"], leveled and p.firstLevel and tostring(p.firstLevel) or nil))
end

-- What `against` (NS.PersonFacts.Against) comes to under the figure, or nil: { text, token }.
local function againstYou(against)
    if not against then return nil end
    local d = against.diff
    if d == 0 then return { text = L["same as you"], token = "text.muted" } end
    if d > 0 then return { text = L["+%d over you"]:format(d), token = "sem.good" } end
    return { text = L["%d under you"]:format(-d), token = "sem.bad" }
end

-- The item level as a figure: the text in its rank's color (`token`), what it is against yours (`note`), and a tooltip that
-- says what the color goes by.
local function itemLevel(key, p)
    local r, Fact = NS.PersonFacts.Rank(key), NS.Tip.Fact
    if not r then return nil end
    local token, against, level = NS.PersonFacts.RankToken(r.band), NS.PersonFacts.Against(key), p.inspect.level
    local out = { text = tostring(r.ilvl), token = token, note = againstYou(against) }
    out.tip = NS.Tip.List(L["Average equipped item level, from the last inspect"],
        r.share and Fact(L["Higher than"], L["%d%% of the %d you inspected at level %d"]
            :format(math.floor(r.share * 100 + 0.5), r.of, level), token)
            or r.of > 0 and L["White until you inspected %d players of level %d"]:format(NS.PersonFacts.MIN_RANKED, level) or nil,
        Fact(L["Yours"], against and tostring(against.yours)))
    return out
end

local function stats(key, p, now)
    local out = {}
    if not p then return out end
    local n = NS.Store.SeenCount(key)
    if n > 0 then
        out.seen = { text = L["%d×"]:format(n), tip = L["How many times Better Who has recorded this player"] }
    end
    if p.lastSeen then
        local tip = L["How long ago you last saw this player"]
        if p.lastZone then
            local sub = lastSubzone(key, p)
            tip = { NS.Tip.Fact(L["Last in"], p.lastZone .. (sub and ", " .. sub or "")) }
        end
        local secs = now - p.lastSeen
        out.last = { text = secs < MIN and L["now"] or CD.Span(secs), tip = tip }
    end
    if p.firstSeen then
        out.known = { text = CD.Span(now - p.firstSeen), tip = metText(key, p) }
    end
    out.ilvl = itemLevel(key, p)
    return out
end

-- ── gear, talents, professions, statistics, pvp, interactions, whereabouts ───────────────────────────────

-- How long ago a part of the inspect `ins` read at `t` was read, when an older inspect brought it; else nil.
local function olderAge(ins, t, now)
    if not (num(t) and num(ins.t)) or t >= ins.t then return nil end
    return CD.Age(t, now)
end

local function gear(p, now)
    local ins = p and p.inspect
    if not (ins and (ins.slots or next(ins.items or {}))) then return nil end
    local items, states = ins.items or {}, ins.slots or {}
    local g = { id = "gear", slots = {}, pending = 0, age = CD.Age(ins.t, now) }
    for i, slot in ipairs(NS.Inspect.GEAR_SLOTS) do
        local link = items[slot]
        local state = link and "item" or states[slot] or "unknown"
        if state == "pending" then g.pending = g.pending + 1 end
        g.slots[i] = { slot = slot, state = state, link = link }
    end
    g.loaded = #g.slots - g.pending
    return g
end

-- What NS.PersonFacts.Gaps finds missing, on the gear section `g` of `key`: `gap` ("empty", "bare") on its slots and `gaps`,
-- { empty, bare }, nil with nothing missing.
local function markGaps(key, g)
    local gaps = g and NS.PersonFacts.Gaps(key)
    if not gaps or gaps.empty + gaps.bare == 0 then return g end
    g.gaps = gaps
    for _, cell in ipairs(g.slots) do cell.gap = gaps.at[cell.slot] end
    return g
end

--- The gear section of `key`'s card (see the header), its gaps marked, with the item level in `ilvl`, for the gear window; nil with none.
--- @param key string
--- @return table|nil
function CD.Gear(key)
    local p = NS.Store.Person(key)
    local g = markGaps(key, gear(p, CD.now()))
    local ilvl = g and num(p.inspect.ilvl)
    if ilvl then g.ilvl = math.floor(ilvl + 0.5) end
    return g
end

-- The trees with a name and a number of points, each with its place in the client's order (`at`) and its
-- share of all the points spent.
local function readTrees(trees)
    local out, total = {}, 0
    for at, t in ipairs(tbl(trees) or {}) do
        local name, points = str(t.name), num(t.points)
        if name and points then
            out[#out + 1] = { name = name, icon = t.icon, points = points, at = at }
            total = total + points
        end
    end
    for _, t in ipairs(out) do
        t.share = total > 0 and t.points / total or 0
        t.tip = { NS.Tip.Fact(t.name, L["%d of %d points"]:format(t.points, total)) }
    end
    return out
end

--- The loadout string of the person `p` to copy, or nil: none known, or a client with nowhere to import it.
--- @param p table|nil
--- @return string|nil
function CD.Loadout(p)
    if not (p and p.inspect and NS.Compat.ForClient({ "retail" })) then return nil end
    return str(p.inspect.talents)
end

-- The stored build of the inspect `ins` to open in the game's window, or nil: none, one of no known time or older than
-- the trees and ranks shown, or no level known.
local function buildOf(p, ins)
    local text, at, level = str(ins.talents), num(ins.talentsT), num(ins.level) or num(p.level)
    if not (text and at and level) then return nil end
    if at < math.max(num(ins.treesT) or ins.t, num(ins.ranksT) or 0) then return nil end
    return { text = text, level = level }
end

local function talents(key, p, now)
    local ins = p and p.inspect
    if not ins then return nil end
    local read = NS.Talents.For(key)
    local s = { id = "talents", trees = readTrees(read and read.trees), loadout = CD.Loadout(p) ~= nil }
    s.open = #s.trees > 0
    if not s.open then
        s.tip = L["Their talent loadout. Copy it to import it in the talent window."]
        return s.loadout and s or nil
    end
    s.build = buildOf(p, ins)
    s.tip = { title = L["Talents"] }
    for i, t in ipairs(s.trees) do s.tip[i] = t.tip[1] end
    s.age = olderAge(ins, ins.treesT, now)
    s.tip[#s.tip + 1] = NS.Tip.Fact(L["Inspected"], s.age)
    return s
end

--- What an inspect read of `key`'s statistics (NS.Statistics.For's answer), or nil with not one line.
--- @param key string
--- @return table|nil
function CD.Statistics(key)
    local read = NS.Statistics.For(key)
    if not read then return nil end
    if read.sheet then return read end
    for _, id in ipairs({ "summary", "character", "combat", "pvp", "instances", "primary", "secondary", "bosses" }) do
        if read[id] and #read[id] > 0 then return read end
    end
    return nil
end

-- The PvE rows of `read`, the bosses of the place you are in before them.
local function pveRows(key, read)
    local here, rows = NS.PersonFacts.Here(key), read.pve or {}
    if not here then return rows end
    local words = here.kind == "raid" and L["%s, this raid"] or L["%s, this dungeon"]
    local count = (here.all == 1 and L["%d of 1 boss"] or L["%d of %d bosses"]):format(here.killed, here.all)
    table.insert(rows, 1, { label = words:format(here.place), text = count, labelToken = "text.body",
        tip = NS.Tip.List(NS.Tip.Fact(here.place, count), L["The bosses here they have killed, of those the game counts"]) })
    return rows
end

-- The statistics' and the PvE section, nil for one with nothing to say: no boss killed and no way in taken.
local function statistics(key, read, age)
    if not read then return nil end
    local rows, any = read.pve or {}, false
    for _, r in ipairs(rows) do any = any or r.n ~= 0 end
    rows = any and pveRows(key, read) or {}
    return { id = "statistics", rows = read.summary or {}, age = age },
        #rows > 0 and { id = "pve", rows = rows, age = age } or nil
end

-- One profession as a bar's row (CardView.PaintBars): "135 / 300" with its rank, or the number alone where the client
-- has no highest skill.
local function skillRow(r)
    local rank, highest = NS.Statistics.Rank(r.n)
    local value = highest and ("%d / %d"):format(r.n, highest) or r.text
    return { name = r.label, note = rank, value = value, icon = r.icon,
        tip = NS.Tip.List(NS.Tip.Fact(r.label, value), NS.Tip.Fact(L["Rank"], rank), r.tip),
        share = highest and math.min(1, r.n / highest) }
end

--- The professions section of `read` (NS.Statistics.For's answer), the primary ones first, or nil with none: one never
--- learned has no figure, so it has no row. The statistics window draws it too.
--- @param read table|nil
--- @param age string|nil
--- @return table|nil
function CD.Professions(read, age)
    local rows = {}
    for _, list in ipairs({ read and read.primary or {}, read and read.secondary or {} }) do
        for _, r in ipairs(list) do rows[#rows + 1] = skillRow(r) end
    end
    return #rows > 0 and { id = "professions", rows = rows, age = age } or nil
end

-- "5 · Sergeant", the number alone without the client's title for it, or the client's word for no rank.
local function rankText(p, rank)
    local title = NS.Compat.PvPRankTitle(rank, p.faction, p.sex)
    if rank <= 0 then return title end
    return title and ("%d · %s"):format(rank, title) or tostring(rank)
end

-- The inspect's part of the PvP section: the honor level or the rank, the kills and Retail's ratings, as text.
local function inspectedPvP(p)
    local got, retail = tbl(p.inspect.pvp) or {}, NS.Compat.ForClient({ "retail" })
    local honor, ratings = num(got.honor), {}
    for _, r in ipairs(retail and RATINGS or {}) do
        local v = num((tbl(got.ratings) or {})[r[1]])
        if v and v > 0 then ratings[#ratings + 1] = { label = r[2], text = tostring(v) } end
    end
    local text = honor and (retail and tostring(honor) or rankText(p, honor))
    return { t = got.t, kills = num(got.kills), ratings = ratings, honor = honor,
        standing = text and { label = retail and L["Honor level"] or L["Rank"], text = text } }
end

-- The lifetime kills as a row and when they were read: the inspect's or the statistic's. The count only grows, so the
-- higher one is the later one.
local function lifetimeKills(got, read)
    local counted = read and read.honorable
    if counted and (got.kills or 0) < (counted.n or 0) then
        return { label = L["Lifetime kills"], text = counted.text }, read.t
    end
    return got.kills and { label = L["Lifetime kills"], text = NS.Statistics.Number(got.kills) } or nil, got.t
end

--- The rank (the honor level on Retail) and the lifetime kills of the inspected person `p`, `read` their statistics as
--- NS.Statistics.For has them or nil: { { label, text } }, an unknown one left out.
--- @param p table
--- @param read table|nil
--- @return table[]
function CD.Standing(p, read)
    if not p.inspect then return {} end
    local got = inspectedPvP(p)
    local rows = { got.standing }
    rows[#rows + 1] = lifetimeKills(got, read)
    return rows
end

-- Whether what is known of someone's PvP comes to nothing: no rank, no kill, no rating and no battleground.
local function hasNoPvP(got, read)
    local counted = read and (read.honorable or read.battlegrounds)
    return (got.honor or 0) == 0 and (got.kills or 0) == 0 and #got.ratings == 0 and not counted
end

local function pvp(p, read, now)
    if not (p and p.inspect) then return nil end
    local got, rows, oldest = inspectedPvP(p), {}, nil
    -- `t`: when the figure was read
    local function add(t, row)
        rows[#rows + 1] = row
        if row and num(t) then oldest = math.min(oldest or t, t) end
    end
    add(got.t, got.standing)
    local kills, killsT = lifetimeKills(got, read)
    add(killsT, kills)
    if read then add(read.t, read.battlegrounds) end
    for _, r in ipairs(got.ratings) do add(got.t, r) end
    if #rows > 0 and hasNoPvP(got, read) then return nil end
    return #rows > 0 and { id = "pvp", rows = rows, age = olderAge(p.inspect, oldest, now) } or nil
end

local function groupText(g, span)
    local text = g.where or L["Unknown zone"]
    if g.difficulty then text = text .. " (" .. g.difficulty .. ")" end
    return text .. " · " .. (g.stop and span(g.stop - g.start) or L["now"])
end

-- "Blackrock Spire · The Rookery", or nil for a place that is not known.
local function placeText(zone, sub)
    if blank(zone) then return nil end
    return blank(sub) and zone or zone .. " · " .. sub
end

local CONTACT = { invite = { L["You invited them"], L["They invited you"] }, trade = { L["Trade opened"], L["Trade opened"] },
    duel = { L["You asked them to a duel"], L["They asked you to a duel"] } }

-- "2 sent, 1 received" for a talk, else what happened, with how often past once.
local function contactText(c)
    if c.kind == "whisper" then
        local parts = {}
        if c.sent > 0 then parts[1] = L["%d sent"]:format(c.sent) end
        if c.received > 0 then parts[#parts + 1] = L["%d received"]:format(c.received) end
        return table.concat(parts, ", ")
    end
    local text, n = CONTACT[c.kind][c.sent > 0 and 1 or 2], c.sent + c.received
    return n > 1 and L["%s (%d times)"]:format(text, n) or text
end

--- Every group and contact with `key`, newest first: { rows = {{ kind = "group"|"contact", what = "group" or the
--- contact's kind, t, day, line (the card's words), text (the window's), place = string|nil }}, groups, contacts }.
--- @param key string
--- @return table
function CD.Interactions(key)
    local groups, contacts = NS.Groups.For(key), NS.Store.Contacts(key)
    local out = { rows = {}, groups = #groups, contacts = #contacts }
    local function add(r)
        r.at, r.day = #out.rows + 1, day(r.t)
        out.rows[r.at] = r
    end
    for _, g in ipairs(groups) do
        add({ kind = "group", what = "group", t = g.start, line = groupText(g, CD.Span), text = groupText(g, CD.SpanFine),
            place = placeText(g.where, g.sub) })
    end
    for _, c in ipairs(contacts) do
        local text = contactText(c)
        add({ kind = "contact", what = c.kind, t = c.t, text = text, place = placeText(c.zone, c.sub),
            line = c.kind == "whisper" and L["Whisper: %s"]:format(text) or text })
    end
    table.sort(out.rows, function(a, b)
        if a.t ~= b.t then return a.t > b.t end
        return a.at < b.at
    end)
    return out
end

-- "Known for 12 d · grouped 2× · whispered", or nil. Someone met today and nothing else has none.
local function lead(key, now)
    local r, words = NS.PersonFacts.History(key), {}
    if not r then return nil end
    if r.since and now - r.since >= DAY then words[1] = L["Known for %s"]:format(CD.Span(now - r.since)) end
    if r.grouped > 0 then words[#words + 1] = L["grouped %d×"]:format(r.grouped) end
    if r.whispered then words[#words + 1] = L["whispered"] end
    return words[1] and table.concat(words, " · ") or nil
end

-- The latest few, and how many there are; for someone only ever named, none.
local function interactions(key, stranger, now)
    local all = CD.Interactions(key)
    if stranger and #all.rows == 0 then return nil end
    local s = { id = "interactions", rows = {}, groups = all.groups, contacts = all.contacts, lead = lead(key, now) }
    for i = 1, math.min(#all.rows, CD.INTERACTION_ROWS) do s.rows[i] = all.rows[i] end
    return s
end

--- Every sighting kept of `key`, newest first: { kind = "seen", t, how (its source in words), text (the level and
--- the guild), zone, sub, place, level (only where it differs from the one known before it) }.
--- @param key string
--- @return table[]
function CD.Seen(key)
    local out = {}
    for s in NS.Store.Sightings(key) do
        local parts = { s.level and L["Level %d"]:format(s.level) }
        if s.guild then parts[#parts + 1] = s.guild == "" and L["No guild"] or s.guild end
        out[#out + 1] = { kind = "seen", t = s.t, how = NS.HistoryView.SOURCE_LABEL[s.source], text = table.concat(parts, " · "),
            zone = s.zone, sub = not blank(s.subzone) and s.subzone or nil, place = placeText(s.zone, s.subzone), level = s.level }
    end
    local before
    for i = #out, 1, -1 do
        local level = out[i].level
        if level == before or before == nil then out[i].level = nil end
        before = level or before
    end
    return out
end

local function usualZones(key)
    local count, order = {}, {}
    for s in NS.Store.Sightings(key) do
        local z = s.zone
        if z then
            if not count[z] then order[#order + 1] = z end
            count[z] = (count[z] or 0) + 1
        end
    end
    table.sort(order, function(a, b)
        if count[a] ~= count[b] then return count[a] > count[b] end
        return a < b
    end)
    local out = {}
    for i = 1, math.min(#order, CD.USUAL_ZONES) do out[i] = order[i] end
    return #out > 0 and table.concat(out, ", ") or nil
end

local function pace(p)
    local lv = p.levels or {}
    local a, b = lv[1], lv[#lv]
    if not (a and b) or b[2] <= a[2] then return nil end
    return L["%d to %d in %s"]:format(a[2], b[2], CD.Span(b[1] - a[1]))
end

-- "Copper Lanterns · Night Ferry before", newest first, and the same with when each began; nil with no
-- guild ever known.
local function guildHistory(p, now)
    local list = p.guilds or {}
    local parts, since = {}, {}
    for i = #list, 1, -1 do
        local t, name = list[i][1], list[i][2]
        if not blank(name) then
            parts[#parts + 1] = i == #list and name or L["%s before"]:format(name)
            since[#since + 1] = NS.Tip.Fact(name, L["since %s"]:format(CD.Age(t, now) or L["Unknown"]))
        elseif i == #list and i > 1 then
            parts[#parts + 1] = L["No guild"]
        end
    end
    if #since == 0 then return nil end
    since.title = L["Guilds"]
    return table.concat(parts, " · "), since
end

local function whereabouts(key, p, now)
    if not p then return nil end
    local s = { id = "whereabouts", last = p.lastZone, zones = usualZones(key), pace = pace(p) }
    local sub = s.last and lastSubzone(key, p)
    if sub then s.last = s.last .. " · " .. sub end
    s.guilds, s.guildsTip = guildHistory(p, now)
    local left = s.guilds and NS.PersonFacts.LeftGuild(key)
    if left and left.t then
        s.guilds = blank(p.guild) and L["No guild"] or p.guild
        s.left = L["left %s %s"]:format(left.guild, CD.Age(left.t, now))
    end
    if not (s.last or s.zones or s.pace or s.guilds) then return nil end
    s.seen = NS.Store.Sightings(key)() ~= nil
    return s
end

-- ── the model ───────────────────────────────────────────────────────────────────────────────

-- Why a part of `key` is never read, for NS.ScanState.Of. The player's own character needs no inspect and no switch.
local function whyUnread(key)
    if NS.Self.Is(key) then return {} end
    local reads = NS.InspectStats.Reads()
    return { statistics = reads ~= true and reads or nil, pvp = not NS.Compat.HasInspectPvP() and "never" or nil }
end

-- What of `p` was read, by the sections in `list`; gear with nothing to draw in any slot goes out of the list.
local function scanOf(key, p, list)
    local drawn = {}
    for _, s in ipairs(list) do drawn[s.id] = s end
    local scan = NS.ScanState.Of(p and p.inspect, p and p.stats, drawn, whyUnread(key))
    if drawn.gear and scan.parts.gear ~= "data" then
        for i, s in ipairs(list) do
            if s == drawn.gear then table.remove(list, i) break end
        end
    end
    return scan
end

--- The card for `key` (see the header): { key, known, stranger, verdict = { name, realm, classToken,
--- titled, line, guild, guildRank, faction, tags = {{ kind, tone, text, tip, index }} }, stats = { seen, last, known, ilvl },
--- sections = {{ id, ... }} }. Every section in `sections` has data; `verdict`, `note` and `actions` are
--- always there. `known`: the store has a record; `stranger`: nothing on it but a note, or no record; `scan`: what of
--- them was read (NS.ScanState.Of).
--- @param key string
--- @return table
function CD.Build(key)
    local now = CD.now()
    local p = NS.Store.Person(key)
    local rio = raiderIO(p)
    local v = verdict(key, p, rio, now)
    local m = { key = key, known = p ~= nil, stranger = v.stranger == true, verdict = v,
        stats = stats(key, p, now), sections = {} }
    local list = m.sections
    list[#list + 1] = { id = "verdict" }
    list[#list + 1] = markGaps(key, gear(p, now))
    list[#list + 1] = talents(key, p, now)
    local read = p and CD.Statistics(key)
    local age = read and p.inspect and olderAge(p.inspect, read.t, now) or nil
    list[#list + 1] = CD.Professions(read, age)
    local figures, pve = statistics(key, read, age)
    list[#list + 1] = figures
    list[#list + 1] = pve
    list[#list + 1] = pvp(p, read, now)
    m.scan = scanOf(key, p, list)
    list[#list + 1] = whereabouts(key, p, now)
    if rio then
        rio.id = "raiderio"
        list[#list + 1] = rio
    end
    if p then list[#list + 1] = interactions(key, m.stranger, now) end
    list[#list + 1] = { id = "note", text = p and p.note or "" }
    list[#list + 1] = { id = "actions" }
    return m
end

--- The section `id` of a model, or nil when it was left out.
--- @param model table
--- @param id string
--- @return table|nil
function CD.Section(model, id)
    for _, s in ipairs(model.sections) do
        if s.id == id then return s end
    end
    return nil
end

--- The name a chat command takes for `key`: the whole name with regional names (WoW Forever), else
--- "Name-Realm" with the realm's spaces dropped, or the bare name when no realm is known.
--- @param key string
--- @return string|nil
function CD.ChatName(key)
    local p = NS.Store.Person(key)
    local name = p and p.name or (type(key) == "string" and nameFromKey(key))
    if not name then return nil end
    if NS.Compat.RegionalNames() then return name end
    local realm = p and p.realm
    if blank(realm) then
        -- No recorded realm (never seen, or a note-only record): the key's realm part, unless the key
        -- is the player's own realm. A bare name means the own realm and could reach someone else.
        if type(key) ~= "string" or NS.Store.Key(name) == key then return name end
        realm = key:match("^[^%-]+%-(.+)$")
        if blank(realm) then return name end
        realm = realm:sub(1, 1):upper() .. realm:sub(2)
    end
    return name .. "-" .. realm:gsub("[%s]", "")
end
