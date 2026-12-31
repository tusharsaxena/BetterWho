# Profiles — Ka0s Better Who

AceDB-3.0 profiles are user-visible: the Profiles page (`settings/Profiles.lua`) draws AceDBOptions.

- Every setting except the Minimap button and Data > History's limits and *Never delete* rules lives in the profile.
  The Minimap button is per installation (`global.minimap`, launcher-§3) and those are account-wide
  (`global.retention`), so a profile switch never changes them.
- A switch, copy or reset re-runs the migrations, moves the `disabled` hold to the new `enabled`,
  applies the profile's skin, applies its scale and opacity to every open window and the party summary's small notice
  (`NS.ApplyDisplay`) and its lock and position to the main window, drops text typed in the settings and not saved,
  refreshes open panels and shows the first-run skin picker if that profile has not closed it yet.
- The General page's Reset all settings is a profile reset (options-ui-§12): it empties the active
  profile and leaves the others alone.
- The sighting history (BW-SIGHT) is account data, not a setting, and no profile action touches it.
