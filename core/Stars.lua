local _, NS = ...
-- core/Stars.lua: NS.Stars, a rating of 1 to 5 stars: the row of stars a rating is given on (New) and the same
-- stars as text for a list cell or a tooltip line (Text). One icon, the library's `star`, in the accent color
-- when given and muted when not. Words says a rating in words, Line is a tooltip's line of it.
--
-- THE CLICK. A star rates with its number; the one the rating already ends on clears it. The row never turns
-- itself: `onPick(stars)` gets the new rating (0 to clear) and the owner calls Set with what was stored. While
-- the pointer is on a star the row previews what a click there gives.
--
-- LOAD ORDER. Conventional: the card, the party summary, the History tab and the tooltip call it at CALL time.

NS.Stars = NS.Stars or {}
local Stars = NS.Stars

Stars.COUNT = 5
local GAP = 2
local OFF_TOKEN, ON_TOKEN = "text.muted", "text.accent"
local OFF_ALPHA = 0.35
local LINE_SIZE = 12   -- a star in a tooltip's line

local function paint(row, n)
    for i, b in ipairs(row.stars) do
        local on = i <= n
        local r, g, bl = NS.SkinColor(on and ON_TOKEN or OFF_TOKEN)
        if r then b.icon:SetVertexColor(r, g, bl, on and 1 or OFF_ALPHA) end
    end
end

--- `n` stars in words: "1 star", "4 stars".
--- @param n number
--- @return string
function Stars.Words(n) return n == 1 and NS.L["1 star"] or NS.L["%d stars"]:format(n) end

--- A tooltip's line for the rating `n` (NS.Tip.Fact): "Your rating" and the stars. Nil for none.
--- @param n number|nil
--- @return table|nil
function Stars.Line(n)
    if not n then return nil end
    local drawn = Stars.Text(n, LINE_SIZE)
    return NS.Tip.Fact(NS.L["Your rating"], Stars.Words(n), ON_TOKEN, drawn ~= "" and drawn or nil)
end

local function newStar(row, i, size, onPick)
    local b = CreateFrame("Button", nil, row)
    b:SetSize(size, size)
    b:SetPoint("LEFT", row, "LEFT", (i - 1) * (size + GAP), 0)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints(b)
    b.icon:SetTexture(NS.Icon("star"))
    b:SetScript("OnClick", function()
        onPick(row.value == i and 0 or i)
    end)
    NS.Tip.Attach(b, NS.L["Click to rate. Click the same star again to clear it."], Stars.Words(i))
    b:HookScript("OnEnter", function() paint(row, i) end)
    b:HookScript("OnLeave", function() paint(row, row.value) end)
    return b
end

--- The width of a row of stars `size` high.
--- @param size number
--- @return number
function Stars.Width(size) return Stars.COUNT * size + (Stars.COUNT - 1) * GAP end

--- A row of stars, each `size` high: `row:Set(n)` shows a rating (nil or 0: none).
--- @param parent table
--- @param size number
--- @param onPick function onPick(stars), 0 to clear
--- @return table
function Stars.New(parent, size, onPick)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(Stars.Width(size), size)
    row.stars, row.value = {}, 0
    for i = 1, Stars.COUNT do row.stars[i] = newStar(row, i, size, onPick) end
    function row:Set(n)
        self.value = n or 0
        paint(self, self.value)
    end
    NS.SkinPaint(row, function() paint(row, row.value) end)
    return row
end

local function mark(size, token, dim)
    local r, g, b = NS.SkinColor(token)
    local k = dim and OFF_ALPHA or 1
    local function part(v) return math.floor((v or 1) * k * 255 + 0.5) end
    return ("|T%s:%d:%d:0:0:64:64:0:64:0:64:%d:%d:%d|t"):format(NS.Icon("star"), size, size, part(r), part(g), part(b))
end

--- `n` stars out of five as text, each `size` high; "" for no rating or no icon.
--- @param n number|nil
--- @param size number
--- @return string
function Stars.Text(n, size)
    if not n or n < 1 or not NS.Icon("star") then return "" end
    return mark(size, ON_TOKEN):rep(n) .. mark(size, OFF_TOKEN, true):rep(Stars.COUNT - n)
end
