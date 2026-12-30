local _, NS = ...
-- modules/StoreInspect.lua — Store.SetInspect, the history store's write of an inspect (spec §5's Gear):
-- the last read of someone's gear laid over the one kept, on the person's `inspect` (docs/schema.md). A
-- second file of NS.Store, not a second owner: it writes through the store's own parts and nothing else
-- writes the field. modules/Inspect.lua decides when to read and what a read holds.
--
-- A PARTIAL READ never loses what is known. The client answers an inspect in pieces, so a slot can hold
-- an item whose link it has not loaded: the link already kept for the same item stays, and so do the item
-- level, the spec and the talents such a read had no answer for. The talent trees and the PvP figures
-- come from calls that name no player, so a read often may not ask (modules/Inspect.lua): one without them
-- is incomplete there, whatever its slots say, and keeps the last ones. Trees go with a changed spec.
-- `ranks`, each talent's rank (modules/Talents.lua), comes a few frames after the trees: a read without them
-- keeps the last ones only while the split and the loadout string are still the same, since they would show
-- another build. The same split alone does not prove the same build, so they keep their own date, `ranksT`.
-- `talentsT` is when the loadout string was read: a card opens it only while it is no older than the trees it shows.
-- `treesT` and `pvp.t` are when each was read, so the card can say that it is older than the gear.
--
-- NO POINT SPENT. `unspent = true` says that the client answered the talents and there is no point in any tree, so a card
-- can tell someone with no talents from someone whose talents were never read. It stands only without `trees`: a read with
-- points takes it away. A read without an answer keeps it while the spec and the level are the same, since the next
-- level brings a point.
--
-- ANOTHER CHARACTER. A name can pass to someone else. An inspect keeps the GUID it was read from (`guid`), and a
-- read of another one starts from nothing: neither the last inspect nor the statistics are theirs.
--
-- THE LEVEL. `level` is the player's as it was read: another one now makes the inspect old (modules/Inspect.lua).
--
-- NEARBY. `nearby = true` marks an inspect only the nearby pass asked for. One made for any other reason
-- clears it for good: a later nearby read refreshes that inspect and does not mark it again.
--
-- A GUEST is a stranger whose inspect is shown and not kept (Store.ShowInspect): one the player inspected in a zone
-- never recorded. The last one alone is held, in memory, in a small root of its own, so nothing of them reaches the
-- history, a list, a count or SavedVariables. Store.Person answers them while the history they are a stranger to is
-- the one on show and does not know them, which is what the cards read by. They go with the next guest, Forget, Purge
-- and the session.
--
-- THE CAPTURE ENGINE'S ROOT. An inspect is the engine's own write, so it goes to the real history past test
-- mode's overlay (modules/Store.lua, THE OVERLAY), and LastInspect, which the engine decides by, reads there.
--
-- Store.Titled is here too: the one reader of a stored title, for whatever draws a person's name.
--
-- LOAD ORDER. LOAD-BEARING: after modules/Store.lua, whose Store.__parts it reads at FILE SCOPE.

local Store = NS.Store
local parts = Store.__parts
local plainNumber, plainText = parts.plainNumber, parts.plainText

local function linkID(link)
    return tonumber(link:match("|Hitem:(%d+)"))
end

local function asTable(v) return type(v) == "table" and v or nil end

-- The item links of a read that are plain item links, and whether there is one.
local function plainLinks(given)
    local items, any = {}, false
    for slot, link in pairs(asTable(given) or {}) do
        link = plainText(link)
        if type(slot) == "number" and link and link:find("|Hitem:", 1, true) then
            items[slot], any = link, true
        end
    end
    return items, any
end

-- Whether a read names an item in some slot without its link.
local function namesItem(data)
    for slot, id in pairs(asTable(data.ids) or {}) do
        if plainNumber(id) and data.slots and data.slots[slot] == "pending" then return true end
    end
    return false
end

-- Take the link known for `slot` into `items` when it is the same item's as `id`, or `id` cannot be told.
local function keepKnown(items, known, slot, id)
    local old = known[slot]
    if items[slot] or not old then return end
    id = plainNumber(id)
    if id == nil or linkID(old) == id then items[slot] = old end
end

-- The slot states of a read laid over the links known before (`known`): a slot whose item has no link
-- yet takes the known link into `items` when it is the same item's (or cannot be told), a slot with no
-- state too (the shirt: `ids` alone says it holds something). Answers the states (nil for a read with
-- none) and true when a slot was still pending as it was READ, whatever link it kept.
local function mergeSlots(data, items, known)
    local ids, given = asTable(data.ids) or {}, asTable(data.slots)
    for slot in pairs(ids) do
        if not (given and given[slot]) then keepKnown(items, known, slot, ids[slot]) end
    end
    if not given then return nil end
    local slots, partial = {}, nil
    for slot, state in pairs(given) do
        if state == "pending" then partial = true end
        if state ~= "empty" then keepKnown(items, known, slot, ids[slot]) end
        slots[slot] = items[slot] and "item" or state == "empty" and "empty" or "pending"
    end
    return slots, partial
