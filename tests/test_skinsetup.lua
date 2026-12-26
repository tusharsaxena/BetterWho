-- tests/test_skinsetup.lua — the skin owner (skinning): registration, the stored choice, the verb.
local T = _G.BW_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

test("skin: this addon is a registered owner wearing its stored choice", function()
    local lib = M.LibStub("LibKa0s-Skin-1.0")
    assertTrue(lib:IsOwner("BetterWho"), "RegisterOwner ran at load")
    local source, skin = lib:GetChoice("BetterWho")
    local s2, k2 = NS.SkinChoice()
    assertEqual(source .. ":" .. skin, s2 .. ":" .. k2)
end)

test("skin: writing the skin row applies it through the owner", function()
    NS.SetByPath("skin.skin", "ka0s")
    local _, skin = M.LibStub("LibKa0s-Skin-1.0"):GetChoice("BetterWho")
    assertEqual(skin, "ka0s")
    NS.SetByPath("skin.skin", NS.DEFAULT_SKIN)
end)

test("skin: the picker's preview is the test mode (skinning-§10)", function()
    local spec = NS.SkinPickerSpec()
    assertEqual(spec.preview.mode, "test")
    spec.preview.enter()
    assertTrue(NS.IsTestMode(), "enter turns test mode on")
    spec.preview.exit()
    assertTrue(not NS.IsTestMode(), "exit turns it off")
end)

test("skin: /bwho skin opens the library's picker", function()
    local real, seen = NS.Helpers.SkinVerb, nil
    NS.Helpers.SkinVerb = function(spec) seen = spec return {}, nil end
    NS.Slash:OnSlash("skin")
    NS.Helpers.SkinVerb = real
    assertTrue(seen ~= nil and seen.owner == "BetterWho", "the verb handed the library this owner's spec")
end)

-- skinning-§3 (owner ruling of 2026-10-30): the Scope's *Ignore settings panel* defaults to on in
-- every profile, so the settings panel keeps the client's look until the player clears it.
test("skin: Ignore settings panel defaults to on, Ignore fonts to off (skinning-§3)", function()
    assertEqual(NS.defaults.profile.skin.ignorePanel, true, "defaults: ignorePanel")
    assertEqual(NS.defaults.profile.skin.ignoreFonts, false, "defaults: ignoreFonts")
end)

-- skinning-§12: a figure box is the skin's Card as it is, a muted label first and the figure under it, both centered.
test("skin: every figure box has the one look (skinning-§12)", function()
    local iNS = T.enableAddon()
    local carded, card = {}, iNS.Skin.Card
    iNS.Skin.Card = function(f, opts) carded[f] = opts or "plain" return card(f, opts) end
    iNS.Store.Record({ name = "Pom", realm = "Realm", zone = "Durotar", source = "who", t = 1 })
    local saved = iNS.Saved.Create("Hunters", 'c-"Hunter"')
    iNS.MainWindow.ShowCard(iNS.Store.Key("Pom", "Realm"))
    local list = {}
    for _, c in pairs(iNS.Window.Frame().cardHost.card.stats.cells) do list[#list + 1] = c end
    iNS.MainWindow.Open("search")
    iNS.SavedDetail.Select(saved.id)
    for _, c in ipairs(iNS.Window.Frame().details.search.stats) do list[#list + 1] = c end
    assertEqual(#list, 7)
    local function rgb(r, g, b) return ("%.3f %.3f %.3f"):format(r, g, b) end
    for i, c in ipairs(list) do
        -- red under: an inset panel, a remapped card, a gold figure, or one over its label
        assertEqual(carded[c], "plain", "box " .. i)
        assertEqual((c.label:GetPoint()), "TOP", "the label first")
        assertEqual((c.value:GetPoint()), "BOTTOM", "the figure under it")
        assertEqual(rgb(c.label:GetTextColor()), rgb(iNS.SkinColor("text.muted")))
        -- the one color with a meaning: the players not found the time before
        assertEqual(rgb(c.value:GetTextColor()), rgb(iNS.SkinColor(i == 5 and "sem.good" or "text.highlight")), "box " .. i)
    end
    iNS.Window.Hide()
end)
