-- tests/test_talentlink.lua: modules/TalentLink.lua, See talents as a link the game itself opens, with its two calls in
-- core/CompatInspect.lua: the link's text, each case that leaves today's button in its place, a fight, and that no
-- code of the addon stands on the link's click.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

local Store, CD, TL, Compat, Tip = NS.Store, NS.CardData, NS.TalentLink, NS.Compat, NS.Tip
local NOW = os.time({ year = 2026, month = 12, day = 24, hour = 12 })
local PLAYER = { name = "Dae'gun", realm = "Argent Dawn", level = 60, class = "WARRIOR" }
local HASH = { 7, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 255 }   -- the made-up tree's

-- A made-up build's text as the client writes one: the version in 8 bits, the specialization in 16, the tree's hash in
-- 16 times 8 and a few of the talents', the lowest bit first, six to a character.
local function buildText(version, spec, hash)
    local bits, out = {}, {}
    local function put(v, width)
        for _ = 1, width do bits[#bits + 1], v = v % 2, math.floor(v / 2) end
    end
    put(version, 8)
    put(spec, 16)
    for i = 1, 16 do put(hash[i], 8) end
    put(1234567, 28)
    for i = 1, #bits, 6 do
        local v = 0
        for b = 0, 5 do v = v + (bits[i + b] or 0) * 2 ^ b end
        out[#out + 1] = ("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):sub(v + 1, v + 1)
    end
    return table.concat(out)
end
local BUILD = buildText(2, 1482, HASH)
local TREES = { { name = "Arms", points = 31 }, { name = "Fury", points = 20 } }
local LINK = "|Htalentbuild:0:60:" .. BUILD .. "|hSee talents|h"

local function inspect(over)
    local d = { t = NOW - 120, ilvl = 60, talents = BUILD, trees = TREES }
    for k, v in pairs(over or {}) do d[k] = v end
    Store.SetInspect(PLAYER, d)
end

-- Each case: a fresh store with Dae'gun inspected in it, a client that knows the link and whose builds are of version
-- `w.version`, and a log of the frames made from the template with the scripts set on them (`w.made`).
local function fresh(fn)
    return function()
        local before, realNow, realGroups = Store.Attach({}), CD.now, NS.Groups.now
        local real = { link = M.LinkUtil, version = M.C_Traits.GetLoadoutSerializationVersion, create = M.CreateFrame,
            combat = M.InCombatLockdown, hash = M.C_Traits.GetTreeHash, class = M.C_ClassTalents }
        local w = { key = Store.Key("Dae'gun", "Argent Dawn"), version = 2, known = true, made = {}, hash = HASH, trees = { [1482] = 900 } }
        CD.now = function() return NOW end
        NS.Groups.now = CD.now
        M.LinkUtil = { IsLinkHandlerRegistered = function(kind) return w.known and kind == "talentbuild" end }
        M.C_Traits.GetLoadoutSerializationVersion = function() return w.version end
        M.C_Traits.GetTreeHash = function(tree) return tree == 900 and w.hash or nil end
        M.C_ClassTalents = setmetatable({ GetTraitTreeForSpec = function(spec) return w.trees[spec] end }, { __index = real.class })
        M.CreateFrame = function(kind, name, parent, template, ...)
            if template ~= "InlineHyperlinkFrameTemplate" then return real.create(kind, name, parent, template, ...) end
            if w.noTemplate then error("Couldn't find inherited node: " .. template) end
            local f = real.create(kind, name, parent, nil, ...)
            local made = { frame = f, scripts = {}, keys = {} }
            f:SetScript("OnHyperlinkEnter", function() error("the template's own hover ran") end)
            f:SetScript("OnHyperlinkLeave", function() error("the template's own hover ran") end)
            local all = f.SetAllPoints
            rawset(f, "SetAllPoints", function(self, on, ...) made.over = on; return all(self, on, ...) end)
            for k in pairs(f) do made.keys[k] = true end
            for _, how in ipairs({ "SetScript", "HookScript" }) do
                local was = f[how]
                rawset(f, how, function(self, script, ...)
                    made.scripts[#made.scripts + 1] = script
                    return was(self, script, ...)
                end)
                made.keys[how] = true
            end
            w.made[#w.made + 1] = made
            return f
        end
        for k in pairs(TL.__links) do TL.__links[k] = nil end
        inspect()
        local ok, err = pcall(fn, w)
        NS.addon.OnTalentLinkFightOver()
        NS.Popup.Hide()
        NS.TalentWindow.Close()
        NS.Window.Hide()
        NS.MainWindow.ClearCard()
        for k in pairs(TL.__links) do TL.__links[k] = nil end
        M.LinkUtil, M.C_Traits.GetLoadoutSerializationVersion, M.CreateFrame = real.link, real.version, real.create
        M.InCombatLockdown, M.C_Traits.GetTreeHash, M.C_ClassTalents = real.combat, real.hash, real.class
        CD.now, NS.Groups.now = realNow, realGroups
        Store.Attach(before)
        if not ok then error(err, 0) end
    end
end

local function section() return NS.Popup.Frame().sections.talents end

-- What stands in the section's corner: "link" with the link's text, "button", or "none".
local function corner(sec)
    local e = TL.Of(sec)
    local link = e and e.frame:IsShown()
    assertFalse(link and sec.link:IsShown() or false, "never both")
    if link then return "link", e.text:GetText() end
    return sec.link:IsShown() and "button" or "none"
end

local function show(w)
    NS.Popup.Show(w.key)
    return corner(section())
end

test("talentlink_text: with a build kept, See talents is the game's own link to it, on both cards", fresh(function(w)
    -- red under: the button left there, or the build and the level in another order
    local what, words = show(w)
    assertEqual(what, "link")
    assertEqual(words, LINK)
    NS.Window.Show()
    NS.MainWindow.ShowCard(w.key)
    what, words = corner(NS.Window.Frame().cardHost.card.sections.talents)
    assertEqual(what, "link")
    assertEqual(words, LINK)
    -- in the button's place, inside the section, so it scrolls and is cut with the card
    local e = TL.Of(section())
    assertEqual(e.frame:GetParent(), section())
    -- red under: the link placed anywhere but over the button
    local over
    for _, made in ipairs(w.made) do if made.frame == e.frame then over = made.over end end
    assertEqual(over, section().link)
end))

test("talentlink_click: no code of the addon is on the link's click, and nothing is written on its frame", fresh(function(w)
    show(w)
    assertEqual(#w.made, 1)
    -- red under: a script of ours on the click, which taints what the game opens from it
    for _, script in ipairs(w.made[1].scripts) do
        assertTrue(script == "OnHyperlinkEnter" or script == "OnHyperlinkLeave", script)
    end
    for k in pairs(w.made[1].frame) do
        assertTrue(type(k) ~= "string" or w.made[1].keys[k] or k:sub(1, 1) == "_", "a field of ours: " .. tostring(k))
    end
    -- the hook on SetItemRef lets it pass: no card, no search, no error
    local opened, ran, realOpen, realRun = 0, 0, NS.Hooks.Open, NS.Saved.Run
    local realClick = Compat.IsChatLinkClick
    NS.Hooks.Open = function() opened = opened + 1 end
    NS.Saved.Run = function() ran = ran + 1 end
    Compat.IsChatLinkClick = function() return true end
    NS.Hooks.OnItemRef("talentbuild:0:60:" .. BUILD)
    NS.Saved.OnItemRef("talentbuild:0:60:" .. BUILD)
    NS.Hooks.Open, NS.Saved.Run, Compat.IsChatLinkClick = realOpen, realRun, realClick
    assertEqual(opened + ran, 0)
end))

test("talentlink_hover: the link lights up and says what it does, in place of the template's own tooltip", fresh(function(w)
    show(w)
    local e = TL.Of(section())
    -- red under: the template's hover left on, which hands the client's tooltip a link it cannot show
    local enter, leave = e.frame:GetScript("OnHyperlinkEnter"), e.frame:GetScript("OnHyperlinkLeave")
    assertTrue(enter ~= nil and leave ~= nil)
    assertEqual(Tip.Read(e.frame), "Their talents, in the game's own talent window")
    local colors, real = {}, NS.Skin.Text
    NS.Skin.Text = function(fs, token) if fs == e.text then colors[#colors + 1] = token end return real(fs, token) end
    local ok, err = pcall(function()
        enter(e.frame, "talentbuild:0:60:" .. BUILD, LINK, e.text, 0, 0, 10, 10)
        leave(e.frame)
    end)
    NS.Skin.Text = real
    assertTrue(ok, err)
    assertEqual(table.concat(colors, " "), "text.accent sem.info")
end))

test("talentlink_fallback: without a build the game would open, the words are the button to Better Who's own window", fresh(function(w)
    local function is(want, why)
        NS.Popup.Hide()
        assertEqual((show(w)), want, why)
    end
    is("link", "as it starts")
    -- red under: any of the checks left out of CardData's build or Compat.TalentBuildLink
    w.version = 3
    is("button", "a build of another version")
    w.version = nil
    is("button", "a client that names no version")
    w.version, w.known = 2, false
    is("button", "a client without the link")
    w.known = true
    M.LinkUtil = nil
    is("button", "a client without links")
    M.LinkUtil = { IsLinkHandlerRegistered = function() return true end }
    Store.Person(w.key).inspect.talents = "CM|hbad"
    is("button", "not a build's text")
    Store.Person(w.key).inspect.talents = nil
    is("button", "no build")
    section().link:GetScript("OnClick")(section().link)
    assertTrue(NS.TalentWindow.IsShown(), "today's window")
end))

test("talentlink_patched: a build saved before a patch changed its trees, or cut short, is not the game's to open", fresh(function(w)
    local function is(want, why)
        NS.Popup.Hide()
        assertEqual((show(w)), want, why)
    end
    is("link", "as it starts")
    -- red under: the version alone looked at; the game then reads the build against other trees and shows wrong talents
    w.hash = { 7, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 254 }
    is("button", "the trees are others now")
    w.hash = nil
    is("button", "a client that does not say")
    w.hash, w.trees = HASH, {}
    is("button", "a specialization this client has no trees for")
    w.trees = { [1482] = 900 }
    local at = Store.Person(w.key).inspect
    at.talents = buildText(2, 1482, { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 })
    is("link", "a build that names no tree, which the game takes too")
    -- red under: two characters taken for a build; the game then opens on the player's own talents
    at.talents = "CA"
    is("button", "cut short")
    at.talents = BUILD:sub(1, 25)
    is("button", "a character short of its header")
end))

test("talentlink_no_template: a client without the template keeps the button, and is asked once", fresh(function(w)
    w.noTemplate = true
    -- red under: CreateFrame outside a pcall
    assertEqual((show(w)), "button")
end))

test("talentlink_older: a build older than the trees on the card is not the one opened", fresh(function(w)
    local function at() return Store.Person(w.key).inspect end
    assertEqual(at().talentsT, NOW - 120)
    -- a read in pieces: new trees, no build
    inspect({ t = NOW - 60, talents = false, trees = { { name = "Arms", points = 51 } }, slots = { [1] = "pending" } })
    assertEqual(at().talents, BUILD, "kept")
    -- red under: the kept build under the new read's time
    assertEqual(at().talentsT, NOW - 120)
    assertEqual((show(w)), "button")
    NS.Popup.Hide()
    inspect({ t = NOW - 30 })
    assertEqual((show(w)), "link")
    NS.Popup.Hide()
    -- an inspect stored before the build had a time of its own
    at().talentsT = nil
    assertEqual((show(w)), "button")
end))

test("talentlink_combat: a fight puts the button there and its end the link, on a card already open", fresh(function(w)
    assertEqual((show(w)), "link")
    -- red under: no swap at the edges of a fight; the client says "in combat" only after the first one
    NS.addon.OnTalentLinkFight()
    assertEqual((corner(section())), "button")
    NS.Popup.Show(w.key)
    assertEqual((corner(section())), "button", "painted in the fight")
    NS.addon.OnTalentLinkFightOver()
    local what, words = corner(section())
    assertEqual(what, "link")
    assertEqual(words, LINK)
    -- a card opened in a fight whose start was not heard
    NS.Popup.Hide()
    M.InCombatLockdown = function() return true end
    assertEqual((show(w)), "button")
    -- no talents: neither
    M.InCombatLockdown = function() return false end
    Store.SetInspect({ name = "Sefa", realm = "Argent Dawn", level = 60, class = "HUNTER" }, { t = NOW, ilvl = 60 })
    -- red under: the last person's link left standing over "No talents known"
    NS.Popup.Show(Store.Key("Sefa", "Argent Dawn"))
    assertEqual((corner(section())), "none")
    NS.addon.OnTalentLinkFightOver()
    assertEqual((corner(section())), "none", "an edge shows nothing the card did not have")
end))

-- The names of ours the client's walk for Escape and for a new window would hide.
local function ours()
    local out = {}
    for _, n in ipairs(M.UISpecialFrames) do if n:find("^BetterWho%a+$") then out[#out + 1] = n end end
    return table.concat(out, ",")
end

test("talentlink_keeps_open: the game's talent window opens beside our windows, and they are Escape's again once it closes", fresh(function(w)
    NS.Window.Show()
    show(w)
    local e, before = TL.Of(section()), ours()
    assertTrue(before:find("BetterWhoPopup", 1, true) ~= nil and before:find("BetterWhoWindow", 1, true) ~= nil, before)
    local up, spells, held = false, M.PlayerSpellsFrame, false
    M.PlayerSpellsFrame = { IsShown = function() return up end }
    local realHeld = Compat.MouseHeld
    Compat.MouseHeld = function() return held end
    local over = true
    rawset(e.frame, "IsMouseOver", function() return over end)
    local ok, err = pcall(function()
        NS.addon.OnTalentLinkMouse()
        assertEqual(ours(), before, "a click anywhere else")
        e.frame:GetScript("OnHyperlinkEnter")(e.frame, "talentbuild:0:60:" .. BUILD, LINK, e.text, 0, 0, 10, 10)
        assertEqual(ours(), before, "Escape is theirs while the mouse only rests on the link")
        held = true
        NS.addon.OnTalentLinkMouse()
        -- red under: the game's window closing the card and the window behind it as it opens
        assertEqual(ours(), "")
        M.__fireTimers()
        assertEqual(ours(), "", "the button is still down")
        held, up = false, true
        for _ = 1, 3 do M.__fireTimers() end
        assertEqual(ours(), "", "Escape closes the talents first")
        -- a window of ours opened and closed meanwhile leaves no name behind
        NS.StatsWindow.Open(w.key)
        NS.StatsWindow.Close()
        assertEqual(ours(), "")
        -- red under: the search builder giving every name back under the open talents
        NS.SearchBuilder.Open()
        assertEqual(ours(), "")
        NS.SearchBuilder.Close()
        assertEqual(ours(), "")
        up = false
        M.__fireTimers()
        assertEqual(ours(), before)
        -- pressed and let go beside the link: nothing opened
        NS.addon.OnTalentLinkMouse()
        M.__fireTimers()
        assertEqual(ours(), before)
        NS.addon.OnTalentLinkMouse()
        assertEqual(ours(), "")
        for _, fn in ipairs(NS.STAND_DOWN) do if fn == NS.Modal.StandBack then fn() end end
        assertEqual(ours(), before, "given back as the addon stands down")
        -- red under: hidden under the mouse, the link answers every later click anywhere
        over = false
        NS.addon.OnTalentLinkMouse()
        assertEqual(ours(), before)
    end)
    Compat.MouseHeld, M.PlayerSpellsFrame = realHeld, spells
    rawset(e.frame, "IsMouseOver", nil)
    NS.Modal.StandBack()
    if not ok then error(err, 0) end
end))

test("talentlink_events: both edges of a fight are the addon's own events, let go at the stand-down", function()
    local seen = {}
    for _, row in ipairs(NS.FEATURE_EVENTS) do seen[row[2]] = row[1] end
    assertEqual(seen.OnTalentLinkFight, "PLAYER_REGEN_DISABLED")
    assertEqual(seen.OnTalentLinkFightOver, "PLAYER_REGEN_ENABLED")
end)
