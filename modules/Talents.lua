local _, NS = ...
-- modules/Talents.lua: NS.Talents, an inspected player's talents: the ranks read while the client still holds
-- their inspect (Begin, Step), and what the cards and the talent window draw of them (For).
--
-- WHAT IS KEPT. person.inspect.ranks, one string of "node:rank" for every node with a point in it, joined by
-- ",", with ":entry" after it where the node offers a choice; and once per class (WoW Forever) or class and
-- specialization (Retail) the layout the nodes stand in, global.talentLayouts (modules/StoreStats.lua).
--
-- THE READ. The inspect's trait config names no player: modules/Inspect.lua steps a read only while it knows
-- whose it is, and drops it the moment it does not. NODES a frame. The first player of a class costs every
-- node and its spell; the next ones only the nodes of the layout, until the game's build changes. Anything
-- the client will not say plainly ends the read with nothing: the split stays, the nodes stay empty.
--
-- AFTER A PATCH the layout may be newer than someone's ranks. A rank the layout has no place for (its node or its
-- choice is gone) means the talents were renumbered: none of that person's are drawn until their next inspect,
-- since a learned one would show as untaken. A rank over the most is no such sign: gear can grant one.
--
-- THE TREES. WoW Forever's nodes name the groups they are in, and the trees are groups. Retail's go by what
-- they cost: the class's currency or the specialization's; one with no cost goes to the tree whose columns it
-- stands in, and a hero tree's node names its tree. Both hero trees of a specialization are kept, and For
-- hands over the one the player uses, by its name.
--
-- THE GRID. `col` and `row` count from 1 in each tree. The step between two is the smallest gap that is no
-- jitter, so Retail's half columns are columns of their own and an empty one stays empty.

NS.Talents = NS.Talents or {}
local Talents = NS.Talents

Talents.NODES = 40     -- nodes read a frame
Talents.JITTER = 0.25  -- a gap under this share of the widest one is no step of the grid

-- ── the read ─────────────────────────────────────────────────────────────────────────────────

--- Begin a read of the talents of the player the client inspected last, or nil when it cannot be made.
--- @param specID number|nil
--- @param class string|nil the class token
--- @return table|nil job for Step
function Talents.Begin(specID, class)
    local src = NS.Compat.InspectTalentSource(specID, class)
    if not src then return nil end
    local known = NS.Store.TalentLayout(src.key, true)
    local job = { src = src, at = 1, ids = src.nodes, packed = {}, nodes = {} }
    if known and known.build == src.build then
        job.known, job.ids = true, {}
        for i, node in ipairs(known.nodes) do job.ids[i] = node.id end
    end
    return job
end

-- Whether `list` holds `v`.
local function holds(list, v)
    for _, x in ipairs(list or {}) do
        if x == v then return true end
    end
    return false
end

-- Which tree of the read a node belongs to: its number, 0 when only its place can tell, or nil for none.
local function treeOf(job, node)
    if not node.sub and not node.visible then return nil end
    for i, tree in ipairs(job.src.trees) do
        if tree.group and holds(node.groups, tree.group) then return i end
        if node.sub and tree.sub == node.sub then return i end
    end
    if node.sub or job.src.grouped then return nil end
    local currency = NS.Compat.InspectNodeCurrency(job.src.config, node.id)
    for i, tree in ipairs(job.src.trees) do
        if currency and tree.currency == currency then return i end
    end
    return 0
end

-- The talents a node offers: { [entry] = { spell, icon } } and the first; nil for a node with no spell (the
-- choice of a hero tree).
local function talentsOf(job, node)
    local out, first = {}, nil
    for _, entry in ipairs(node.entries) do
        local spell, icon = NS.Compat.InspectEntry(job.src.config, entry)
        if spell then
            out[entry] = { spell = spell, icon = icon }
            first = first or out[entry]
        end
    end
    return first and out, first
end

