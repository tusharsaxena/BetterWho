local _, NS = ...
-- core/CompatStats.lua: the compat family's third file (compat): another player's statistics, which the
-- client answers through the achievement window's comparison, and the names of statistics.
--
-- WHERE EACH READ COMES FROM. Blizzard_AchievementUI on both clients (Gethe/wow-ui-source, branches live and
-- forever): AchievementFrameComparison_SetUnit and the comparison's statistic rows. The functions have no
-- documentation file, so each is looked up at call time and may be absent.
--
-- ONE COMPARISON. The client compares with one player at a time and names nobody in its answers, so whose they
-- are is modules/InspectStats.lua's to know: it asks, hears INSPECT_ACHIEVEMENT_READY and HookComparison, and
-- reads only while the comparison is its own.
--
-- LOAD ORDER. LOAD-BEARING: after core/Compat.lua (NS.Compat) and before core/SimSetup.lua, which wraps every
-- NS.Compat member at load.

local Compat = NS.Compat

local function plainNumber(v)
  if Compat.IsSecret(v) or type(v) ~= "number" or v ~= v then return nil end
  return v
end

local function plainText(v)
  if Compat.IsSecret(v) or type(v) ~= "string" or v == "" then return nil end
  return v
end

-- What `fn(...)` answers, up to three values, or nothing for no function or a raise.
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c
end

-- ── the comparison ───────────────────────────────────────────────────────────────────────────

--- Whether this client can compare statistics with another player at all.
--- @return boolean
function Compat.HasStatistics()
  return type(_G.SetAchievementComparisonUnit) == "function"
    and type(_G.ClearAchievementComparisonUnit) == "function"
    and type(_G.GetComparisonStatistic) == "function"
end

-- Whether a frame's `check` ("IsShown", "IsVisible") plainly answers true.
local function frameIs(frame, check)
  if type(frame) ~= "table" or type(frame[check]) ~= "function" then return false end
  local v = frame[check](frame)
  return not Compat.IsSecret(v) and v == true
end

--- Whether Blizzard's achievement window is open (its comparison is part of it), or WoW Forever's own
--- statistics window. A comparison then is the player's.
--- @return boolean
function Compat.IsAchievementWindowShown()
  return frameIs(_G.AchievementFrame, "IsShown") or frameIs(_G.StatisticsFrame, "IsVisible")
end

-- Blizzard's comparison panel hears INSPECT_ACHIEVEMENT_READY from the moment Blizzard_AchievementUI loads, open or
-- not, whoever asked. Outside a comparison its category is "summary", which GetCategoryNumAchievements refuses with
-- an error (Blizzard_AchievementUI.lua:882 and :3006, both clients). So it does not hear the answers to ours.
local READY = "INSPECT_ACHIEVEMENT_READY"
local quieted   -- the panel, while we keep it from listening

--- Keep Blizzard's comparison panel, if it is loaded and listens, from hearing INSPECT_ACHIEVEMENT_READY.
function Compat.QuietComparisonPanel()
  local f = _G.AchievementFrameComparison
  if type(f) ~= "table" or type(f.IsEventRegistered) ~= "function" or not f:IsEventRegistered(READY) then return end
  f:UnregisterEvent(READY)
  quieted = f
end

--- Let the panel hear it again, if it was QuietComparisonPanel that stopped it.
function Compat.RestoreComparisonPanel()
  if quieted then quieted:RegisterEvent(READY) end
  quieted = nil
end

--- Ask the server to compare with `unit`; INSPECT_ACHIEVEMENT_READY names them when the answer is in.
--- @param unit string
--- @return boolean asked
function Compat.StartComparison(unit)
  if not (Compat.HasStatistics() and plainText(unit)) then return false end
  _G.ClearAchievementComparisonUnit()
  return (pcall(_G.SetAchievementComparisonUnit, unit))
end

--- Let the comparison go.
function Compat.ClearComparison()
  ask(_G.ClearAchievementComparisonUnit)
end

--- Run `fn("set")` after every comparison anyone starts and `fn("clear")` after every one anyone ends
--- (hooksecurefunc: never removed, so the caller guards its own state). True when both were installed.
--- @param fn function
--- @return boolean
function Compat.HookComparison(fn)
  if not (hooksecurefunc and Compat.HasStatistics()) or type(fn) ~= "function" then return false end
  hooksecurefunc("SetAchievementComparisonUnit", function() fn("set") end)
  hooksecurefunc("ClearAchievementComparisonUnit", function() fn("clear") end)
  return true
end

--- The compared player's statistic `id` as the client writes it ("31,770", "--", an amount with coin icons),
--- or nil: a secret, none or no API.
--- @param id number
--- @return string|number|nil
function Compat.ComparisonStatistic(id)
  local v = ask(_G.GetComparisonStatistic, id)
  return plainText(v) or plainNumber(v)
end

--- The player's own statistic `id` as the client writes it (GetStatistic), or nil: a secret, none or no API.
--- @param id number
--- @return string|number|nil
function Compat.OwnStatistic(id)
  local v = ask(_G.GetStatistic, id)
  return plainText(v) or plainNumber(v)
end

-- The higher of `rank` and what `ranks` has for the skill line `id`.
local function keepRank(ranks, id, rank)
  id = plainNumber(id)
  if id and rank > (ranks[id] or 0) then ranks[id] = rank end
end

--- The player's skills as they are now, { [skill line] = rank }, or nil without the client's skill list (C_SkillInfo).
--- WoW Forever lists a profession twice, its own line and a child's, so a child's rank is its parent's too. What a
--- pole or a lure adds is not in the rank. The lines under a header folded in the game's skill window are not listed: OwnSkillRank asks for one.
--- @return table|nil
function Compat.OwnSkillRanks()
  local api = _G.C_SkillInfo
  if type(api) ~= "table" then return nil end
  local n = plainNumber((ask(api.GetNumSkillLines)))
  if not n then return nil end
  local ranks = {}
  for i = 1, n do
    local info = ask(api.GetSkillLineInfo, i)
    if type(info) == "table" and not Compat.IsSecret(info) then
      local rank = plainNumber(info.rank)
      if rank then
        keepRank(ranks, info.skillID, rank)
        keepRank(ranks, info.parentSkillLineID, rank)
      end
    end
  end
  return ranks
end

--- The player's rank in the skill line `id`, asked for by itself, or nil.
--- @param id number
--- @return number|nil
function Compat.OwnSkillRank(id)
  local api = _G.C_SkillInfo
  local info = type(api) == "table" and ask(api.GetSkillLineInfoByID, id) or nil
  return type(info) == "table" and not Compat.IsSecret(info) and plainNumber(info.rank) or nil
end

-- ── the statistics there are ─────────────────────────────────────────────────────────────────

--- How many statistics category `category` lists, 0 for none or no API.
--- @param category number
--- @return number
function Compat.StatisticCount(category)
  return plainNumber((ask(_G.GetCategoryNumAchievements, category))) or 0
end

--- The id and the name of statistic number `i` of `category`, as the client's comparison window lists them: also
--- the ones its own statistics window hides (GetStatistic's second answer). Nil for none or a secret.
--- @param category number
--- @param i number
--- @return number|nil id, string|nil name
function Compat.StatisticAt(category, i)
  local id, name = ask(_G.GetAchievementInfo, category, i)
  return plainNumber(id), plainText(name)
end

--- The client's own name of statistic `id` ("Onyxia kills (Onyxia's Lair)"), or nil.
--- @param id number
--- @return string|nil
function Compat.StatisticName(id)
  local _, name = ask(_G.GetAchievementInfo, id)
  return plainText(name)
end
