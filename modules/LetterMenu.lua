local _, NS = ...
-- modules/LetterMenu.lua — NS.LetterMenu, a long popup menu cut by first letter, so it never runs off the
-- screen (the popup menu does not scroll). The Guild and Zone menus of the filter bar and of the Search tab's Filter read it.
--
-- `NS.LetterMenu.Rows(options, toRow)` answers NS.ContextMenu rows for `options` ({ value, label } each),
-- `toRow(option)` making an option's own row. Up to FLAT options: the rows, in name order. Above that,
-- submenu rows by first letter, by these rules:
--
--   A GROUP. Neighboring letters share one ("D–F") while together they hold at most SHARE names; a
--   letter with more stays alone. A letter with no name is skipped.
--   EVERY NAME LANDS SOMEWHERE. An accented Latin letter counts as its base letter. A digit, a symbol
--   or a blank name goes under "#", first; any other alphabet under "Other", last.
--   A LONG GROUP SPLITS. One holding more than MAX_ROWS names opens on ranges cut by the next letter
--   ("Sa–Se"), and by the letter after that where many names begin alike, so no level is longer than
--   MAX_ROWS.
--   THE PICKED ONE. A group on the way to a selected row is ticked, as the row is. Every group row keeps
--   the tick column, so the labels line up. A group row has no tooltip: it would open over the group.
--
-- Names are ordered and compared case folded, with the accents taken off.
--
-- LOAD ORDER. Conventional: pure; modules/FilterBar.lua and modules/SearchTab.lua call it at CALL time.

NS.LetterMenu = NS.LetterMenu or {}
local LM = NS.LetterMenu
local L = NS.L

LM.FLAT, LM.SHARE, LM.MAX_ROWS = 20, 12, 30

-- An accented Latin letter (UTF-8) to its base letters.
-- glyph: data begin
local BASE = {}
for base, letters in pairs({
    a = "ÀÁÂÃÄÅàáâãäåĀāĂăĄą", ae = "Ææ", c = "ÇçĆćĈĉĊċČč", d = "ÐðĎďĐđ", e = "ÈÉÊËèéêëĒēĔĕĖėĘęĚě",
    g = "ĜĝĞğĠġĢģ", h = "ĤĥĦħ", i = "ÌÍÎÏìíîïĨĩĪīĬĭĮįİı", j = "Ĵĵ", k = "Ķķ", l = "ĹĺĻļĽľĿŀŁł",
    n = "ÑñŃńŅņŇň", o = "ÒÓÔÕÖØòóôõöøŌōŎŏŐő", oe = "Œœ", r = "ŔŕŖŗŘř", s = "ŚśŜŝŞşŠšȘș", ss = "ß",
    t = "ŢţŤťŦŧȚț", th = "Þþ", u = "ÙÚÛÜùúûüŨũŪūŬŭŮůŰűŲų", w = "Ŵŵ", y = "ÝýÿŶŷŸ", z = "ŹźŻżŽž",
}) do
    for ch in letters:gmatch("[\194-\244][\128-\191]*") do BASE[ch] = base end
end
-- glyph: data end

local function fold(label)
    return (label:gsub("[\194-\244][\128-\191]*", BASE):lower())
end

-- ── the names ───────────────────────────────────────────────────────────────────────────────

-- The options as { row, key (the folded name), label }, in name order; twins keep their order.
local function entries(options, toRow)
    local out = {}
    for i, o in ipairs(options) do
        local label = tostring(o.label or o.value or "")
        out[i] = { row = toRow(o), key = fold(label), label = label, i = i }
    end
    table.sort(out, function(a, b)
        if a.key ~= b.key then return a.key < b.key end
        if a.label ~= b.label then return a.label < b.label end
        return a.i < b.i
    end)
    return out
end

local function ticked(row)
    local on = row.selected
    if type(on) == "function" then on = on(row) end
    return on == true
end

local function rowsOf(list)
    local rows = {}
    for i, e in ipairs(list) do rows[i] = e.row end
    return rows
end

local function groupRow(label, rows)
    local on = false
    for _, r in ipairs(rows) do on = on or ticked(r) end
    return { label = label, radio = true, selected = on, submenu = rows }
end

local function rangeLabel(from, to)
    if from == to then return from end
    return from .. "–" .. to
end

-- ── the ranges of a long group ──────────────────────────────────────────────────────────────

