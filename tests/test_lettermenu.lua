-- tests/test_lettermenu.lua — modules/LetterMenu.lua (NS.LetterMenu.Rows): a long menu's options by first
-- letter, in groups that never outrun the screen and never lose an option.
local T = _G.BW_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local LM = NS.LetterMenu

local function options(labels)
    local out = {}
    for i, label in ipairs(labels) do out[i] = { value = "v" .. i, label = label } end
    return out
end

local function rowsFor(labels, picked)
    return LM.Rows(options(labels), function(o)
        return { label = o.label, radio = true, selected = o.label == picked, onClick = function() end }
    end)
end

local function labelsOf(rows)
    local out = {}
    for i, r in ipairs(rows) do out[i] = r.label .. (r.submenu and " >" or "") end
    return table.concat(out, ",")
end

-- `n` two-letter-and-number names under `letter`, their second letters spread over a to z.
local function many(letter, n, into)
    into = into or {}
    for i = 1, n do into[#into + 1] = ("%s%s %03d"):format(letter, string.char(97 + (i - 1) % 26), i) end
    return into
end

-- Every option label reachable from `rows`, and the longest level met.
local function walk(rows, seen, top)
    seen, top = seen or {}, math.max(top or 0, #rows)
    for _, r in ipairs(rows) do
        if r.submenu then
            _, top = walk(r.submenu, seen, top)
        else
            seen[#seen + 1] = r.label
        end
    end
    return seen, top
end

local function assertAllReached(labels, why)
    local seen, top = walk(rowsFor(labels))
    assertEqual(#seen, #labels, why .. ": every option once")
    local want = {}
    for _, l in ipairs(labels) do want[l] = (want[l] or 0) + 1 end
    for _, l in ipairs(seen) do
        assertTrue((want[l] or 0) > 0, why .. ": " .. l)
        want[l] = want[l] - 1
    end
    assertTrue(top <= LM.MAX_ROWS, why .. ": the longest level has " .. top .. " rows")
end

test("lettermenu_flat: up to 20 options stay plain rows, in case-insensitive order", function()
    local labels = { "beta", "Alpha", "Beta Two", "alpha two" }
    assertEqual(labelsOf(rowsFor(labels)), "Alpha,alpha two,beta,Beta Two")
    assertEqual(labelsOf(rowsFor({})), "")
    local twenty = many("S", 20)
    for _, r in ipairs(rowsFor(twenty)) do assertEqual(r.submenu, nil, "20 options need no letters") end
end)

test("lettermenu_groups: neighbors share a group up to 12 names, a letter with more stays alone", function()
    local labels = {}
    many("A", 13, labels)
    many("b", 5, labels)
    many("D", 7, labels)
    many("F", 1, labels)
    many("Z", 2, labels)
    local rows = rowsFor(labels)
    assertEqual(labelsOf(rows), "A >,B–D >,F–Z >", "B and D make 12, F would be the 13th")
    assertEqual(#rows[1].submenu, 13)
    assertEqual(#rows[2].submenu, 12)
    assertEqual(rows[2].submenu[1].label, "ba 001", "a lower case name sits under its letter")
    for _, r in ipairs(rows) do T.kit.assertGlyphSafe(r.label, "a group's label") end
end)

test("lettermenu_odd_first_letters: digits, symbols, accents and other alphabets are never lost", function()
    local labels = many("M", 21)
    for _, l in ipairs({ "7th Night", "<Lanterns>", "Éclipse", "Østers", "Ночной Дозор", "Šarlat", "" }) do
        labels[#labels + 1] = l
    end
    local rows = rowsFor(labels)
    assertEqual(labelsOf(rows), "# >,E >,M >,O–S >,Other >")
    assertEqual(#rows[1].submenu, 3, "the digit, the symbol and the blank name")
    assertEqual(rows[2].submenu[1].label, "Éclipse", "under its base letter")
    assertEqual(rows[5].submenu[1].label, "Ночной Дозор")
    assertAllReached(labels, "odd letters")
end)

test("lettermenu_marks_selection: the group on the way to the picked option is ticked, alone", function()
    local labels = many("S", 150)
    many("A", 20, labels)
    local picked = labels[70]
    local level, depth = rowsFor(labels, picked), 0
    while level do
        depth = depth + 1
        local on
        for _, r in ipairs(level) do
            if r.selected then
                assertEqual(on, nil, "one ticked row a level")
                on = r
            end
            assertTrue(r.radio, "every row keeps the tick column, so the labels line up")
        end
        assertTrue(on ~= nil, "a ticked row at level " .. depth)
        if not on.submenu then assertEqual(on.label, picked) end
        level = on.submenu
    end
    assertEqual(depth, 3, "the letter, its range, the name")
end)

test("lettermenu_split: a letter that outruns the screen splits by its next letters", function()
    local labels = many("S", 150)
    many("A", 20, labels)
    local s = rowsFor(labels)[2]
    assertEqual(s.label, "S")
    assertTrue(#s.submenu >= 5 and #s.submenu <= 10, "150 names in " .. #s.submenu .. " ranges")
    assertEqual(s.submenu[1].label, "Sa–Se")
    assertAllReached(labels, "150 under S")
end)

test("lettermenu_split_deep: shared beginnings, one alphabet, thousands of names and twins all fit", function()
    local the = {}
    for i = 1, 100 do the[i] = "The " .. string.char(65 + i % 26) .. "ld Guard " .. i end
    assertAllReached(the, "100 named The ...")
    local cyr = {}
    for i = 1, 200 do cyr[i] = ("Дозор %d"):format(i) end
    assertAllReached(cyr, "200 in another alphabet")
    assertAllReached(many("S", 3000), "3,000 under one letter")
    local twins = {}
    for i = 1, 70 do twins[i] = "Same Name" end
    assertAllReached(twins, "70 of one name")
end)
