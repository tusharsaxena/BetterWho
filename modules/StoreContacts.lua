local _, NS = ...
-- modules/StoreContacts.lua: the history store's file for the contacts with a person: the whispers, the group
-- invites, the trades and the duels between them and the player. Another file of NS.Store, not another owner: it
-- writes through the store's own parts (Store.__parts). modules/Contacts.lua decides what one is.
--
-- AN ENTRY says when, what, how often each way and where, and never a word that was said. It is one string,
-- "t,kind,sent,received,span,zone,sub", the numbers base 36 and the zones the ids of modules/Store.lua's
-- intern list, in the person's `contacts`, oldest first; the oldest go past CONTACTS_CAP. `span` is the seconds
-- from the first of it to the last.
--
-- A BURST IS ONE ENTRY. Another whisper within CONTACT_BURST seconds of the last is counted on it, whoever wrote.
-- So is another invite, trade or duel of the same way.
--
-- NO SIGHTING. A contact raises no Times seen, moves no last seen, and keeps someone at the prune only by the
-- player's rule (modules/StoreKeep.lua). Someone unknown
-- is made with who they are. Anyone never seen, a person known by a note alone too, gets `firstSeen`, when they were
-- first met: from it the prune counts them as it does someone a /who row found (modules/Store.lua, lastActive).
--
-- A TYPED NAME (`knownOnly`) only finds the person. How it was typed says nothing of who they are.
--
-- LOAD ORDER. LOAD-BEARING: after modules/Store.lua, whose Store.__parts it reads at FILE SCOPE.

local Store = NS.Store
local parts = Store.__parts
local b36, un36 = parts.b36, parts.un36

--- The newest contacts kept with one person.
Store.CONTACTS_CAP = 50
--- Seconds after the last of a contact in which the next of its kind is the same one.
Store.CONTACT_BURST = 300

local CODE = { whisper = "w", invite = "i", trade = "t", duel = "d" }
local KIND = {}
for kind, code in pairs(CODE) do KIND[code] = kind end

local PACKED = "^([^,]+),(%a),([^,]+),([^,]+),([^,]+),([^,]*),([^,]*)$"

local function pack(e)
    return table.concat({ b36(e.t), CODE[e.kind], b36(e.sent), b36(e.received), b36(e.span), e.zone, e.sub }, ",")
end

-- An entry as stored: its zones still ids. Nil when malformed.
local function unpack(packed)
    local t, code, sent, received, span, zone, sub = packed:match(PACKED)
    if not t then return nil end
    return { t = un36(t), kind = KIND[code], sent = un36(sent), received = un36(received), span = un36(span),
        zone = zone, sub = sub }
end

-- The newest entry of `list` when `c` belongs to it (see the header), else nil.
local function running(list, c, t)
    local e = list[#list] and unpack(list[#list])
    if not e or e.kind ~= c.kind or math.abs(t - e.t - e.span) >= Store.CONTACT_BURST then return nil end
    if c.kind ~= "whisper" and (e.sent > 0) ~= (c.out == true) then return nil end
    return e
end

-- Date the first meeting with `p`, never seen, by the contact at `t` or an earlier group (NO SIGHTING).
local function dateFirst(p, t)
    if p.firstSeen or p.lastSeen then return end
    local g = p.groups and p.groups[1]
    p.firstSeen = math.min(t, g and g.start or t)
end

--- Keep a contact with the player `who` (Compat.UnitPlayer's shape: name, realm?, guid?, class?, race?, sex?),
--- `c` = { t, kind = "whisper"|"invite"|"trade"|"duel", out = the player began it, zone?, sub?,
--- knownOnly = make nobody new }. Answers the person's key, or nil when it was not kept (no time, no such kind,
--- a secret or missing name).
--- @param who table
--- @param c table
--- @return string|nil
function Store.AddContact(who, c)
    local t = parts.plainNumber(c.t)
    if type(who) ~= "table" or not (t and CODE[c.kind]) then return nil end
    local r = parts.home()
    local key, name, realm = parts.resolveKey(r, who)
    if not key or (c.knownOnly and not r.people[key]) then return nil end
    local p = c.knownOnly and r.people[key] or parts.unitPerson(r, key, name, realm, who, t)
    dateFirst(p, t)
    local list = p.contacts or {}
    p.contacts = list
    local e, at = running(list, c, t), #list
    if not e then
        e, at = { t = t, kind = c.kind, sent = 0, received = 0, span = 0, zone = parts.zoneId(r, parts.plainText(c.zone)),
            sub = parts.zoneId(r, parts.plainText(c.sub)) }, #list + 1
    end
    local way = c.out and "sent" or "received"
    e[way], e.span = e[way] + 1, math.max(e.span, t - e.t)
    list[at] = pack(e)
    if #list > Store.CONTACTS_CAP then table.remove(list, 1) end
    parts.changed(key)
    return key
end

--- The contacts with `key`, newest first: { t, last (when it ended), kind, sent, received, zone, sub }. A trade has
--- no way and is counted as sent. Empty for a person never in contact.
--- @param key string
--- @return table[]
function Store.Contacts(key)
    local out, p = {}, Store.Person(key)
    local list, zones = p and p.contacts or {}, parts.root().intern.zones
    for i = #list, 1, -1 do
        local e = unpack(list[i])
        if e then
            e.last, e.span = e.t + e.span, nil
            e.zone, e.sub = zones[un36(e.zone) or 0], zones[un36(e.sub) or 0]
            out[#out + 1] = e
        end
    end
    return out
end
