-- tests/test_locale.lua — locales/enUS.lua carries every string the code routes through NS.L, and
-- nothing else (localization-§1, §3; ported from Ka0s Drop Watcher's suite of the same name, cut to
-- Better Who's one enUS file). The key-on-miss fallback answers an absent key with itself, so a
-- missing entry renders fine on enUS and hides from the translator's base; this suite reads the
-- table RAW so the fallback cannot answer for it.
--
-- Both directions: every literal `L["..."]` / `NS.L["..."]` in an addon file has an enUS entry, and
-- every enUS key is a string literal somewhere in the addon's files (localization-§3: enUS
-- accumulates no key nothing reads). The reverse is looser than an `L[...]` call site, because some
-- keys are reached dynamically (tables of labels read through `L[label]`), but a key whose text
-- appears nowhere is read by nothing. A comment is no reader, and nor is the vendored library: this addon
-- hands it no L, so a word both use ("Cancel") is not this addon's.
--
-- red under: delete any one entry from locales/enUS.lua; or leave an entry behind after its last
-- reader goes; or write one key twice; or add a second enUS file to the TOC without a topic-file
-- gate here (localization-§6).

local T = _G.BW_TEST
local test, assertTrue = T.test, T.assertTrue

local Loader = dofile("tests/_kit/loader.lua")
local TOC = "BetterWho.toc"

-- The addon's own files in TOC order, less the locale itself (libs/ never reach tocFiles).
local function addonFiles()
    local out = {}
    for _, rel in ipairs(Loader.tocFiles(TOC)) do
        if not rel:match("^locales/") and not rel:match("^libs/") then out[#out + 1] = rel end
    end
    return out
end

local ENUS = "locales/enUS.lua"

-- The enUS file's key lines as { line, raw }, the key as written with its quotes kept.
local function keyLines()
    local out = {}
    local f = assert(io.open(ENUS, "r"))
    local n = 0
    for line in f:lines() do
        n = n + 1
        local raw = line:match("^L%[(\".-\")%]%s*=")
        if raw then out[#out + 1] = { line = n, raw = raw } end
    end
    f:close()
    return out
end

-- The enUS table, loaded against a stub namespace, metatable stripped.
local function enUS()
    local NS = {}
    assert(loadfile(ENUS))("BetterWho", NS)
    local L = NS.L
    assertTrue(type(L) == "table", "locales/enUS.lua publishes NS.L")
    return L
end

-- The raw (still escaped) bodies of every `L["..."]` on one line, `NS.L[` included. Lua patterns
-- have no alternation, so the escape-aware scan is a walk: a backslash takes the next byte with it,
-- and an unescaped quote closes the literal, which must be followed by `]` to count.
local function literals(line)
    local out, pos = {}, 1
    while true do
        local s = line:find('L["', pos, true)
        if not s then return out end
        local before = s > 1 and line:sub(s - 1, s - 1) or ""
        local i, closed = s + 3, nil
        while i <= #line do
            local c = line:sub(i, i)
            if c == "\\" then i = i + 2
            elseif c == '"' then closed = i; break
            else i = i + 1 end
        end
        if closed and line:sub(closed + 1, closed + 1) == "]" and not before:match("[%w_]") then
            out[#out + 1] = line:sub(s + 3, closed - 1)
        end
        pos = (closed or #line) + 1
    end
end

-- Every routed literal as { file, line, key }, the key unescaped as Lua would read it.
local function routedKeys()
    local out = {}
    for _, rel in ipairs(addonFiles()) do
        local f = assert(io.open(rel, "r"))
        local n = 0
        for line in f:lines() do
            n = n + 1
            for _, raw in ipairs(literals(line)) do
                local key = assert(loadstring('return "' .. raw .. '"'))()
                out[#out + 1] = { file = rel, line = n, key = key }
            end
        end
        f:close()
    end
    return out
end

test("locale: the TOC loads one enUS file, locales/enUS.lua", function()
    local found = {}
    for _, rel in ipairs(Loader.tocFiles(TOC)) do
        if rel:match("^locales/enUS") then found[#found + 1] = rel end
    end
    assertTrue(#found == 1 and found[1] == ENUS,
        "one enUS file; a topic file (localization-§6) needs the topic gates of this suite first")
end)

test("locale: every enUS key is written once", function()
    local seen, dups = {}, {}
    for _, k in ipairs(keyLines()) do
        if seen[k.raw] then dups[#dups + 1] = k.line .. ": " .. k.raw .. ", first at " .. seen[k.raw]
        else seen[k.raw] = k.line end
    end
    assertTrue(#dups == 0, #dups .. " enUS key(s) written twice:\n"
        .. table.concat(dups, "\n", 1, math.min(#dups, 20)))
end)

test("locale: the scan finds routed literals in the addon's files", function()
    assertTrue(#routedKeys() > 40, "expected the scan to find the addon's L[...] call sites")
end)

test("locale: enUS carries every string routed through NS.L", function()
    local L = enUS()
    local missing = {}
    for _, use in ipairs(routedKeys()) do
        if rawget(L, use.key) == nil then
            missing[#missing + 1] = ('%s:%d: missing enUS key "%s"'):format(use.file, use.line, use.key)
        end
    end
    assertTrue(#missing == 0, #missing .. " routed key(s) missing from locales/enUS.lua:\n"
        .. table.concat(missing, "\n", 1, math.min(#missing, 20)))
end)

test("locale: every enUS key is still read by the addon's files", function()
    local parts = {}
    for _, rel in ipairs(addonFiles()) do
        local f = assert(io.open(rel, "r"))
        for line in f:lines() do
            if not line:match("^%s*%-%-") then parts[#parts + 1] = line end
        end
        f:close()
    end
    local src = table.concat(parts, "\n")
    local orphans = {}
    for _, k in ipairs(keyLines()) do
        local single = "'" .. k.raw:sub(2, -2) .. "'"
        if not src:find(k.raw, 1, true) and not src:find(single, 1, true) then orphans[#orphans + 1] = ENUS .. ":" .. k.line .. ": " .. k.raw end
    end
    assertTrue(#orphans == 0, #orphans .. " enUS key(s) nothing reads:\n"
        .. table.concat(orphans, "\n", 1, math.min(#orphans, 20)))
end)

test("locale: every string drawn uses only characters each shipped skin's face has (localization-§7)", function()
    -- red under: an arrow or a check mark typed in a shown string, or lookup data without its `glyph: data` mark
    T.assertDisplayGlyphs{ label = "BetterWho" }
end)
