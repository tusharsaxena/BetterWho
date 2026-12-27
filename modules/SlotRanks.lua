local _, NS = ...
-- modules/SlotRanks.lua: NS.SlotRanks, how the item level of one slot ranks among the same slot of the other players you
-- inspected at that level, in the bands of the whole item level's rank (NS.PersonFacts). The gear window draws it.
--
-- THE COUNTS are of items, not of levels: [level][kind][item] = how many wear it, both rings one kind and both trinkets
-- one. A walk of the history in steps (NS.Reads) makes them at the first question, and again when they are KEEP_S old or
-- of another world. Nothing is kept with the history.
--
-- AN ITEM'S LEVEL is the client's to say, and only of an item it holds. One it does not hold is asked for once, at most
-- ASK_MOST a look (and READ_MOST levels are read in one, for the frame it is in), and left out of the rank until it is there; Waiting says that some are, and the window looks again.
--
-- LOAD ORDER. LOAD-BEARING: after modules/Reads.lua (NS.Reads.New) and core/BetterWho.lua (NS.STAND_DOWN), used at FILE
-- SCOPE; the store, NS.PersonFacts and NS.Compat at CALL time.

NS.SlotRanks = NS.SlotRanks or {}
local SR = NS.SlotRanks

local KEEP_S, ASK_MOST, READ_MOST = 600, 80, 400
local KIND = { [12] = 11, [14] = 13 }   -- the second ring and trinket count as the first

local counts, making                    -- the finished ones and those being walked, or nil
local levels, links, asked = {}, {}, {} -- by item: its level, a link to it, whether the client was asked for it
local asks, reads, waiting = 0, 0, false
local onReady

-- What tells an item of another level apart: its id, and on Retail the whole link, whose bonuses raise it.
local function itemOf(link)
    if NS.Compat.ForClient({ "retail" }) then return link end
    return link:match("item:(%d+)")
end

local function countPerson(into, p)
    local ins = p.inspect
    if not (ins and ins.items and type(ins.level) == "number") then return end
    local at = into[ins.level] or {}
    into[ins.level] = at
    for slot, link in pairs(ins.items) do
        local item = type(link) == "string" and itemOf(link)
        if item then
            local kind = KIND[slot] or slot
            at[kind] = at[kind] or {}
            at[kind][item], links[item] = (at[kind][item] or 0) + 1, links[item] or link
        end
    end
end

local read = NS.Reads.New({
    name = "slots",
    step = function(budgetMs)
        if not making then return true end
        return making.walker.Step(budgetMs, function(_, p) countPerson(making.by, p) end)
    end,
    done = function()
        local made = making
        making = nil
        if not made or made.root ~= NS.Store.World() then return end
        made.walker, counts = nil, made
        if onReady then onReady() end
    end,
})

--- Have the counts made where there are none of this world, or old ones; `ready` is called when a walk is done.
--- @param ready function|nil
function SR.Start(ready)
    onReady = ready
    local here, now = NS.Store.World(), time()
    if counts and counts.root == here and now - counts.at < KEEP_S or making and making.root == here then return end
    read.Cancel()
    making = { root = here, at = now, by = {}, walker = NS.Store.PeopleWalker() }
    read.Start()
end

--- Drop the counts and what is known of the items.
function SR.Forget()
    read.Cancel()
    counts, making, onReady = nil, nil, nil
    levels, links, asked = {}, {}, {}
end
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = SR.Forget

--- A new look at the ranks: as many items may be asked for as in any, and none is known to be missing yet.
function SR.Look() asks, reads, waiting = 0, 0, false end

--- Whether something was learned or asked for since SR.Look that leaves more to a later look.
--- @return boolean
function SR.Moved() return asks > 0 or reads >= READ_MOST end

--- Whether an item was not there since SR.Look, so that a later look may know more.
--- @return boolean
function SR.Waiting() return waiting end

-- The level of `item`, or nil while the client does not hold it.
local function levelOf(item)
    if levels[item] then return levels[item] end
    local link, loaded = links[item], reads < READ_MOST
    if loaded and not asked[item] and asks < ASK_MOST then
        loaded = NS.Compat.ItemLoaded(link)
        if not loaded then asked[item], asks = true, asks + 1 end
    end
    levels[item] = loaded and NS.Compat.ItemLevel(link) or nil   -- nil for one not held, asked for or not
    if levels[item] then reads = reads + 1 else waiting = true end
    return levels[item]
end

-- The item of `ins` in `slot`: its level, or nil.
local function wornLevel(ins, slot)
    local link = ins and ins.items and ins.items[slot]
    return link and NS.Compat.ItemLevel(link) or nil
end

-- Everyone's items of the kind `slot` is of, at `level`: { [item] = how many }.
local function wornBy(level, slot)
    local by = counts and counts.root == NS.Store.World() and counts.by[level or 0]
    return by and by[KIND[slot] or slot] or {}
end

--- How the item level in `slot` of `key`'s gear ranks: { level, band, share, of, at }. `level` is the item's, `at` theirs at
--- the inspect; the rest as NS.PersonFacts.Rank has it: white with no share under its MIN_RANKED. Nil without an item
--- whose level the client knows.
--- @param key string
--- @param slot number
--- @return table|nil
function SR.Rank(key, slot)
    local p = NS.Store.Person(key)
    local ins = p and p.inspect
    local level = wornLevel(ins, slot)
    if not level then return nil end
    local out = { level = level, band = "white", of = 0, at = ins.level }
    local lower = 0
    for item, n in pairs(wornBy(ins.level, slot)) do
        local other = levelOf(item)
        if other then
            out.of = out.of + n
            if other < level then lower = lower + n end
        end
    end
    if out.of < NS.PersonFacts.MIN_RANKED then return out end
    out.share = lower / out.of
    out.band = NS.PersonFacts.BandOf(out.share)
    return out
end
