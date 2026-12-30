local _, NS = ...
-- modules/ScanBar.lua: NS.ScanBar, the bar at the top of both cards that says what of the player has not been read, with
-- a Rescan button while they can be inspected (modules/CardSections.lua builds and places it; the words are
-- modules/ScanState.lua's). With nothing missing there is no bar.
--
-- THE BUTTON runs the card's own Rescan (NS.Card.Run). It is there only while the player is a unit that lasts (the
-- target, the focus or a group member; never the mouse's, which is gone on the way to the button), can be inspected and
-- is in range. Your own character needs none of that. Someone of the other faction cannot be inspected, so nothing asks
-- you to target them.
--
-- IT KEEPS UP. Nothing tells that a player came into range or that an inspect ended with nothing, so every EVERY seconds
-- each bar on the screen is looked at again, and its card is painted again only when the bar would say something else.
-- The timer runs only while there is such a bar: it ends with the last one and with the stand-down, and starts again
-- when one is painted or shown. A look reads; it never asks for an inspect.
--
-- IN A FIGHT the client does not let an addon ask how far someone is, and no inspect is sent. So the range is not asked
-- for, there is no button, and the bar says when there is one again. An inspect asked for before the end of the fight
-- waits for it and shows as scanning.
--
-- LOAD ORDER. LOAD-BEARING: after core/BetterWho.lua (NS.STAND_DOWN), which it appends a step to at FILE SCOPE, and
-- modules/CardView.lua, its file-scope upvalue.

NS.ScanBar = NS.ScanBar or {}
local SB = NS.ScanBar
local CV = NS.CardView
local L = NS.L

SB.EVERY = 1   -- seconds between two looks

local PAD, LINE = CV.PAD, CV.LINE
local TOP, EDGE, SIDE = 8, 6, 10   -- over the box; inside it, above and under the words, and beside them
local BTN_W, BTN_H = 62, 22

local shown = setmetatable({}, { __mode = "k" })   -- { [bar] = true }: those with something to say
local timer

-- ── what the client says now ────────────────────────────────────────────────────────────────

-- What of the player is being read: "all", "statistics", or nil.
local function readingOf(key, guid)
    if NS.Self.Is(key) then return NS.Self.IsReading() and "all" or nil end
    if not guid then return nil end
    if NS.Inspect.IsReading(guid) then return "all" end
    return NS.InspectStats.IsAsked(guid) and "statistics" or nil
end

local function isOtherSide(unit, p)
    if unit then return NS.Capture.IsOtherSide(unit, NS.Compat.UnitFaction(unit)) end
    return p ~= nil and p.faction ~= nil and NS.Capture.IsOtherSidePlayer(p)
end

-- Whether a Rescan would work now: "in", or why not.
local function reachOf(key, unit, p)
    if NS.Self.Is(key) then return "in" end
    local sample = NS.TestData.IsNear(key)
    if sample ~= nil then return sample and "in" or "far" end
    if isOtherSide(unit, p) then return "otherside" end
    if NS.Compat.InCombatLockdown() then return "fight" end
    return unit and NS.Inspect.InReach(unit) and "in" or "far"
end

-- What `bar` shows now, or nil.
local function viewOf(bar)
    if not bar.scan.missing[1] then return nil end
    local p, unit = NS.Store.Person(bar.key), NS.Card.UnitFor(bar.key, true)
    local guid = p and p.guid or unit and NS.Compat.UnitGUID(unit) or nil
    return NS.ScanState.Bar(bar.scan, { reading = readingOf(bar.key, guid), reach = reachOf(bar.key, unit, p) })
end

local function signature(view) return view and view.title .. "\n" .. view.text .. "\n" .. tostring(view.button) or "" end

-- ── keeping up ──────────────────────────────────────────────────────────────────────────────

local function cancel()
    if timer then NS.addon:CancelTimer(timer) end
    timer = nil
end

--- Look at every bar on the screen now and paint the card again where its bar would say something else. Answers whether
--- there is one.
--- @return boolean
function SB.Look()
    local any = false
    for bar in pairs(shown) do
        if bar:IsVisible() and bar.onScreen() then
            if signature(viewOf(bar)) ~= bar.signature then bar.repaint() end
            any = any or shown[bar] == true
        end
    end
    return any
end

local function arm()
    if timer or NS.IsStoodDown() or next(shown) == nil then return end
    timer = NS.addon:ScheduleTimer(function()
        timer = nil
        if SB.Look() then arm() end
    end, SB.EVERY)
end

--- Whether the timer runs (the suites).
--- @return boolean
function SB.IsWatching() return timer ~= nil end

-- ── the frame ───────────────────────────────────────────────────────────────────────────────

--- The bar of a card, for `keyOf()`'s person. `onScreen()` says whether the card's window is open, and `repaint()`
--- paints that card again.
--- @param parent table
--- @param onScreen function
--- @param repaint function
--- @return table
function SB.Build(parent, onScreen, repaint)
    local bar = CreateFrame("Frame", nil, parent)
    bar.host, bar.onScreen, bar.repaint = parent, onScreen, repaint
    bar:Hide()
    local box = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    box:SetPoint("TOPLEFT", bar, "TOPLEFT", PAD, -TOP)
    box:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -PAD, 0)
    NS.Skin.Card(box, { tokens = { bg = "win.bg", border = "sem.warn" } })
    bar.wash = box:CreateTexture(nil, "ARTWORK")
    bar.wash:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -1)
    bar.wash:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -1, 1)
    NS.SkinPaint(bar.wash, function(tex)
        local r, g, b = NS.SkinColor("sem.warn")
        tex:SetShown(r ~= nil)
        if r then tex:SetColorTexture(r, g, b, NS.UI.TONE_REST) end
    end)
    bar.title = CV.Text(box, "GameFontNormalSmall", "sem.warn")
    bar.title:SetPoint("TOPLEFT", box, "TOPLEFT", SIDE, -EDGE)
    bar.text = CV.Text(box)
    bar.text:SetWordWrap(true)
    bar.text:SetPoint("TOPLEFT", box, "TOPLEFT", SIDE, -EDGE - LINE)
    bar.button = NS.UI.Button(box, BTN_W, L["Rescan"], function() NS.Card.Run("rescan", bar.key) end,
        { height = BTN_H, primary = true, tip = L["Inspect them again now, to read what is missing."] })
    bar.button:SetPoint("RIGHT", box, "RIGHT", -SIDE, 0)
    bar:SetScript("OnShow", arm)
    return bar
