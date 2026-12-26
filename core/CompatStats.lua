local _, NS = ...
-- core/CompatStats.lua: the compat family's third file (compat): another player's statistics, which the
-- client answers through the achievement window's comparison, the names of statistics, and the client's own
-- talent window for a loadout string.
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

-- ── the statistics there are ─────────────────────────────────────────────────────────────────

--- How many statistics category `category` lists, 0 for none or no API.
--- @param category number
--- @return number
function Compat.StatisticCount(category)
  return plainNumber((ask(_G.GetCategoryNumAchievements, category))) or 0
end

--- The id of statistic number `i` of `category`, or nil: none, a secret, or one the game's own statistics
--- window leaves out (GetStatistic's second answer).
--- @param category number
--- @param i number
--- @return number|nil
function Compat.StatisticAt(category, i)
  local _, skip, id = ask(_G.GetStatistic, category, i)
  if not Compat.IsSecret(skip) and skip == true then return nil end
  return plainNumber(id)
end

--- The client's own name of statistic `id` ("Onyxia kills (Onyxia's Lair)"), or nil.
--- @param id number
--- @return string|nil
function Compat.StatisticName(id)
  local _, name = ask(_G.GetAchievementInfo, id)
  return plainText(name)
end

-- ── the client's talent window ───────────────────────────────────────────────────────────────

--- Whether a talentbuild link can be opened here (SetItemRef).
--- @return boolean
function Compat.HasTalentLinks()
  return type(_G.SetItemRef) == "function"
end

--- Open the client's talent window, read only, on the loadout string `loadout`: the talentbuild link a click
--- in chat opens. False in combat (the window is protected then), for no string, no API or a raise.
--- @param loadout string
--- @param specID number|nil
--- @param level number|nil
--- @param text string|nil the link's words
--- @return boolean opened
function Compat.OpenTalentBuild(loadout, specID, level, text)
  loadout = plainText(loadout)
  if not loadout or not Compat.HasTalentLinks() or Compat.InCombatLockdown() then return false end
  local data = ("talentbuild:%d:%d:%s"):format(plainNumber(specID) or 0, plainNumber(level) or 0, loadout)
  local link = ("|H%s|h[%s]|h"):format(data, plainText(text) or "")
  return (pcall(_G.SetItemRef, data, link, "LeftButton"))
end
