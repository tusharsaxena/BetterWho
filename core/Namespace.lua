local addonName, NS = ...
-- core/Namespace.lua — the identity every later file reads: the folder name, the version fallback,
-- the cyan chat tag and the library-missing sentence.

-- NS is the addon's one private table (architecture-§1); _G[addonName] holds the
-- public API alone (modules/API.lua, public-api).
NS.name = addonName

-- The version fallback. NS.Version() (core/EnvSetup.lua) prefers the TOC's ## Version and only
-- answers this when the manifest cannot be read.
NS.version = "2.2.0"

-- The mandatory cyan chat tag, the initials of Better Who (slash-commands-§4).
NS.PREFIX = "|cff00ffff[BW]|r"

-- Said once by each degradation stub, so a broken install names the folder it expected.
NS.LIBKA0S_MISSING = NS.L["The LibKa0s library is missing from this installation of Ka0s Better Who (expected in libs/LibKa0s)"]
