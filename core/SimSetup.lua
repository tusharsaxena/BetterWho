local addonName, NS = ...
-- core/SimSetup.lua — the simulator's answer seam, on LibKa0s-Sim-1.0 (library-stack-§7; the host
-- contract H1-H10 is in libs/LibKa0s's docs/api/Sim/), the Sim mode pair and the sample characters.
--
-- THE SEAM. At load, straight after core/Compat.lua, core/CompatInspect.lua, core/CompatStats.lua, core/CompatGroup.lua, core/CompatTooltip.lua,
-- core/CompatContact.lua and core/CompatModel.lua, and before any other file can read a member
-- (the LOAD-BEARING TOC slot, host contract H2), Sim:NewSeam wraps every NS.Compat function member
-- in place, once, except the PURE ones below. While a simulation session runs, a wrapped member asks
-- the simulator's provider first; idle, it calls straight through to the live member, so the whole
-- cost of the seam is one field test per call. This file names no client API: the compat family
-- stays the only caller (compat). A member added to NS.Compat after this file loads escapes the
-- wrap; the seam's Unwrapped() lists it.
--
-- PURE. Which client this is (IsForever, IsRetail, ClientKey, ForClient) and how this client spells
-- a name (RegionalNames, UnitCharacterName, CharacterKey, RealmKey), and the player's own class
-- (PlayerClass), are facts of the install, not of
-- the simulated world. So are the secret guard (IsSecret), the client's classes and level cap
-- (Classes, ClassName, ClassColor, MaxLevel), the card's item, spec and spell reads (SpecName, SpecIcon,
-- SpellIcon, ItemIcon, ItemKind, QualityColor), the menu registration (ModifyMenus), the client's GlobalStrings
-- (GlobalString), the hooks' installs (HookNotifyInspect, HookComparison, HookSetItemRef, HookApplicantMember, HookStartDuel),
-- the client's names of statistics (StatisticName) and Blizzard's /who surfaces
-- (WhoListFrames, SlashWho, SetSlashWho, WhoListDisabled, AddChatFilter, RemoveChatFilter). The /who reads (SendWho,
-- WhoCount, WhoInfo, DefaultWhoQuery), the guild list's (GuildRosterCount, GuildMember), the inspect reads (CanInspect, InInspectRange, NotifyInspect,
-- ClearInspectPlayer, IsInspectFrameShown, InventoryItemLink, InventoryItemID, RequestItemData,
-- InspectItemLevel, InspectSpecID, InspectTalents, InspectTrees, HasInspectPvP, InspectPvP, the talents one by
-- one and the statistics' comparison), what a unit
-- shows (UnitTitle, UnitGuild, UnitFaction, MythicPlusRating), Races (which reads the player's faction), the sighting reads (UnitGUID,
-- UnitPlayer, ZoneText, GroupUnits), what a contact is read from (PlayerFacts, TradePartner, DuelerGUID,
-- InvitedName), the instance read (InstanceInfo) and the card's Raider.IO read
-- and actions (RaiderIOProfile, SendTell, InviteByName, AddFriend, AddIgnore) and the recruiting view's
-- (OpenWhisper, CanGuildInvite, GuildInvite) are wrapped, so a simulation can script /who replies, the
-- players it sees, their gear and the group's whereabouts. The gear window's (core/CompatModel.lua) are wrapped too and answer
-- live: the player's own character in the sample items, whose data is asked for as ever. So does the link to a stored build (NewLinkFrame, TalentBuildLink), which sends nothing.
--
-- GUARDED. Every outward member answers the guard while a session runs, never the client, so a
-- simulation sends nothing and acts on no player (preview-mode, *MUST NOT send anything*): the /who
-- query and its routing, the request for the guild list, the inspect request and the statistics' comparison (the scenario's providers answer
-- those instead), a unit's own picture (a scenario's target is nobody the client can draw), the releases, the item load request, and the card's and the recruiting view's actions, which print one line instead.
--
-- HOST TABLES. NS.SimHost is the host's own table for host fields; NS.SimSeam is the seam, held for
-- SetProvider and Live. Nothing host-side is ever written onto the library instance or the seam.
--
-- LIBRARY ABSENT. Nothing is wrapped. NS.SimSeam is the inert seam stub and NS.Sim the inert session
-- stub: every member answers, nothing simulates, and `sim` says the simulator needs the library.
-- When the library is present NS.Sim is the live instance modules/Sim.lua builds with Sim:New.

