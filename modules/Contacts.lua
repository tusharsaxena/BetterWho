local _, NS = ...
-- modules/Contacts.lua: NS.Contacts, which writes down that the player and another player were in contact: a
-- whisper, a group invite, a trade, a duel, each with its time, its direction and the player's zone
-- (NS.Store.AddContact). It feeds the card's Interactions. The recruiting view's own mark, `contacted`, is
-- modules/Guilds.lua's and has nothing to do with this.
--
-- NEVER THE WORDS. A whisper's text is handed to nothing here, not even looked at. Battle.net whispers are other
-- events, which this file does not take.
--
-- WHERE EACH COMES FROM.
--   whisper  CHAT_MSG_WHISPER (received) and CHAT_MSG_WHISPER_INFORM (sent). A game master's are left out.
--   invite   PARTY_INVITE_REQUEST (received), and for one sent the client's own system message that it was
--            (Compat.InvitedName), so an invite the server refused counts for nothing.
--   trade    TRADE_SHOW: the window opened. Who asked is not told.
--   duel     DUEL_REQUESTED and DUEL_TO_THE_DEATH_REQUESTED (received), and a post-hook on StartDuel (sent). A
--            name typed after /duel counts only for someone already known: it may be misspelled.
--
-- WHERE NOTHING IS RECORDED. In a zone on the never-record list no contact is kept, of anyone. *In capital cities*
-- says nothing of contacts. A player of the other faction gets none either, unless they are in the group
-- (NS.Capture.IsOtherSidePlayer): their side is the unit's, else their race's by the GUID, else that of a unit in
-- sight with their name; with none of them it is not known, and the contact is kept.
--
-- SECRETS. A chat lockdown makes a whisper's name and GUID secret: that one is not kept. A name that is plain is
-- enough without its GUID; the GUID adds the class, the race and, for a bare name on Retail, the realm.
--
-- A SIMULATION fires its own; what really happens meanwhile is not the scratch history's (the hook too).
--
-- LOAD ORDER. LOAD-BEARING: after core/BetterWho.lua (NS.addon, NS.FEATURE_EVENTS, NS.STAND_UP), which it appends
-- its event rows and its step to at FILE SCOPE. Everything else is reached at CALL time.

NS.Contacts = NS.Contacts or {}
local Contacts = NS.Contacts

local kept = 0   -- this session's, for the diagnostics report

--- How many contacts this session has kept.
--- @return number
function Contacts.Count() return kept end

-- Whether one happening now is not to be kept.
local function deaf()
    if NS.IsStoodDown() then return true end
    return NS.Sim:IsActive() == true and NS.Sim:IsDelivering() ~= true
end

-- The change gate's keys: a talk is one line until what becomes of its whispers changes.
local SENT, RECEIVED = {}, {}
for _, kind in ipairs({ "whisper", "invite", "trade", "duel" }) do
    SENT[kind], RECEIVED[kind] = "Contact.sent." .. kind, "Contact.received." .. kind
end

-- One debug line for a contact: kept, or why not. Never who it was with, nor a word of it: a trace is pasted into
-- reports, and whom a player talks to is their own.
local function trace(kind, out, why, zone)
    NS.DebugChanged((out and SENT or RECEIVED)[kind], "Contact", why and (zone and "%s %s: not kept, %s (%s)" or "%s %s: not kept, %s") or "%s %s: kept", kind,
        out and "sent" or "received", why, zone)
end

local UNREAD = "your own character or a name that cannot be read"

local function keep(who, kind, out, knownOnly)
    if not who then return trace(kind, out, UNREAD) end
    local zone, sub = NS.Compat.ZoneText()
    -- by hand: the never-record list alone
    if NS.Capture.IsExcludedFor(zone, kind, true) then return trace(kind, out, "nobody is recorded in this zone", zone) end
    if NS.Capture.IsOtherSidePlayer(who) then return trace(kind, out, "the other faction") end
    if NS.Store.AddContact(who, { t = NS.Groups.now(), kind = kind, out = out, zone = zone, sub = sub,
        knownOnly = knownOnly }) then
        kept = kept + 1
        trace(kind, out)
    else
        trace(kind, out, knownOnly and "a typed name you have not met" or "a name that cannot be read")
    end
end

-- The player a name and a GUID mean, or nil: the player's own character, or a name that is secret or blank.
local function whoIs(name, guid)
    local C = NS.Compat
    if C.IsSecret(name) or type(name) ~= "string" or name == "" then return nil end
    if C.IsSecret(guid) or type(guid) ~= "string" or guid == "" then guid = nil end
    if guid and guid == C.UnitGUID("player") then return nil end
    local who = guid and C.PlayerFacts(guid) or {}
    who.name, who.guid = name, guid
    -- "Name-Realm" says the realm itself, and is keyed by it (NS.Store.Key)
    if not C.RegionalNames() and name:find("-", 1, true) then who.realm = nil end
    return who
end

local addon = NS.addon

-- text, name, language, channel, name2, flags, zoneChannelID, channelIndex, channelBaseName, languageID, lineID, guid
addon.OnContactWhisper = function(_, event, _, name, _, _, _, flags, _, _, _, _, _, guid)
    if deaf() then return end
    local out = event == "CHAT_MSG_WHISPER_INFORM"
    if not NS.Compat.IsSecret(flags) and (flags == "GM" or flags == "DEV") then return trace("whisper", out, "a game master") end
    keep(whoIs(name, guid), "whisper", out)
end

-- name, isTank, isHealer, isDamage, isNativeRealm, isCrossShard, allowMultipleRoles, inviterGUID
addon.OnContactInvited = function(_, _, name, _, _, _, _, _, _, guid)
    if not deaf() then keep(whoIs(name, guid), "invite", false) end
end

addon.OnContactSystem = function(_, _, text)
    if deaf() then return end
    local name = NS.Compat.InvitedName(text)
    if name then keep({ name = name }, "invite", true) end
end

addon.OnContactTrade = function()
    if not deaf() then keep(NS.Compat.TradePartner(), "trade", true) end
end

addon.OnContactDuel = function(_, _, name)
    if not deaf() then keep(whoIs(name, NS.Compat.DuelerGUID()), "duel", false) end
end

-- After StartDuel: `target` is a unit, or the name typed; with none the client asks the target.
local function onStartDuel(target)
    if deaf() or NS.Compat.IsSecret(target) or type(target) ~= "string" then return end
    local who = NS.Compat.UnitPlayer(target == "" and "target" or target)
    keep(who or { name = target }, "duel", true, who == nil)
end

local EV = NS.FEATURE_EVENTS
EV[#EV + 1] = { "CHAT_MSG_WHISPER", "OnContactWhisper" }
EV[#EV + 1] = { "CHAT_MSG_WHISPER_INFORM", "OnContactWhisper" }
EV[#EV + 1] = { "PARTY_INVITE_REQUEST", "OnContactInvited" }
EV[#EV + 1] = { "CHAT_MSG_SYSTEM", "OnContactSystem" }
EV[#EV + 1] = { "TRADE_SHOW", "OnContactTrade" }
EV[#EV + 1] = { "DUEL_REQUESTED", "OnContactDuel" }
EV[#EV + 1] = { "DUEL_TO_THE_DEATH_REQUESTED", "OnContactDuel" }

local hooked = false
NS.STAND_UP[#NS.STAND_UP + 1] = function()
    if not hooked then hooked = NS.Compat.HookStartDuel(onStartDuel) end
end
