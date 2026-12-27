local _, NS = ...
-- defaults/Capitals.lua — the capital cities, per client (spec §6.4): the zones *In capital cities*
-- speaks of. Data, kept here so a wrong or missing name is a one-line fix.
--
-- Each name is the zone text the client reports there (GetRealZoneText, and a /who row's zone), enUS.
-- modules/Capture.lua picks one list once by NS.Compat.ClientKey() (clients-§5) and compares without
-- case. A sub-zone never matters: the capital is the zone.

NS.CAPITALS = {
    -- RETAIL, DEAD CODE (#11)
    retail = {
        -- the faction capitals
        "Stormwind City", "Ironforge", "Darnassus", "The Exodar", "Gilneas City",
        "Orgrimmar", "Undercity", "Thunder Bluff", "Silvermoon City",
        -- the expansion hubs
        "Shattrath City", "Dalaran", "Shrine of Seven Stars", "Shrine of Two Moons", "Stormshield",
        "Warspear", "Boralus", "Dazar'alor", "Oribos", "Valdrakken", "Dornogal",
    },
    forever = {
        "Stormwind City", "Ironforge", "Darnassus", "Orgrimmar", "Undercity", "Thunder Bluff",
    },
}