local Sim = LibStub and LibStub("LibKa0s-Sim-1.0", true)

NS.SimHost = NS.SimHost or {}

-- The members that answer for nobody. Never wrapped.
local PURE = {
  IsForever = true, IsRetail = true, ClientKey = true, ForClient = true,
  RegionalNames = true, UnitCharacterName = true, CharacterKey = true, RealmKey = true, PlayerClass = true,
  IsSecret = true, Classes = true, ClassName = true, ClassColor = true, MaxLevel = true, ModifyMenus = true,
  SpecName = true, SpecIcon = true, SpellIcon = true, StatisticName = true, ItemIcon = true, ItemKind = true, QualityColor = true,
  GlobalString = true, HookNotifyInspect = true, HookComparison = true, HookSetItemRef = true, HookApplicantMember = true, HookStartDuel = true,
  WhoListFrames = true, SlashWho = true, SetSlashWho = true, WhoListDisabled = true, AddChatFilter = true,
  RemoveChatFilter = true,
}

-- The guarded answers. The actions say so in one line and answer true, so the card goes on as if done.
local function simulatedAction()
  NS.Print(NS.L["Simulation: nothing was sent and no player was changed."])
  return true
end
local function quietly() return true end
local function refused() return false end
local GUARDED = {
  SendWho = quietly, SetWhoToUi = quietly, RequestGuildRoster = quietly, NotifyInspect = quietly, ClearInspectPlayer = quietly,
  RequestItemData = quietly, ShowUnitModel = refused, StartComparison = refused, ClearComparison = quietly,
  SendTell = simulatedAction, OpenWhisper = simulatedAction, InviteByName = simulatedAction,
  AddFriend = simulatedAction, AddIgnore = simulatedAction, GuildInvite = simulatedAction,
}

-- ── the degradation stubs (host contract H9) ──────────────────────────────────────────────────

local function newSeamStub()
  local seam = {}
  function seam.SetProvider() end
  function seam.Live(_, fn, ...) return fn(...) end
  function seam.Keys() return {} end
  function seam.Unwrapped() return {} end
  return seam
end

local function newSimStub(say)
  local line = NS.L["The simulator needs LibKa0s-Sim-1.0."]
  local sim = {}
  local function no() return false end
  local function noop() end
  local function absent() return false, "absent" end
  sim.IsActive, sim.IsDelivering, sim.IsPanelShown = no, no, no
  function sim.Fire() return 0 end
  function sim.DeliverForCleanup() return 0 end
  function sim.After() return nil end
  function sim.Start() say(line); return false, line end
  sim.Stop = no
  sim.OnStop, sim.OnStopGuarded, sim.AddListener = noop, noop, noop
  function sim.Status() return { active = false } end
  function sim.Session() return nil end
  function sim.Steps() return {} end
  function sim.Step() return nil, "absent" end
  sim.Run, sim.Pause, sim.Resume, sim.Restart = absent, absent, absent, absent
  function sim.RunVerb() say(line); return false, "absent" end
  sim.ShowPanel, sim.TogglePanel = no, no
  sim.HidePanel, sim.RefreshPanel, sim.ResetPanelPosition = noop, noop, noop
  function sim.PanelRows() return {} end
  return sim
end

