local _, NS = ...
-- modules/SearchWords.lua — NS.SearchWords, the words of a search that fill themselves in at each run (feedback
-- round 5): $myguild$, $myzone$, $mylevel$, $myclass$ and $myrace$, and the sums $mylevel-3$ and $mylevel+3$, held
-- between 1 and the level cap. Capitals do not matter.
--
-- WHERE THEY LIVE. NS.WhoQuery.Parse and Format carry a word like any other value, a level's bound included, so what
-- is typed, built and saved keeps the words. modules/WhoRunner.lua fills them in as a search starts, before anything
-- is sent: every way in goes through it, and a search of several /who keeps the values it began with. A word is
-- filled in after the text is read, field by field, so a value with a blank or a quote in it stays one value.
--
-- NOTHING TO FILL IN. A word with no value now (no guild; a zone the client hides) and a `$` that belongs to no word
-- known here (no name in the game holds one) each stop the search: Fill answers why, in words for the player, and
-- leaves the word as it was written.
--
-- ONE PAINT, ONE READ. The start page asks for the words of every saved search, twice a row, each time it is painted.
-- Inside W.ReadingOnce a value is read once and a search filled in once; nothing is kept after it.
--
-- LOAD ORDER. Conventional: pure but for the player's own facts, read through NS.Compat at CALL time.

NS.SearchWords = NS.SearchWords or {}
local W = NS.SearchWords
local L = NS.L

-- The filter a word on its own stands for: `$myguild$` alone is the search `g-"$myguild$"`.
local FIELD = { ["$myguild$"] = "guild", ["$myzone$"] = "zone", ["$myclass$"] = "class", ["$myrace$"] = "race" }
local TEXT_FIELDS = { "name", "guild", "class", "race", "zone", "free" }
local WORD = "%$%a[%w%+%-]*%$"

--- What the level word `word` adds to the player's level: 0 for `$mylevel$`, -3 for `$mylevel-3$`; nil for anything
--- else.
--- @param word any
--- @return number|nil
function W.LevelOffset(word)
    if type(word) ~= "string" then return nil end
    local sum = word:lower():match("^%$mylevel(.*)%$$")
    if sum == "" then return 0 end
    return sum and sum:match("^[%+%-]%d+$") and tonumber((sum:gsub("^%+", ""))) or nil
end

--- The filter the word `word` stands for on its own, or nil.
--- @param word string
--- @return string|nil
function W.FieldOf(word) return FIELD[word:lower()] end

-- The player's own value for each word that is a filter's.
local READ = {
    guild = function() return (NS.Compat.UnitGuild("player")) end,
    zone = function() return (NS.Compat.ZoneText()) end,
    class = function() return NS.Compat.ClassName(NS.Compat.PlayerClass()) end,
    race = function() return NS.Compat.PlayerRace() end,
}

local function levelNow(offset)
    local lv = NS.Compat.PlayerLevel()
    return lv and math.max(1, math.min(NS.Compat.MaxLevel(), lv + offset))
end

-- Inside W.ReadingOnce: `values[word]` a value or false, `fills[terms]` W.Fill's answers. Made at the first word read, so a
-- paint with no search in it makes no table (BW-PERF).
local reading, once = false, nil
local function kept()
    if reading and not once then once = { values = {}, fills = {} } end
    return once
end

--- Run `fn(...)`, reading each value once however often it is asked for (see ONE PAINT, ONE READ). An error in it is
--- raised again.
--- @param fn function
function W.ReadingOnce(fn, ...)
    reading = true
    local ok, err = pcall(fn, ...)
    reading, once = false, nil
    if not ok then error(err, 0) end
end

-- The value of the word `word` now (nil for none), and whether it is a word at all. /who has no escape, so a quote
-- in a value is dropped, as Format drops it.
local function readValue(word)
    local offset, field = W.LevelOffset(word), W.FieldOf(word)
    if offset then return levelNow(offset), true end
    if not field then return nil, false end
    local v = READ[field]()
    v = v and v:gsub('"', "")
    return v ~= "" and v or nil, true
end

local function valueOf(word)
    local k = kept()
    local had = k and k.values[word]
    if had ~= nil then return had or nil, true end
    local v, known = readValue(word)
    if k and known then k.values[word] = v or false end
    return v, known
end

--- Whose /who it is: the player's realm and side, which answer it whatever its text ("Realm/Alliance"). Nil when
--- either cannot be read.
--- @return string|nil
function W.Side()
    local k = kept()
    local had = k and k.values.side
    if had ~= nil then return had or nil end
    local realm, faction = NS.Compat.RealmKey(), NS.Compat.UnitFaction("player")
    local side = realm and faction and realm .. "/" .. faction or nil
    if k then k.values.side = side or false end
    return side
end

--- The player's value for `field` (guild, zone, class or race) now, or nil.
--- @param field string
--- @return string|nil
function W.Value(field) return READ[field]() end

local function unknown(word)
    return L["%s is not a word Better Who fills in. It knows $myguild$, $myzone$, $mylevel$, $myclass$, $myrace$, and sums such as $mylevel-3$."]
        :format(word)
end

-- Note on `bad` the first word of a search that stops it.
local function note(bad, word, known)
    if bad.why then return end
    bad.unknown = not known
    bad.why = known and L["%s has nothing to fill in right now, so this search cannot run."]:format(word) or unknown(word)
end

local function fillText(text, bad)
    local out = text:gsub(WORD, function(word)
        local v, known = valueOf(word)
        if v == nil then note(bad, word, known) end
        return v and tostring(v)
    end)
    local stray = text:gsub(WORD, ""):match("%$%S*")
    if stray then note(bad, stray, false) end
    return out
end

local function fillBound(bound, bad)
    if type(bound) ~= "string" or tonumber(bound) then return bound end
    local v, known = valueOf(bound)
    if v == nil then note(bad, bound, known) end
    return v or bound
end

local function fillOne(spec, bad)
    local out = {}
    for k, v in pairs(spec) do out[k] = v end
    for _, k in ipairs(TEXT_FIELDS) do
        if type(out[k]) == "string" and out[k]:find("$", 1, true) then out[k] = fillText(out[k], bad) end
    end
    local lo, hi = fillBound(out.minLevel, bad), fillBound(out.maxLevel, bad)
    if type(lo) == "number" and type(hi) == "number" and lo > hi then lo, hi = hi, lo end
    out.minLevel, out.maxLevel = lo, hi
    return out
end

--- The specs with their words filled in, as copies, and why the search cannot run now: nil when it can, else a
--- line for the player, and whether that is for a word that is not known (see NOTHING TO FILL IN).
--- @param specs table[]
--- @return table[] filled, string|nil why, boolean unknown
function W.Fill(specs)
    local out, bad = {}, {}
    for i, spec in ipairs(specs) do out[i] = fillOne(spec, bad) end
    return out, bad.why, bad.unknown == true
end

--- W.Fill for /who texts.
--- @param terms string[]
--- @return table[] filled, string|nil why, boolean unknown
function W.FillTerms(terms)
    local k = kept()
    local had = k and k.fills[terms]
    if had then return had[1], had[2], had[3] end
    local specs = {}
    for i, t in ipairs(terms) do specs[i] = NS.WhoQuery.Parse(t) end
    local filled, why, unknownWord = W.Fill(specs)
    if k then k.fills[terms] = { filled, why, unknownWord } end
    return filled, why, unknownWord
end

--- Whether any of the /who texts holds a word.
--- @param terms string[]
--- @return boolean
function W.In(terms)
    for _, t in ipairs(terms) do
        if t:find("$", 1, true) then return true end
    end
    return false
end
