local _, NS = ...
-- modules/WhoQuery.lua — NS.WhoQuery, the /who query as data, and NS.WhoPlanner, the split planner
-- that takes a search past the server's 50-row cap (spec §4.1, §4.2). Pure functions: no events, no
-- state, nothing sent. modules/WhoRunner.lua sends what these build.
--
-- THE SPEC. One /who query as a table: { name, guild, class, race, zone, minLevel, maxLevel, free },
-- every field optional. `name`, `guild`, `class`, `race` and `zone` are the n-, g-, c-, r- and z-
-- filters; `minLevel`/`maxLevel` the level or `min-max` term; `free` the unprefixed words, joined
-- by one space. Parse reads the full /who syntax (a prefixed value quoted or one word, prefixes in
-- either case, a reversed range put in order, `45-` and `-20` open-ended, a quoted phrase with no
-- prefix as free text); Format writes the canonical text back: the filters in that order, each value
-- quoted (a quote inside a value is dropped, /who has no escape), then the level, then the free words,
-- a free word that would read as a level or a filter quoted so it stays free text. Parse(Format(s))
-- gives `s` back. A word that fills itself in (NS.SearchWords: `$myguild$`, `$mylevel-3$`) is carried as it is
-- written, as a filter's value or as a level's bound; one on its own is read as its own filter. Words writes one or more specs for a player to read ("Guild: RUNT · Priest, Druid ·
-- 55-60"): what the lists and the saved searches show in place of the syntax. PartWords names the
-- parts of a search that got no answer.
--
-- THE PLANNER (spec §4.2). A reply at the cap means more people matched than the server listed, so
-- Split cuts the query into parts that each match fewer, by what the reply itself showed: a level range is
-- cut where the reply's own levels divide most evenly (its middle when no level was read); a single level is
-- split by the races the player's /who can see (NS.Compat.Races), then by this client's classes
-- (NS.Compat.Classes, through ClassName for the c- filter's spelling). NOBODY LEFT OUT: a race in the reply
-- that this client's list lacks would be in none of the race parts, so class is then used first, and a race
-- split after it asks for that race too, by the name the reply gave. A query with one level, a class and a
-- race cannot be cut further: Split returns an empty list with floorHit (Review Focus 4), and the runner
-- reports "could not split further" instead of looping.

NS.WhoQuery = NS.WhoQuery or {}
NS.WhoPlanner = NS.WhoPlanner or {}
local Query, Planner = NS.WhoQuery, NS.WhoPlanner

-- The filters in the order Format writes them: field, prefix.
local FILTERS = { { "name", "n" }, { "guild", "g" }, { "class", "c" }, { "race", "r" }, { "zone", "z" } }
local BY_PREFIX = {}
for _, f in ipairs(FILTERS) do BY_PREFIX[f[2]] = f[1] end

-- The spec's fields, for copies.
local FIELDS = { "name", "guild", "class", "race", "zone", "minLevel", "maxLevel", "free" }

local function copy(spec)
    local out = {}
    for _, k in ipairs(FIELDS) do out[k] = spec[k] end
    return out
end

-- One bound of a level as a spec holds it: a number, or the level word it is written as; nil for neither.
local function bound(v)
    return tonumber(v) or (NS.SearchWords.LevelOffset(v) and v) or nil
end

-- The bound at the head of `text` (nil for none), and what follows it.
local function takeBound(text)
    local head = text:match("^%d+") or text:match("^%$[^%$]*%$")
    local v = head and bound(head)
    if not v then return nil, text end
    return v, text:sub(#head + 1)
end

-- A level term's bounds, or nil when `word` is not one: "60", "10-20", "45-", "-20", "$mylevel-3$-$mylevel+3$".
local function levels(word)
    local lo, rest = takeBound(word)
    if lo and rest == "" then return lo, lo, true end
    if rest:sub(1, 1) ~= "-" then return nil, nil, false end
    local hi, tail = takeBound(rest:sub(2))
    if tail ~= "" or not (lo or hi) then return nil, nil, false end
    if type(lo) == "number" and type(hi) == "number" and lo > hi then lo, hi = hi, lo end
    return lo, hi, true
end

-- Read one value at `pos`: a quoted run (to the next quote, or the end) or one word. Answers the
-- value and the position after it.
local function readValue(text, pos)
    if text:sub(pos, pos) == '"' then
        local close = text:find('"', pos + 1, true)
        if close then return text:sub(pos + 1, close - 1), close + 1 end
        return text:sub(pos + 1), #text + 1
    end
    local stop = text:find("%s", pos) or #text + 1
    return text:sub(pos, stop - 1), stop
end

local function trim(s)
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Put one unprefixed `value` on the spec: a level, a word that is a filter of its own (NS.SearchWords), or free text.
local function readBare(spec, free, value, quoted)
    if not quoted then
        local lo, hi, isLevel = levels(value)
        if isLevel then
            spec.minLevel, spec.maxLevel = lo, hi
            return
        end
        local own = NS.SearchWords.FieldOf(value)
        if own then
            spec[own] = value
            return
        end
    end
    value = trim(value)
    if value ~= "" then free[#free + 1] = value end
end

--- Read a /who query's text into a spec (see the file header). Blank or non-string text reads as an
--- empty spec, which matches everyone.
--- @param text string|nil
--- @return table spec
function Query.Parse(text)
    local spec, free = {}, {}
    if type(text) ~= "string" or NS.Compat.IsSecret(text) then return spec end
    local pos, len = 1, #text
    while pos <= len do
        local s = text:find("%S", pos)
        if not s then break end
        local field = text:sub(s + 1, s + 1) == "-" and BY_PREFIX[text:sub(s, s):lower()]
        local value
        if field then
            value, pos = readValue(text, s + 2)
            value = trim(value)
            if value ~= "" then spec[field] = value end
        else
            local quoted = text:sub(s, s) == '"'
            value, pos = readValue(text, s)
            readBare(spec, free, value, quoted)
        end
    end
    if #free > 0 then spec.free = table.concat(free, " ") end
    return spec
end

local function quote(value)
    return '"' .. tostring(value):gsub('"', "") .. '"'
end

-- The level part of a spec's text ("10", "10-20", "10-", "-20"), or nil for none.
local function formatLevels(spec)
    local lo, hi = bound(spec.minLevel), bound(spec.maxLevel)
    if lo and hi and lo == hi then return tostring(lo) end
    if not (lo or hi) then return nil end
    return (lo and tostring(lo) or "") .. "-" .. (hi and tostring(hi) or "")
end

-- A free word as text, quoted when it would read as a level or a filter; "" for none.
local function formatFreeWord(word)
    word = word:gsub('"', "")
    local _, _, isLevel = levels(word)
    local prefixed = word:sub(2, 2) == "-" and BY_PREFIX[word:sub(1, 1):lower()]
    if isLevel or prefixed or NS.SearchWords.FieldOf(word) then return quote(word) end
    return word
end

--- Write a spec back as /who text (see the file header): `n-"Bob" c-"Mage" 10-20 pvp`. An empty spec
--- writes "".
--- @param spec table
--- @return string
function Query.Format(spec)
    local parts = {}
    spec = type(spec) == "table" and spec or {}
    for _, f in ipairs(FILTERS) do
        local v = spec[f[1]]
        if type(v) == "string" and v:gsub('"', "") ~= "" then parts[#parts + 1] = f[2] .. "-" .. quote(v) end
    end
    parts[#parts + 1] = formatLevels(spec)
    if type(spec.free) == "string" then
        for word in spec.free:gmatch("%S+") do
            word = formatFreeWord(word)
            if word ~= "" then parts[#parts + 1] = word end
        end
    end
    return table.concat(parts, " ")
end

-- What a spec's field reads as: { field, label for one value }. `level` and `free` are worked out.
local WORDS = {
    { "name", "Name: %s" }, { "guild", "Guild: %s" }, { "class" }, { "race" }, { "zone", "Zone: %s" },
    { "level" }, { "free", "Words: %s" },
}

local function levelWords(spec)
    local lo, hi = bound(spec.minLevel), bound(spec.maxLevel)   -- a number, or a word not filled in
    if lo and hi and lo == hi then return NS.L["Level %s"]:format(lo) end
    if lo and hi then return ("%s-%s"):format(lo, hi) end
    if lo then return NS.L["Level %s and up"]:format(lo) end
    if hi then return NS.L["Up to level %s"]:format(hi) end
    return nil
end

-- A field's bare value in words, or nil.
local function valueOf(spec, field)
    if field == "level" then return levelWords(spec) end
    local v = spec[field]
    if type(v) ~= "string" or v == "" then return nil end
    return v
end

local function inWords(values)
    local parts = {}
    for _, w in ipairs(WORDS) do
        local v = values[w[1]]
        if v then parts[#parts + 1] = w[2] and NS.L[w[2]]:format(v) or v end
    end
    return table.concat(parts, " · ")
end

-- The specs' values as one set when they differ in one field at most, that field's values listed
-- ("Priest, Druid"); nil when they differ in more, or one of them leaves the field out.
local function folded(sets)
    local out, open = {}, nil
    for _, w in ipairs(WORDS) do
        local field, seen, list = w[1], {}, {}
        for _, set in ipairs(sets) do
            local v = set[field]
            if not seen[v or ""] then
                seen[v or ""] = true
                list[#list + 1] = v or ""
            end
        end
        if #list > 1 then
            if open or seen[""] then return nil end
            open = field
        end
        out[field] = list[1] ~= "" and table.concat(list, ", ") or nil
    end
    return out
end

--- One spec, or a list of them run in turn, in words (see the file header). An empty spec is "".
--- @param specs table
--- @return string
function Query.Words(specs)
    if type(specs) ~= "table" then return "" end
    local sets = {}
    for i, spec in ipairs(specs[1] and specs or { specs }) do
        sets[i] = {}
        for _, w in ipairs(WORDS) do sets[i][w[1]] = valueOf(spec, w[1]) end
    end
    local one = folded(sets)
    if one then return inWords(one) end
    local parts = {}
    for i, set in ipairs(sets) do parts[i] = inWords(set) end
    return table.concat(parts, " + ")
end

--- The class token a spec's class names, when it is one of this client's class names (the planner writes
--- ClassName's); nil for no class or any other word.
--- @param spec table
--- @return string|nil
function Query.ClassToken(spec)
    local want = type(spec.class) == "string" and spec.class:lower()
    if not want then return nil end
    for _, token in ipairs(NS.Compat.Classes()) do
        local name = NS.Compat.ClassName(token)
        if name and name:lower() == want then return token end
    end
    return nil
end

Query.PARTS_SHOWN = 3   -- how many parts PartWords names

-- A part's levels inside a sentence: "level 54 to 60".
local function levelPart(spec)
    local lo, hi = tonumber(spec.minLevel), tonumber(spec.maxLevel)
    if lo and hi and lo == hi then return NS.L["level %d"]:format(lo) end
    if lo and hi then return NS.L["level %d to %d"]:format(lo, hi) end
    if lo then return NS.L["level %d and up"]:format(lo) end
    return hi and NS.L["up to level %d"]:format(hi) or nil
end

-- What sets a part apart from the search it was cut from.
local function partText(spec)
    local out = {}
    out[#out + 1] = levelPart(spec)
    out[#out + 1] = spec.race
    out[#out + 1] = spec.class
    return table.concat(out, " ")
end

-- `specs` with neighbors in level, alike in race and class, as one.
local function joined(specs)
    local out = {}
    for _, spec in ipairs(specs) do
        local last = out[#out]
        if last and last.maxLevel and spec.minLevel == last.maxLevel + 1 and last.race == spec.race and last.class == spec.class then
            last.maxLevel = spec.maxLevel
        else
            out[#out + 1] = copy(spec)
        end
    end
    return out
end

--- Parts of a search in words, inside a sentence: "level 54 to 60", "level 60 Orc, level 60 Troll and 4 more".
--- `one`: they were all cut from one query, so only levels, race and class are named ("" for that query whole);
--- else each is named in full, as Words does.
--- @param specs table[]
--- @param one boolean
--- @return string
function Query.PartWords(specs, one)
    local list, out = one and joined(specs) or specs, {}
    for i = 1, math.min(#list, Query.PARTS_SHOWN) do
        out[i] = one and partText(list[i]) or Query.Words(list[i])
    end
    local text = table.concat(out, ", ")
    if #list > Query.PARTS_SHOWN then return NS.L["%s and %d more"]:format(text, #list - Query.PARTS_SHOWN) end
    return text
end

-- The level a range is cut after: under or over the reply's middle level, whichever divides the reply more
-- evenly; the middle of the range with no level read.
local function cutAfter(lo, hi, rows)
    local seen = {}
    for _, r in ipairs(rows) do
        local lv = tonumber(r.level)
        if lv and lv >= lo and lv <= hi then seen[#seen + 1] = lv end
    end
    if #seen == 0 then return math.floor((lo + hi) / 2) end
    table.sort(seen)
    local mid, under, over = seen[math.ceil(#seen / 2)], 0, 0
    for _, lv in ipairs(seen) do
        if lv < mid then under = under + 1 elseif lv > mid then over = over + 1 end
    end
    if mid == lo then return lo end
    if mid == hi then return hi - 1 end
    return under >= over and mid - 1 or mid
end

local function byLevel(spec, lo, hi, rows)
    local cut = cutAfter(lo, hi, rows)
    local a, b = copy(spec), copy(spec)
    a.minLevel, a.maxLevel = lo, cut
    b.minLevel, b.maxLevel = cut + 1, hi
    return { a, b }
end

-- One part a value of `field`, at the one level `lo`.
local function byField(spec, lo, field, values)
    local parts = {}
    for i, v in ipairs(values) do
        local p = copy(spec)
        p.minLevel, p.maxLevel, p[field] = lo, lo, v
        parts[i] = p
    end
    return parts
end

local function classNames()
    local out = {}
    for _, token in ipairs(NS.Compat.Classes()) do out[#out + 1] = NS.Compat.ClassName(token) end
    return out
end

-- The races to ask for, and whether the reply showed one the client's list lacks (added at the end).
local function raceNames(rows)
    local out, known, more = NS.Compat.Races(), {}, false
    for _, race in ipairs(out) do known[race:lower()] = true end
    for _, r in ipairs(rows) do
        local race = r.race
        if type(race) == "string" and race ~= "" and not known[race:lower()] then
            known[race:lower()], more = true, true
            out[#out + 1] = race
        end
    end
    return out, more
end

--- The parts a query should be cut into after its reply (see THE PLANNER). `gotCap` is whether that reply
--- reached the server's cap; under it there is nothing to split. `rows` is what the reply listed
--- (NS.Compat.WhoInfo's shape). A level range (no level means 1 to NS.Compat.MaxLevel()) is cut in two; a single
--- level is split by race, then by class; one level with a class and a race is the floor: an empty list, with
--- `floorHit` both as its field and as the second return. Each part is a fresh copy; `spec` is never changed.
--- @param spec table
--- @param gotCap boolean
--- @param rows table[]|nil
--- @return table parts, boolean floorHit
function Planner.Split(spec, gotCap, rows)
    if not gotCap or type(spec) ~= "table" then return {}, false end
    rows = rows or {}
    local lo = tonumber(spec.minLevel) or 1
    local hi = tonumber(spec.maxLevel) or NS.Compat.MaxLevel()
    if hi < lo then hi = lo end
    if lo < hi then return byLevel(spec, lo, hi, rows), false end
    local races, unknown = raceNames(rows)
    if not spec.race and (spec.class or not unknown) then return byField(spec, lo, "race", races), false end
    if not spec.class then return byField(spec, lo, "class", classNames()), false end
    return { floorHit = true }, true
end
