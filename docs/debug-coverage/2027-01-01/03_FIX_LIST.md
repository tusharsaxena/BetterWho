# Better Who: debug coverage, fix list, 2027-01-01

Nothing to fix.

The newest audit (`docs/audits/2026-12-31-2`) lists no debug-logging row. The one row of the last bundle is built and did not come
back. DC-25 of 2026-12-28 was ruled *left as it is*, its code has not changed, and it is not raised again.

No line is unsafe: the changed one passes counts and fixed words, `NS.Compat` leaves a secret rank out before it is counted, and
nothing is counted or built for it while logging is off.

## For LibKa0s

- `DEBUG:unsafe:LibKa0s/Stepper.lua:log` is still there at v1.152.0 (`LibKa0s/Stepper.lua:236`). LibKa0s#184 is open for it, so it
  is not asked again.

## Side findings

- The two texts on a character of yours you forgot (`modules/Self.lua:22`, `docs/data-flow.md`) still leave out that opening its own
  card brings it back. The owner ruled on 2027-01-01 that the texts are corrected and the behavior stays; the `docs` step does it.
