local _, NS = ...
-- modules/WhoHook.lua — NS.WhoHook, the two ways in that hook Blizzard's /who (spec §3.1 and §3.6):
-- a typed /who runs in Better Who, and Blizzard's Who list opened by hand opens Better Who beside
-- it. The taint reasoning, with the Blizzard source each step was checked against, is
-- docs/taint.md; the client's frame names are NS.Compat.WhoListFrames's.
--
-- THE TYPED /who (`hooks.who`, *Replace /who output*). SlashCmdList.WHO is wrapped once, the first
-- time the setting is on with the addon up (NS.Compat.SetSlashWho; never while it is off, so a player
-- who keeps it off keeps the game's entry unwritten). With the setting on and the addon up, the
-- wrapper opens the window and hands the line to NS.WhoRunner.Start (a typed slash line is a hardware
-- event, so the first query may be sent from here); an empty /who searches Blizzard's default (the
-- zone and the levels around the player's, NS.Compat.DefaultWhoQuery). With the setting off, stood
-- down, or a query the runner refuses, the wrapper sends the line to the game itself
-- (NS.Compat.SendWho, origin Chat; but for a word with nothing to fill in, NS.SearchWords, which chat says) and NEVER calls Blizzard's handler: whatever that handler wrote
-- (ShowWhoPanel's tab and UIPanel state) would be written under Better Who's taint
-- (events-frames-taint-§10, M3 review). An empty line sends Blizzard's default with the reply asked
-- for on the list, so the list opens through Blizzard's own WHO_LIST_UPDATE handler; the game's Who
-- list switched off sends nothing, as Blizzard's would. A slash entry cannot be unhooked without
-- clobbering a later addon's wrap, so once written it stays.
--
-- KEEPING THE LIST SHUT (builder's call, docs/taint.md). Blizzard's Who list shows its window on
-- every WHO_LIST_UPDATE (Retail FriendsFrame's WhoList_Update, WoW Forever LFGWhoListFrame's
-- UpdateWhoList), so every reply to a Better Who search would pop it. While *Replace /who output* is
-- on, the addon is up and the list is not on screen, the frame that hears the event is taken off it
-- (UnregisterEvent; nothing of Blizzard's is called or written). The list's OnShow (the player opened
-- it) and OnHide hooks, the setting and the stand-down and stand-up re-sync it (Hook.Sync), so the
-- open list hears its own replies, and a shut one cannot pop. Only a registration this module took
-- away is ever put back.
--
-- QUIET CHAT (builder's call). Replies are asked for on the list (SetWhoToUi(true), the runner), and a
-- small one may still print its rows and the "N players total" line in chat (probe P-WHO4). While a
-- Better Who search waits for a reply, and GRACE seconds after each, one CHAT_MSG_SYSTEM filter drops
-- the lines the client's own GlobalStrings describe (WHO_LIST_FORMAT, WHO_LIST_GUILD_FORMAT,
-- WHO_NUM_RESULTS). Outside that window, with the setting off or stood down, every line passes; a
-- secret line is never read and passes.
--
-- BESIDE THE WHO LIST (`hooks.whoFrame`). The list's OnShow opens Better Who docked to the list's
-- window (NS.Window.DockBeside; a window already open stays put). The list's searches are recorded as
-- sightings by the runner's WHO_LIST_UPDATE handler whatever the hooks say (spec §3.6).
--
-- THE HOOKS (HookScript on the list) cannot be removed: each body returns at once while stood down. The
-- chat filter can: the stand-down takes it out and the stand-up puts it back; on a client with no call for
-- it, it stays in and lets every line pass. The list's Blizzard addon may load after login: ADDON_LOADED retries the install
-- until the list is hooked.

NS.WhoHook = NS.WhoHook or {}
local Hook = NS.WhoHook

Hook.GRACE = 2   -- seconds the chat stays quiet after a Better Who reply (a line may trail the event)

local EVENT = "WHO_LIST_UPDATE"

local wrapper         -- ours, once installed (Blizzard's handler is never kept: it is never called)
local listHooked = false
local filterOn = false
local guarded         -- the frame this module took off WHO_LIST_UPDATE, or nil
local quietUntil = 0
local patterns, patternSource   -- the chat line patterns, and the GlobalStrings they were built from

local function setting(key)
    local p = NS.db and NS.db.profile
    local hooks = p and p.hooks
    local v = hooks and hooks[key]
    if v == nil then v = NS.defaults.profile.hooks[key] end
    return v == true
end

local function live() return not NS.IsStoodDown() end

-- Whether the list is on screen now (its window open on its Who tab).
local function listOnScreen(frames)
    local v = frames.list:IsVisible()
    return not NS.Compat.IsSecret(v) and v == true
end

local wrap   -- below: the typed /who's wrap, once the setting is on

--- Re-sync Blizzard's list with the rules above: off WHO_LIST_UPDATE while *Replace /who output* is
--- on, the addon is up and the list is shut; back on it otherwise. Answers whether the list is held
--- off now. The setting's row (BW-SETTINGS) calls this on a change.
--- @return boolean
function Hook.Sync()
    wrap()
    local frames = NS.Compat.WhoListFrames()
    local want = frames ~= nil and live() and setting("who") and not listOnScreen(frames)
    if want and not guarded then
        local ev = frames.events
        if ev:IsEventRegistered(EVENT) == true then
            ev:UnregisterEvent(EVENT)
            guarded = ev
            NS.Debug("Who", "the client's Who list held off its event")
        end
    elseif not want and guarded then
        guarded:RegisterEvent(EVENT)
        guarded = nil
        NS.Debug("Who", "the client's Who list has its event back")
    end
    return guarded ~= nil
end

-- ── the typed /who ──────────────────────────────────────────────────────────────────────────

-- The typed line, trimmed; "" for a secret or a non-string.
local function typed(msg)
    return type(msg) == "string" and not NS.Compat.IsSecret(msg) and msg:match("^%s*(.-)%s*$") or ""
end

--- For the diagnostics report: { taken (whether the typed /who is Better Who's), held (Blizzard's list is off its
--- event), quiet (the chat's /who lines are filtered) }.
--- @return table
function Hook.State() return { taken = wrapper ~= nil, held = guarded ~= nil, quiet = filterOn } end

-- The line to the game as Blizzard's /who would send it, with no Blizzard Lua run (see the header).
local function passThrough(msg)
    local text = typed(msg)
    if text == "" then
        text = NS.Compat.DefaultWhoQuery() or ""
        if text == "" then return end
        NS.Compat.SetWhoToUi(true)
    end
    NS.Compat.SendWho(text, "Chat")
end

--- The typed /who's handler (see the header).
--- @param msg string
function Hook.OnSlashWho(msg)
    if NS.Compat.WhoListDisabled() then return NS.Debug("Who", "typed /who ignored: the client has its Who list off") end
    if not (live() and setting("who")) then
        NS.Debug("Who", "typed /who left to the game: %s", live() and "the setting is off" or "stood down")
        return passThrough(msg)
    end
    NS.Debug("Who", "typed /who taken over")
    local text = typed(msg)
    if text == "" then text = NS.Compat.DefaultWhoQuery() or "" end
    Hook.Sync()
    NS.MainWindow.Open("search")
    if text == "" then return end
    local sent, why = NS.WhoRunner.Start(text)
    if why then   -- a word with nothing to fill in means nothing to the game either
        NS.Debug("Who", "typed /who not sent: %s", why)
        return NS.Print(why)
    end
    if not sent then
        NS.Debug("Who", "typed /who left to the game: the search was refused")
        -- the runner refused the query (it formats to nothing): the typed line still reaches the game
        return passThrough(msg)
    end
end

-- Write the typed /who's entry once, the first time the setting is on with the addon up.
wrap = function()
    if wrapper or not (live() and setting("who")) or not NS.Compat.SlashWho() then return end
    local fn = function(msg) return Hook.OnSlashWho(msg) end
    if NS.Compat.SetSlashWho(fn) then wrapper = fn end
end

-- ── the chat's /who lines ───────────────────────────────────────────────────────────────────

-- A format's literal text as a Lua pattern: magic characters escaped, and |4singular:plural; (the
-- client's number grammar) matching either form.
local function literal(chunk)
    chunk = chunk:gsub("|4[^:;]*:[^;]*;", "\0")
    chunk = chunk:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
    return (chunk:gsub("%z", ".-"))
end

-- A Lua pattern matching the whole line a format string prints: %s and %d become wildcards.
local function toPattern(fmt)
    local out, i = {}, 1
    while i <= #fmt do
        local s, e, spec = fmt:find("%%%d*%$?([sd])", i)
        if not s then
            out[#out + 1] = literal(fmt:sub(i))
            break
        end
        out[#out + 1] = literal(fmt:sub(i, s - 1))
        out[#out + 1] = spec == "d" and "%d+" or ".-"
        i = e + 1
    end
    return "^" .. table.concat(out) .. "$"
end

local LINE_STRINGS = { "WHO_LIST_FORMAT", "WHO_LIST_GUILD_FORMAT", "WHO_NUM_RESULTS" }

-- The patterns, rebuilt only when a GlobalString changed (another addon may rewrite one).
local function linePatterns()
    local parts = {}
    for i, name in ipairs(LINE_STRINGS) do
        local v = NS.Compat.GlobalString(name)
        parts[i] = (type(v) == "string" and not NS.Compat.IsSecret(v)) and v or ""
    end
    local source = table.concat(parts, "\1")
    if source ~= patternSource then
        patterns, patternSource = {}, source
        for _, fmt in ipairs(parts) do
            if fmt ~= "" then patterns[#patterns + 1] = toPattern(fmt) end
        end
    end
    return patterns
end

-- ── reading a /who line (the shift-click's reply printed in chat, modules/Hooks.lua) ──────────

-- Where each of a format's arguments goes. The race and class (4 and 5) are read as one run, split at
-- the end by this client's class names (a race or a class may hold a space: "Night Elf Death Knight").
local LINE_ROLES = {
    { "WHO_LIST_GUILD_FORMAT", { name = 1, level = 3, race = 4, class = 5, guild = 6, zone = 7 } },
    { "WHO_LIST_FORMAT", { name = 1, level = 3, race = 4, class = 5, zone = 6 } },
}

-- A format's pieces in order: { lit = text } or { arg = n, spec = "s"|"d" } (%N$s numbers its own).
local function pieces(fmt)
    local out, i, n = {}, 1, 0
    while i <= #fmt do
        local s, e, num, spec = fmt:find("%%(%d*)%$?([sd])", i)
        if not s then
            out[#out + 1] = { lit = fmt:sub(i) }
            break
        end
        n = n + 1
        out[#out + 1] = { lit = fmt:sub(i, s - 1) }
        out[#out + 1] = { arg = tonumber(num) or n, spec = spec }
        i = e + 1
    end
    return out
end

-- The capture pattern for a format: each argument a capture, the race-and-class run one. Answers
-- the pattern, the argument each capture holds (the run under the race's number) and the literal
-- between race and class; nil when race and class are not neighbors.
local function toCapture(fmt, roles)
    local ps, out, args, sep = pieces(fmt), {}, {}, nil
    local k = 1
    while k <= #ps do
        local p = ps[k]
        if p.lit then
            out[#out + 1] = (literal(p.lit))
        elseif p.arg == roles.race then
            local between, nxt = ps[k + 1], ps[k + 2]
            if not (between and between.lit and nxt and nxt.arg == roles.class) then return nil end
            sep = between.lit
            out[#out + 1] = "(.-" .. literal(sep) .. ".-)"
            args[#args + 1] = roles.race
            k = k + 2
        else
            out[#out + 1] = p.spec == "d" and "(%d+)" or "(.-)"
            args[#args + 1] = p.arg
        end
        k = k + 1
    end
    return "^" .. table.concat(out) .. "$", args, sep
end

local readers, readerSource

-- Split "race<sep>class" at the longest class name of this client's it ends with.
local function raceAndClass(run, sep)
    local best, bestLen
    for _, token in ipairs(NS.Compat.Classes()) do
        local tail = sep .. (NS.Compat.ClassName(token) or token)
        if #tail < #run and run:sub(-#tail) == tail and (not bestLen or #tail > bestLen) then
            best, bestLen = token, #tail
        end
    end
    if not best then return nil, nil end
    return run:sub(1, #run - bestLen), best
end

-- The line readers for this client's GlobalStrings, rebuilt only when those strings change.
local function currentReaders()
    local parts = {}
    for i, row in ipairs(LINE_ROLES) do
        local v = NS.Compat.GlobalString(row[1])
        parts[i] = (type(v) == "string" and not NS.Compat.IsSecret(v)) and v or ""
    end
    local source = table.concat(parts, "\1")
    if source == readerSource then return readers end
    readers, readerSource = {}, source
    for i, row in ipairs(LINE_ROLES) do
        local pat, args, sep = nil, nil, nil
        if parts[i] ~= "" then pat, args, sep = toCapture(parts[i], row[2]) end
        if pat then readers[#readers + 1] = { pat = pat, args = args, sep = sep, roles = row[2] } end
    end
    return readers
end

-- A "Name-Realm" as name and realm; the whole text and nil on a regional-names client or with no realm.
local function splitFullName(full)
    if NS.Compat.RegionalNames() then return full, nil end
    local n, rl = full:match("^([^%-]+)%-(.+)$")
    if n then return n, rl end
    return full, nil
end

-- The row reader `r` read out of its captures `caps`, or nil for a line with no name.
local function readRow(r, caps)
    local val = {}
    for k, arg in ipairs(r.args) do val[arg] = caps[k] end
    local full = val[r.roles.name]
    if not full or full == "" then return nil end
    local name, realm = splitFullName(full)
    local race, token = raceAndClass(val[r.roles.race] or "", r.sep)
    return { name = name, realm = realm, fullName = full, level = tonumber(val[r.roles.level]),
        guild = r.roles.guild and val[r.roles.guild] or "", race = race, classToken = token,
        class = token and NS.Compat.ClassName(token) or nil, zone = val[r.roles.zone] }
end

--- One chat line read as a /who result row (Compat.WhoInfo's shape, sex unknown), or nil: not a /who
--- line, secret, or the client's GlobalStrings missing. The race and class are nil when the line's
--- class is not one of this client's class names.
--- @param msg string
--- @return table|nil
function Hook.ParseLine(msg)
    if type(msg) ~= "string" or NS.Compat.IsSecret(msg) then return nil end
    for _, r in ipairs(currentReaders()) do
        local caps = { msg:match(r.pat) }
        if caps[1] then return readRow(r, caps) end
    end
    return nil
end

--- The CHAT_MSG_SYSTEM filter: true (drop) for a /who result line or total while a Better Who search
--- is in its quiet window, with *Replace /who output* on and the addon up.
--- @return boolean
function Hook.ChatFilter(_, _, msg)
    if quietUntil <= GetTime() or not (live() and setting("who")) then return false end
    if type(msg) ~= "string" or NS.Compat.IsSecret(msg) then return false end
    for _, pat in ipairs(linePatterns()) do
        if msg:find(pat) then return true end
    end
    return false
end

-- A Better Who query went out, came back or timed out: the quiet window follows it.
local function onProgress()
    if not live() then return end
    local st = NS.WhoRunner.State()
    local span = st.waiting and (NS.WhoRunner.TIMEOUT + Hook.GRACE) or Hook.GRACE
    quietUntil = GetTime() + span
end

-- ── the Who list opened by hand ─────────────────────────────────────────────────────────────

--- The list's OnShow: it hears its replies again, and Better Who opens docked beside it.
function Hook.OnListShown()
    if not live() then return end
    Hook.Sync()
    if not setting("whoFrame") then return end
    local frames = NS.Compat.WhoListFrames()
    if frames then NS.Window.DockBeside(frames.dock) end
end

--- The list's OnHide: a shut list goes back off the event.
function Hook.OnListHidden()
    if live() then Hook.Sync() end
end

-- ── the install ─────────────────────────────────────────────────────────────────────────────

-- One reference for the filter's whole life: the client takes it out by the function it was given.
local function chatFilter(...) return Hook.ChatFilter(...) end

--- Hook the list, once, and add the chat filter unless it is in, each when the client has it; then re-sync
--- the list (which wraps the typed /who once the setting is on). Run by the stand-up and by
--- ADDON_LOADED.
function Hook.Install()
    if not listHooked then
        local frames = NS.Compat.WhoListFrames()
        if frames then
            frames.list:HookScript("OnShow", function() Hook.OnListShown() end)
            frames.list:HookScript("OnHide", function() Hook.OnListHidden() end)
            listHooked = true
        end
    end
    if not filterOn then
        filterOn = NS.Compat.AddChatFilter("CHAT_MSG_SYSTEM", chatFilter)
    end
    Hook.Sync()
end

--- ADDON_LOADED: Blizzard's list may load after login; hook it once it is there.
function NS.addon.OnWhoHookAddonLoaded()
    if live() and not listHooked then Hook.Install() end
end

--- What the diagnostics and the suites read: { wrapped, listHooked, filter, guarded, quiet }.
--- @return table
function Hook.State()
    return { wrapped = wrapper ~= nil, listHooked = listHooked, filter = filterOn, guarded = guarded ~= nil,
        quiet = quietUntil > GetTime() }
end

local EV = NS.FEATURE_EVENTS
EV[#EV + 1] = { "ADDON_LOADED", "OnWhoHookAddonLoaded" }

-- The runner's progress drives the quiet window, on this module's own bus target (architecture-§4):
-- the bus record takes it down with the addon and replays it on the stand-up (core/Bus.lua).
Hook.__ev = NS.NewBusTarget()
if Hook.__ev then Hook.__ev:RegisterMessage(NS.MSG.WHO_PROGRESS, onProgress) end

-- The stand-down gives the list its event back, ends the quiet window and takes the chat filter out; the
-- stand-up installs what is missing and takes the event again.
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    quietUntil = 0
    if filterOn and NS.Compat.RemoveChatFilter("CHAT_MSG_SYSTEM", chatFilter) then filterOn = false end
    Hook.Sync()
end
NS.STAND_UP[#NS.STAND_UP + 1] = function() Hook.Install() end
