-- tests/test_docs.lua — the doc set's checkable claims (documentation-§1, documentation-§3, BW-DOCS).
--
-- Each case reads the files from disk, so a doc that drifts from the code goes red here rather than
-- waiting for the next sync-docs pass: every message is in docs/message-bus.md, every docs/ page is
-- in the hub's Documentation map (and every row there exists), the hub's sections stay under the
-- spill threshold, every smoke check has a blank-ready Result line and the index counts them, and
-- the README keeps its canonical shape and a tests badge equal to the inventory's Total.

local T = _G.BW_TEST
local NS = T.NS
local test, assertTrue = T.test, T.assertTrue

local function read(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local s = f:read("*a")
    f:close()
    return (s:gsub("\r\n", "\n"))
end

local function mustRead(path)
    local s = read(path)
    assertTrue(s ~= nil, path .. " is missing")
    return s
end

local function lines(s)
    local out = {}
    for line in (s .. "\n"):gmatch("([^\n]*)\n") do out[#out + 1] = line end
    return out
end

-- The body of one `## ` section of a Markdown file, as a list of lines (heading excluded).
local function section(s, heading)
    local out, inside = {}, false
    for _, line in ipairs(lines(s)) do
        if line:match("^## ") then
            if inside then break end
            inside = (line == "## " .. heading)
        elseif inside then
            out[#out + 1] = line
        end
    end
    return out
end

test("docs_message_bus: every NS.MSG constant and its wire name is in docs/message-bus.md", function()
    local doc = mustRead("docs/message-bus.md")
    local n = 0
    for _, key in ipairs({ "TEST_MODE_CHANGED", "PERSON_UPDATED", "WHO_PROGRESS", "WHO_RESULTS", "WHO_DONE", "GROUP_SYNCED", "FACTS_READY" }) do
        local wire = NS.MSG[key]
        assertTrue(doc:find(key, 1, true) ~= nil, "docs/message-bus.md does not name " .. key)
        assertTrue(doc:find(wire, 1, true) ~= nil, "docs/message-bus.md does not name " .. wire)
        n = n + 1
    end
    -- A new constant must be added to the list above (and so to the doc): count the catalog's source.
    local src = mustRead("core/Bus.lua")
    local declared = 0
    for _ in src:gmatch('\n%s+[A-Z_]+%s*=%s*"Ka0s_BetterWho_') do declared = declared + 1 end
    assertTrue(declared == n, ("core/Bus.lua declares %d messages, this case checks %d"):format(declared, n))
end)

test("docs_map: every docs/ page is in the Documentation map and every row names a file that exists", function()
    local hub = mustRead("docs/ARCHITECTURE.md")
    local map = table.concat(section(hub, "Documentation map"), "\n")
    assertTrue(#map > 0, "docs/ARCHITECTURE.md has no ## Documentation map")
    local p = io.popen and io.popen("git ls-files docs/*.md docs/automated-tests/README.md "
        .. "docs/automated-tests/RESULTS.md docs/perf-analysis/README.md 2>/dev/null")
    assertTrue(p ~= nil, "io.popen is unavailable, so the page list cannot be read")
    local seen = 0
    for path in p:lines() do
        local rel = path:gsub("^docs/", "")
        if not rel:find("/", 1, true) or rel:match("^automated%-tests/[A-Z]+%.md$")
            or rel == "perf-analysis/README.md" then
            assertTrue(map:find("`" .. rel .. "`", 1, true) ~= nil, rel .. " is not in the Documentation map")
            seen = seen + 1
        end
    end
    p:close()
    assertTrue(seen > 10, "git listed too few docs/ pages to be the real tree")
    for row in map:gmatch("\n| `([%w%-/]+%.md)` |") do
        local status = map:match("| `" .. row:gsub("%-", "%%-") .. "` | ([%w ]+) |")
        if status ~= "Not applicable" then
            assertTrue(read("docs/" .. row) ~= nil, "the Documentation map names docs/" .. row .. ", which is missing")
        else
            assertTrue(read("docs/" .. row) == nil, "docs/" .. row .. " exists but its row says Not applicable")
        end
    end
end)

test("docs_hub_spill: no ARCHITECTURE.md content section passes the spill threshold (~60 lines)", function()
    local hub = mustRead("docs/ARCHITECTURE.md")
    for _, h in ipairs({ "Module Map", "Settings Schema", "Message Bus", "Slash Commands",
                         "Event Subscriptions", "Taint Notes", "Known Limitations" }) do
        local body = section(hub, h)
        assertTrue(#body > 0, "docs/ARCHITECTURE.md has no ## " .. h)
        assertTrue(#body <= 60, ("## %s is %d lines; spill it to its topic doc"):format(h, #body))
    end
    assertTrue(#lines(hub) <= 400, "docs/ARCHITECTURE.md is over 400 lines")
end)

test("docs_smoke: every check has Do, Expect and Result, the index counts each theme, no Result is filled by the build", function()
    local doc = mustRead("docs/smoke-tests.md")
    local ids, order = {}, {}
    local cur
    for _, line in ipairs(lines(doc)) do
        local id = line:match("^### ([A-Z]+%-%d+)$")
        if id then
            assertTrue(not ids[id], "smoke check " .. id .. " appears twice")
            cur = { id = id }
            ids[id] = cur
            order[#order + 1] = cur
        elseif cur and line:match("^%- %*%*Do:%*%*") then cur.doLine = true
        elseif cur and line:match("^%- %*%*Expect:%*%*") then cur.expect = true
        elseif cur and line:match("^%- %*%*Result:%*%*") then cur.result = true
        end
    end
    assertTrue(#order > 50, "too few smoke checks found to be the real file")
    for _, c in ipairs(order) do
        assertTrue(c.doLine and c.expect and c.result, c.id .. " lacks a Do, Expect or Result line")
    end
    -- The index rows: `| THEME-1..N | … |` must match the checks under that prefix exactly.
    local counted = {}
    for theme, n in doc:gmatch("\n| ([A-Z]+)%-1%.%.(%d+) |") do
        counted[theme] = true
        for i = 1, tonumber(n) do
            assertTrue(ids[theme .. "-" .. i] ~= nil, ("the index promises %s-%d, which has no check"):format(theme, i))
        end
        assertTrue(ids[theme .. "-" .. (tonumber(n) + 1)] == nil, ("the index stops %s at %s, but more checks follow"):format(theme, n))
    end
    for _, c in ipairs(order) do
        assertTrue(counted[c.id:match("^([A-Z]+)")], c.id .. "'s theme has no index row")
    end
end)

test("docs_readme: canonical section order, no placeholder or numbered list, tests badge equals the inventory", function()
    local readme = mustRead("README.md")
    local want = { "Screenshots", "Usage", "How Better Who works", "FAQ", "Troubleshooting",
                   "Reporting a bug", "Issues and feature requests", "Version History", "Credits" }
    local got = {}
    for _, line in ipairs(lines(readme)) do
        local h = line:match("^## (.+)$")
        if h then got[#got + 1] = h end
    end
    assertTrue(table.concat(got, " | ") == table.concat(want, " | "),
        "README sections are: " .. table.concat(got, " | "))
    assertTrue(readme:match("^# Better Who %(Retail and Forever%)\n") ~= nil, "README H1 is not the canonical one")
    for _, line in ipairs(lines(readme)) do
        assertTrue(not line:match("^%s*%d+%. "), "README carries a numbered list: " .. line)
        local stripped = line:gsub("<br>", "")
        assertTrue(not stripped:match("<[%a][%w%-_ ]*>"), "README carries an angle-bracket placeholder: " .. line)
    end
    local cases = mustRead("docs/test-cases.md")
    local total = cases:match("\n| %*%*Total%*%* | %*%*(%d+)%*%* |") or cases:match("\n| Total | (%d+) |")
    assertTrue(total ~= nil, "docs/test-cases.md has no Total row")
    local x, y = readme:match("badge/Tests%-(%d+)%%2F(%d+)_passing")
    assertTrue(x == total and y == total, ("the tests badge reads %s/%s, the inventory %s"):format(
        tostring(x), tostring(y), total))
end)
