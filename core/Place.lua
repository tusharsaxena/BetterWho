local _, NS = ...
-- core/Place.lua: NS.Place, where a small window that can be dragged stands: the full card
-- (modules/Popup.lua, which forgets its drop with each card) and the party summary (modules/PartySummary.lua, which stores
-- it). It is at the screen's center until it is dragged, then where it was last dropped: { "TOPLEFT", "BOTTOMLEFT", x, y } in the window's own scale. It
-- hangs from its top, so a taller one grows downward. A place off a now smaller screen is moved onto the screen
-- as the window opens, never in storage.
--
-- WHO KEEPS IT. The window's file is the place's named owner (architecture-§5): it hands in how to read and how
-- to write it, and nothing here names a profile key.
--
-- LOAD ORDER. Conventional: both windows call it at CALL time.

NS.Place = NS.Place or {}
local Place = NS.Place

-- `v` as a coordinate: a finite number that is not a secret, else nil.
local function coord(v)
    if NS.Compat.IsSecret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then
        return nil
    end
    return v
end

--- The place of `frame`, `width` wide: `Save()` keeps where it was dropped, `Apply(height)` places a closed one
--- `height` tall (`wide` wide when that is not `width`), `Scale(scale, keep)` sets its scale, `Screen()` answers the screen's size in the frame's own units (nil when unreadable).
--- @param frame table
--- @param width number
--- @param get function answers the stored place, or nil
--- @param set function set(place)
--- @return table
function Place.New(frame, width, get, set)
    local spot = {}

    local function stored()
        local pt = get()
        if type(pt) ~= "table" then return nil end
        local x, y = coord(pt[3]), coord(pt[4])
        if x and y then return x, y end
        return nil
    end

    function spot.Save()
        local x, y = coord(frame:GetLeft()), coord(frame:GetTop())
        if not (x and y and NS.db) then return end
        set({ "TOPLEFT", "BOTTOMLEFT", x, y })
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
    end

    -- a SetPoint offset counts in the frame's own units
    function spot.Screen()
        local w, h, s = coord(UIParent:GetWidth()), coord(UIParent:GetHeight()), coord(frame:GetScale())
        if not (w and h and s) or w <= 0 or h <= 0 or s <= 0 then return nil end
        return w / s, h / s
    end

    -- With `keep` a dropped one stays where it is on the screen: its place is counted anew, in the new scale. Apply follows.
    function spot.Scale(scale, keep)
        local x, y = stored()
        local was = coord(frame:GetScale())
        frame:SetScale(scale)
        if keep and x and was then set({ "TOPLEFT", "BOTTOMLEFT", x * was / scale, y * was / scale }) end
    end

    function spot.Apply(height, wide)
        frame:ClearAllPoints()
        local x, y = stored()
        if not x then
            frame:SetPoint("TOP", UIParent, "CENTER", 0, height / 2)
            return
        end
        local w, h = spot.Screen()
        if w then
            x = math.max(0, math.min(x, w - (wide or width)))
            y = math.min(h, math.max(y, height))   -- one taller than the screen keeps its title bar on it
        end
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
    end

    return spot
end
