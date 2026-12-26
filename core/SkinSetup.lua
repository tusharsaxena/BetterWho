local addonName, NS = ...
-- core/SkinSetup.lua — the LibKa0s-Skin-1.0 seam (skinning): registers this addon as a skin owner
-- at file load, publishes NS.Skin, and holds the stored choice, the first-run skin picker and the
-- `skin` verb's act.
--
-- LOAD-BEARING: RegisterOwner runs at FILE LOAD, before EllesmereUI dispatches; NS.DEFAULT_SKIN is
-- read by defaults/Profile.lua and the option lists by settings/General.lua, both at file load.

local Skin = LibStub and LibStub("LibKa0s-Skin-1.0", true)

local SOURCE_PATH, SKIN_PATH = "skin.source", "skin.skin"
local PANEL_PATH, FONTS_PATH = "skin.ignorePanel", "skin.ignoreFonts"
local FONT_PATH, TEXTURE_PATH = "skin.font", "skin.texture"
local OUTLINE_PATH = "skin.outline"
local PICKER_PATH = "skin.pickerSeen"
local DEFAULT = "ka0s"

-- The library answers the per-client default (skinning-§2): Ka0s Default on Retail, WoW Forever on
-- WoW Forever. The addon never asks which client it is on.
NS.DEFAULT_SKIN = (Skin and type(Skin.DefaultSkin) == "function") and Skin:DefaultSkin() or DEFAULT

