local _, NS = ...
-- modules/TalentLink.lua: NS.TalentLink, See talents as a link the game itself opens. Where the client can open the
-- stored build, the words on a card's talents section are a "talentbuild" link on a frame of Blizzard's own
-- InlineHyperlinkFrameTemplate, and a click shows the build in the game's talent window. Anywhere else they are the
-- section's button (CardView.AddLink), which opens NS.TalentWindow.
--
-- THE CLICK IS BLIZZARD'S ALONE. A talent window opened from an addon's code leaves the action bars blocked in combat
-- (docs/taint.md), so nothing here is on the click's path: no script of ours for the click, and no field written on the
-- frame. What this file knows of a frame it keeps in `links`.
--
-- THE HOVER is ours. The template's own hands the link to the client's tooltip, which has none for a build, so
-- Tip.AttachLink puts this addon's in its place: the button's color and place, and what the click opens.
--
-- OUR WINDOWS STAY. The game closes what Escape would as it opens its talents. A press of a mouse button (GLOBAL_MOUSE_DOWN,
-- an event of its own, before the click) while the mouse is on a link has our windows stand aside for it
-- (Modal.StandAside).
--
-- A FIGHT. The game's window is not opened in combat: both edges swap the words on every card painted. The client
-- says "in combat" only after the first edge, so the edge itself is kept (`fight`).
--
-- LOAD ORDER. LOAD-BEARING: after core/BetterWho.lua (NS.addon, NS.FEATURE_EVENTS), which it appends its events to at
-- FILE SCOPE. modules/CardView.lua calls Paint at CALL time.

NS.TalentLink = NS.TalentLink or {}
local TL = NS.TalentLink
local L = NS.L

local links = setmetatable({}, { __mode = "k" })   -- a talents section -> { frame, text, on = whether it has a build to open }
TL.__links = links
local fight = false
local under   -- the link the mouse is on, or nil

-- The link of the section `sec`, made at its first build and standing exactly where the button does; false on a client
-- without the template.
local function make(sec)
    local frame = NS.Compat.NewLinkFrame(sec)
    if not frame then return false end
    local e = { frame = frame, text = NS.CardView.Text(frame, nil, "sem.info") }
    frame:SetAllPoints(sec.link)
    e.text:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    NS.Tip.AttachLink(frame, L["Their talents, in the game's own talent window"])
    frame:HookScript("OnHyperlinkEnter", function()
        under = frame
        NS.Skin.Text(e.text, "text.accent")
    end)
    frame:HookScript("OnHyperlinkLeave", function()
        under = nil
        NS.Skin.Text(e.text, "sem.info")
    end)
    return e
end

-- The link or the button, for a section that has the words at all.
local function swap(sec, e)
    local link = e.on and not (fight or NS.Compat.InCombatLockdown())
    if e.on and not link then NS.Skin.Text(e.text, "sem.info") end   -- hidden under the mouse, it hears no leave
    e.frame:SetShown(link)
    sec.link:SetShown(e.open and not link)
end

--- What `sec` has for a link, or nil: { frame, text, on, open }.
--- @param sec table
--- @return table|nil
function TL.Of(sec) return links[sec] or nil end

--- After the section's button was shown or hidden for `open`: put the link in its place where the client can open
--- `build` ({ text, level }, CardData's; nil for none).
--- @param sec table
--- @param open boolean
--- @param build table|nil
function TL.Paint(sec, open, build)
    local words = open and build and NS.Compat.TalentBuildLink(build.text, build.level, L["See talents"])
    if words and links[sec] == nil then links[sec] = make(sec) end
    local e = links[sec]
    if not e then return end
    if words then e.text:SetText(words) end
    e.on, e.open = words ~= nil and words ~= false, open
    swap(sec, e)
end

local function setFight(on)
    fight = on
    for sec, e in pairs(links) do if e then swap(sec, e) end end
end

function NS.addon.OnTalentLinkMouse()
    -- one hidden under the mouse heard no leave, so where the mouse is now is asked too
    if under and under:IsVisible() and under:IsMouseOver() then NS.Modal.StandAside() end
end
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "GLOBAL_MOUSE_DOWN", "OnTalentLinkMouse" }

function NS.addon.OnTalentLinkFight() setFight(true) end
function NS.addon.OnTalentLinkFightOver() setFight(false) end
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_DISABLED", "OnTalentLinkFight" }
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "PLAYER_REGEN_ENABLED", "OnTalentLinkFightOver" }

-- A fight that ends while the addon is stood down is not heard: the next paint asks the client.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function() fight = false end
