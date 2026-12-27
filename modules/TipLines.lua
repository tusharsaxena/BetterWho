local _, NS = ...
-- modules/TipLines.lua: NS.TipLines, which lines the unit tooltip's block can show, in what order and when: the catalog,
-- the player's own order and choices laid over it, and their writer. modules/UnitTip.lua makes the lines, the Tooltip page
-- (settings/TipLinesPage.lua) lists them.
--
-- STORED as what differs. `tooltip.order` is the player's order, a list of ids, empty for the catalog's; `tooltip.when` is
-- { [id] = "always"|"shift"|"never" } for the lines set to something else than the catalog says. So a line a later version
-- adds comes after the one it follows in the catalog, as the catalog has it, and an id no longer known is passed over.
-- Every write is one whole table through NS.SetByPath, so a drag is one change.
--
-- THE SECTIONS keep their own order (TL.SECTIONS). The player orders the lines inside each, so an order stored before the
-- sections were fixed keeps what it says of the lines of one section.
--
-- LOAD ORDER. Conventional: reads NS.L at FILE SCOPE; the settings at CALL time.

NS.TipLines = NS.TipLines or {}
local TL = NS.TipLines
local L = NS.L

--- When a line shows, in the order the menu has them.
TL.MODES = { "always", "shift", "never" }
TL.ORDER_PATH, TL.WHEN_PATH = "tooltip.order", "tooltip.when"

-- The sections in the order the block has them, whatever the player's order is, and what each is called.
TL.SECTIONS = { "general", "pve", "pvp", "social" }
TL.SECTION = { general = L["General"], pve = L["PvE"], pvp = L["PvP"], social = L["Social"] }

