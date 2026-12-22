# Caravan Run (group escort event)

Tabled event idea #8 ("escort a damageable wagon through ambush waves; wagon health left = reward"), ported from an
outside staging package on 2026-12-22 and staged **GM-only**. Install steps, md5s and live paths: [INSTALL.md](INSTALL.md).

## What players do

- At the **Herald of Events** (The Void, npc 1210100; no NPC of its own) hail and pick **[Caravan Run]**, or say
  `caravan`. That shows the rules and pays any marks owed from an earlier run. `caravan start` (group leader or solo)
  takes the group to a private **East Commonlands, version 64** instance. Everyone in the group must be in The Void,
  online, alive and level 65+; members within 150 units of the leader go. No raids, no bots or mercs in the group.
- 60 seconds to buff (the leader can target the wagon and say `roll` to go early). Then the wagon walks a fixed
  101-point route (about 10 minutes of walking) in four legs. Each leg has three ambushes: a flare and a warning
  ("LEFT - sapper, raider") 10 s ahead, then raiders from that side. Raider types: Raider, Sapper (runs at the wagon
  and blows up for 6% of its health), Brute, Archer (shoots the wagon, firebombs players near it), Cutpurse (goes for
  the lowest-health player). The 12th ambush brings a **Raid Captain** who calls two raiders at every 20% lost.
- Between legs the wagon stops 20 s at a waystation. Hail the **Wainwright** to start an 8-second repair (+10% wagon
  health; a raider hit or stepping away breaks it). One repair per stop.
- The wagon only moves with a living escort within 100 units. With no escort for 60 s, or after 30 minutes, the run
  fails with no pay. Only raider hits count against the wagon; players, pets and spells cannot hurt or heal it.
- Pay is **Chronal Marks** (Hold the Line's currency, alt currency 4) by wagon health at arrival:

| Health on arrival | Tier | Marks |
|---|---|---|
| 90%+ | Gold | 550 |
| 65-89% | Silver | 365 |
| 35-64% | Bronze | 220 |
| above 0 | Battered | 110 |
| wagon destroyed | Failed | 55 |
| abandoned / timed out | Failed | 0 |

  To be paid you must be within 150 units of the wagon at the end and have been near it for 9 of 12 ambushes.
  Unpaid marks (dead at the end) wait 30 days: say `caravan` or hail the Herald. No lockout, no weekly cap.
  Rate (user 2026-12-22): match Siege of Sebilis, 1200 marks per 30 minutes (40 a minute). A full-health run is
  about 14 minutes, so Gold is ~550; the other tiers keep the package's original ratios (30/20/12/6/3).
- Group size scales the wagon's health, raiders per side and how many sides attack at once (tables in
  `quests/lua_modules/caravan_config.lua`).

## GM test mode (as staged)

`caravan_config.lua`: `enabled = true`, `gm_only = true`, `gm_min_status = 80`, `route_verified = false`.
Only status 80+ accounts see the menu link or can `caravan start`; the GM's group may be any status (so status-1
alts can fill a test group). Paying marks owed and `caravan return` work for anyone. GM command at the Herald:
`caravan close <instance id>` ends a stuck run with no pay (frees tickets, instance shuts in 30 s).
Going public later: `gm_only = false` and `route_verified = true`, a Lua reload, nothing else.

## Hold the Line effect

No rift or Hold the Line code is touched: no rift_config/rift_core, scaling, affix, champion or Guardian change, and
none of the rift Lua modules are required. The only link is the currency: Caravan Run pays **Chronal Marks**
(alt currency 4), the same marks Hold the Line pays and the Warden sells for, as Exodus and Duel of Echoes already do.
Size of it: Caravan pays at the Siege of Sebilis rate (about 40 marks a minute, Gold ~550 per ~14-minute run), so it
is a real marks source next to Hold the Line (51 marks per wave at tier 500, 26 at tier 250) and makes Warden items
come sooner for anyone who runs it.
- Suggestion for Caravan: keep the Siege rate; time the GM runs and, if a full-health run is well off 14 minutes,
  rescale Gold to 40 marks per real minute. If players farm it in a loop, add a lockout rather than cutting marks.
- Suggestion for Hold the Line: nothing in its code changes. Its Warden prices were set as "about 100 tier-500 HtL
  runs per item"; with Siege and Caravan both paying ~40 a minute, check that HtL's own marks per minute at high
  tiers is not well below that, or HtL stops being the best way to earn its own currency.

## What changed from the outside package

- **Hub**: new `caravan_hub.lua` hooks into the Herald of Events like `duel_hub`/`exodus_hub` (menu link, claim on
  hail, `caravan ...` lines). The package's own hail line and the example host script were dropped. Caravan lines
  are taken before Seb's handler, which matches "return" anywhere in a line.
- **IDs**: npc 1210700-1210708 (was unset), ecommons **version 64** (was 62, which the registry gives to Exodus).
- **SQL bug fixed**: npc_types has no `hp_regen` column (it is `hp_regen_rate`); the install would have failed.
- **SQL**: the guard now also refuses if any npc id is taken; zone id taken as MAX+1 like Exodus; no route grid
  (it was only for looking at; the wagon walks from the Lua route); install ends in COMMIT, `--rehearse` in ROLLBACK;
  revert SQL added.
- **GM gate**: `gm_only`/`gm_min_status` added; `route_verified` now only gates the public.
- **GM close** command added. Tests extended (GM gate, Herald hook, SQL contents, generated file not stale); the
  test stub's zone version was wrong (62) and is now 64. Test default module path points at the repo's json.lua.
- Not ported: `tests/route.py` (rebuilds the route from a nav mesh; needs the author's survey script, not needed in game).

## Not proven offline (watch in the GM test)

Pathing and timing on the real map, ground height at flares/spawns, whether the stock **Wagon model (race 621)**
draws on the Hailstone client, raider damage and health tuning, the damage-cancel on the wagon (returns -1 from
`event_damage_taken`; confirmed in attack.cpp that this zeroes the hit), raiders attacking an NPC target, dead
players and corpse tracking, rejoin after a disconnect, and the run continuing if the zone crashes (it does not
rebuild: use `caravan close`). Raiders are normal NPCs to `global_npc.pl`, so they give Slayer credit and roll the
tiny Box of Abu Kar chance; they drop no loot and give no XP (exp_mod 0).

## Tests

From this folder: `luajit tests/run.lua` (optional first argument: a lua_modules path holding json.lua; default the
repo's `Release-NMS-Quests/lua_modules`). After any config change to ids or stats, regenerate the SQL:
`luajit content.lua > sql/2026_12_22_01_caravan_run.sql` (the tests fail if it is stale).
