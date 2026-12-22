# Paradox Hunt + Salvage Run: install for a GM-only test

Staged 2026-12-22, **not installed**. For the ops session only (it alone changes the live box), and only after the
user says yes there. Each event installs on its own: do section A, B or both. Both need the shared module and the
Herald hunk (section 0); installing them twice is harmless (same file, same md5).

Repo root for the paths below: `utils/scripts/rift/`. Box runtime: `~/voidforged/runtime/`. The server reads
`runtime/lua_modules`; `runtime/quests/lua_modules` is the second copy the Sunday look-guard keeps in sync: put every
lua_modules file in **both**.

## What each one changes, in plain English

- **Paradox Hunt** adds 12 NPC types, 56 items, 10 spells, 9 title sets and a "version 64" private copy of six outdoor
  zones (Dreadlands, Swamp of No Hope, Burning Woods, Eastern Wastes, Firiona Vie, The Overthere). The copies have no
  normal spawns; the event spawns everything itself. The public zones are not touched.
- **Salvage Run** adds 10 NPC types, 3 items, 2 spells, 4 title sets and a "version 65" private copy of South Qeynos
  and West Freeport, again with no normal spawns. The public cities are not touched.
- **Both** add a [Paradox Hunt] / [Salvage Run] link to the Herald of Events' hail menu, shown only to status 80+
  while `gm_only = true` in each config. Players see no change. Rewards are Chronal Marks (currency 4).

## Hold the Line effect

