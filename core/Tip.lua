local addonName, NS = ...
-- core/Tip.lua — NS.Tip, the one way a control of this addon's windows gets a tooltip.
--
-- `NS.Tip.Attach(frame, text, title, place)`: `text` is a string, a list of lines (THE STYLE), or a function
-- of the frame that answers either, read on every hover, so a tooltip that names a state is never stale; nil,
-- "" and an empty list show none. The hover pair is HookScript'd, so a skin's hover tint and a control's own scripts keep
-- running, and a second call on the same frame changes its words and hooks nothing more (a pooled
-- row). A button answers a hover while it is disabled too: that is when a player asks why.
--
-- WHERE IT OPENS (standalone-windows, *Tooltip placement*), through LibKa0s-Tooltip-1.0's ShowLines:
-- `place` "chrome" for a tab, a filter bar's or toolbar's control, a footer mark or a modal's control
-- (centered above it); nil for everything else, a list's column heads included, the body (beside the
-- window, level with the control, else above it). Without the library, the client's own tooltip above the control.
--
-- `NS.Tip.AttachLink(frame, text)` is the same for a frame of the client's hyperlink template (modules/TalentLink.lua): it
-- takes the place of the template's two hover scripts, and leaves its click and its mouse as they are.
--
-- THE STYLE, the same for every tooltip of this addon's windows. One plain sentence is a string. Anything with
-- facts in it is a list (List drops the nil ones), made of plain strings and of:
--   Fact(label, value, color)  "• Race: Gnome", its label in the title's gold; none for a value that is nil or ""
--   Head(label), Point(text)   a heading, gold with no bullet, and what stands under it, each an indented bullet
--   Row(name, figure, aside)   a name on the left, its aside after it in blue, and its figure in gold on the right
--   Line(text, color)          a bullet with no label
--   Hint(text)                 what a click does: last, after a gap, muted (a plain sentence when it stands alone)
-- `color` is a skin token or { r, g, b }, the body's without one. It is a token wherever it can be: the colors
-- are read at the hover, so a skin switch needs nothing. `title` in the list is the title when Attach has none. A player's
-- name is Person(name, class), their class's color. The bullet (U+2022) is in every face the library ships (the kit's glyph guard).
-- A value too long for a line goes on under its own words (WRAP_AT letters a line).
--
-- `NS.Tip.Read(frame)` answers what a hover would show now as plain text, for the suites.
--
-- LOAD ORDER. Conventional: every window file calls it at CALL time.

NS.Tip = NS.Tip or {}
local Tip = NS.Tip

local Lib = LibStub and LibStub("LibKa0s-Tooltip-1.0", true)
if Lib and type(Lib.ShowLines) ~= "function" then Lib = nil end   -- a copy before Tooltip minor 2

local specs = setmetatable({}, { __mode = "k" })   -- [frame] = { text, title, place }

Tip.WRAP_AT = 48                       -- letters in a line of a fact before it goes on in the next
local BULLET, DEEPER = "• ", "    "   -- and how far in a point's bullet stands
local HANG = "   "                     -- as wide as the bullet, in front of a fact's further lines

-- ── the lines (THE STYLE) ────────────────────────────────────────────────────────────────────

--- A fact: a bullet, its label and its value. Nil without a value.
--- @param label string
--- @param value string|nil
--- @param color string|table|nil the value's
--- @param drawn string|nil what is drawn in the value's place (stars), the value being its words
--- @return table|nil
function Tip.Fact(label, value, color, drawn)
    if not value or value == "" then return nil end
    local fact = { kind = "fact", label = label, text = value, color = color }
    -- set apart: a fifth field in the constructor would double the size of every fact, and few have it
    if drawn then fact.drawn = drawn end
    return fact
end

--- A bullet with no label.
--- @param text string
--- @param color string|table|nil
--- @return table
function Tip.Line(text, color) return { kind = "line", text = text, color = color } end

--- A heading over the points or the rows that follow it.
--- @param label string
--- @return table
function Tip.Head(label) return { kind = "head", label = label } end

--- A name with its figure on the right.
--- @param name string
--- @param figure string
--- @param aside string|nil what stands after the name, in a color of its own: a boss's place
--- @return table
function Tip.Row(name, figure, aside)
    return { kind = "row", text = name, figure = figure, aside = aside and aside ~= "" and " · " .. aside or nil }
end

--- A point under the fact or the head before it.
--- @param text string
--- @param color string|table|nil
--- @return table
function Tip.Point(text, color) return { kind = "point", text = text, color = color } end

