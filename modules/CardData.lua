local _, NS = ...
-- modules/CardData.lua — NS.CardData, the character card's model (BW-CARD, spec §5; owner-approved
-- inputs/mockups/card.html), pure over the store: CardData.Build(key) answers what the card shows,
-- section by section, and modules/Card.lua draws it. The popup card (BW-POPUP) reads the same verdict
-- strip.
--
-- THE SECTIONS, in the spec's order: verdict (always), raiderio, gear, withYou, seen, note (always),
-- actions (always). A section with no data is LEFT OUT of `model.sections`, never handed over empty
-- (spec §5: "each hidden when it has no data"). The note and the actions stay for everyone, a
-- never-seen player included (builder's call): the note section is where a note is written, so
-- hiding it while empty would leave no way to write the first one, and the actions need no history.
--
-- THE VERDICT STRIP: name, realm, "Level 60 Orc Warrior (Arms)", the guild, and the tags in this
-- order: Grouped N× · last <when> (Better Who's own group record, spec §6.6), M+ <score> (Retail with
-- Raider.IO), New to you (no history before today: modules/SearchTab.lua's Known, the same day line
-- as the Search tab's Known column), then the player's own tags with their tone (good, caution, bad).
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
-- Seen names at most this many usual zones.
CD.USUAL_ZONES = 3

CD.TONES = { "good", "caution", "bad" }
local TONE_SET = { good = true, caution = true, bad = true }
local ROLE_LABEL = { tank = L["Tank"], healer = L["Healer"], dps = L["DPS"] }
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

local function day(t) return date("%d %b", t) end

-- ── the verdict strip ───────────────────────────────────────────────────────────────────────

-- "Level 60 Orc Warrior (Arms)", each part only when known.
local function identityLine(p)
    local parts = {}
    if p.level then parts[#parts + 1] = L["Level %d"]:format(p.level) end
    if p.race then parts[#parts + 1] = p.race end
    local class = p.class and NS.Compat.ClassName(p.class)
    if class then parts[#parts + 1] = class end
    local spec = p.inspect and NS.Compat.SpecName(p.inspect.spec)
    if spec then parts[#parts + 1] = "(" .. spec .. ")" end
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
    return { kind = "grouped", tone = "good", text = L["Grouped %d× · last %s"]:format(n, CD.Age(last, now) or "") }
end

local function verdict(key, p, rio, now)
    local v = { tags = {} }
    if not p then
        v.name, v.line = nameFromKey(key), L["Never seen"]
        return v
    end
    v.name, v.classToken = p.name or nameFromKey(key), p.class
    if not NS.Compat.RegionalNames() then v.realm = p.realm end
    v.line = identityLine(p)
    if not blank(p.guild) then v.guild = p.guild end
    local tags = v.tags
    tags[#tags + 1] = groupedTag(key, now)
    if rio and rio.score then tags[#tags + 1] = { kind = "mplus", tone = "info", text = L["M+ %d"]:format(rio.score) } end
    if not NS.SearchTab.Known(key, now) then tags[#tags + 1] = { kind = "new", tone = "info", text = L["New to you"] } end
    for i, t in ipairs(p.tags or {}) do
        tags[#tags + 1] = { kind = "own", index = i, tone = TONE_SET[t.tone] and t.tone or "good", text = t.text }
    end
    return v
end

-- ── Raider.IO (read defensively, see the header) ────────────────────────────────────────────

local function num(v) return type(v) == "number" and v or nil end
local function tbl(v) return type(v) == "table" and v or nil end
local function str(v) return type(v) == "string" and v ~= "" and v or nil end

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

-- ── gear, with you, seen ────────────────────────────────────────────────────────────────────

local function gear(p, now)
    local ins = p and p.inspect
    if not ins then return nil end
    local items = {}
    for slot, link in pairs(ins.items or {}) do items[#items + 1] = { slot = slot, link = link } end
    table.sort(items, function(a, b) return a.slot < b.slot end)
    if #items == 0 and not ins.ilvl then return nil end
    return { id = "gear", ilvl = ins.ilvl, spec = NS.Compat.SpecName(ins.spec), items = items,
        talents = ins.talents, age = CD.Age(ins.t, now) }
end

local function groupText(g)
    local text = g.where or L["Unknown zone"]
    if g.difficulty then text = text .. " (" .. g.difficulty .. ")" end
    if g.stop then text = text .. " · " .. CD.Span(g.stop - g.start) else text = text .. " · " .. L["now"] end
    return text
end

local function withYou(key)
    local rows, more = {}, 0
    for _, g in ipairs(NS.Groups.For(key)) do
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
    return { id = "withYou", rows = rows, more = more }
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

local function guildHistory(p, now)
    local list = p.guilds or {}
    if #list == 0 then return nil end
    local parts = {}
    for i = #list, 1, -1 do
        local t, name = list[i][1], list[i][2]
        if i == #list then
            local cur = blank(name) and L["No guild"] or name
            parts[#parts + 1] = L["%s (since %s)"]:format(cur, CD.Age(t, now) or "")
        else
            parts[#parts + 1] = blank(name) and L["none before"] or L["%s before"]:format(name)
        end
    end
    return table.concat(parts, " · ")
end

local function seen(key, p, now)
    if not (p and (p.firstSeen or p.lastSeen)) then return nil end
    local s = { id = "seen" }
    if p.firstSeen then
        s.first = CD.Age(p.firstSeen, now)
        if p.firstLevel then s.first = L["%s · level %d"]:format(s.first, p.firstLevel) end
    end
    if p.lastSeen then
        s.last = CD.Age(p.lastSeen, now)
        if p.lastZone then s.last = s.last .. " · " .. p.lastZone end
    end
    s.pace, s.zones, s.guilds = pace(p), usualZones(key), guildHistory(p, now)
    return s
end

-- ── the model ───────────────────────────────────────────────────────────────────────────────

--- The card for `key` (see the header): { key, known, verdict = { name, realm, classToken, line,
--- guild, tags = {{ kind, tone, text, index }} }, sections = {{ id, ... }} }. Every section in
--- `sections` has data; `verdict`, `note` and `actions` are always there.
--- @param key string
--- @return table
function CD.Build(key)
    local now = CD.now()
    local p = NS.Store.Person(key)
    local rio = raiderIO(p)
    local m = { key = key, known = p ~= nil, verdict = verdict(key, p, rio, now), sections = {} }
    local list = m.sections
    list[#list + 1] = { id = "verdict" }
    if rio then
        rio.id = "raiderio"
        list[#list + 1] = rio
    end
    list[#list + 1] = gear(p, now)
    if p then list[#list + 1] = withYou(key) end
    list[#list + 1] = seen(key, p, now)
    list[#list + 1] = { id = "note", text = p and p.note or "" }
    list[#list + 1] = { id = "actions" }
    return m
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