-- Read one node into the job; answers false when the client will not say it plainly.
local function readNode(job, id)
    local node = NS.Compat.InspectNode(job.src.config, id)
    if node == false then return false end
    if not node then return true end
    if not job.known then
        local tree = treeOf(job, node)
        local all, first = nil, nil
        if tree then all, first = talentsOf(job, node) end
        if not first then return true end
        job.nodes[#job.nodes + 1] = { id = id, tree = tree, x = node.x, y = node.y, max = node.max,
            spell = first.spell, icon = first.icon, entries = #node.entries > 1 and all or nil }
    end
    if node.rank > 0 then
        job.packed[#job.packed + 1] = node.entry and ("%d:%d:%d"):format(id, node.rank, node.entry)
            or ("%d:%d"):format(id, node.rank)
    end
    return true
end

-- The nodes with no tree of their own go to the one whose columns are nearest, by the nodes that have one.
local function placeStrays(nodes)
    local span = {}
    for _, n in ipairs(nodes) do
        if n.tree > 0 then
            local s = span[n.tree] or { n.x, n.x }
            span[n.tree] = { math.min(s[1], n.x), math.max(s[2], n.x) }
        end
    end
    for _, n in ipairs(nodes) do
        if n.tree == 0 then
            local best
            for tree = 1, 2 do
                local s = span[tree]
                local off = s and math.max(s[1] - n.x, n.x - s[2], 0)
                if off and (not best or off < best) then best, n.tree = off, tree end
            end
        end
    end
end

-- The least of `values` and the step of their grid (THE GRID).
local function grid(values)
    table.sort(values)
    local widest, step = 0, nil
    for i = 2, #values do widest = math.max(widest, values[i] - values[i - 1]) end
    for i = 2, #values do
        local gap = values[i] - values[i - 1]
        if gap > widest * Talents.JITTER and gap < (step or math.huge) then step = gap end
    end
    return values[1], step or 1
end

-- Turn the client's positions into columns and rows, tree by tree.
local function toGrid(nodes, trees)
    for tree = 1, trees do
        local xs, ys = {}, {}
        for _, n in ipairs(nodes) do
            if n.tree == tree then xs[#xs + 1], ys[#ys + 1] = n.x, n.y end
        end
        if #xs > 0 then
            local left, across = grid(xs)
            local top, down = grid(ys)
            for _, n in ipairs(nodes) do
                if n.tree == tree then
                    n.col = math.floor((n.x - left) / across + 0.5) + 1
                    n.row = math.floor((n.y - top) / down + 0.5) + 1
                end
            end
        end
    end
end

-- The layout of a finished read, or nil when it found no node with a tree.
local function layoutOf(job)
    placeStrays(job.nodes)
    local nodes, trees = {}, {}
    for i, t in ipairs(job.src.trees) do trees[i] = { name = t.name, icon = t.icon } end
    toGrid(job.nodes, #trees)
    for _, n in ipairs(job.nodes) do
        if n.col then
            nodes[#nodes + 1] = { id = n.id, tree = n.tree, col = n.col, row = n.row, max = n.max,
                spell = n.spell, icon = n.icon, entries = n.entries }
        end
    end
    return nodes[1] and { build = job.src.build, trees = trees, nodes = nodes } or nil
end

--- Read the next NODES nodes. Answers true when the read is over: `job.ranks` then holds the packed ranks, or
--- nil when they could not be read, and a layout not known before is kept.
--- @param job table
--- @return boolean
function Talents.Step(job)
    local last = math.min(#job.ids, job.at + Talents.NODES - 1)
    for i = job.at, last do
        if not readNode(job, job.ids[i]) then return true end
    end
    job.at = last + 1
    if job.at <= #job.ids then return false end
    if not job.known then
        local layout = layoutOf(job)
        if not layout then return true end
        NS.Store.SetTalentLayout(job.src.key, layout)
    end
    if job.packed[1] then job.ranks = table.concat(job.packed, ",") end
    return true
end

-- ── what is drawn ────────────────────────────────────────────────────────────────────────────

-- The packed ranks as { [node] = rank } and { [node] = entry }.
local function unpackRanks(packed)
    local ranks, entries = {}, {}
    for id, rank, entry in packed:gmatch("(%d+):(%d+):?(%d*)") do
        id = tonumber(id)
        ranks[id], entries[id] = tonumber(rank), tonumber(entry)
    end
    return ranks, entries
end

local function isForever() return NS.Compat.ForClient({ "forever" }) end

-- The key a person's layout is kept under, or nil.
local function layoutKey(p)
    if not p.class then return nil end
    if isForever() then return p.class end
    return p.inspect.spec and ("%s:%d"):format(p.class, p.inspect.spec) or nil
end

-- Which tree of `layout` is the person's tree number `i`: the one of that name, else (a layout read in another
-- language) the one in its place, which a hero tree has not.
local function layoutTree(layout, name, i)
    for at, t in ipairs(layout.trees) do
        if name and t.name == name then return at end
    end
    return (isForever() or i < 3) and i or nil
end

local function nodesOf(layout, tree, ranks, entries)
    local out = {}
    for _, n in ipairs(layout.nodes) do
        if n.tree == tree then
            local pick = n.entries and n.entries[entries[n.id]] or n
            out[#out + 1] = { col = n.col, row = n.row, rank = ranks[n.id] or 0, max = n.max, spell = pick.spell,
                icon = pick.icon }
        end
    end
    return out
end

-- Whether every rank of a build has its place in `layout` (AFTER A PATCH).
local function fits(layout, ranks, entries)
    local left = 0
    for _ in pairs(ranks) do left = left + 1 end
    for _, n in ipairs(layout.nodes) do
        local entry = entries[n.id]
        if entry and n.entries and not n.entries[entry] then return false end
        if ranks[n.id] then left = left - 1 end
    end
    return left == 0
end

-- The layout, the ranks and the choices to draw the inspect of the person `p` with, or nil when either is not
-- known or they do not belong together.
local function buildOf(p)
    local layout = p.inspect.ranks and NS.Store.TalentLayout(layoutKey(p))
    if not layout then return nil end
    local ranks, entries = unpackRanks(p.inspect.ranks)
    if not fits(layout, ranks, entries) then return nil end
    return layout, ranks, entries
end

-- "Hunter 31/0/20" on WoW Forever, "Fury Warrior" on Retail.
local function headlineOf(p, trees)
    local words = {}
    local class = p.class and NS.Compat.ClassName(p.class)
    if isForever() then
        local points = {}
        for i, t in ipairs(trees) do points[i] = tostring(t.points) end
        words[1], words[2] = class or table.concat(points, "/"), class and table.concat(points, "/")
    else
        local spec = NS.Compat.SpecName(p.inspect.spec) or (trees[2] and trees[2].name)
        words[1], words[2] = spec or class, spec and class
    end
    return table.concat(words, " ")
end

--- Someone's talents as they are drawn, or nil when no inspect read their split: { class, headline, t, trees =
--- { { name, icon, points, nodes = { { col, row, rank, max, spell, icon } } } } }. `nodes` holds every talent
--- of the tree, untaken ones at rank 0, and is empty when the ranks or the layout are not known. `t` is when the
--- split was read, or the talents where those are older.
--- @param key string
--- @return table|nil
function Talents.For(key)
    local p = NS.Store.Person(key)
    local ins = p and p.inspect
    if not (ins and ins.trees and ins.trees[1]) then return nil end
    local layout, ranks, entries = buildOf(p)
    local trees = {}
    for i, t in ipairs(ins.trees) do
        local at = layout and layoutTree(layout, t.name, i)
        trees[i] = { name = t.name, icon = t.icon, points = t.points,
            nodes = at and nodesOf(layout, at, ranks, entries) or {} }
    end
    return { class = p.class, headline = headlineOf(p, trees), t = layout and ins.ranksT or ins.treesT or ins.t,
        trees = trees }
end

--- Whether OpenInGame has a build of `key`'s to show: their last inspect gave a loadout string.
--- @param key string
--- @return boolean
function Talents.CanOpenInGame(key)
    local p = NS.Store.Person(key)
    local loadout = p and p.inspect and p.inspect.talents
    return type(loadout) == "string" and loadout ~= "" and NS.Compat.HasTalentLinks()
end

--- Open the game's own talent window, read only, on `key`'s stored build. False with no build, in combat, or
--- when the client will not.
--- @param key string
--- @return boolean opened
function Talents.OpenInGame(key)
    if not Talents.CanOpenInGame(key) then return false end
    local p = NS.Store.Person(key)
    return NS.Compat.OpenTalentBuild(p.inspect.talents, p.inspect.spec, p.level or NS.Compat.MaxLevel(), p.name)
end