--- What a click does: the list's last line.
--- @param text string
--- @return table
function Tip.Hint(text) return { kind = "hint", text = text } end

--- A list of the lines given, those that are nil left out: what a list with a Fact in it is made with.
--- @param ... string|table|nil
--- @return table
function Tip.List(...)
    local out = {}
    for i = 1, select("#", ...) do out[#out + 1] = (select(i, ...)) end
    return out
end

--- The color of the class `token`, for a line's `color`; nil while it has none.
--- @param token string|nil
--- @return table|nil
function Tip.Class(token)
    local r, g, b = NS.Compat.ClassColor(token)
    return r and { r, g, b } or nil
end

--- `text` in `color` (a skin token or { r, g, b }), as markup; as it is where the skin leaves that color alone.
--- @param text string
--- @param color string|table
--- @return string
function Tip.Tint(text, color)
    local r, g, b
    if type(color) == "table" then r, g, b = color[1], color[2], color[3] else r, g, b = NS.SkinColor(color) end
    if not r then return text end
    local function hex(v) return math.floor(math.max(0, math.min(1, v)) * 255 + 0.5) end
    return ("|cff%02x%02x%02x%s|r"):format(hex(r), hex(g), hex(b), text)
end
local tint = Tip.Tint

--- A player's name in their class's color, for a title or inside a value.
--- @param name string
--- @param token string|nil
--- @return string
function Tip.Person(name, token)
    local color = Tip.Class(token)
    return color and tint(name, color) or name
end

local function labeled(label) return NS.L["%s:"]:format(label) end

-- A line in words alone.
local function plainLine(line)
    if type(line) == "string" then return line end
    if line.kind == "head" then return line.label end
    if line.kind == "row" then return NS.L["%s: %s"]:format(line.text .. (line.aside or ""), line.figure) end
    return line.label and labeled(line.label) .. " " .. line.text or line.text
end

--- `text` (a string or a list) in words alone, a line each; nil for nothing.
--- @param text string|table|nil
--- @return string|nil
function Tip.Plain(text)
    if type(text) == "table" then
        local out = {}
        for i, line in ipairs(text) do out[i] = plainLine(line) end
        text = table.concat(out, "\n")
    end
    return type(text) == "string" and text ~= "" and text or nil
end

-- How many letters of `s` are drawn: markup is none, an icon two.
local function letters(s)
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "xx")
    return select(2, s:gsub("[^\128-\191]", ""))
end