end

-- The height of `words` in `fs`, wrapped at `room`.
local function wrapped(fs, words, room)
    fs:SetWidth(math.max(1, room))
    fs:SetText(words)
    local h = fs:GetStringHeight()
    return type(h) == "number" and not NS.Compat.IsSecret(h) and math.max(LINE, math.ceil(h)) or LINE
end

--- Paint what is missing of `key`, `scan` (NS.ScanState.Of), for a body `width` wide. Answers the height, 0 with nothing.
--- @param bar table
--- @param key string
--- @param scan table
--- @param width number
--- @return number
function SB.Paint(bar, key, scan, width)
    bar.key, bar.scan = key, scan
    local view = viewOf(bar)
    bar.signature, shown[bar] = signature(view), view and true or nil
    if not view then return 0 end
    local room = width - 2 * PAD - 2 * SIDE
    -- the room for the line without the button is kept, so nothing under the bar moves as the player comes and goes
    local least = view.longest and wrapped(bar.text, view.longest, room) or 0
    bar.title:SetText(view.title)
    bar.button:SetShown(view.button)
    local h = wrapped(bar.text, view.text, view.button and room - BTN_W - SIDE or room)
    arm()
    return TOP + 2 * EDGE + LINE + math.max(least, h)
end

NS.STAND_DOWN[#NS.STAND_DOWN + 1] = cancel