end

-- A read's talent trees { { name?, icon?, points } } copied plain, or nil: none, or points not plain.
local function plainTrees(given)
    if type(given) ~= "table" then return nil end
    local out = {}
    for i, tree in ipairs(given) do
        local points = type(tree) == "table" and plainNumber(tree.points)
        if not points then return nil end
        out[i] = { name = plainText(tree.name), icon = plainNumber(tree.icon) or plainText(tree.icon), points = points }
    end
    return out[1] and out or nil
end

local BRACKETS = { "v2", "v3", "rbg", "shuffle", "blitz" }

-- The PvP figures { honor?, kills?, ratings? } of a read made at `t` copied plain with that time, or nil with none.
local function plainPvP(given, t)
    if type(given) ~= "table" then return nil end
    local ratings = {}
    for _, b in ipairs(BRACKETS) do
        local v = type(given.ratings) == "table" and plainNumber(given.ratings[b])
        if v and v > 0 then ratings[b] = v end
    end
    local out = { honor = plainNumber(given.honor), kills = plainNumber(given.kills),
        ratings = next(ratings) and ratings or nil }
    if not next(out) then return nil end
    out.t = t
    return out
end

-- Whether two reads' trees hold the same points.
local function sameSplit(a, b)
    if not (a and b) or #a ~= #b then return false end
    for i, tree in ipairs(a) do
        if tree.points ~= b[i].points then return false end
    end
    return true
end

-- A read's packed ranks and when they were read, else the ones known before while nothing in `ins` says that
-- the build is another.
local function ranksOf(data, ins, old)
    local ranks, loadout = plainText(data.ranks), plainText(data.talents)
    if ranks then return ranks, ins.t end
    if not old.ranks or ins.spec ~= old.spec or not sameSplit(ins.trees, old.trees) then return nil end
    if loadout and old.talents and loadout ~= old.talents then return nil end
    return old.ranks, old.ranksT or old.treesT
end

--- Whether `read` (an inspect or statistics, nil for none) is known to be of another character than `guid`.
--- @param read table|nil
--- @param guid string|nil
--- @return boolean
function parts.isAnother(read, guid)
    return read ~= nil and read.guid ~= nil and guid ~= nil and read.guid ~= guid
end

-- A read's loadout string and when it was read, else, for a read in pieces (`partial`), the one known before.
local function loadoutOf(data, ins, old, partial)
    local text = plainText(data.talents)
    if text then return text, ins.t end
    if partial and ins.spec == old.spec then return old.talents, old.talentsT end
    return nil
end

-- A read's talent trees and when they were read, else the ones known before while the spec is the same, unless the read
-- knows that no point is spent (`unspent`).
local function treesOf(data, ins, old)
    local trees = plainTrees(data.trees)
    if trees then return trees, ins.t end
    if data.unspent ~= true and ins.spec == old.spec then return old.trees, old.treesT end
    return nil
end

-- Whether the inspect `ins` is of someone with no point spent (NO POINT SPENT), read at `level`.
local function unspentOf(data, ins, old, level)
    if ins.trees then return nil end
    if data.unspent == true then return true end
    return old.unspent == true and ins.spec == old.spec and level == old.level or nil
end

-- The inspect to store from a read: its level, spec and talents, each kept from the last inspect `old`
-- when this read has no answer and either read was incomplete (the client had not sent it all yet); its
-- trees and PvP figures, each kept whenever this read has none (A PARTIAL READ). The old talents and trees
-- go with a changed spec. `level` is the player's now.
local function newInspect(data, t, items, old, level)
    local slots, partial = mergeSlots(data, items, old.items or {})
    local ins = { t = t, ilvl = plainNumber(data.ilvl), items = items, slots = slots, partial = partial,
        spec = plainNumber(data.spec),
        pvp = plainPvP(data.pvp, t) or old.pvp }
    if (partial or old.partial) and data.bare ~= true then
        ins.ilvl, ins.spec = ins.ilvl or old.ilvl, ins.spec or old.spec
    end
    ins.talents, ins.talentsT = loadoutOf(data, ins, old, partial or old.partial)
    ins.trees, ins.treesT = treesOf(data, ins, old)
    ins.unspent = unspentOf(data, ins, old, level)
    ins.ranks, ins.ranksT = ranksOf(data, ins, old)
    if data.nearby == true and (old.t == nil or old.nearby == true) then ins.nearby = true end
    return ins
end

-- Write the inspect `data` of the player `who` into the root `r` (Store.SetInspect says what of it).
local function write(r, who, data)
    if type(who) ~= "table" or type(data) ~= "table" then return nil end
    local t = plainNumber(data.t)
    if not t then return nil end
    local items, any = plainLinks(data.items)
    if not (any or data.bare == true or plainNumber(data.ilvl) or namesItem(data)) then return nil end
    local key, name, realm = parts.resolveKey(r, who)
    if not key then return nil end
    local p = parts.unitPerson(r, key, name, realm, who, t)
    parts.putRating(p, who.mplus, t)
    local guid, old = plainText(who.guid), p.inspect or {}
    if parts.isAnother(old, guid) then old = {} end
    if parts.isAnother(p.stats, guid) then p.stats = nil end
    local level = plainNumber(who.level)
    p.inspect = newInspect(data, t, items, old, level)
    p.inspect.guid = guid or old.guid
    p.inspect.level = level
    return key, p