-- ── the Sim mode pair (Launcher minor 7, OptionsCompose minor 19) ──────────────────────────────
--
-- ONE pair for every Sim mode switch: the launcher menu's entry (core/LauncherSetup.lua) and the
-- Master controls checkbox (settings/General.lua) both take these two functions, so neither can
-- drift from the `sim` verb (anti-pattern #112). Checked while the sim window is open or a sim runs,
-- unchecked when neither. ToggleSim is the verb's own acts: from off the bare verb (the status, the
-- verbs and the sim window, where a scenario is picked); from on, `sim stop` when a session runs,
-- then the window closed. Both read NS.Sim at call time, the live instance modules/Sim.lua builds or
-- the stub below. The start's refusals (stood down, test mode, combat, instance, group) are the
-- session's own: opening the window starts nothing.
function NS.IsSimMode()
  local s = NS.Sim
  if type(s) ~= "table" then return false end
  if type(s.IsActive) == "function" and s:IsActive() == true then return true end
  return type(s.IsPanelShown) == "function" and s:IsPanelShown() == true
end

function NS.ToggleSim()
  local s = NS.Sim
  if type(s) ~= "table" or type(s.RunVerb) ~= "function" then return end
  if not NS.IsSimMode() then
    s:RunVerb("")
    return
  end
  if type(s.IsActive) == "function" and s:IsActive() then s:RunVerb("stop") end
  if type(s.HidePanel) == "function" then s:HidePanel() end
end

--- The stand-down's sim step (core/BetterWho.lua NS.StandDown): a running session stops and the
--- sim window closes, so a disabled addon simulates nothing and shows nothing.
function NS.SimStandDown()
  local s = NS.Sim
  if type(s) ~= "table" then return end
  if type(s.IsActive) == "function" and s:IsActive() and type(s.Stop) == "function" then s:Stop("standDown") end
  if type(s.HidePanel) == "function" then s:HidePanel() end
end

-- ── the sample characters (preview-mode, *Sample characters*) ─────────────────────────────────
--
-- Every made-up person this addon shows is LibKa0s-Sim-1.0's: a name starts Sample or Mock, the
-- realm is Samplerealm or Mockrealm and never a real one, and a name is data, never localized. The
-- addon keeps no list of its own (anti-pattern #128). The set is per client (clients-§5): Retail's
-- rows are "Name-Realm", WoW Forever's "First Surname" (forever-quirks-§4). NS.SAMPLE_CLIENT is
-- seeded ONCE at load from NS.Compat.ClientKey(), "retail" for a client that is neither. Without the
-- library there is no sample person.
NS.SAMPLE_CLIENT = NS.Compat.ClientKey() == "forever" and "forever" or "retail"

--- The protagonists, Sim.Sample(NS.SAMPLE_CLIENT): a fresh copy the caller owns, or {}.
function NS.SampleCharacters()
  if Sim and type(Sim.Sample) == "function" then return Sim.Sample(NS.SAMPLE_CLIENT) end
  return {}
end

-- The whole crowd as last drawn, { seed, rows }. A draw weighs every class for every person, and test mode
-- asks three times each time it starts (the people, the alt, the stranger), so the draw is kept. A smaller
-- crowd is a larger one's head (the library's contract), so one draw answers them all.
local drawn = {}

--- The library's crowd for `seed`, `n` people (at most Sim.CROWD_MAX): a fresh copy, or {}.
--- @param n number|nil
--- @param seed number|nil
--- @return table
function NS.SampleCrowd(n, seed)
  if not (Sim and type(Sim.SampleCrowd) == "function") then return {} end
  n, seed = n or Sim.CROWD_MAX, seed or 1
  if drawn.seed ~= seed then
    drawn = { seed = seed, rows = Sim.SampleCrowd(NS.SAMPLE_CLIENT, Sim.CROWD_MAX, seed) }
  end
  local out = {}
  for i = 1, n do
    local row = {}
    for k, v in pairs(drawn.rows[i]) do row[k] = v end
    out[i] = row
  end
  return out
end

-- ── the seam ──────────────────────────────────────────────────────────────────────────────────

if Sim then
  NS.SimSeam = Sim:NewSeam(NS.Compat, { name = addonName, pure = PURE, guarded = GUARDED })
else
  NS.SimSeam = newSeamStub()
  -- NS.Print is resolved at call time: core/CoreSetup.lua, which publishes it, loads later.
  NS.Sim = newSimStub(function(line) NS.Print(line) end)
end
