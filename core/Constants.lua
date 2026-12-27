local addonName, NS = ...
-- core/Constants.lua — the brand, the logo paths, the monospace face, the one layers table and the
-- window's metrics.
NS.Constants = NS.Constants or {}
local C = NS.Constants

-- The brand in plain text (launcher-§1): the LDB label, the skin picker's owner label, the chat
-- lines' subject, the Options parent title and the settings strings, the key binding's section and
-- the diagnostics markers, the surfaces that list this addon among others. Never the TOC ## Title,
-- never the folder name.
C.BRAND = "Ka0s Better Who"
-- The bare addon name, the brand inside this addon's own windows (standalone-windows, *Title text*):
-- the Better Who window's title, the debug console's, the perf window's and the sim panel's.
C.BRAND_SHORT = "Better Who"

-- A real client font as the last rung, never nil (debug-logging-§2).
C.FALLBACK_FONT = "Fonts\\FRIZQT__.TTF"
C.FONT_MONO_NAME = "JetBrains Mono"
C.FONT_MONO = NS.MediaFont and NS.MediaFont(C.FONT_MONO_NAME) or C.FALLBACK_FONT

-- The landing page's logo (300x300) and the icon-sized one (128x128, uncompressed 32-bit) that is
-- also the TOC's ## IconTexture, the minimap button and the broker icon (layout-§4, launcher-§4).
C.LOGO_PATH = ("Interface\\AddOns\\%s\\media\\logos\\%s.logo.tga"):format(addonName, addonName:lower())
C.LOGO_ICON_PATH = ("Interface\\AddOns\\%s\\media\\logos\\%s.logo.128.tga")
    :format(addonName, addonName:lower())

-- The minimap button's visibility as the CLI path reads it (launcher-§3). The stored key stays
-- LibDBIcon's own `global.minimap.hide`; the row's get/set invert onto it.
C.MINIMAP_PATH = "global.minimap.shown"

-- The layers table (frame-layering-§5). Every SetFrameStrata / SetFrameLevel in this addon reads it.
-- This addon's stack, bottom to top (frame-layering-§1 tiers):
--   T4 window  WINDOW_PERSISTENT, MEDIUM: the Better Who window (modules/Window.lua), toplevel, clamped; its
--              title-bar marks + CHROME and its test strip + OVERLAY over the window's own level
--   T4 window  WINDOW_PERSISTENT, MEDIUM: the party summary (modules/PartySummary.lua), when a group ends,
--              toplevel, clamped, under the full card its names open; its title-bar marks + CHROME
--   T4 window  WINDOW, HIGH: the full card (modules/Popup.lua), on demand, toplevel, clamped; its title-bar
--              marks + CHROME
--   T6 modal   the five windows over the cards (modules/Modal.lua), one at a time: Interactions, Whereabouts,
--              Gear, Statistics and the talents (modules/Interactions.lua, modules/Whereabouts.lua,
--              modules/GearWindow.lua, modules/StatsWindow.lua, modules/TalentWindow.lua): DIALOG, toplevel, clamped, over the Better
--              Who window and the full card; their title-bar marks + CHROME. In the talents a talent is
--              + CONTENT over its tree, and the line over the trees + CHROME
--   T6 modal   the search builder (modules/SearchBuilder.lua), on demand from the Search tab: DIALOG, a
--              child of the Better Who window, toplevel, clamped, its dimming shade under it by OVERLAY;
--              its close mark + CHROME
--   T6 modal   the export window (LibKa0s-Export-1.0's, core/WidgetsSetup.lua NS.ExportWindow), on
--              demand from the History tab: DIALOG, above the window that opens it
-- Library- and Blizzard-owned tiers this addon relies on (frame-layering-§6): the party summary's notice
-- (LibKa0s-Toast-1.0) HIGH; the debug console,
-- the perf panel and the sim panel DIALOG, toplevel; the skin picker and menus FULLSCREEN_DIALOG;
-- the Settings panel HIGH; GameTooltip TOOLTIP.
C.LAYERS = {
    STRATA = { WINDOW_PERSISTENT = "MEDIUM", WINDOW = "HIGH", MODAL = "DIALOG" },
    LEVEL  = { CONTENT = 2, OVERLAY = 4, CHROME = 10 },
}

-- The window's metrics (modules/Window.lua): its global name (the UISpecialFrames entry), the size
-- it first opens at, which is also the least it may have, so every tab's columns have their room
-- (modules/Window.lua; a screen smaller than that wins). The chrome heights
-- (title bar, test strip, footer) are the library's (standalone-windows, *Window chrome geometry*),
-- never restated here.
C.WINDOW = {
    NAME = "BetterWhoWindow", WIDTH = 1200, HEIGHT = 660, MIN_W = 1200, MIN_H = 660,
    INSET = 6,      -- the body's side margin
    DOCK_GAP = 4,   -- the gap beside Blizzard's Who list when the window opens docked to it
    -- The tab strip under the title bar (modules/MainWindow.lua): each tab's width and height, the gap
    -- between tabs.
    TAB_W = 104, TAB_H = 24, TAB_GAP = 2,
    -- The two panes under the strip (modules/SplitPane.lua): the card's width on the right, the least
    -- it shrinks to, the list's least width on the left and the gap between them. MIN_W holds both
    -- least widths with the gap and the insets.
    CARD_W = 350, CARD_MIN = 260, LIST_MIN = 340, PANE_GAP = 6,
}

-- The full card's metrics (modules/Popup.lua): its global name (the UISpecialFrames entry), its two
-- widths. Its height follows its content.
C.POPUP = { NAME = "BetterWhoPopup", WIDTH = 400, WIDE = 560 }   -- WIDE: in two columns

-- The party summary's metrics (modules/PartySummary.lua): its global name (the UISpecialFrames entry), its fixed
-- width, and the most players it shows before it scrolls.
C.SUMMARY = { NAME = "BetterWhoPartySummary", WIDTH = 780, ROWS = 4 }

-- The search builder's metrics (modules/SearchBuilder.lua): its global name (the UISpecialFrames entry
-- while it is open) and its fixed width; its height follows the rows it shows.
C.BUILDER = { NAME = "BetterWhoSearchBuilder", WIDTH = 440 }
