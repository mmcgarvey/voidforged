# Hold the Line: raid waves that scale with party size

Suggestion with working code, 2026-12-22. Built on repo `5eddaaba`. Lua only: no SQL, C++ or client patch.
Two files change: `laststand_config.lua` (+13 lines) and `laststand_core.lua` (+35, -6).

**Tested offline only.** It has not been run on a server or with a real raid.

## The problem

`wave_size()` looks only at the bracket (solo, group, raid). The player count is saved in `ls_run_<inst>` and loaded
into `S.players`, but nothing uses it.

- **Difficulty jumps at 7 players.** Wave 1 goes from 10 mobs to 24, so one extra player (+17%) means 140% more mobs.
- **Then it never rises again.** 7, 12 and 40 players get the same waves, so more people always makes it easier.
- **The champion has the same HP** for 2 players and for 40.

| Wave 1 today | 6 players | 7 | 9 | 12 | 24 |
|---|---|---|---|---|---|
| Mobs | 10 | 24 | 24 | 24 | 24 |
| Mobs per player | 1.7 | 3.4 | 2.7 | 2.0 | 1.0 |

## What the change does

A raid wave is worth the group wave plus a share for each player past 6:

    worth = group wave size x (1 + (players - 6) / 6 x per_player_pct / 100)

1. **Mobs first.** That worth arrives as mobs, up to today's raid wave size.
2. **Then HP.** Anything past that limit becomes mob HP, so no wave has more mobs than it has today.
3. **The champion's HP** grows with party size: x1.17 at 7 players, x2 at 12, x3 at 18.

HP from party size stops at x4 (`max_hp_mult`): trash gets there at about 32-49 players depending on the wave, the
champion at 24.

**Mobs and mob HP by raid size**

| Players | Wave 1 | Wave 15 | Wave 45 | Wave 78 | Champion HP |
|---|---|---|---|---|---|
| 7+ today | 24 | 29 | 39 | 50 | x1 |
| 7 | 12 | 18 | 30 | 30 | x1.17 |
| 9 | 16 | 24 | 39, HP x1.03 | 40 | x1.5 |
| 12 | 22 | 29, HP x1.14 | 39, HP x1.41 | 50, HP x1.10 | x2 |
| 18 | 24, HP x1.42 | 29, HP x1.76 | 39, HP x2.18 | 50, HP x1.70 | x3 |
| 24 | 24, HP x1.92 | 29, HP x2.38 | 39, HP x2.95 | 50, HP x2.30 | x4 |

Small raids get easier than today. From roughly 10-13 players up, depending on the wave, raids get **harder** than
today, and the champion is tougher for every raid size.

**What stays the same:** solo and group stands, mob damage, affixes, tiers, enrage timers, marks per player, titles and
the weekly chest. The player count is locked at the start, as the bracket is now, so deaths don't shrink the waves.

## Settings (`laststand_config.lua`, `raid_scaling`)

| Setting | Default | What it does |
|---|---|---|
| `enabled` | `true` | `false` brings back today's flat raid waves |
| `base_players` | 6 | The party size the group wave is made for |
| `per_player_pct` | 120 | What each extra player adds, as % of a full-group player's share. 100 is exactly even |
| `champion_pct` | 100 | The same for champion HP. 0 keeps today's flat champion |
| `max_hp_mult` | 4.0 | The most party size can multiply HP by |

120 is a judgment call: raids also gain from shared buffs, heals and AoE. If big raids feel too hard, try 100 first.

## Install

Sunday step 72 changes the same two files. Either order works, and both were tried: the results are identical.

- **After step 72 has run:** copy both files from `hold_the_line/lua_modules/` to `runtime/lua_modules/`.
- **Before step 72:** patch the live files; don't copy ours over them, because ours already contain step 72's chest code
  (switched off). Step 72 will then see changed files and use its own hook patches, which apply cleanly.

      cd ~/voidforged/runtime/lua_modules
      patch -p7 --dry-run < /path/to/htl_raid_scaling.patch    # then again without --dry-run

- **Repo:** `git apply htl_raid_scaling.patch` from the root.

Then `#reload quest`. Pick a time with no raid stand running: a stand in progress would restart its current wave and
use the new scaling from there. Back up both files first. To undo, restore them, or set `enabled = false`.

| File | md5 before (repo `5eddaaba`, = step 72's "after") | md5 in this package |
|---|---|---|
| `laststand_core.lua` | 68172327a0f07f61cc387718bd610e80 | 0d4ef1fbf9fd324156484b251500cdb3 |
| `laststand_config.lua` | d4fcf8eeb96c72ec516582d65fe46255 | f0038bd33479d90f5b071c881eaf3ebe |

## Tests

`python test/run_sim.py <path to utils/scripts/rift>` (needs `pip install lupa`; takes a few seconds). Point it at a tree
without this change. It runs the real HtL, rift and affix Lua on a mock zone, with old and new files side by side:
471,233 checks, 0 failed.

- Solo and group stands match the old files mob for mob over 60 waves (1, 2, 5 and 6 players).
- With the switch off, or the table missing, raids match the old raids (7, 12 and 40 players).
- Every raid size from 7 to 72, waves 1-80: right mob count and HP, never more mobs than today, damage unchanged, and
  never easier than with one player fewer.
- Raiders called by a champion get the wave's HP. Deaths and a zone restart keep the same scaling. Marks don't change.

Four deliberately broken copies of the code were also run, and the test caught all four.

**Worth checking live:** kill times against the 90 s enrage (180 s on champion waves) at 12 and 24 players. One GM can
preview any size: after `begin`, the bucket `ls_run_<instance id>` is `bracket|players|start tier`. Set it to, for
example, `raid|12|250` and `#reload quest`; the waves then come as they would for 12 players.

## Your call

- **Existing raid records** were set on the flat waves. Bigger raids will find them harder to beat, and small raids
  easier. You may want to clear `ls_best_raid` when this goes in.
- **One raid leaderboard** covers 7 to 72 players. This makes it fairer, but showing the player count next to the record
  would help too. Not included here.

Suggested patch note: *Hold the Line: raid waves now scale with the size of your raid. Small raids face fewer mobs;
large raids and all raid champions are tougher. Solo and group stands are unchanged.*