end

--- Store an inspect of the player `who` describes (Compat.UnitPlayer's shape: name, realm?, guid?,
--- level?, class?, race?, sex?, title?, guild?, guildRank?, faction?, mplus?) as their `inspect` = { t, ilvl,
--- items = {[slot] = link}, slots = {[slot] = "item"|"empty"|"pending"}, spec, talents, talentsT, trees = {{ name,
--- icon, points }}, treesT, ranks, ranksT, pvp = { honor, kills, ratings, t }, nearby, guid, level }, replacing the last one, except that a
--- pending slot (an item with no link yet, its id in `ids`) keeps the link already known for the same item
--- and is then an "item" slot. A read with a slot pending as it was read is stored `partial = true` and
--- keeps the last level, spec and talents it does not answer; trees and PvP figures a read does not have
--- are kept always (A PARTIAL READ), but for the trees with `unspent` (known to hold no point, and stored so), and `bare` is someone known to
--- wear nothing (both the player's own reads, modules/Self.lua), but nothing of another character (ANOTHER CHARACTER). `nearby` marks the inspect only while no other kind came before it.
--- The person is created when never seen. A secret or non-item link, and any other secret field, is
--- dropped; a read with no item and no item level stores nothing. A read without `slots` stores none.
--- Answers the key, or nil when nothing was stored.
--- @param who table
--- @param data table { t, ilvl?, items?, slots?, ids?, spec?, talents?, trees?, ranks?, pvp?, nearby?, bare?, unspent? }
--- @return string|nil
function Store.SetInspect(who, data)
    local key = write(parts.home(), who, data)
    if key then parts.changed(key) end
    return key
end

local guest   -- { home = the root they are a stranger to, r = their own } (A GUEST)

--- The guest's own root when `key` is theirs, a stranger to the root `r`; else nil.
--- @param r table
--- @param key string|nil
--- @return table|nil
function parts.guestRoot(r, key)
    if not (guest and key and guest.home == r and not r.people[key] and guest.r.people[key]) then return nil end
    return guest.r
end

--- Let the guest go: `key`'s, or with nil whoever it is (Forget player, Purge).
--- @param key string|nil
function parts.dropGuest(key)
    if guest and (key == nil or guest.r.people[key]) then guest = nil end
end

--- Show an inspect of a player the history does not know, and keep nothing (A GUEST). Same arguments and answer as
--- Store.SetInspect.
--- @param who table
--- @param data table
--- @return string|nil
function Store.ShowInspect(who, data)
    local home = parts.home()
    local r = parts.guestRoot(home, (parts.resolveKey(home, who))) or { people = {}, guids = {} }
    local key, p = write(r, who, data)
    if not key then return nil end
    p.level, p.guild, p.guildRank = plainNumber(who.level), plainText(who.guild), plainText(who.guildRank)
    guest = { home = home, r = r }
    parts.changed(key)
    return key
end

--- `person`'s name wearing their title ("Sergeant Dae'gun", "Dae'gun the Explorer"), or the bare name
--- with none. The only reader of a stored title: the pattern is filled in by hand, never by string.format,
--- and one that does not hold exactly one %s (a damaged or hand-edited file) is no title. `name` stands
--- in for person.name when given. Nil for no person or no name.
--- @param person table|nil
--- @param name string|nil
--- @return string|nil
function Store.Titled(person, name)
    if type(person) ~= "table" then return nil end
    name = plainText(name) or plainText(person.name)
    local title = name and plainText(person.title)
    if not title then return name end
    local names, odd = 0, false
    local text = title:gsub("%%(.?)", function(c)
        if c == "%" then return "%" end
        if c == "s" then names = names + 1 else odd = true end
        return name
    end)
    if names ~= 1 or odd then return name end
    return text
end

--- The person the capture engine knows by `guid`, else by `key`, and their stored inspect (read it, never
--- write it): nil, nil for someone unknown, nil second with no inspect or another character's. Two lookups, no
--- walk.
--- @param guid string
--- @param key string|nil
--- @return string|nil key, table|nil inspect
function Store.LastInspect(guid, key)
    local r = parts.home()
    key = r.guids[guid] or key
    local p = key and r.people[key]
    if not p then return nil, nil end
    if parts.isAnother(p.inspect, guid) then return key, nil end
    return key, p.inspect
end

--- How many inspects kept only the nearby pass asked for (inspect.nearby). Walks everyone, so it is for
--- the diagnostics report alone.
--- @return number
function Store.NearbyCount()
    local n = 0
    for _, p in pairs(parts.home().people) do
        if p.inspect and p.inspect.nearby then n = n + 1 end
    end
    return n
end
