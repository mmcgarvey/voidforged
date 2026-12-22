# The Hollow Library

Non-combat lore puzzle instance, zone 940 `vfhollow` (Hailstone-only). Staged GM-only 2026-12-22: see `INSTALL.md`
for ids, md5s, live paths, the GM test and the Hold the Line effect. The design doc is kept unchanged as the source.

## A visit

The Herald of Leisure in the Bazaar hosts it (say **hollow library**) and offers **library enter**, **library practice** and **library progress**. A solo player or leader can start. All group members must be living players within 150 units of the Herald. Say **library enter** to rejoin an unfinished visit. The two-hour instance lifetime is a cleanup limit. There is no timed score or leaderboard.

Hail a Reading Desk to receive a page. Hail the Catalogue for local lore and all six biographies, or speak to a shelf individually. Right-click the page to read it again. The Librarian also accepts **read 3**, **hint 3**, a single page for a hint, and **exit**. Give a single page to the matching shelf. Desks can replace a lost page for its holder. A companion can retrieve it once the holder is out of zone.

Each restoration adds 10 points. A wrong shelf costs 3. The third mistake on a page destroys it. When every page is restored or lost the run resolves, even with losses. Hints cost 1, 2 and 4 points with a 30-second shared cooldown. The whole group shares mistakes and hints.

The first paid finish grants Chronal Marks per present participant per starting week: 75 per page restored plus 200 for a perfect run (800 max, the 12-22 event reward rule of ~40 marks a minute). Each character's paid flag is checked separately. Practice requires the group to have finished the week and can still advance perfect-set credit. The rotation changes Tuesday at 10 a.m. server time, anchored to January 5, 2027. Earlier weeks wrap backward. Existing runs keep their set and week.

The game records both total perfect finishes and distinct perfect sets. Repeat sets count once toward titles. Eight sets unlock Page-Turner, Well-Read and the Hollow Librarian. Archivist and Keeper of Lost Pages require expanding the catalogue to 10 and 25 distinct sets respectively.

## Staging

Everything is in `INSTALL.md`. GMs (status 100+) can also say **library preview**, **library reset me** and
**library force set 001**..**008** / **library force set clear** (global for new visits: clear it after testing).
Preview suppresses all credit. Pages are No Trade and temporary; they are removed on zone-out and on re-entry.
A crash during payment needs manual reconciliation against the `hl_run_`, `hl_week_` and `hl_perfect_` buckets
(the finish flag is saved before payment, so a run is never paid twice).

## Offline checks

`luajit tests/run.lua <server lua_modules>` validates all 64 pages and simulates a visit (host, Hailstone and GM gates,
desks, hand-ins, payment, titles) with the server's JSON module. `python -B build_zone.py` regenerates `zone/`
(gitignored) from the zone kit (`ZONEKIT_DIR`, default `C:/NMS/riftzones/zonekit`); `python -B tests/geometry.py`
checks desk tops and spawn clearance in the collision mesh.
