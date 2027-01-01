# Better Who: debug coverage, coverage and counts, 2027-01-02

## Each flow against the output

F1 to F31 are covered as the bundles before left them.

| Flow | Trace | Report | Not covered |
|---|---|---|---|
| F32 a statistic without what the client adds | the line that ends the read, as before | the schema version | the figure itself: it follows from two numbers the card shows, so it needs no line |

## Bug reports tried

| Report | From the log and the report today |
|---|---|
| "My First Aid is 131 and the card says 261" (#13) | Not from the log, which writes counts and never a figure. The card and the saved record held both numbers, and that is how it was found. The report's schema version now says whether the correction has run. |
| The others of the last bundle | as there |

## The counts

Made headless by the last bundle's own script, unchanged. Its output is the same as on 2027-01-01, line for line: 151 lines in a normal
session and 67 in the added steps, 0 in a steady state of 100 passes, 57 in the report (41 stood down), 0 with logging off, and the
same 5 calls beside a debug call.

The commit gate: 1397 passed, 0 failed, 1 skipped; luacheck 0 / 0 in 203 files.
