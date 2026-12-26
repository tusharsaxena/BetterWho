local _, NS = ...
-- modules/CardData.lua — NS.CardData, the character card's model (BW-CARD, spec §5; owner-approved
-- inputs/mockups/card.html), pure over the store: CardData.Build(key) answers what the card shows,
-- section by section, and modules/Card.lua draws it. The popup card (BW-POPUP) reads the same model.
--
-- THE SECTIONS, in the card's order: verdict (always; what the card's header and tags draw), gear, talents,
-- pvp (the full card alone), whereabouts, raiderio, withYou, note (always), actions (always). A section with
-- no data is LEFT OUT of `model.sections`, never handed over empty (spec §5: "each hidden when
-- it has no data"). The note and the actions stay for everyone, a never-seen player included (builder's
-- call): the note section is where a note is written, so hiding it while empty would leave no way to write
-- the first one, and the actions need no history.
--
-- THE HEADER AND THE TAGS (`verdict`): name, `titled` (the name in its title's stored pattern, nil without
-- one), realm, "Level 60 Orc Warrior (Arms)" (no specialization when its name is the class's, as WoW
-- Forever's class-wide one is), the guild and the rank in it, `faction` (its name, only when it is not the
-- player's own), and the tags in this order: Grouped N× (Better Who's own group record, spec §6.6), M+
-- <score> (Raider.IO's, else the client's own rating), New to you (no history before today:
-- modules/SearchTab.lua's Known, the same day line as the Search tab's Known column), then the player's own
-- tags with their tone (good, caution, bad). Each tag has its tooltip, `tip`.
--
-- THE FIGURES, `stats` = { seen, last, known, ilvl }, each { text, tip } and nil while not known: how
-- often the person was seen (NS.Store.SeenCount), how long since, how long they have been known, and the
-- last inspect's item level.
--
-- GEAR has every slot of NS.Inspect.GEAR_SLOTS in `slots`, in that order, each { slot, state, link }:
-- "item", "empty", "pending" (not loaded yet), or "unknown", a slot an inspect stored before the states
-- were kept has no link for. `loaded` counts the slots not pending.
--
-- TALENTS, from an inspect: `trees` = { { name, icon, points, share, tip } } in the client's order, `headline`
-- (the split, "31 / 20 / 0"; on Retail, whose trees are the class, the specialization and the hero tree, the
-- last two's names), `tip` (every tree in full) and `loadout`, whether there is a string to copy. The
-- section stays for the string alone.
--
-- `age`, on the talents and on PvP: how long ago they were read, only when that was before the gear was
-- (an inspect that could not ask for them keeps the last ones); nil when they are as new as the gear.
--
-- PVP: `rows` = { { label, value } }, unknown ones left out. The one number the client hands over is the
-- honor level on Retail and the PvP rank on WoW Forever; the ratings are Retail's.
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
-- With you lists at most this many lines (a group and each item it brought count one each).
CD.WITH_YOU_ROWS = 8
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

-- "Level 60 Orc Warrior (Arms)", each part only when known.
local function identityLine(p)
    local parts = {}
    if p.level then parts[#parts + 1] = L["Level %d"]:format(p.level) end
    if p.race then parts[#parts + 1] = p.race end
    local class = p.class and NS.Compat.ClassName(p.class)
    if class then parts[#parts + 1] = class end
    local spec = p.inspect and NS.Compat.SpecName(p.inspect.spec)
    if spec and spec ~= class then parts[#parts + 1] = "(" .. spec .. ")" end
    return table.concat(parts, " ")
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
        tip = n == 1 and L["You were in a group together once. Last: %s."]:format(when)
            or L["You were in a group together %d times. Last: %s."]:format(n, when) }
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
    local score, tip = rio and rio.score, L["Mythic+ score, from Raider.IO"]
    if not score then
        score = mine and num(mine.score)
        local age = mine and CD.Age(mine.t)
        tip = age and L["Mythic+ rating, from the game, read %s"]:format(age) or L["Mythic+ rating, from the game"]
    end
    if not score or score <= 0 then return nil end
    return { kind = "mplus", tone = "info", text = L["M+ %d"]:format(math.floor(score + 0.5)), tip = tip }
end

local function verdict(key, p, rio, now)
    local v = { tags = {} }
    if not p then
        v.name, v.line, v.stranger = nameFromKey(key), L["Never seen"], true
        return v
    end
    v.name, v.classToken = p.name or nameFromKey(key), p.class
    if not NS.Compat.RegionalNames() then v.realm = p.realm end
    v.line = identityLine(p)
    -- a bare record made by a note is still someone never seen
    if v.line == "" and NS.Store.SeenCount(key) == 0 then v.line, v.stranger = L["Never seen"], true end
    if not blank(p.guild) then v.guild, v.guildRank = p.guild, str(p.guildRank) end
    v.titled, v.faction = titled(p, v.name), otherFaction(p.faction)
    local tags = v.tags
    tags[#tags + 1] = groupedTag(key, now)
    tags[#tags + 1] = mplusTag(p, rio)
    if not NS.SearchTab.Known(key, now) then tags[#tags + 1] = { kind = "new", tone = "info", text = L["New to you"],
        tip = L["You have no record of this player from before today"] } end
    for i, t in ipairs(p.tags or {}) do
        tags[#tags + 1] = { kind = "own", index = i, tone = TONE_SET[t.tone] and t.tone or "good", text = t.text,
            tip = L["A tag you added. Click to remove it."] }
    end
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
            tip = p.lastZone .. (sub and ", " .. sub or "")
        end
        local secs = now - p.lastSeen
        out.last = { text = secs < MIN and L["now"] or CD.Span(secs), tip = tip }
    end
    if p.firstSeen then
        local tip = L["First seen %s"]:format(date("%d %b %Y", p.firstSeen))
        if p.firstLevel then tip = L["%s at level %d"]:format(tip, p.firstLevel) end
        out.known = { text = CD.Span(now - p.firstSeen), tip = tip }
    end
    local ilvl = p.inspect and p.inspect.ilvl
    if type(ilvl) == "number" then
        out.ilvl = { text = tostring(math.floor(ilvl + 0.5)),
            tip = L["Average equipped item level, from the last inspect"] }
    end
    return out
end

-- ── gear, talents, pvp, with you, whereabouts ───────────────────────────────────────────────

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

-- The trees with a name and a number of points, each with its place in the client's order (`at`) and its
-- share of all the points spent.
local function readTrees(ins)
    local out, total = {}, 0
    for at, t in ipairs(tbl(ins.trees) or {}) do
        local name, points = str(t.name), num(t.points)
        if name and points then
            out[#out + 1] = { name = name, icon = t.icon, points = points, at = at }
            total = total + points
        end
    end
    for _, t in ipairs(out) do
        t.share = total > 0 and t.points / total or 0
        t.tip = L["%s: %d of the %d points spent"]:format(t.name, t.points, total)
    end
    return out
end

-- The split, or on Retail the trees' names without the class's, which is the first the client gives.
local function headline(trees)
    local parts, retail = {}, NS.Compat.ForClient({ "retail" })
    for i, t in ipairs(trees) do
        if not retail then
            parts[i] = tostring(t.points)
        elseif t.at > 1 or #trees == 1 then
            parts[#parts + 1] = t.name
        end
    end
    return table.concat(parts, retail and " · " or " / ")
end

local function talents(p, now)
    local ins = p and p.inspect
    if not ins then return nil end
    local s = { id = "talents", trees = readTrees(ins), loadout = str(ins.talents) ~= nil }
    if #s.trees == 0 then return s.loadout and s or nil end
    local tips = {}
    for i, t in ipairs(s.trees) do tips[i] = t.tip end
    s.age = olderAge(ins, ins.treesT, now)
    if s.age then tips[#tips + 1] = L["Inspected %s"]:format(s.age) end
    s.headline, s.tip = headline(s.trees), table.concat(tips, "\n")
    return s
end

-- "5 · Sergeant", the number alone without the client's title for it, or the client's word for no rank.
local function rankText(p, rank)
    local title = NS.Compat.PvPRankTitle(rank, p.faction, p.sex)
    if rank <= 0 then return title end
    return title and ("%d · %s"):format(rank, title) or tostring(rank)
end

local function pvp(p, now)
    local got = p and p.inspect and tbl(p.inspect.pvp)
    if not got then return nil end
    local rows, honor, kills = {}, num(got.honor), num(got.kills)
    local retail = NS.Compat.ForClient({ "retail" })
    local function add(label, value) if value then rows[#rows + 1] = { label, value } end end
    if retail then
        add(L["Honor level"], honor and tostring(honor))
    else
        add(L["Rank"], honor and rankText(p, honor))
    end
    add(L["Lifetime kills"], kills and tostring(kills))
    local ratings = retail and tbl(got.ratings) or {}
    for _, r in ipairs(RATINGS) do
        local v = num(ratings[r[1]])
        add(r[2], v and v > 0 and tostring(v))
    end
    return #rows > 0 and { id = "pvp", rows = rows, age = olderAge(p.inspect, got.t, now) } or nil
end

local function groupText(g)
    local text = g.where or L["Unknown zone"]
    if g.difficulty then text = text .. " (" .. g.difficulty .. ")" end
    if g.stop then text = text .. " · " .. CD.Span(g.stop - g.start) else text = text .. " · " .. L["now"] end
    return text
end

local function withYou(key)
    local rows, more = {}, 0
    local list = NS.Groups.For(key)
    for _, g in ipairs(list) do
        if #rows < CD.WITH_YOU_ROWS then
            rows[#rows + 1] = { kind = "group", t = g.start, day = day(g.start), text = groupText(g) }
        else
            more = more + 1
        end
        for _, l in ipairs(g.loot) do
            if #rows < CD.WITH_YOU_ROWS then
                rows[#rows + 1] = { kind = "loot", t = l[1], day = day(l[1]), link = l[2],
                    text = L["Received %s"]:format(l[2]) }
            else
                more = more + 1
            end
        end
    end
    if #rows == 0 then return nil end
    return { id = "withYou", rows = rows, more = more, groups = #list }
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
            since[#since + 1] = L["%s (since %s)"]:format(name, CD.Age(t, now) or "")
        elseif i == #list and i > 1 then
            parts[#parts + 1] = L["No guild"]
        end
    end
    if #since == 0 then return nil end
    return table.concat(parts, " · "), table.concat(since, "\n")
end

local function whereabouts(key, p, now)
    if not p then return nil end
    local s = { id = "whereabouts", last = p.lastZone, zones = usualZones(key), pace = pace(p) }
    local sub = s.last and lastSubzone(key, p)
    if sub then s.last = s.last .. " · " .. sub end
    s.guilds, s.guildsTip = guildHistory(p, now)
    if not (s.last or s.zones or s.pace or s.guilds) then return nil end
    return s
end

-- ── the model ───────────────────────────────────────────────────────────────────────────────

--- The card for `key` (see the header): { key, known, stranger, verdict = { name, realm, classToken,
--- titled, line, guild, guildRank, faction, tags = {{ kind, tone, text, tip, index }} }, stats = { seen, last, known, ilvl },
--- sections = {{ id, ... }} }. Every section in `sections` has data; `verdict`, `note` and `actions` are
--- always there. `known`: the store has a record; `stranger`: nothing on it but a note, or no record.
--- @param key string
--- @return table
function CD.Build(key)
    local now = CD.now()
    local p = NS.Store.Person(key)
    local rio = raiderIO(p)
    local v = verdict(key, p, rio, now)
    local m = { key = key, known = p ~= nil, stranger = v.stranger == true, verdict = v, stats = stats(key, p, now),
        sections = {} }
    local list = m.sections
    list[#list + 1] = { id = "verdict" }
    list[#list + 1] = gear(p, now)
    list[#list + 1] = talents(p, now)
    list[#list + 1] = pvp(p, now)
    list[#list + 1] = whereabouts(key, p, now)
    if rio then
        rio.id = "raiderio"
        list[#list + 1] = rio
    end
    if p then list[#list + 1] = withYou(key) end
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
