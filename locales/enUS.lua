local _, NS = ...
-- locales/enUS.lua — NS.L and its metatable fallback: the key IS the English string (localization).
--
-- LOAD-BEARING: creates NS.L, which core/Namespace.lua and every settings file read at load.

NS.L = setmetatable({}, { __index = function(_, k) return k end })
local L = NS.L

-- Every key below is the English string itself (localization-§1), in key order.
L["%s is unavailable: the LibKa0s library did not load."] = true
L["%s, so performance measurement is unavailable."] = true
L["%s, so the debug console window is unavailable."] = true
L["%s, so the settings panel is unavailable."] = true
L["%s, so there is no minimap button and no broker plugin."] = true
L["%s: %d lines written to the debug console. Use Copy to share it."] = true
L["%s: %s"] = true
L["%s; running on reduced built-in fallbacks."] = true
L["All settings reset to defaults."] = true
L["All text"] = true
L["Choose a skin: open the skin picker"] = true
L["Debug console"] = true
L["Diagnostic report written to the debug console: %d lines. Use Copy to share it."] = true
L["Every guild you have seen appears here."] = true
L["Every sighting appears here."] = true
L["Figures over your sightings appear here."] = true
L["Font"] = true
L["Font outline"] = true
L["Guilds"] = true
L["HUD text only"] = true
L["Hide the Better Who window"] = true
L["History"] = true
L["Ignore fonts"] = true
L["Ignore settings panel"] = true
L["Insights"] = true
L["Ka0s Default"] = true
L["Ka0s skins"] = true
L["Keep every font in this addon as the game draws it. The skin still colors the text."] = true
L["Keep this addon's settings panel in the game's own look. Its other surfaces still wear the skin."] = true
L["List available commands"] = true
L["List every setting and its current value"] = true
L["Lock or unlock the window"] = true
L["Lock the window in place"] = true
L["Locks the Better Who window in place and hides its resize grip."] = true
L["Look up in Better Who"] = true
L["Measure performance \226\128\148 try `/bwho perf` for the workflow"] = true
L["No /who reply came. Press Continue to try again."] = true
L["Not available during a performance capture."] = true
L["Off"] = true
L["Opacity of the Better Who window."] = true
L["Open the settings panel"] = true
L["Print a setting's current value \226\128\148 `/bwho get <path>`"] = true
L["Print the addon version"] = true
L["Profiles"] = true
L["Reload your interface (/reload) to finish changing the skin."] = true
L["Reset one setting to its default \226\128\148 `/bwho reset <path>`"] = true
L["Reset this profile to defaults"] = true
L["Reset this profile to the addon's defaults? Everything you have configured in it is discarded \226\128\148 your other profiles are not affected."] = true
L["Run a simulated session \226\128\148 try `/bwho sim` for the scenarios"] = true
L["Saved"] = true
L["Scales the Better Who window."] = true
L["Search"] = true
L["Search /who here, past the 50-player cap."] = true
L["Select a player to see their card."] = true
L["Set a setting \226\128\148 `/bwho set <path> <value>` (try /bwho list)"] = true
L["Show or hide the Better Who window"] = true
L["Show the Better Who window"] = true
L["Shows or hides the Better Who window."] = true
L["Sim mode"] = true
L["Sim mode: the window shows a simulated session. Nothing is saved."] = true
L["Simulation started (%s): nothing here is saved."] = true
L["Simulation stopped: the addon stood down."] = true
L["Simulation stopped: you entered combat."] = true
L["Skin"] = true
L["Skin picker seen"] = true
L["Skin source"] = true
L["Slash Commands"] = true
L["Test mode"] = true
L["Test mode cannot start in combat."] = true
L["Test mode: the window shows sample players. Nothing is saved."] = true
L["Texture"] = true
L["The Ka0s skin this addon wears. Changes the window, the tool windows and the settings pages right away."] = true
L["The LibKa0s library is missing from this installation of Ka0s Better Who (expected in libs/LibKa0s)"] = true
L["The font this addon's text uses, over the skin's own. Empty keeps the skin's."] = true
L["The same as /bwho sim: ticked while the sim panel is open or a simulation runs. Ticking opens the panel, where you start a scenario; unticking stops a running one and closes the panel. Combat ends a simulation, and test mode must be off to start one."] = true
L["The simulator cannot start in an instance."] = true
L["The simulator cannot start in combat."] = true
L["The simulator cannot start while test mode is on."] = true
L["The simulator cannot start while you are in a group."] = true
L["The simulator needs LibKa0s-Sim-1.0."] = true
L["The texture this addon's bars use, over the skin's own. Empty keeps the skin's."] = true
L["Toggle Better Who window"] = true
L["Toggle the debug console \226\128\148 `on`/`off` enable/disable logging"] = true
L["Turn test mode on or off"] = true
L["Turn the addon off \226\128\148 `/bwho enable` turns it back on"] = true
L["Turn the addon on"] = true
L["Unlock the window so it can be dragged"] = true
L["Where the skin outlines this addon's text: all of it, its HUD text only, or nowhere."] = true
L["Where this addon's look comes from: the Ka0s skin chosen below, or EllesmereUI."] = true
L["Whether the first-run skin picker was closed on this profile."] = true
L["Write the diagnostics report to the debug console"] = true
L["Your saved searches appear here."] = true
L["debug logging OFF"] = true
L["debug logging ON"] = true
L["no holds"] = true
L["unknown command '%s'"] = true
L["v%s slash commands"] = true

-- The metatable answers the key itself; `true` above only documents the key. Replace each `true`
-- with the key so a lookup never answers a boolean.
for k, v in pairs(L) do if v == true then rawset(L, k, k) end end