NS.SKIN_SOURCE_OPTIONS = {
    { value = "ka0s", text = NS.L["Ka0s skins"] },
    { value = "eui",  text = "EllesmereUI" },
}
NS.SKIN_OUTLINE_OPTIONS = {
    { value = "all", text = NS.L["All text"] },
    { value = "hud", text = NS.L["HUD text only"] },
    { value = "off", text = NS.L["Off"] },
}
NS.SKIN_OPTIONS = {}
if Skin and type(Skin.Skins) == "function" then
    for _, def in ipairs(Skin:Skins()) do
        NS.SKIN_OPTIONS[#NS.SKIN_OPTIONS + 1] = { value = def.key, text = def.label or def.key }
    end
end
if #NS.SKIN_OPTIONS == 0 then NS.SKIN_OPTIONS[1] = { value = DEFAULT, text = NS.L["Ka0s Default"] } end

-- The owner tokens (LibKa0s-Skin-1.0's owner tokens). A color of this addon's own with no
-- library token is declared here (a namespaced `bw.` name, the Ka0s Default value and a `follow`
-- role token), never typed at a call site (skinning-§9, anti-pattern #107).
-- bw.rowSel: the picked row's ground, black in every skin so that every class color reads on it
-- (NS.UI.ListRow, whose edge is text.accent).
NS.SKIN_TOKENS = {
    ["bw.rowSel"] = { default = { 0, 0, 0, 0.92 } },
}

--- A color token's components as a call site writes them: r, g, b for an opaque color and r, g,
--- b, a otherwise. nil for a token the skin leaves alone. Read through NS.Skin at call time.
function NS.SkinColor(name)
    local r, g, b, a = NS.Skin.Color(name)
    if r == nil then return nil end
    if a == nil or a == 1 then return r, g, b end
    return r, g, b, a
end

--- True while Ignore settings panel is applied for this owner (Skin:GetIgnore).
function NS.SkinPanelIgnored()
    if not Skin or type(Skin.GetIgnore) ~= "function" then return false end
    return (Skin:GetIgnore(addonName)) == true
end

-- Surfaces this addon paints itself, each with the function that paints it (weak-keyed).
local painted = setmetatable({}, { __mode = "k" })

--- Paint `target` with `paint(target)` now, and again after every skin switch. Answers `target`.
function NS.SkinPaint(target, paint)
    if type(target) ~= "table" or type(paint) ~= "function" then return target end
    painted[target] = paint
    paint(target)
    return target
end

--- Re-run every recorded host paint (the skin-switch listener, and a suite's handle).
function NS.SkinRepaint()
    for target, paint in pairs(painted) do paint(target) end
end

-- AceGUI keeps ONE callback per event name (options-ui-§19): without the library's chain the host's
-- work takes the callback.
local function releaseByCallback(widget, fn)
    if type(widget) ~= "table" or type(fn) ~= "function" or type(widget.SetCallback) ~= "function" then
        return nil
    end
    widget:SetCallback("OnRelease", function(w) fn(w) end)
    return fn
end

local function stored(path)
    if not (NS.db and NS.GetSetting) then return nil end
    return NS.GetSetting(path)
end

local function storedKey(v)
    if type(v) == "string" and v ~= "" then return v end
    return ""
end

--- The stored skin choice: source, skin.
function NS.SkinChoice()
    return stored(SOURCE_PATH) or DEFAULT, stored(SKIN_PATH) or NS.DEFAULT_SKIN
end

--- The owner's writer: every part goes through the single write seam (architecture-§5).
function NS.WriteSkinChoice(source, skin, ignore, media)
    local set = NS.SetByPath
    if not (NS.db and set) then return end
    if source ~= nil then set(SOURCE_PATH, source) end
    if skin ~= nil then set(SKIN_PATH, skin) end
    if type(ignore) == "table" then
        set(PANEL_PATH, ignore.panel == true)
        set(FONTS_PATH, ignore.fonts == true)
    end
    if type(media) == "table" then
        set(FONT_PATH, storedKey(media.font))
        set(TEXTURE_PATH, storedKey(media.texture))
        if media.outline ~= nil then set(OUTLINE_PATH, media.outline) end
    end
end

-- ---------------------------------------------------------------------------------------------
-- The skin picker: first run on a fresh profile, and the `skin` verb (skinning-§3, §10).
-- Its preview is the test mode, the first of test / unlock / window / console this addon has.
-- ---------------------------------------------------------------------------------------------

local quietClose = false

local function pickerSpec()
    return {
        owner   = addonName,
        get     = NS.SkinChoice,
        set     = NS.WriteSkinChoice,
        page    = "general",
        tab     = "Appearance",
        preview = {
            mode     = "test",
            isActive = function() return NS.IsTestMode() end,
            isShown  = function() return NS.IsTestMode() end,
            enter    = function() if not NS.IsTestMode() then NS.ToggleTestMode() end end,
            exit     = function() if NS.IsTestMode() then NS.ToggleTestMode() end end,
        },
        onClose = function()
            if quietClose or not (NS.db and NS.SetByPath) then return end
            NS.SetByPath(PICKER_PATH, true)
        end,
    }
end
NS.SkinPickerSpec = pickerSpec

--- Take the picker down without marking it seen (a stand-down, a profile switch).
function NS.HideSkinPicker()
    local O = NS.Helpers
    if not (O and type(O.HideSkinPicker) == "function") then return end
    quietClose = true
    local ok, err = pcall(O.HideSkinPicker)
    quietClose = false
    if not ok then error(err, 0) end
end

--- Show the first-run picker when this profile has not closed it yet. Never in combat, never
--- while stood down. Answers the window or nil.
function NS.MaybeShowSkinPicker()
    local O = NS.Helpers
    if not (O and type(O.SkinPicker) == "function" and NS.db) then return nil end
    if NS.IsStoodDown() or NS.GetSetting(PICKER_PATH) == true then
        NS.HideSkinPicker()
        return nil
    end
    if NS.Compat.InCombatLockdown() then return nil end
    return O.SkinPicker(pickerSpec())
end

--- The `skin` verb's act (slash-commands-§2): the library's SkinVerb, or one honest line.
function NS.RunSkinVerb()
    local O = NS.Helpers
    local win, why
    if O and type(O.SkinVerb) == "function" then
        win, why = O.SkinVerb(pickerSpec())
    else
        why = "absent"
    end
    if win == nil and why == "absent" then
        NS.Print(NS.L["%s is unavailable: the LibKa0s library did not load."]:format("/bwho skin"))
    end
    return win, why
end

if not Skin then
    -- Degrade, never error: an owner facade answering every member this addon calls, inert.
    local noop = function() end
    local S = { owner = addonName, apiVersion = 3, FROM_SKIN = "@skin" }
    for _, name in ipairs({
        "Shell", "Panel", "Inset", "FadeRegions", "FadeNineSlice", "Button", "WhiteButtonLabel",
        "StateButtonLabel", "EditBox", "Checkbox", "Dropdown", "ScrollBar", "Tab", "SetTabSelection",
        "CloseButton", "PageButton", "SquareIcon", "SortHeaderBar", "Font", "White", "ApplyBarFill",
        "GetAccentColor", "GetPanelColor", "GetFont",
        "TitleBar", "Divider", "Footer", "Card", "Slider", "NavItem", "Drawer", "ListRow", "MenuFrame",
        "Tooltip", "Strip", "Cover", "Text", "ChartStyle", "BarStyle", "IconBorder", "GlowColor",
        "BarTexture", "Mark", "HudTextColor", "HudLabelColor", "BarFillColor", "HudShadow", "BarGloss",
        "HoverArt", "Band", "Header",
    }) do S[name] = noop end
    -- The owner tokens answer their Ka0s Default value.
    S.Token = function(name) return NS.SKIN_TOKENS[name] and NS.SKIN_TOKENS[name].default or nil end
    S.Color = function(name)
        local c = NS.SKIN_TOKENS[name] and NS.SKIN_TOKENS[name].default
        if c then return c[1], c[2], c[3], c[4] or 1 end
    end
    S.Resolve = function(_, value)
        if value == S.FROM_SKIN then return nil end
        return value
    end
    S.FontFlags = function(value)
        if type(value) == "string" and value ~= S.FROM_SKIN then return value end
        return "OUTLINE"
    end
    S.HudFontSize = function(size)
        local n = tonumber(size)
        return (n and n > 0) and n or 12
    end
    S.MarkText = function(path, size)
        size = size or 14
        return ("|T%s:%d:%d|t"):format(path, size, size)
    end
    S.HudFont = noop
    S.BarBorder = function(style, show, size) return style, show, size end
    S.OnLooksChanged = function(fn) return fn end
    S.IsEnabled = function() return false end
    S.GetStyle = function() return "ka0s:" .. DEFAULT end
    NS.Skin = S
    function NS.ApplySkinChoice() return false, false end
    function NS.ApplySkinIgnore() return false, false end
    function NS.ApplySkinOverride() return false end
    function NS.ApplySkinOutline() return false end
    function NS.SkinPaintAceTree() return 0 end
    function NS.SkinPaintAce() return false end
    NS.SkinOnRelease = releaseByCallback
    return
end

NS.Skin = Skin:For(addonName)
Skin:RegisterOwner(addonName, {
    label  = NS.Constants.BRAND,
    get    = NS.SkinChoice,
    set    = NS.WriteSkinChoice,
    tokens = NS.SKIN_TOKENS,
})
-- Every host paint re-runs on a skin switch (the library fires listeners in registration order).
NS.Skin.OnLooksChanged(function()
    NS.SkinRepaint()
end)

--- An AceGUI row painted in the skin (SkinAce.lua), when the member is there.
function NS.SkinPaintAce(widget)
    if type(Skin.PaintAce) ~= "function" then return false end
    return Skin:PaintAce(addonName, widget)
end

--- A release hook on an AceGUI widget that keeps the skin's own restore in the chain.
function NS.SkinOnRelease(widget, fn)
    if type(Skin.OnRelease) ~= "function" then return releaseByCallback(widget, fn) end
    return Skin:OnRelease(widget, fn)
end

function NS.SkinPaintAceTree(container)
    if type(Skin.PaintAceTree) ~= "function" then return 0 end
    return Skin:PaintAceTree(addonName, container)
end

local RELOAD_LINE = NS.L["Reload your interface (/reload) to finish changing the skin."]
local KNOWN = {}
for _, opt in ipairs(NS.SKIN_OPTIONS) do KNOWN[opt.value] = true end

function NS.ApplySkinIgnore(panel, fonts)
    if type(Skin.SetIgnore) ~= "function" then return false, false end
    if panel == nil and fonts == nil then panel, fonts = stored(PANEL_PATH) == true, stored(FONTS_PATH) == true end
    local changed, reload = Skin:SetIgnore(addonName, panel, fonts)
    if reload then NS.Print(RELOAD_LINE) end
    return changed, reload
end

function NS.ApplySkinOverride(font, texture)
    if type(Skin.SetOverride) ~= "function" then return false end
    if font == nil and texture == nil then
        font, texture = storedKey(stored(FONT_PATH)), storedKey(stored(TEXTURE_PATH))
    end
    if font == "" then font = false end
    if texture == "" then texture = false end
    return Skin:SetOverride(addonName, font, texture)
end

function NS.ApplySkinOutline(mode)
    if type(Skin.SetOutline) ~= "function" then return false end
    if mode == nil then mode = stored(OUTLINE_PATH) end
    return Skin:SetOutline(addonName, mode)
end

--- Apply the stored choice (no arguments: the whole choice, Scope and media included).
function NS.ApplySkinChoice(source, skin)
    local whole = source == nil and skin == nil
    if whole then source, skin = NS.SkinChoice() end
    if skin ~= nil and not KNOWN[skin] then skin = NS.DEFAULT_SKIN end
    local changed, reload = Skin:SetChoice(addonName, source, skin)
    if reload then NS.Print(RELOAD_LINE) end
    if whole then
        NS.ApplySkinIgnore()
        NS.ApplySkinOverride()
        NS.ApplySkinOutline()
    end
    return changed, reload
end
