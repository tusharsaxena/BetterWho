# BetterWho: version, 2027-01-02

- Base: 2.2.0
- Released as: **2.3.0** (minor), in edd3fc8e. The owner confirmed it on 2027-01-02.
- Set by:
  - b0541a65dd BW-SELF: keep your own character in the history, read as an inspected player
  - 2f7fe7d1d2 BW-SELF: Better Who on your own frame's right-click menu
  - 7d8e45fb6c BW-03: The cards tell what was not scanned from what is empty
  - de914c2f94 RV-BW: re-vendor LibKa0s v1.148.0 and add Tool window scale
  - 84d51c6027 SB-BW-03: the + tag line is an add box, and a new tag flashes green
  - 5152d89173 SETTINGS D-5: the party summary's small notice can be dragged
  - 83f62f5e64 CS-BWAPI: BetterWho.API.v1.OpenCard, the full card for other addons

The whole proposal is in the ready record: `git show edd3fc8e^:docs/pre-release-checklist/2027-01-02/03_VERSION.md`.

## Release notes, as they stand in the README

- Added your own character to the history, which now keeps sightings for 90 days instead of 30. If yours was set to 30, it changes to 90
- Renamed the Search tab to Who, and the History tab to Search
- Cards now say which parts of a player haven't been scanned yet, and show a Rescan button while that player is close by
- Notes and tags are now saved only when you press Enter or Save. Anything you haven't saved stays in the box until you log out
- Fixed alchemists showing too much First Aid, and a very full history growing too large for the game to load
