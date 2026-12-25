local _, NS = ...
-- modules/StoreInspect.lua — Store.SetInspect, the history store's write of an inspect (spec §5's Gear):
-- the last read of someone's gear laid over the one kept, on the person's `inspect` (docs/schema.md). A
-- second file of NS.Store, not a second owner: it writes through the store's own parts and nothing else
-- writes the field. modules/Inspect.lua decides when to read and what a read holds.
--
-- A PARTIAL READ never loses what is known. The client answers an inspect in pieces, so a slot can hold
-- an item whose link it has not loaded: the link already kept for the same item stays, and so do the item
-- level, the spec and the talents such a read had no answer for.
--
-- THE CAPTURE ENGINE'S ROOT. An inspect is the engine's own write, so it goes to the real history past test
-- mode's overlay (modules/Store.lua, THE OVERLAY).
--
-- LOAD ORDER. LOAD-BEARING: after modules/Store.lua, whose Store.__parts it reads at FILE SCOPE.

local Store = NS.Store
local parts = Store.__parts
local plainNumber, plainText = parts.plainNumber, parts.plainText

local function linkID(link)
    return tonumber(link:match("|Hitem:(%d+)"))
end

-- The item links of a read that are plain item links, and whether there is one.
local function plainLinks(given)
    local items, any = {}, false
    for slot, link in pairs(type(given) == "table" and given or {}) do
        link = plainText(link)
        if type(slot) == "number" and link and link:find("|Hitem:", 1, true) then
            items[slot], any = link, true
        end
    end
    return items, any
end

-- Whether a read names an item in some slot without its link.
local function namesItem(data)
    for slot, id in pairs(type(data.ids) == "table" and data.ids or {}) do
        if plainNumber(id) and data.slots and data.slots[slot] == "pending" then return true end
    end
    return false
end

-- The slot states of a read laid over the links known before (`known`): a slot whose item has no link
-- yet takes the known link into `items` when it is the same item's (or cannot be told), a slot with no
-- state too (the shirt: `ids` alone says it holds something). Answers the states (nil for a read with
-- none) and true when a slot was still pending as it was READ, whatever link it kept.
local function mergeSlots(data, items, known)
    local ids = type(data.ids) == "table" and data.ids or {}
    local function keep(slot)
        local id, old = plainNumber(ids[slot]), known[slot]
        if not items[slot] and old and (id == nil or linkID(old) == id) then items[slot] = old end
    end
    local given = type(data.slots) == "table" and data.slots or nil
    for slot in pairs(ids) do
        if not (given and given[slot]) then keep(slot) end
    end
    if not given then return nil end
    local slots, partial = {}, nil
    for slot, state in pairs(given) do
        if state == "pending" then partial = true end
        if state ~= "empty" then keep(slot) end
        slots[slot] = items[slot] and "item" or state == "empty" and "empty" or "pending"
    end
    return slots, partial
end

-- The inspect to store from a read: its level, spec and talents, each kept from the last inspect `old`
-- when this read has no answer and either read was incomplete (the client had not sent it all yet). The
-- old talents go with a changed spec.
local function newInspect(data, t, items, old)
    local slots, partial = mergeSlots(data, items, old.items or {})
    local ins = { t = t, ilvl = plainNumber(data.ilvl), items = items, slots = slots, partial = partial,
        spec = plainNumber(data.spec), talents = plainText(data.talents) }
    if partial or old.partial then
        ins.ilvl, ins.spec = ins.ilvl or old.ilvl, ins.spec or old.spec
        if ins.spec == old.spec then ins.talents = ins.talents or old.talents end
    end
    return ins
end

--- Store an inspect of the player `who` describes (Compat.UnitPlayer's shape: name, realm?, guid?,
--- class?, race?, sex?) as their `inspect` = { t, ilvl, items = {[slot] = link}, slots = {[slot] =
--- "item"|"empty"|"pending"}, spec, talents }, replacing the last one, except that a pending slot (an
--- item with no link yet, its id in `ids`) keeps the link already known for the same item and is then
--- an "item" slot. A read with a slot pending as it was read is stored `partial = true` and keeps the
--- last level, spec and talents it does not answer. The person is created when never seen. A secret or
--- non-item link, and any other secret field, is dropped; a read with no item and no item level stores
--- nothing. A read without `slots` stores none. Answers the key, or nil when nothing was stored.
--- @param who table
--- @param data table { t, ilvl?, items?, slots?, ids?, spec?, talents? }
--- @return string|nil
function Store.SetInspect(who, data)
    if type(who) ~= "table" or type(data) ~= "table" then return nil end
    local t = plainNumber(data.t)
    if not t then return nil end
    local items, any = plainLinks(data.items)
    if not (any or plainNumber(data.ilvl) or namesItem(data)) then return nil end
    local r = parts.home()
    local key, name, realm = parts.resolveKey(r, who)
    if not key then return nil end
    local p = parts.unitPerson(r, key, name, realm, who)
    p.inspect = newInspect(data, t, items, p.inspect or {})
    parts.changed(key)
    return key
end
