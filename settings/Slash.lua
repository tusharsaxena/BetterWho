local _, NS = ...
-- settings/Slash.lua — the ordered NS.COMMANDS table and the LibKa0s-Slash-1.0 dispatcher
-- (slash-commands-§1). NS.Slash IS the dispatcher instance.
local L = NS.L

local SlashLib = LibStub and LibStub("LibKa0s-Slash-1.0", true)
local cli   -- built below, once NS.COMMANDS exists; the handlers reach it at CALL time

local function echo(path) cli:CliGet(path) end

local function setAndEcho(path, value)
    local ok, err = NS.SetByPath(path, value)
    if ok == false then NS.Print(tostring(err)) return end
    echo(path)
end

local function runPerf(rest)
    for _, line in ipairs(NS.Perf.OnCommand(rest or "")) do NS.Print(line) end
end

local function runResetAll()
    if StaticPopup_Show and StaticPopupDialogs.BETTERWHO_RESET_ALL then
        StaticPopup_Show("BETTERWHO_RESET_ALL")
    else
        NS.Helpers.RestoreAllDefaults()
        NS.Print(L["All settings reset to defaults."])
    end
end

-- Positional triples {name, desc, fn}. `skin` sits directly after `config` (skinning-§3). Every
-- example names /bwho, the command registered on every install (ClaimBW below).
NS.COMMANDS = {
    {"help",        L["List available commands"],                 function() cli:PrintHelp() end},
    {"config",      L["Open the settings panel"],                 function() NS.OpenOptionsPanel() end},
    {"skin",        L["Choose a skin: open the skin picker"],     function() NS.RunSkinVerb() end},
    {"show",        L["Show the Better Who window"],              function() NS.MainWindow.Open() end},
    {"hide",        L["Hide the Better Who window"],              function() NS.Window.Hide() end},
    -- The one toggle handler the launcher's Show window entry and the key binding share (launcher-§6).
    {"toggle",      L["Show or hide the Better Who window"],      function() NS.MainWindow.Toggle() end},
    {"party",       L["Reopen the last party summary"],           function() NS.PartySummary.Reopen() end},
    {"lock",        L["Lock the window in place"],                function() setAndEcho("locked", true) end},
    {"unlock",      L["Unlock the window so it can be dragged"],  function() setAndEcho("locked", false) end},
    {"test",        L["Turn test mode on or off"],                function() NS.ToggleTestMode() end},
    -- The simulator (preview-mode, *The in-game simulator*): the library's verb tree, one handler
    -- with the launcher's Sim mode entry and the Master controls box (core/SimSetup.lua).
    {"sim",         L["Run a simulated session \226\128\148 try `/bwho sim` for the scenarios"],
                                                                  function(rest) NS.Sim:RunVerb(rest or "") end},
    {"enable",      L["Turn the addon on"],                       function() setAndEcho("enabled", true) end},
    {"disable",     L["Turn the addon off \226\128\148 `/bwho enable` turns it back on"],
                                                                  function() setAndEcho("enabled", false) end},
    {"list",        L["List every setting and its current value"], function() cli:CliList() end},
    {"get",         L["Print a setting's current value \226\128\148 `/bwho get <path>`"],
                                                                  function(rest) cli:CliGet(rest) end},
    {"set",         L["Set a setting \226\128\148 `/bwho set <path> <value>` (try /bwho list)"],
                                                                  function(rest) cli:CliSet(rest) end},
    {"reset",       L["Reset one setting to its default \226\128\148 `/bwho reset <path>`"],
                                                                  function(rest) cli:CliReset(rest) end},
    {"resetall",    L["Reset this profile to defaults"],          function() runResetAll() end},
    {"debug",       L["Toggle the debug console \226\128\148 `on`/`off` enable/disable logging"],
        function(rest)
            -- DebugVerb tests `diagnostics` FIRST, then on/off; any other word toggles the window.
            if not NS.DebugLog:DebugVerb(rest) then NS.DebugLog:Toggle() end
        end},
    {"diagnostics", L["Write the diagnostics report to the debug console"],
                                                                  function() NS.DebugLog:RunDiagnostics() end},
    {"perf",        L["Measure performance \226\128\148 try `/bwho perf` for the workflow"],
                                                                  function(rest) runPerf(rest) end},
    {"version",     L["Print the addon version"],                 function() cli:CliVersion() end},
}

-- The chat commands (slash-commands-§1). /bwho and /betterwho are registered on every install; /bw
-- only when nothing else holds it at login (ClaimBW below): BigWigs, which most raiders run, has
-- used /bw for years. The descriptor's `slash` names the primary the help header and the disabled
-- line print, read by the dispatcher at call time, so a claim moves it.
local SLASH_BW, SLASH_BWHO, SLASH_LONG = "/bw", "/bwho", "/betterwho"
local descriptor   -- the Slash descriptor, kept so ClaimBW can name the primary

