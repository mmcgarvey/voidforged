# Weekly event finishes -> Hold the Line chest bonus (2026-12-22)

User decisions 12-22:
- **+1 prize roll** on the Hold the Line weekly chest for each different event a character **finishes** that week. A
  finish is a successful run, not just entering. Each event counts once per character per week.
- **Events alone earn a chest**: no Hold the Line run that week but at least one event finish = a chest holding just the
  event rolls (no marks). A run plus events = the normal chest plus the event rolls.
- **Which events count**: every event hosted by the Herald of Events (The Void, npc 1210100) or the Herald of Leisure
  (Bazaar, npc 1210303), now and in future.

Weeks are Hold the Line's: Sunday 12:00 UTC to Sunday 12:00 UTC. The Warden's "chest" claims last week's.

## What counts as "finished"

| Event | Host | Key | Finish | Hook |
|---|---|---|---|---|
| Siege of Sebilis | Events | seb | inside the siege when Trakanon dies in time | seb_core.lua finish(won) |
| Exodus | Events | exodus | successful escape and still on the roster (in the castle, out the Way Out, or linkdead in the grace); runs with pay off (GM test) don't count | exodus_core.lua end_run |
| Duel of Echoes | Events | duel | a ranked run (not void) with at least `RULES.duel_min_wins` rounds won (5 for now: the first streak bonus; the user is deciding) | echo_records.lua D.claim |
| Timestream Angling | Leisure | angling | aboard until the voyage ends (p.finished) | angling_store.lua S.pay |
| Caravan Run (GM-only) | Events | caravan | the wagon arrived (any tier) and the member is eligible for pay; a destroyed wagon doesn't count | caravan_run.lua settle (caravan session) |
| Heist (GM-only) | Events | heist | the run pays marks (loot in hand at the exit or at the time limit) | heist_rewards.lua R.finish (heist session) |
| Hollow Library (GM-only) | Leisure | library | a completed run that isn't failed, preview or practice | rules.lua R.credit (hollow-library session) |
| Paradox Hunt (GM-only) | Events | paradox | the beast is slain or sent home | hunt_guide.lua G.claim (paradox-salvage session) |
| Salvage Run (GM-only) | Events | salvage | extracting while carrying salvage, outside test runs | salvage.lua bank (paradox-salvage session) |

Not counted: Pit Fights (not hosted by either Herald), Hold the Line itself, rifts and raids.

## Adding a future event

```lua
local wk_ok, wkev = pcall(require, "vf_weekly_events")
if not wk_ok then wkev = nil end
...
if wkev then wkev.mark_finish(client_or_char_id, "my_event") end   -- at the success point only
```
Add the player-facing name to `W.NAMES` in `lua_modules/vf_weekly_events.lua` (an unknown key shows as itself) and a
row to `../CUSTOM_REGISTRY.md`.

## Files

- `lua_modules/vf_weekly_events.lua` (new): bucket `vfev_<week>_<char id>` = sorted key list, 21 days. Never raises.
- `../hold_the_line/lua_modules/laststand_core.lua`: chest_for / chest_rolls / claim_chest / event_finishes.
- `../hold_the_line/lua_modules/laststand_config.lua`: `chest.event_rolls` = **0: queued switched OFF** (user 12-22, Sunday step
  72_weekly_events). While off, finishes are still recorded silently, but there are no chest rolls, no events-only chest, and no
  messages. To switch it on: `event_rolls = 1` in live `lua_modules/laststand_config.lua`, then #reloadquest. Finishes recorded
  while it was off then count from the next chest claim on (last week's silent finishes included).
- `../hold_the_line/quests/thevoida/1210000.lua`: the Warden's chest lines; "chest" also lists this week's finishes so far.
- Hooks: `../seb_siege/lua_modules/seb_core.lua`, `../exodus/lua_modules/exodus_core.lua`,
  `../duel_echoes/quests/lua_modules/echo_records.lua`, `../angling/quests/lua_modules/angling_store.lua`.
- `tests/run.lua`: `luajit weekly_events/tests/run.lua` from `utils/scripts/rift` (41 checks).

## Hold the Line effect

Wave pay, records and titles are unchanged. The weekly chest gets up to +9 rolls (one per event) and event-only players
get a chest. Suggestions: watch how fast the rare tokens (Lockout Reset, Reroll, Skip) come in. If it's too fast, give
event rolls their own pool of consumables, or cap the event rolls per week. Rifts: no change.
