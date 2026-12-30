local _, NS = ...
-- modules/ScanState.lua: NS.ScanState, how much of a player has been read, and the words for it. Pure: it asks neither
-- the client nor the store. modules/CardData.lua hands it the stored inspect and the card's sections (Of),
-- modules/CardSections.lua writes a block's words (Words), and modules/ScanBar.lua the bar's (Bar).
--
-- A PART is one of the card's blocks that a scan fills, and it is one of four things:
--   data    there is something to draw
--   none    it was read, and there is nothing there
--   unread  it was not read, or what was read is not known to be all there is to say
--   off     it is not read at all: the player turned the statistics off, or this game does not show it
--
-- WHAT COUNTS AS READ. Gear by the state of each slot: "pending" (an item that has not loaded) and "unknown" (an inspect
-- from before the states were kept) are not read. Talents by `trees`, or by `unspent` for someone with no point to show;
-- an inspect stored before that mark was kept reads as not read until the next one. PvP by the inspect's own figures: the
-- kills a statistic knows are drawn, and the rank is still missing. Professions, statistics and PvE are one read, `stats`,
-- one by an older list too.
--
-- MISSING is what a rescan would bring: every part not read, and gear with a slot not read, though its block draws the
-- rest. A part that is off is not missing, so it never makes a scan incomplete.
--
-- LOAD ORDER. Conventional: called at CALL time. It reads NS.L at FILE SCOPE.

NS.ScanState = NS.ScanState or {}
local SS = NS.ScanState
local L = NS.L

--- The parts in the order the bar names them.
SS.PARTS = { "gear", "talents", "professions", "statistics", "pve", "pvp" }

local FROM_STATISTICS = { "professions", "statistics", "pve" }

-- What a block says of a part that was read and is empty.
local NONE = {
    gear = L["No gear worn"], talents = L["No talent points spent"], professions = L["No professions learned"],
    statistics = L["Nothing counted yet"], pve = L["No boss kills"], pvp = L["No PvP yet"],
}
-- What it says of one that is not read, by why.
local OFF = { off = L["Statistics are turned off"], never = L["Not shown by this game"] }

-- A part's name in the middle of a line.
local NAME = {
    gear = L["gear"], talents = L["talents"], professions = L["professions"], statistics = L["statistics"],
    pve = L["PvE"], pvp = L["PvP"],
}

-- ── what is known ───────────────────────────────────────────────────────────────────────────

-- The gear's state and how many slots of it are not read, 0 when none is: then it is all the gear that is missing.
local function gearState(gear)
    if not gear then return "unread", 0 end
    local items, left = 0, 0
    for _, cell in ipairs(gear.slots) do
        if cell.state == "item" then items = items + 1 elseif cell.state ~= "empty" then left = left + 1 end
    end
    if left == #gear.slots then return "unread", 0 end
    return items + left == 0 and "none" or "data", left
end

-- The state of a part: `has` something to draw, `read` or not, and why it is `off`, if it is.
local function stateOf(has, read, off)
    if has then return "data" end
    if read then return "none" end
    return off and "off" or "unread"
end

--- How much of someone has been read.
--- @param ins table|nil the stored inspect
--- @param stats table|nil the stored statistics
--- @param drawn table { [part] = the card's section, nil with nothing to draw }
--- @param why table { statistics = nil|"off"|"never", pvp = nil|"never" }, why a part is not read at all
--- @return table { never (no inspect at all), parts = { [part] = state }, missing = { part, ... }, slots (the gear slots
---   not read while others are, else 0), why }
function SS.Of(ins, stats, drawn, why)
    local parts, missing = {}, {}
    local gear, slots = gearState(drawn.gear)
    parts.gear = gear
    parts.talents = stateOf(drawn.talents, ins and ins.unspent == true)
    for _, id in ipairs(FROM_STATISTICS) do parts[id] = stateOf(drawn[id], stats, why.statistics) end
    local pvpRead = ins ~= nil and ins.pvp ~= nil
    parts.pvp = stateOf(drawn.pvp, pvpRead, why.pvp)
    for _, id in ipairs(SS.PARTS) do
        if parts[id] == "unread" or (id == "gear" and slots > 0) or (id == "pvp" and not (pvpRead or why.pvp)) then
            missing[#missing + 1] = id
        end
    end
    return { never = ins == nil, parts = parts, missing = missing, slots = slots, why = why }
end

--- What the block of `id` says with nothing to draw, and the skin's color for it; nil for a part with something, and for
--- a block that no scan fills.
--- @param scan table
--- @param id string
--- @return string|nil words, string|nil token
function SS.Words(scan, id)
    local state = scan.parts[id]
    if state == "unread" then return L["Not scanned yet"], "sem.warn" end
    if state == "none" then return NONE[id], "text.muted" end
    if state == "off" then return OFF[scan.why[id == "pvp" and "pvp" or "statistics"]], "text.muted" end
    return nil
end

-- ── the bar ─────────────────────────────────────────────────────────────────────────────────

-- "2 gear slots, professions, PvE" for `ids`.
local function names(scan, ids)
    local out = {}
    for i, id in ipairs(ids) do
        local slots = id == "gear" and scan.slots or 0
        out[i] = slots == 0 and NAME[id] or slots == 1 and L["1 gear slot"] or L["%d gear slots"]:format(slots)
    end
    return table.concat(out, ", ")
end

-- What of the missing parts is being read: all of them by an inspect, which brings the statistics after it; the
-- statistics' own once the inspect is over.
local function beingRead(scan, reading)
    if reading ~= "statistics" then return scan.missing end
    local out = {}
    for _, id in ipairs(scan.missing) do
        if id == "professions" or id == "statistics" or id == "pve" then out[#out + 1] = id end
    end
    return out[1] and out or { "statistics" }
end

-- What ends the bar's line where there is no button: why, or what to do.
local ENDING = {
    far = L["Target them up close to rescan."], fight = L["You can rescan them after the fight."],
    otherside = L["Players of the other faction cannot be inspected."],
}

local function ended(text, reach)
    return ENDING[reach] and L["%s. %s"]:format(text, ENDING[reach]) or text
end

--- What the bar shows, or nil with nothing missing.
--- @param scan table SS.Of's answer
--- @param live table { reading = nil|"all"|"statistics", what of them is being read now; reach = "in"|"far"|"fight"|"otherside" }
--- @return table|nil { title, text, button (whether it has Rescan), longest (the line at its longest while they come and
---   go, so the bar keeps its height) }
function SS.Bar(scan, live)
    if not scan.missing[1] then return nil end
    if live.reading then
        return { title = L["Scanning…"], text = L["Reading %s"]:format(names(scan, beingRead(scan, live.reading))), button = false }
    end
    local title, text = L["Scan incomplete"], L["Not read: %s"]:format(names(scan, scan.missing))
    if scan.never then
        title = L["Not scanned yet"]
        text = scan.parts.statistics == "off" and L["Gear, talents and PvP are unknown"]
            or L["Gear, talents, professions, statistics and PvP are unknown"]
    end
    local near = live.reach == "in"
    return { title = title, text = ended(text, live.reach), button = near, longest = near and ended(text, "far") or nil }
end
