local _, NS = ...
-- modules/StoreNotes.lua: the history store's file for the player's own words about a person, not another
-- owner: it writes through the store's own parts (Store.__parts). The note, the tags, the star rating and when
-- the player contacted them.
--
-- person.rating is 1 to 5, or nil for none: one per person, the last one given.
--
-- person.tags = {{ text, tone, auto }}. `auto` marks a tag Better Who added by itself: the role token
-- ("TANK", "HEALER", "DAMAGER") the person had in a group with the player. person.noAuto[token] is one the
-- player removed, which is never added again.
--
-- person.kept = true is the player's *Always keep* mark.
--
-- WHAT KEEPS A PERSON. A note, a rating, a tag the player typed and the mark are never pruned or purged
-- (modules/Store.lua's keeps; the rules that keep others from the prune are modules/StoreKeep.lua's). An automatic
-- tag is no word of theirs and keeps nobody. It goes with the person, and stays with one kept for another reason.
--
-- WHOSE WORDS. When a name has passed to another character (`person.former`, modules/StoreEncounter.lua), a rating,
-- a note, a tag or the mark given under it again takes the person for the player's own once more. Taking one away does not.
--
-- WHICH ROOT. What the player does goes to test mode's sample while one is laid over (modules/Store.lua, THE
-- OVERLAY); AddRoleTag is the group engine's and writes the real history.
--
-- LOAD ORDER. LOAD-BEARING: after modules/Store.lua, whose Store.__parts it reads at FILE SCOPE.

local Store = NS.Store
local parts = Store.__parts
local plainText, plainNumber, changed = parts.plainText, parts.plainNumber, parts.changed
local personFor = parts.personFor

-- One debug line for what the player did to someone, never for the sample world being made.
local function trace(...)
    if NS.State.debug and not NS.TestData.IsBuilding() then NS.Debug("Store", ...) end
end

--- The most stars a person can have.
Store.RATING_MAX = 5

local ROLE_TEXT = { TANK = NS.L["Tank"], HEALER = NS.L["Healer"], DAMAGER = NS.L["DPS"] }

--- Set (or with nil / "" clear) the note on `key`. Notes are never pruned. Answers whether it was stored.
--- @return boolean
function Store.SetNote(key, text)
    local p = personFor(key)
    if not p then return false end
    p.note = plainText(text)
    if p.note then p.former = nil end
    trace("note on %s %s", key, p.note and "saved" or "cleared")   -- never its words
    changed(key)
    return true
end

--- Rate `key` with `stars` (1 to RATING_MAX, whole), or clear the rating with nil or 0. Any other value
--- changes nothing. Answers whether it was taken. Ratings are never pruned.
--- @param key string
--- @param stars number|nil
--- @return boolean
function Store.SetRating(key, stars)
    local n = stars == nil and 0 or plainNumber(stars)
    if not n or n < 0 or n > Store.RATING_MAX or n % 1 ~= 0 then return false end
    if n == 0 and not Store.Rating(key) then return true end
    local p = personFor(key)
    if not p then return false end
    p.rating = n > 0 and n or nil
    if p.rating then p.former = nil end
    trace("%s rated %s stars", key, n)
    changed(key)
    return true
end

--- Mark `key` *Always keep*, or take the mark off. Someone never seen is made for it, as for a rating. Answers
--- whether it was done.
--- @param key string
--- @param on boolean
--- @return boolean
function Store.SetKept(key, on)
    local p
    if on then p = personFor(key) else p = Store.Person(key) end
    if not p then return false end
    p.kept = on and true or nil
    if on then p.former = nil end
    trace("always keep %s: %s", key, on == true)
    changed(key)
    return true
end

--- Whether the player marked `key` *Always keep*.
--- @param key string
--- @return boolean
function Store.IsKept(key)
    local p = Store.Person(key)
    return p ~= nil and p.kept == true
end

--- Whether the player's own words say something of the person `p`: a note, a rating, a tag they typed or the mark (WHAT
--- KEEPS A PERSON), so they count as known. An automatic tag alone says nothing.
--- @param p table|nil
--- @return boolean
function Store.OwnWords(p) return parts.keeps(p) end

--- `key`'s stars (1 to RATING_MAX), or nil with none.
--- @param key string
--- @return number|nil
function Store.Rating(key) return Store.RatingOf(Store.Person(key)) end

--- The stars of the person `p` already in hand (a walk's), or nil with none.
--- @param p table|nil
--- @return number|nil
function Store.RatingOf(p)
    local n = p and plainNumber(p.rating)
    return n and n >= 1 and n <= Store.RATING_MAX and n or nil
end

--- Add a tag { text, tone } to `key`. Tags the player adds are never pruned. Answers whether it was stored.
--- @return boolean
function Store.AddTag(key, text, tone)
    text = plainText(text)
    local p = text and personFor(key)
    if not p then return false end
    p.tags = p.tags or {}
    p.tags[#p.tags + 1] = { text = text, tone = plainText(tone) }
    p.former = nil
    trace("a tag added to %s", key)
    changed(key)
    return true
end

--- Remove `key`'s tag number `i`. An automatic one is not added again.
function Store.RemoveTag(key, i)
    local p = Store.Person(key)
    local tag = p and p.tags and p.tags[i]
    if not tag then return end
    if tag.auto then
        p.noAuto = p.noAuto or {}
        p.noAuto[tag.auto] = true
    end
    table.remove(p.tags, i)
    trace("a tag taken off %s", key)
    changed(key)
end

--- Tag `key` with the role `token` ("TANK", "HEALER", "DAMAGER") they had in a group with the player: once per
--- role, never one the player removed, never beside a tag that already says it, and nobody unknown is made for
--- it. Answers whether a tag was added.
--- @param key string
--- @param token string
--- @return boolean
function Store.AddRoleTag(key, token)
    local text = type(token) == "string" and ROLE_TEXT[token]
    local p = text and type(key) == "string" and parts.home().people[key]
    if not p or (p.noAuto and p.noAuto[token]) then return false end
    p.tags = p.tags or {}
    local lower = text:lower()
    for _, tag in ipairs(p.tags) do
        if tag.auto == token or (type(tag.text) == "string" and tag.text:lower() == lower) then return false end
    end
    p.tags[#p.tags + 1] = { text = text, tone = "info", auto = token }
    trace("role tag %s added to %s", token, key)
    changed(key)
    return true
end

--- Mark `key` as contacted at time `t`.
function Store.MarkContacted(key, t)
    local p = personFor(key)
    if not p then return end
    p.contacted = plainNumber(t)
    changed(key)
end