-- Each: `id`; `label` and `sub`, what the settings page calls it; `when`, the default; `section`, the heading it stands
-- under, one of TL.SECTIONS, whose lines stand together here. `clients`: a line of those clients alone.
TL.CATALOG = {
    { id = "class", section = "general", when = "always", label = L["Class, talents and item level"],
        sub = L["Class color and icon; item level by rank"] },
    { id = "gaps", section = "general", when = "never", label = L["Gear gaps"], sub = L["Empty slots and items not enchanted"] },
    { id = "professions", section = "general", when = "always", label = L["Primary professions"], sub = L["Icons with the highest skill"] },
    { id = "secondary", section = "general", when = "always", label = L["Secondary professions"], sub = L["Cooking, Fishing and First Aid"] },
    { id = "against", section = "general", when = "never", label = L["Compared with you"], sub = L["Their item level against yours"] },
    { id = "inspected", section = "general", when = "shift", label = L["Age of the inspect"] },
    { id = "leftguild", section = "general", when = "never", label = L["Guild changes"], sub = L["For someone who switched guilds"] },
    { id = "quests", section = "general", when = "never", label = L["Quests completed"] },
    { id = "kills", section = "general", when = "never", label = L["Total kills"] },
    { id = "gold", section = "general", when = "never", label = L["Total gold acquired"] },
    { id = "dungeons", section = "pve", when = "always", label = L["Dungeon bosses"], sub = L["Kills, and how many different bosses"] },
    { id = "raids", section = "pve", when = "always", label = L["Raid bosses"], sub = L["Every raid size together"] },
    { id = "raid10", section = "pve", when = "never", clients = { "forever" }, label = L["10-player raid bosses"] },
    { id = "raid20", section = "pve", when = "never", clients = { "forever" }, label = L["20-player raid bosses"] },
    { id = "raid40", section = "pve", when = "never", clients = { "forever" }, label = L["40-player raid bosses"] },
    { id = "otherbosses", section = "pve", when = "always", label = L["Other bosses"], sub = L["Bosses that are of neither"] },
    -- RETAIL, DEAD CODE (#11)
    { id = "raiderio", section = "pve", when = "always", clients = { "retail" }, label = L["Raider.IO score"],
        sub = L["With the Raider.IO addon"] },
    { id = "here", section = "pve", when = "never", label = L["Bosses in this dungeon"], sub = L["Only inside one the game counts"] },
    { id = "pvp", section = "pvp", when = "always", label = L["PvP rank and kills"] },
    { id = "battlegrounds", section = "pvp", when = "always", label = L["Battlegrounds"], sub = L["Won, played and share won"] },
    { id = "duels", section = "pvp", when = "never", label = L["Duels"] },
    { id = "seen", section = "social", when = "always", label = L["Last seen"] },
    { id = "groups", section = "social", when = "always", label = L["Groups together"] },
    { id = "tags", section = "social", when = "always", label = L["Tags"] },
    { id = "note", section = "social", when = "always", label = L["Your note"] },
    { id = "history", section = "social", when = "never", label = L["Your history in short"] },
    { id = "levels", section = "social", when = "shift", label = L["Levels since you first met"] },
    { id = "guildmet", section = "social", when = "never", label = L["Their guild, from your side"],
        sub = L["How many of its members you have met"] },
}

local BY_ID = {}
for i, line in ipairs(TL.CATALOG) do
    BY_ID[line.id] = line
    line.place = i
end

--- The catalog's entry of `id`, or nil.
--- @param id string
--- @return table|nil
function TL.Line(id) return BY_ID[id] end

--- Whether `mode` is one of TL.MODES.
--- @param mode any
--- @return boolean
function TL.IsMode(mode) return mode == "always" or mode == "shift" or mode == "never" end

local function setting(cfg, name)
    local v = cfg and cfg[name]
    return type(v) == "table" and v or {}
end

local function stored() return NS.db and NS.db.profile.tooltip or nil end

-- Put the catalog's line `line` into `order`, after the nearest one before it in the catalog that is there.
local function insert(order, has, line)
    local at = 1
    for i, id in ipairs(order) do
        for before = line.place - 1, 1, -1 do
            local other = TL.CATALOG[before].id
            if has[other] then
                if other == id then at = i + 1 end
                break
            end
        end
    end
    table.insert(order, at, line.id)
    has[line.id] = true
end

-- `order` with the lines of each section together, the sections in theirs.
local function grouped(order)
    local out = {}
    for _, section in ipairs(TL.SECTIONS) do
        for _, id in ipairs(order) do
            if BY_ID[id].section == section then out[#out + 1] = id end
        end
    end
    return out
end

--- Every line's id in the player's order, those of the other client too: one profile keeps one order on both.
--- @param cfg table|nil the tooltip's settings (the profile's by default)
--- @return string[]
function TL.Order(cfg)
    local order, has = {}, {}
    for _, id in ipairs(setting(cfg or stored(), "order")) do
        if BY_ID[id] and not has[id] then order[#order + 1], has[id] = id, true end
    end
    for _, line in ipairs(TL.CATALOG) do
        if not has[line.id] then insert(order, has, line) end
    end
    return grouped(order)
end

--- The ids this client has, in the player's order.
--- @param cfg table|nil
--- @return string[]
function TL.Shown(cfg)
    local out = {}
    for _, id in ipairs(TL.Order(cfg)) do
        local clients = BY_ID[id].clients
        if not clients or NS.Compat.ForClient(clients) then out[#out + 1] = id end
    end
    return out
end

--- When the line `id` shows: "always", "shift" or "never".
--- @param id string
--- @param cfg table|nil
--- @return string
function TL.When(id, cfg)
    local mode = setting(cfg or stored(), "when")[id]
    return TL.IsMode(mode) and mode or BY_ID[id].when
end

--- Move the line at `from` to `to`, both places in TL.Shown and in one section. A line of the other client keeps its
--- neighbors.
--- @param from number
--- @param to number
--- @return boolean
function TL.Move(from, to)
    local shown, order = TL.Shown(), TL.Order()
    local id, target = shown[from], shown[to]
    if not (id and target) or from == to or BY_ID[id].section ~= BY_ID[target].section then return false end
    for i, other in ipairs(order) do
        if other == id then table.remove(order, i) break end
    end
    for i, other in ipairs(order) do
        if other == target then table.insert(order, from < to and i + 1 or i, id) break end
    end
    return NS.SetByPath(TL.ORDER_PATH, order) == true
end

--- Choose when the line `id` shows.
--- @param id string
--- @param mode string one of TL.MODES
--- @return boolean
function TL.SetWhen(id, mode)
    if not (BY_ID[id] and TL.IsMode(mode)) then return false end
    local out = {}
    for k, v in pairs(setting(stored(), "when")) do out[k] = v end
    out[id] = mode ~= BY_ID[id].when and mode or nil
    return NS.SetByPath(TL.WHEN_PATH, out) == true
end