-- The byte the character starting at `pos` of `s` ends on.
local function charEnd(s, pos)
    local stop = pos
    while (s:byte(stop + 1) or 0) >= 128 and s:byte(stop + 1) < 192 do stop = stop + 1 end
    return stop
end

-- What a range says for the beginning its names share: "sa" -> "Sa".
local function spoken(prefix)
    local s = prefix:gsub("^%l", string.upper):gsub("%s+$", "")
    return s
end

-- Add `list` (names alike up to byte `pos`) to `out` in pieces of at most MAX_ROWS names, each one
-- beginning's: { from, to, list }. A beginning with more names is cut by its next character.
local function cut(list, pos, out)
    local i = 1
    while i <= #list do
        local key = list[i].key
        local ended = #key < pos
        local prefix = ended and key or key:sub(1, charEnd(key, pos))
        local piece = {}
        while i <= #list and (ended and list[i].key == key or not ended and list[i].key:sub(1, #prefix) == prefix) do
            piece[#piece + 1], i = list[i], i + 1
        end
        if #piece > LM.MAX_ROWS and not ended then
            cut(piece, #prefix + 1, out)
        else
            -- more twins than a level holds (nothing left to cut by) go in as many pieces as they need
            for first = 1, #piece, LM.MAX_ROWS do
                local part = {}
                for j = first, math.min(first + LM.MAX_ROWS - 1, #piece) do part[#part + 1] = piece[j] end
                out[#out + 1] = { from = prefix, to = prefix, list = part }
            end
        end
    end
    return out
end

-- Neighboring pieces joined while together they hold at most `most` names.
local function join(pieces, most)
    local out = {}
    for _, p in ipairs(pieces) do
        local last = out[#out]
        if last and #last.list + #p.list <= most then
            for _, e in ipairs(p.list) do last.list[#last.list + 1] = e end
            last.to = p.to
        else
            out[#out + 1] = { from = p.from, to = p.to, list = p.list }
        end
    end
    return out
end

-- A group's own rows: its names, or their ranges, or ranges of those when even they outrun a level.
local function rowsUnder(list)
    if #list <= LM.MAX_ROWS then return rowsOf(list) end
    local level = {}
    for i, p in ipairs(join(cut(list, 1, {}), LM.MAX_ROWS)) do
        level[i] = { from = p.from, to = p.to, rows = rowsOf(p.list) }
    end
    while #level > LM.MAX_ROWS do
        local up = {}
        for first = 1, #level, LM.MAX_ROWS do
            local last = math.min(first + LM.MAX_ROWS - 1, #level)
            local rows = {}
            for i = first, last do
                rows[#rows + 1] = groupRow(rangeLabel(spoken(level[i].from), spoken(level[i].to)), level[i].rows)
            end
            up[#up + 1] = { from = level[first].from, to = level[last].to, rows = rows }
        end
        level = up
    end
    local rows = {}
    for i, g in ipairs(level) do rows[i] = groupRow(rangeLabel(spoken(g.from), spoken(g.to)), g.rows) end
    return rows
end

-- ── the menu ────────────────────────────────────────────────────────────────────────────────

--- The menu rows for `options`, by letter when there are more than FLAT (see the header).
--- @param options table[] { value, label } each
--- @param toRow function toRow(option) -> the option's NS.ContextMenu row
--- @return table[]
function LM.Rows(options, toRow)
    local list = entries(options, toRow)
    if #list <= LM.FLAT then return rowsOf(list) end
    local marks, other, pieces, byLetter = {}, {}, {}, {}
    for _, e in ipairs(list) do
        local c = e.key:sub(1, 1)
        if c:find("^[a-z]") then
            local p = byLetter[c]
            if not p then
                p = { from = c:upper(), to = c:upper(), list = {} }
                byLetter[c], pieces[#pieces + 1] = p, p
            end
            p.list[#p.list + 1] = e
        elseif c ~= "" and c:byte() >= 128 then
            other[#other + 1] = e
        else
            marks[#marks + 1] = e
        end
    end
    local rows = {}
    if #marks > 0 then rows[#rows + 1] = groupRow("#", rowsUnder(marks)) end
    for _, p in ipairs(join(pieces, LM.SHARE)) do
        rows[#rows + 1] = groupRow(rangeLabel(p.from, p.to), rowsUnder(p.list))
    end
    if #other > 0 then rows[#rows + 1] = groupRow(L["Other"], rowsUnder(other)) end
    return rows
end
