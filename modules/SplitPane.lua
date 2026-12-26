local _, NS = ...
-- modules/SplitPane.lua — NS.SplitPane, the window's two panes (owner layout A, inputs/mockups/layout.html):
-- the list on the left, the card on the right, a rule between them. Built inside Better Who (spec §13,
-- builder check 3: LibKa0s has no split pane).
--
-- THE WIDTHS (SplitPane.Widths, pure). The card keeps C.WINDOW.CARD_W and the list takes the rest. A
-- window too narrow for both shrinks the card first, down to CARD_MIN, while the list holds LIST_MIN;
-- past that the list gives way. Nothing is dragged and nothing is saved: the window's size is the one
-- thing the player sets (modules/Window.lua), and the panes follow it on every size change.
--
-- ONE PANE (`sp:SetWide(on)`): the right pane and the rule hide and the left pane spans the host, for a
-- tab with nothing to show on the right (Insights).
--
-- LOAD ORDER. Before modules/MainWindow.lua, which builds one at call time.

NS.SplitPane = NS.SplitPane or {}
local SP = NS.SplitPane
local K = NS.Constants.WINDOW

--- The list's and the card's widths inside `total` pixels (see the header). An unmeasured width (nil,
--- zero, a secret) answers no list and the least card.
--- @param total number|nil
--- @return number list, number card
function SP.Widths(total)
    if NS.Compat.IsSecret(total) or type(total) ~= "number" or total ~= total then total = 0 end
    local room = math.max(0, total - K.PANE_GAP)
    local card = math.max(K.CARD_MIN, math.min(K.CARD_W, room - K.LIST_MIN))
    return math.max(0, room - card), card
end

-- Lay the right pane at its width; the left pane fills what is left of the host.
local function layout(sp)
    local _, card = SP.Widths(sp:GetWidth())
    if sp._cardW == card then return end
    sp._cardW = card
    sp.right:SetWidth(card)
end

-- The left pane's right edge: the host's while wide, else the gap left of the right pane.
local function anchorLeft(sp)
    sp.left:ClearAllPoints()
    sp.left:SetPoint("TOPLEFT", sp, "TOPLEFT", 0, 0)
    if sp.wide then
        sp.left:SetPoint("BOTTOMRIGHT", sp, "BOTTOMRIGHT", 0, 0)
    else
        sp.left:SetPoint("BOTTOMRIGHT", sp.right, "BOTTOMLEFT", -K.PANE_GAP, 0)
    end
end

local function setWide(sp, on)
    on = on == true
    if sp.wide == on then return end
    sp.wide = on
    sp.right:SetShown(not on)
    sp.rule:SetShown(not on)
    anchorLeft(sp)
end

--- Two panes in a new frame under `parent`, which the caller anchors (its size drives the widths).
--- Answers the host frame with `left`, `right`, `rule` and `SetWide(on)` (see the header).
--- @param parent table
--- @return table
function SP.New(parent)
    local sp = CreateFrame("Frame", nil, parent)
    sp.right = CreateFrame("Frame", nil, sp)
    sp.right:SetPoint("TOPRIGHT", sp, "TOPRIGHT", 0, 0)
    sp.right:SetPoint("BOTTOMRIGHT", sp, "BOTTOMRIGHT", 0, 0)
    sp.left = CreateFrame("Frame", nil, sp)
    sp.wide = false
    anchorLeft(sp)
    sp.rule = sp:CreateTexture(nil, "ARTWORK")
    sp.rule:SetWidth(1)
    sp.rule:SetPoint("TOP", sp.right, "TOPLEFT", -math.floor(K.PANE_GAP / 2), 0)
    sp.rule:SetPoint("BOTTOM", sp.right, "BOTTOMLEFT", -math.floor(K.PANE_GAP / 2), 0)
    NS.Skin.Divider(sp.rule)
    sp.Layout, sp.SetWide = layout, setWide
    sp:SetScript("OnSizeChanged", function(self) layout(self) end)
    layout(sp)
    return sp
end
