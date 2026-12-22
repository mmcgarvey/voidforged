# Rift tiers 501-700: new champion affixes and pylons (staged 2026-12-22)

User decisions 2026-12-22 (memory `rift-501-affixes-pylons`). Built on the existing champion affix system
(`champion_affixes.lua`, 4 s pulse) and the existing pylons (`Rift_Pylon.lua`, spawned at 25/50/75%). Eric's doc
`../AFFIXES_501_PYLONS.md` was the source; its "Shifting Affixes rotation" framing is not used.

**Nothing changes below tier 501, and nothing changes in Hold the Line or raid portals.** The deep pool and pylons
only switch on in a real rift instance (it has a `gr_tier_<instance>` bucket) at tier 501 or deeper. Tiers 501-700
are GM-only until the Ryzom zones open, so GMs can test first.

## What changes, in plain English

### Champion affixes at tier 501+
A champion rolls from 12 affixes: 8 new + Molten, Storm, Vortex, Juggernaut. It still gets 6 (the tier 500 count).

| Affix | What it does | Counter |
|---|---|---|
| Rewind | Under 50% HP it casts for 3 s; if the cast finishes, its HP goes back to what it was ~8 s earlier. Twice per mob, ~32 s apart. | Stun or silence the cast. |
| Twinned | Ties itself to the nearest rift mob. If one dies and the other is still up 10 s later, the dead one comes back at 50% HP (once, gives no progress). | Kill both together. |
| Riftwake | Every ~8 s leaves a tear at its feet for 20 s that hurts players within 8 yd every 2 s (half its max hit, at most 8% of the player's HP per tick). Max 3 tears per champion. | Keep moving out of tears. |
| Stasis | Every ~20 s casts for 2.5 s; if it finishes, every player within 25 yd is stunned 4 s. | Interrupt, or step out. |
| Quickening | Every ~8 s in combat: +6% damage, +4% attack speed, up to 10 stacks. Back to normal out of combat. | Kill it fast. |
| Riftmark | Marks a player (emote + red message); 5 s later a burst hits every player within 15 yd of them (1.5x its max hit, same 15%-of-HP-per-second cap as Storm). | Marked player runs away from the group. |
| Withering | Players within 30 yd have healing on them cut by 25% while they stay near it (wears off a few seconds after leaving). | Fight it away from the healer. |
| Chronodrag | Each hit on a player adds an attack slow stack: 10/15/20/25/30% at 1-5 stacks. Falls off 12 s after the last stack. | Swap tanks, kill it fast. |

Number differences from the design, all stock-spell limits (no client patch needed):
- Withering is **25%**, not 30%: the nearest stock heal-reduction spell (Hand of Decay). **12-22: custom 30% spell 44925 staged as Sunday step `sunday/70_withering`** (spell, client patch, and it switches live rift_config from 11303 to 44925; the repo rift_config already says 44925).
- Chronodrag slows only attacks. Casting-speed slow from a debuff would need a custom spell too.
- Rewind looks back 2 pulses (~8 s). The design said 10 s; pulses are 4 s apart.

**Guardian at 501+:** still at most 3 affixes. It rolls from the same 12, minus Twinned and Riftwake. Its usual excludes still apply (Splitter, Warded, Nullifier and Reflective aren't in the pool anyway).

**Affix count cap:** `count_for_tier` now stops at 6 everywhere. It used to give 7 at tier 600 and 8 at 700. This
only matters at 600+.

### Pylons at tier 501+
Only these five spawn at 501+. Conduit, Cleansing, Shielding and Speed stay below 501. You still walk into one or hail it.

| Pylon | What it does |
|---|---|
| Stopped Time | Trash within 80 yd of the pylon is frozen (stunned) 6 s, which also breaks a Rewind or Stasis cast. When time resumes, each mob takes 20% of the damage it took while frozen once more. Not the Guardian, not a Nemesis. |
| Fixed Point | For 60 s, the first killing blow on each group member doesn't kill them. They snap back to where they stood 5 s earlier at 50% HP. Once each. |
| Gravity Well | Trash within 60 yd is pulled to the pylon and snared 50% for 15 s. While within 20 yd of the pylon it takes 15% more damage. A Nemesis gets snared and takes the bonus but isn't moved. |
| Mirror Shard | Each group member gets a copy of themselves (the stock Doppelganger) for 25 s. It attacks their target, or the nearest foe. Its HP is 50% of the player's and its hits are 25% of its target's max hit, so it matters at any tier. |
| Anchor Ward | Each group member gets a rune (Elemental Shield, absorbs up to 40,000). Every champion within 80 yd, the Guardian included, loses all its affix effects for 20 s: no pulses, no on-hit effects, no Molten ember, no twin return. |

## Hold the Line
- **Effect: none.** HtL champions and raiders call the same affix module, but the HtL arena has no `gr_tier` bucket, so they keep the classic 15-affix pool at every HtL tier, 750 included. Their own caps (3, or 4 for elites) sit below the new cap of 6. HtL has no pylons. The sim checks this.
- **Suggestions:**
  - Rifts: once 501+ has been tested, Twinned and Riftwake could join the Guardian pool if it feels too tame.
  - HtL: if deep HtL waves (501+) need a new feel later, the deep pool can be opened to HtL with one option (`classic`/`deep` per caller). Nothing is wired for that now.

## Nemesis
At tier 501+ in a rift, a Nemesis rolls from the deep pool minus Twinned (`nemesis_config.deep_exclude`). A twin
coming back would muddle the kill and the bounty. Below 501 it keeps its own 14-affix list.

Born affixes are kept if either pool has them. When it spawns, only the ones in that tier's pool are used: a Nemesis
born with Arcane at tier 400 shows up at 600 without Arcane but keeps Molten, and is topped up from the deep pool.

Count: 6 + its bonus 1 + kill extras. At 600-700 that is 1-2 fewer than it would have had without the cap.

## Files

| Staged file (`deep_501/files/...`) | Deploy to (box runtime) | Change |
|---|---|---|
| `lua_modules/champion_affixes.lua` | `lua_modules/` **and** `quests/lua_modules/` | deep pool, count cap, hooks into the new module, Anchor Ward quiet, Gravity Well bonus |
| `lua_modules/champion_affixes_deep.lua` | `lua_modules/` **and** `quests/lua_modules/` | **new**: the 8 affixes |
| `lua_modules/rift_config.lua` | `lua_modules/` **and** `quests/lua_modules/` | `champion.max_count`, `champion.deep`, `champion.deep_affixes`, `pylons_deep` (on top of the Severed Thread gate version) |
| `lua_modules/nemesis.lua` | `lua_modules/` **and** `quests/lua_modules/` | deep pool at 501+ |
| `lua_modules/nemesis_config.lua` | `lua_modules/` **and** `quests/lua_modules/` | `deep_exclude` |
| `quests/global/Rift_Pylon.lua` | `quests/global/` | five deep pylon kinds |
| `quests/global/Rift_Ember.lua` | `quests/global/` | tear mode for Riftwake |
| `quests/global/encounters/rift_fixed_point.lua` | `quests/global/encounters/` | **new**: Fixed Point death save |

`MD5SUMS` lists the staged copies. `rift_config.deep.patch` is the same config change as a diff against
`../rift_gate/rift_config.lua`.

**`champion_affixes.lua` and `champion_affixes_deep.lua` must go together.** The first loads the second; without it
every rift and HtL champion script errors.

No SQL, no new spells, no client patch. Every spell it uses is stock. Rewind and Stasis use Chronoburn 3844 and
Chrononostrum 3846 only for the cast bar.

## Install (ops session)
1. **Base check.** For every file except the two new ones, the live copy should match repo HEAD apart from line endings. Compare with `diff --strip-trailing-cr` against `git show HEAD:<path>`. For `rift_config.lua`, compare against `rift_gate/rift_config.lua` instead (the Severed Thread gate version).
   - If the gate isn't live yet, install `rift_gate` first, or apply `rift_config.deep.patch` to the live file.
   - If anything else differs, stop and send it back to the project session.
2. **Read-only DB checks** (each should return its row; the pets query 1 row):
   ```sql
   SELECT id, name FROM spells_new WHERE id IN (3844,3846,4026,11303,7190,7191,7192,2948,3840,4552,38306);
   SELECT type, npcID FROM pets WHERE type = 'SwarmPetDG3';
   ```
   If the pets row is missing, Mirror Shard tells the player "Unable to find data for pet". Everything else still works. Hold it and tell the project session.
3. **Backup:** `mkdir ~/voidforged/backups/deep501_<date>`, then copy every live file being replaced there: both lua_modules copies of champion_affixes, rift_config, nemesis and nemesis_config, plus Rift_Pylon.lua and Rift_Ember.lua.
4. **Copy** the 8 staged files to the paths in the table. Create `quests/global/encounters/` if it isn't there.
5. **Load:** rift zones load lua_modules when they boot, so new rift instances pick it up. `#reloadquest` in thevoida is enough for the hub. Rifts already open keep the old code until they close.
6. **Smoke check:** open a tier 300 rift as a GM. Champions show classic affix names and a pylon shows a classic name. Then do one HtL wave. No Lua errors in the zone log.

## Undo
Copy the backed-up files back. Delete `lua_modules/champion_affixes_deep.lua` (both copies) and
`quests/global/encounters/rift_fixed_point.lua`. New rift instances then run the old code; nothing is stored in the
DB. (A quick soft-off without undoing everything: set `champion.deep = nil` and `pylons_deep = nil` in
rift_config.lua. The count cap stays.)

## GM test (tier 501+, GM-only)
1. `#zone` into a tier 550+ rift. Champion surnames show deep names (e.g. "Rewind Riftmark Molten ... Champion"), 6 each; the Guardian has at most 3, never Twinned or Riftwake.
2. Rewind: get one under 50%. Its cast bar shows Chronoburn. Stun it once (no heal, "rewind unravels"), let the next cast finish (HP jumps back).
3. Stasis: stand in melee through the cast, then interrupt the next one. Riftmark: run away from the group after the mark.
4. Riftwake: **check the tear is visible** (Molten nimbus on the invisible ember). If it isn't, set `riftwake.nimbus` to another nimbus id, or tell the project session to give the tear a visible look.
5. Withering: a heal on a player next to it lands about 25% smaller than one away from it.
6. Chronodrag: the tank's buff window shows Tide of Sloth I → III, Vas Ren Slow, then Paralyzing Neurotoxin.
7. Twinned: kill one twin and wait 10 s; it comes back at 50%. Next time kill both within 10 s.
8. Pylons: each of the five at least once.
   - Fixed Point: die inside the 60 s and get snapped back alive, once.
   - Mirror Shard: a copy appears and fights for 25 s.
   - Anchor Ward: nearby champions stop emoting or pulsing for 20 s.
9. A Nemesis at 501+ shows only deep-pool affixes (`#nemesis` list).

Known limits:
- A hidden Fixed Point or Gravity Well pylon is removed with the rest of the trash when the Guardian spawns (`rift.clear_step`).
  - Fixed Point cover still works until it runs out, but the snap-back spot stops updating.
  - Gravity Well mobs are removed anyway.
- Tear kills do not birth a Nemesis, because only rift mobs' own kills do.

## Test
`deep_501/test/run_sim.py` (Lua 5.1 via lupa) mocks the zone and checks 43 things: pools, caps, HtL and tier 500
unchanged, each affix, each pylon and the Nemesis pool. All pass. `luacheck.py` (the server's lua51.dll) compiles all
8 files. The existing Nemesis sim gives the same results before and after this change.