Both events pay **Chronal Marks**, read from `laststand_config.reward.currency_id` (checked 12-22: still 4, "Chronal
Marks"). If HtL's currency ever changes, these follow it automatically. Neither touches Anguish v60, the Warden, its
shop, its titles (300200-300205) or its waves.

Pay follows the 12-22 event rule: about 40 marks a minute at full success (Siege's rate), sized by an assumed run
length that the GM test should check. Both scale every design value by one factor, so the design's ratios stay.

- **Paradox Hunt** (x125; assumes a full hunt, slain + all 3 breaks, takes ~25 minutes): 625 for the beast, +125 per
  break, +250 for the day's beast: 1000 for a full hunt (1250 on the day's beast). Sink: Chronal Snare, 125 marks.
  Retune: scale `marks_complete` / `marks_per_break` / `marks_beast_of_day` / `snare_cost_marks` by (real minutes / 25).
- **Salvage Run** (x55; assumes a good run banks ~500 salvage at the minute-22 portal, x1.3): about 890 marks, +110
  on the day's first extraction; up to ~1900 with 3 Tethers at minute 28. Sink: Tethers, 110 marks each.
  Retune: `marks_per_salvage = 880 / (real haul at minute 22 x 1.3)`.
- An HtL wave pays 1 + tier/10 marks (26 at tier 250), so both events now pay far more per minute than HtL waves do,
  same as the other events under the rule. Warden prices are unchanged; if events become the main mark source, that
  is an economy call for the user (prices or a weekly cap), not something these files change.
- HtL weekly chest: `hunt_guide.lua` and `salvage.lua` call `vf_weekly_events.mark_finish` (+1 chest roll per
  different Herald event finished that week). Paradox marks on a paid finish (slain or sent home); Salvage marks on an
  extraction carrying salvage. Wipes, timeouts, empty extractions and GM test runs never mark. The helper is optional
  (loaded with pcall): without `weekly_events/lua_modules/vf_weekly_events.lua` installed both events run unchanged, so
  each stays installable on its own; with it, install the helper first (same Sunday 12-27 step).

## 0. Shared pieces (with either event)

| File (repo) | Goes to (box) | md5 |
| --- | --- | --- |
| `contracts/quests/lua_modules/vf_contract.lua` | `runtime/lua_modules/` and `runtime/quests/lua_modules/` | 2c2992679b4efb49b3ab7a4eebb6c6e8 |
| `contracts/herald/1210100.lua` (reference copy) | merge into `runtime/quests/thevoida/1210100.lua` | 754191dd4b0931518c453546469c88fa |

Also needed and already live: `json.lua`, `items.lua`, `string_ext.lua`, `laststand_config.lua` in lua_modules.

**Herald merge (do not copy the file over the live one).** The reference copy is the Duel of Echoes herald
(`duel_echoes/herald/1210100.lua`) plus our hunk; Caravan Run, Heist and others are adding their own hunks to the same
script in parallel. Diff the live `1210100.lua` against `duel_echoes/herald/1210100.lua`, then apply the five hunks in
`contracts/herald/herald_contracts.diff` (all additive):
1. `pcall(require, "paradoxhunt")` and `pcall(require, "salvage")` after the duel block;
2. in `event_say`, `phhub.host(e)` / `srhub.host(e)` right after Duel and **before Seb** (Seb matches "return" and
   "begin" anywhere in a line, and "hunt return" / "salvage return" are ours);
3. on hail, `phhub.claim(client)` (pays hunt rewards owed to someone who was away);
4. the two `menu_link` lines;
5. a new `event_trade` (hunt part deposits; anything else is returned). If another event's hunk also adds
   `event_trade`, keep one function and call each event's trade first, then return the items.
Each `pcall` fails quietly when its module is absent, so the merged Herald can go in once for every event.

## A. Paradox Hunt

| File (repo `paradox_hunt/`) | Goes to (box) | md5 |
| --- | --- | --- |
| `quests/lua_modules/paradoxhunt.lua` | `runtime/lua_modules/` + `runtime/quests/lua_modules/` | 5bc3080f9df2d4da2c227550fce46b60 |
| `quests/lua_modules/paradoxhunt_config.lua` | same two | bdd4a361874c066dec295f0849fbe56c |
| `quests/lua_modules/paradoxhunt_maps.lua` | same two | b7d6cd503d0b3d5295f0145fff6644f1 |
| `quests/lua_modules/hunt_guide.lua` | same two | f58d6ca8059be85fe465e090387b38f3 |
| `quests/<zone>/v64/player.lua` | `runtime/quests/<zone>/v64/` for dreadlands, swampofnohope, burningwood, eastwastes, firiona, overthere | 080dd94b873c13fbcf5554bc31f3f741 |
| `quests/<zone>/v64/Hunt_Warden.lua` | same six | f1888eca7dbbf5735551933df88ae6c3 |
| `quests/<zone>/v64/Chronal_Trace.lua` | same six | e42a6c75fff82731b180559aec14d340 |
| `quests/<zone>/v64/Paradox_Beast.lua` | same six | 21d57bb51900d9d1f61e97b85d1e3bb8 |
| `quests/<zone>/v64/Beast_Part.lua` | same six | 21d57bb51900d9d1f61e97b85d1e3bb8 |
| `sql/2026_12_22_01_paradox_hunt_rehearsal.sql` | rehearsal, ends ROLLBACK | a4f86ad92e9f785ebf4438ef4a192ad6 |
| `sql/2026_12_22_01_paradox_hunt.sql` | install, ends COMMIT | 5e8ab900cb916e782a5e0209c0507d04 |
| `sql/2026_12_22_01_paradox_hunt_undo.sql` | revert | cb99d51978e58700daf86d75934e842b |

The six zone folders hold identical files. The versioned `player.lua` replaces the zone's own player script only inside
version 64 (swampofnohope/burningwood/overthere have small epic-quest helpers that then don't run in hunts: wanted).

## B. Salvage Run

| File (repo `salvage_run/`) | Goes to (box) | md5 |
| --- | --- | --- |
| `quests/lua_modules/salvage.lua` | `runtime/lua_modules/` + `runtime/quests/lua_modules/` | 997139f23a4d916e5e1edf6e0129b065 |
| `quests/lua_modules/salvage_config.lua` | same two | 6477884a36d4e6e006137460973c33a1 |
| `quests/lua_modules/salvage_maps.lua` | same two | 1a7957b9323ca1e74d0e1872a8f42536 |
| `quests/<city>/v65/player.lua` | `runtime/quests/<city>/v65/` for qeynos and freportw | 11293104d3a121e9a0f143a37c4b46d2 |
| `quests/<city>/v65/Salvage_Warden.lua` | same two | 0ddd1c2bea3d95f78114fdf439dd4cec |
| `quests/<city>/v65/Scrap_Pile.lua`, `Salvage_Cache.lua`, `Relic_Cache.lua` | same two | 31d2abbcb907574cdc516808010f6ebd (all three) |
| `quests/<city>/v65/Unmade_Guard.lua`, `Unmade_Citizen.lua`, `Unmade_Captain.lua`, `Unmaker.lua`, `Archivist_of_Endings.lua` | same two | 3e06f46a0d3f554e07c84a4bdef0d022 (all five) |
| `sql/2026_12_22_02_salvage_run_rehearsal.sql` | rehearsal, ends ROLLBACK | bb002579bc1a22a754734f82958d51b1 |
| `sql/2026_12_22_02_salvage_run.sql` | install, ends COMMIT | ce8a6b45c9e3c33ab78baa210782cce8 |
| `sql/2026_12_22_02_salvage_run_undo.sql` | revert | 0607a33040c40bec36a0a54f0dc07a0b |

## Steps (per event)

1. **Read-only check** that the blocks are still free (the install's guard re-checks and stops on any clash):
   ```sql
   SELECT 'npc',COUNT(*) FROM npc_types WHERE id BETWEEN 1210800 AND 1210819 OR id BETWEEN 1210900 AND 1210919
   UNION ALL SELECT 'items',COUNT(*) FROM items WHERE id BETWEEN 985000 AND 985102
   UNION ALL SELECT 'spells',COUNT(*) FROM spells_new WHERE id BETWEEN 44980 AND 44991
   UNION ALL SELECT 'titles',COUNT(*) FROM titles WHERE title_set BETWEEN 300700 AND 300713
   UNION ALL SELECT 'zones',COUNT(*) FROM zone WHERE (version=64 AND short_name IN ('dreadlands','swampofnohope','burningwood','eastwastes','firiona','overthere'))
                                            OR (version=65 AND short_name IN ('qeynos','freportw'))
   UNION ALL SELECT 'spawns',COUNT(*) FROM spawn2 WHERE (version IN (-1,64) AND zone IN ('dreadlands','swampofnohope','burningwood','eastwastes','firiona','overthere'))
                                            OR (version IN (-1,65) AND zone IN ('qeynos','freportw'));
   ```
   All six counts should be 0. Also `ls` the four lua_modules names on the box (`paradoxhunt*`, `hunt_guide`,
   `salvage*`, `vf_contract`): none should exist yet.
2. Back up `npc_types`, `items`, `spells_new`, `titles` and `zone` (usual dated dump).
3. Apply the **rehearsal** file with the mysql client in stop-on-error mode (no `--force`). Any error = stop and report.
4. Apply the **install** file the same way.
5. Spell text check (the 12-20 boot crash): expect 0.
   `SELECT COUNT(*) FROM spells_new WHERE id BETWEEN 44980 AND 44991 AND (player_1 IS NULL OR teleport_zone IS NULL OR you_cast IS NULL OR other_casts IS NULL OR cast_on_you IS NULL OR cast_on_other IS NULL OR spell_fades IS NULL);`
6. Copy the Lua files (tables above), check the md5s on the box, merge the Herald hunk (section 0).
7. **Restart needed:** items, spells and titles load into shared memory at boot, so the new rows only exist after the
   next restart (the Sunday 06:00 reboot is fine). Lua alone would work after `#reloadquest`, but the Snare, Tether,
   parts and armor need the items. After the reboot: server Up (not Restarting) and shared_memory passed
   "Loading spells".
8. **Client spells:** 44980-44991 are not in the players' `spells_us.txt` yet. The illusions still change looks (the
   server sends the illusion), but buff and cast names show blank or odd until a client patch exports them. Fine for
   the GM test; add them to the next Sunday client patch before opening to players.

## GM test plan

A GM may start a test run alone (`hunt test velkaroth`, `salvage test qeynos`: no rewards). For a paying run use the
user's own alts (status 1) in the GM's group; Paradox needs 3 players, Salvage 1.

- Herald: hail as GM shows both links; hail as a status-0 alt shows neither. `hunt return` / `salvage return` answer
  "No active contract." (not Seb's "no siege going").
- Paradox, each of the six beasts at least once: markers visible and hailable, compass word sensible, beast and
  parts appear with the right model (no Dougs), parts stay beside it, both escapes, charge / cone / burrow / ice /
  pack / perch moves, Snare below 15%, three wipes, death = no corpse and no XP loss, the claim for an alt who zoned
  out, hand-in of parts and `hunt craft`, illusion click, titles.
- Salvage, both cities: start point and portal spots are on open street (not in walls or water), collapse sweep moves
  you to safety, Heavy Pockets over 400, extraction pay and the daily +2, Tether purchase and stake, Archivist chase,
  timeout at 30 minutes, death = no corpse and no XP loss.
- Watch the zone log for Lua errors throughout. Anything odd: leave `gm_only` on and report it to the project session.

## Undo

Let runs end (or wait for the 5-minute grace after their limit), apply the `_undo.sql` file, delete the Lua files
listed above from both lua_modules dirs and the zone `v64`/`v65` folders, remove the Herald hunk (or leave it: with the
modules gone it does nothing), restart. Character buckets (`ph_*`, `sr_*`, `vf_contract_*`, `vf_title_*`) stay unless
the event is removed for good.

## Known limits (check in game, not fixable offline)

- Markers, caches and piles are small gnome stand-ins; the portal is race 240. Real props would need client models. User 12-22: fine for now, revisit once it is working.
- Hunter armor is cosmetic (user 12-22): no AC, stats or resists. Looks per beast from the user's picks (plate or chain + a tint, in content.lua `looks`). The server has no bots or mercenaries, so the
  "players only" group check (refuses non-client members) should never trigger.
- Beast illusions only draw in zones that load that model (e.g. Mammoth in Eastern Wastes); elsewhere they show as a
  Doug. The cone direction and the ice-wall side use EQ headings and should be eyeballed.
- Global hooks run in the instances as anywhere: Slayer credit on kills, the 1/1,000,000 Box of Abu Kar roll. Event
  NPCs give no XP (exp_mod 0), no loot (loottable 0) and no faction.
- The expansion gate in global_player (`is_eligible_for_zone`) applies: a character without the Kunark/Velious flag for
  a hunt zone is moved to the Bazaar on entry. Level 65 characters normally have it; watch for it in the test.
- Hunt rewards are paid to the whole roster that started the hunt, including someone who never entered.