-- `text` broken between words so that no line is longer than WRAP_AT, the first of which has `used` letters already,
-- each further one behind `indent`. Colored words stay in one piece. Also whether a word was too long for a line.
local function broken(text, used, indent)
    local function whole(s) return (s:gsub(" ", "\1")) end
    local lines, long = { "" }, false
    for word in text:gsub("|c%x+.-|r", whole):gsub("|T.-|t", whole):gmatch("[^ ]+") do
        local n = letters(word)
        long = long or n > Tip.WRAP_AT
        local line = lines[#lines]
        if line ~= "" and used + 1 + n > Tip.WRAP_AT then
            lines[#lines + 1], used = word, n
        else
            lines[#lines], used = line == "" and word or line .. " " .. word, used + 1 + n
        end
    end
    return (table.concat(lines, "\n" .. indent):gsub("\1", " ")), long
end

-- A made line as the library's ShowLines takes one.
local function drawnLine(line)
    if line.kind == "head" then return { tint(line.label, "gtip.title") } end
    if line.kind == "row" then
        return { line.text .. (line.aside and tint(line.aside, "sem.info") or ""), line.figure, token = "gtip.value", rightToken = "gtip.title" }
    end
    local lead, indent, used = BULLET, HANG, 2
    if line.kind == "point" then lead, indent, used = DEEPER .. BULLET, DEEPER .. HANG, 4 end
    if line.label then
        lead, used = tint(lead .. labeled(line.label), "gtip.title") .. " ", used + letters(line.label) + 2
    end
    local text, long = broken(line.drawn or line.text, used, indent)
    local out = { lead .. text, wrap = long }
    if type(line.color) == "table" then out.color = line.color else out.token = line.color or "gtip.body" end
    return out
end

-- `text` as ShowLines' lines.
local function drawnLines(text)
    if type(text) == "string" then return { text } end
    local out = {}
    for i, line in ipairs(text) do
        if type(line) == "string" then
            out[#out + 1] = line
        elseif line.kind ~= "hint" then
            out[#out + 1] = drawnLine(line)
        elseif i == 1 then   -- under no fact: a sentence as any
            out[1] = line.text
        else
            out[#out + 1] = " "
            out[#out + 1] = { line.text, token = "gtip.muted" }
        end
    end
    return out
end

-- ── the hover ────────────────────────────────────────────────────────────────────────────────

local function read(v, frame)
    if type(v) == "function" then v = v(frame) end
    return v
end

local function words(v, frame)
    v = read(v, frame)
    return type(v) == "string" and v ~= "" and v or nil
end

-- What a hover over `frame` shows now: its text or its lines, and its title; nil for none.
local function shownOn(frame)
    local spec = specs[frame]
    local text = spec and read(spec.text, frame)
    local list = type(text) == "table"
    if not (list and text[1] ~= nil or type(text) == "string" and text ~= "") then return nil end
    return text, words(spec.title, frame) or list and text.title or nil
end

--- What a hover over `frame` shows now, in words: its text (a line each) and its title, or nil for none.
--- @param frame table
--- @return string|nil text, string|nil title
function Tip.Read(frame)
    local text, title = shownOn(frame)
    if not text then return nil end
    return Tip.Plain(text), title
end

-- A line on `tip` with no library, in its color where the skin has one.
local function addPlain(tip, line)
    if type(line) == "string" then return tip:AddLine(line, nil, nil, nil, true) end
    local r, g, b
    if line.color then r, g, b = line.color[1], line.color[2], line.color[3]
    elseif line.token then r, g, b = NS.SkinColor(line.token) end
    if line[2] then
        local rr, rg, rb = NS.SkinColor(line.rightToken)
        return tip:AddDoubleLine(line[1], line[2], r, g, b, rr, rg, rb)
    end
    tip:AddLine(line[1], r, g, b, line.wrap ~= false)
end

-- The tooltip with no library: above the control, its title (when it has one) over the lines.
local function showPlain(frame, lines, title)
    local tip = GameTooltip
    if not tip then return end
    tip:SetOwner(frame, "ANCHOR_TOP")
    local from = 1
    if title then
        tip:SetText(title)
    else
        local first = lines[1]
        tip:SetText(type(first) == "table" and first[1] or first, nil, nil, nil, nil, true)
        from = 2
    end
    for i = from, #lines do addPlain(tip, lines[i]) end
    tip:Show()
end

--- Show `text` (as Attach's, read already) under `title` for `frame` now: a control whose hover is not Attach's
--- (a chart's mark). `group`: the window it opens beside, `frame`'s own without one.
--- @param frame table
--- @param text string|table
--- @param title string|nil
--- @param place string|nil
--- @param group table|nil
function Tip.Show(frame, text, title, place, group)
    local lines = drawnLines(text)
    if Lib then
        Lib.ShowLines(frame, title, lines, place, { skin = addonName, group = group })
    else
        showPlain(frame, lines, title)
    end
end

local function onEnter(frame)
    local text, title = shownOn(frame)
    if text then Tip.Show(frame, text, title, specs[frame].place) end
end

local function onLeave(frame)
    if Lib then
        Lib.HideFor(nil, frame)
    elseif GameTooltip and GameTooltip:IsOwned(frame) then
        GameTooltip:Hide()
    end
end

--- Take `frame`'s tooltip away while the mouse is still on it (a drag begins).
--- @param frame table
function Tip.Hide(frame) onLeave(frame) end

--- Give `frame` a tooltip (see the header). A plain frame takes the mouse from here on.
--- @param frame table
--- @param text string|table|function a string, a list of lines (THE STYLE), or fn(frame) -> either, or nil
--- @param title string|function|nil the line over it
--- @param place string|nil "chrome", or nil for a body element
function Tip.Attach(frame, text, title, place)
    if type(frame) ~= "table" then return end
    local hooked = specs[frame] ~= nil
    specs[frame] = { text = text, title = title, place = place }
    if hooked then return end
    if frame.EnableMouse then frame:EnableMouse(true) end
    if frame.SetMotionScriptsWhileDisabled then frame:SetMotionScriptsWhileDisabled(true) end
    frame:HookScript("OnEnter", onEnter)
    frame:HookScript("OnLeave", onLeave)
end

--- Give the links of `frame` a tooltip, in place of the template's own (see the header).
--- @param frame table
--- @param text string|function
function Tip.AttachLink(frame, text)
    specs[frame] = { text = text }
    frame:SetScript("OnHyperlinkEnter", onEnter)
    frame:SetScript("OnHyperlinkLeave", onLeave)
end
