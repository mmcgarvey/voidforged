# Caravan Run: install (GM-only test)

Staged 2026-12-22. Ops session installs; nothing here has touched the live box. What it is: [README.md](README.md).
Repo folder `utils/scripts/rift/caravan/` (below: `$CV`). Box runtime `~/voidforged/runtime/` (below: `$RT`).

## Before installing

1. Back up the database.
2. Dry run: `luajit content.lua --rehearse` (same SQL, ends in ROLLBACK). Any error = something is taken; stop.
   The SQL refuses (duplicate key on `caravan_guard`) if ecommons v0 is missing, ecommons v64 exists, any
   `spawn2` row has zone 'ecommons' and version -1 or 64, or any npc_types id 1210700-1210709 exists.
3. **Herald merge.** `$CV/herald/1210100.lua` is `duel_echoes/herald/1210100.lua` (Seb + Exodus + Duel) plus four
   Caravan lines (marked "Caravan Run" / `cvhub`). Diff it against the live `$RT/quests/thevoida/1210100.lua` first.
   Heist (`heist/herald/1210100.heist.diff`) and Paradox Hunt + Salvage Run (`contracts/herald/herald_contracts.diff`)
   also add hunks to this file, so **do not copy ours over the live file**: add the four `cvhub` lines (pcall require,
   on_say after duelhub, claim on hail, menu link after the Duel link) and merge the other events' hunks the same way.
4. `json.lua` must already be in both lua_modules dirs (Duel of Echoes uses it; it is `Release-NMS-Quests/lua_modules/json.lua`).
5. Optional: `vf_weekly_events.lua` (rift/weekly_events, HtL weekly chest) in both lua_modules dirs before Caravan.
   Caravan loads it with pcall; an arrived, paid run then adds +1 roll ("caravan") to that week's chest. Without it, nothing changes.

## Files

| Repo file (`$CV/...`) | md5 | Live path |
|---|---|---|
| `quests/lua_modules/caravan.lua` | c920b9f5556d97669aff006ed8221c6a | `$RT/lua_modules/` **and** `$RT/quests/lua_modules/` |
| `quests/lua_modules/caravan_config.lua` | ade5c0d3257a54829b8c735a314601ac | both lua_modules dirs |
| `quests/lua_modules/caravan_ecommons.lua` | 2abab986864f74bd90738327116a4317 | both lua_modules dirs |
| `quests/lua_modules/caravan_entry.lua` | b50a30deae652c792b331b30eb165d01 | both lua_modules dirs |
| `quests/lua_modules/caravan_hub.lua` | 8cc97ad43d1c4c822ba970ea7dade3c4 | both lua_modules dirs |
| `quests/lua_modules/caravan_raiders.lua` | d8f46161c9a64170ee4b514e46fdf198 | both lua_modules dirs |
| `quests/lua_modules/caravan_run.lua` | 519089fa834eb15996310afe9378350a | both lua_modules dirs |
| `quests/ecommons/v64/Caravan_Wagon.lua` | 940984f73e8432b59ff2306255103259 | `$RT/quests/ecommons/v64/` (new folder) |
| `quests/ecommons/v64/Caravan_Wainwright.lua` | fbb894c2c34740de8fa6a97f7006cc69 | `$RT/quests/ecommons/v64/` |
| `quests/ecommons/v64/player.lua` | b779fac585982be32b94bff3f1856a76 | `$RT/quests/ecommons/v64/` |
| `herald/1210100.lua` | 0cb3f30bd1c54add393a564024064014 | `$RT/quests/thevoida/1210100.lua` (see step 3) |
| `sql/2026_12_22_01_caravan_run.sql` | 5e020d9c6f124548a3e2a92536fa903f | run once with the mysql client |
| `sql/2026_12_22_01_caravan_run_revert.sql` | 68080ee95383185022b45855ad0c17e2 | undo only |

Not installed: `content.lua` (SQL generator), `tests/`, the two .md files.

## Install

1. `mysql ... < sql/2026_12_22_01_caravan_run.sql` (one transaction: zone ecommons v64 + 9 npc_types, ends in COMMIT).
2. Copy the files in the table. Both lua_modules dirs (the server reads `$RT/lua_modules`; keep the quests copy in step).
3. `#reloadquest` (or zone restart) for The Void. No C++, no client patch, no new items/spells/races.
   The zone list is cached at boot: until the next restart a v64 instance runs with ecommons v0's zone settings
   (long name, bind flag). It still works (no spawns load either way: v64 has no spawn2 rows); full effect after the
   next reboot. Installing just before a reboot avoids the difference.

## Undo

1. No open runs: at the Herald, `caravan close <instance id>` for any open one (or wait out the 1-hour instance).
2. `mysql ... < sql/2026_12_22_01_caravan_run_revert.sql`.
3. Remove the 7 `caravan*.lua` from both lua_modules dirs and `$RT/quests/ecommons/v64/`, put the previous Herald
   script back (or delete its four `cvhub` lines; it also runs fine without the modules: they load with pcall).
4. Owed pay sits in `vf_caravan_pay_<charid>` buckets (30 days). Pay or note them before deleting `vf_caravan_*`.

To switch it off without uninstalling: `C.enabled = false` in `caravan_config.lua` (both copies) and reload.
Going public later: `C.gm_only = false`, `C.route_verified = true`.

## GM test plan

Use a status 80+ account with `#gm off` (GM mode makes raiders ignore you), level 65+.

1. **Hail** the Herald: [Caravan Run] shows for the GM. On a status-1 alt it must **not** show.
2. **Solo**: `caravan start`. Lands at the route start in East Commons; wagon spawns. Say `roll` at the wagon or wait 60 s.
   - Does the **wagon model** (stock race 621) draw on Hailstone? If not, tell ops: swap the race in config + SQL.
   - Follow it. Note the time per leg; flares appear on the named side; raiders come from there and hit the wagon.
   - Wagon health only drops from raider hits: hit it yourself, with a pet and an AE; heal it: nothing changes.
   - At a waystation hail the Wainwright; the repair finishes in 8 s; get hit mid-repair: it breaks.
   - Walk 100+ units away: "No living escort" warning; come back within 60 s.
   - Arrive: tier message, marks added (Gold 550; `/alt` currency window), back in The Void.
3. **Group with alts** (status 1 is fine; the GM leads): 3-6 members. More sides at once, Captain on the last
   ambush calls adds at each 20%. One member dies near the end: paid later on hail. One member disconnects and
   uses `caravan return` within 2 minutes.
4. **Failures**: let the wagon die (55 marks), walk away for 60 s (0), `caravan close <id>` from The Void.
5. Server log: no Lua errors from caravan_*.lua.

Report: total run time solo and grouped, whether the route has spots where the wagon sticks (note /loc), whether
raider damage feels right, and the wagon model result.