if not SlashLib then
    -- Degrade, never error: the host's own minimal routing (sanctioned, slash-commands-§1). The
    -- schema CLI verbs NAME the missing library. The one library string carried is
    -- DISABLED_LINE_FORMAT, pinned against the live major by tests/test_slash.lua.
    local DISABLED_LINE_FORMAT = "%s is disabled \226\128\148 enable it with |cFFFFFF00%s|r"
    local function absent(verb)
        return function()
            NS.Print(L["%s is unavailable: the LibKa0s library did not load."]:format(SLASH_BWHO .. " " .. verb))
        end
    end
    local function rows(indent)
        local out = {}
        for i, e in ipairs(NS.COMMANDS) do out[i] = indent .. SLASH_BWHO .. " " .. e[1] .. "  " .. e[2] end
        return out
    end
    cli = {
        __disabledLineFormat = DISABLED_LINE_FORMAT,
        OnSlash = function(self, msg)
            local name, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
            name = (name or ""):lower()
            if name == "" then return NS.OpenOptionsPanel() end
            for _, e in ipairs(NS.COMMANDS) do
                if e[1] == name then return e[3](rest or "") end
            end
            NS.Print(L["unknown command '%s'"]:format(name))
            self:PrintHelp()
        end,
        PrintHelp = function()
            NS.Print(L["v%s slash commands"]:format(NS.Version()))
            for _, line in ipairs(rows("  ")) do NS.Print(line) end
        end,
        HelpHeader      = function() return L["v%s slash commands"]:format(NS.Version()) end,
        HelpRows        = function() return rows("  ") end,
        LandingRows     = function() return rows("") end,
        DisabledLine    = function() return DISABLED_LINE_FORMAT:format(NS.Constants.BRAND, SLASH_BWHO .. " enable") end,
        -- Slash 24 (LibKa0s v1.129.0): the perf-hold refusal line; nothing holds perf without the library.
        PerfHeldLine    = function() return L["Not available during a performance capture."] end,
        CliList         = absent("list"),
        CliGet          = absent("get"),
        CliSet          = absent("set"),
        CliReset        = absent("reset"),
        CliResetAll     = absent("resetall"),
        CliProfile      = absent("profile"),
        ProfileSwitch   = function() absent("profile")() return false end,
        CliVersion      = function() NS.Print("v" .. NS.Version()) end,
        BuildListLines  = function() return {} end,
        SetRowAnnotator = function() end,
        Text            = function(_, key) return key end,
    }
else
    descriptor = {
        slash        = SLASH_BWHO,
        slashAliases = { SLASH_LONG },
        commands     = NS.COMMANDS,                       -- passed IN, never owned by the library
        aliases      = { options = "config" },
        -- The disabled gate (slash-commands-§7): every verb but the live ones refuses on one line.
        isEnabled    = function() return not NS.Lifecycle:IsHeld(NS.HOLD_DISABLED) end,
        -- The perf hold (Slash 24, LIB-ABT-6): under it alone a feature verb answers the capture line
        -- before its handler runs; the disabled line wins when both holds are taken.
        isPerfHeld   = function() return NS.Lifecycle:IsHeld(NS.HOLD_PERF) end,
        brandName    = NS.Constants.BRAND,
        print        = function(line) NS.Print(line) end,
        version      = NS.Version,
        get          = function(path) return NS.GetSetting(path) end,
        set          = function(path, v) return NS.SetByPath(path, v) end,
        findRow      = function(path) return NS.FindSchemaRow(path) end,
        applyDefault = function(row) return NS.ApplyDefault(row) end,
        allRows      = function() return NS.Schema end,
        groupKey     = function(row) return row.page end,
        bulkBegin    = NS.SchemaRuntime.BulkBegin,
        bulkEnd      = NS.SchemaRuntime.BulkEnd,
        -- The dispatcher's own refusals land in the console as [Cmd] lines (debug-logging-§4).
        debug        = function(tag, message) NS.Debug(tag, "%s", message) end,
    }
    cli = SlashLib:New(descriptor)
end

NS.Slash = cli

--- /bwho and /betterwho, both onto one dispatcher. Called from OnInitialize.
function NS.RegisterSlash()
    local function dispatch(msg) cli:OnSlash(msg) end
    NS.addon:RegisterChatCommand(SLASH_BWHO:sub(2), dispatch)
    NS.addon:RegisterChatCommand(SLASH_LONG:sub(2), dispatch)
end

--- Whether `command` ("/bw") is a chat command something already registered: any SLASH_<KEY><n>
--- global of a SlashCmdList key spelling it (any case), or the client's hash cache of it. Reads the
--- client's tables only, never writes them.
--- @param command string
--- @return boolean
function NS.IsSlashClaimed(command)
    local want = command:lower()
    local hash = _G.hash_SlashCmdList
    if type(hash) == "table" and (hash[command:upper()] ~= nil or hash[want] ~= nil) then return true end
    local list = _G.SlashCmdList
    if type(list) ~= "table" then return false end
    for key in pairs(list) do
        local i = 1
        while true do
            local alias = _G["SLASH_" .. tostring(key) .. i]
            if type(alias) ~= "string" then break end
            if alias:lower() == want then return true end
            i = i + 1
        end
    end
    return false
end

local claimedBW = false

--- Take /bw when it is free (the owner's ruling: /bw, /bwho and /betterwho, /bw only where nothing
--- holds it). Called from OnEnable (PLAYER_LOGIN), once every addon's files have loaded, so another
--- addon's /bw is already in the client's tables. A claim makes /bw the primary the help header and
--- the disabled line name; /bwho stays registered beside it. Answers whether this addon holds /bw.
--- @return boolean
function NS.ClaimBW()
    if claimedBW then return true end
    if NS.IsSlashClaimed(SLASH_BW) then
        NS.DebugAtEnable("Init", "%s is taken by another addon; %s and %s only", SLASH_BW, SLASH_BWHO, SLASH_LONG)
        return false
    end
    NS.addon:RegisterChatCommand(SLASH_BW:sub(2), function(msg) cli:OnSlash(msg) end)
    claimedBW = true
    if descriptor then
        descriptor.slash = SLASH_BW
        descriptor.slashAliases = { SLASH_BWHO, SLASH_LONG }
    end
    NS.DebugAtEnable("Init", "%s claimed", SLASH_BW)
    return true
end
