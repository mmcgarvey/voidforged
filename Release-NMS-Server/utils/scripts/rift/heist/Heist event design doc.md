# Heist event: design doc

Dec 13, 2026 · @Eric

## Overview and goals

Heist is an instanced stealth run for 1 to 6 players: slip past guards, crack a vault, get out, and get paid by how unseen you stayed. Getting spotted is not a fail. It trips an alarm and a timed fight, then the run goes on with less loot on the table.

Everything below that touches code is a **proposal**. The server repo has not been read for this doc, so API names and hooks are listed in the build-time checklist to confirm when coding starts.

**Goals**

- Give rogues, bards and enchanters a job nobody else does as well: invisibility, sneak, hide, mez, lull and memory wipes all matter.
- Keep every group able to finish. A group with no stealth classes uses cover spots and invis potions, and fights through an alarm when it gets caught.
- Make detection readable and fair: guards build suspicion over a second or two, with warning emotes, instead of an instant game over.
- Reuse Hold the Line plumbing where it fits: entry NPC, instance creation, party pull-in, data buckets and Hold the Line mark rewards.
- Make every number tunable from one config module.

**Run at a glance**

1. Talk to the entry NPC in The Void, the group is pulled into a fresh instance.
2. Sneak through four security rings toward the vault.
3. Crack three tumblers on the vault door while patrols pass by.
4. Grab the loot and get back out through the exit, with extra night-shift patrols switched on.
5. At the exit, the run tallies a stealth score and pays out by tier.

## Entry and instance

A new NPC, working name **the Fence**, stands in The Void (thevoida) near the Warden of the Line and opens the run. Several events will probably share one event NPC, so Heist is planned as an option on that NPC. These are proposals that follow the Hold the Line pattern.

| Rule | Proposal |
| --- | --- |
| Minimum level | 65, matching The Void's own requirement |
| Group size | 1 to 6; solo and boxed groups allowed |
| Who goes in | The leader says `heist`; every group member within `party_range` (150) is pulled in, same as Hold the Line |
| Instance | Two vault maps, Highkeep and Castle Mistmoore, each its own instance version (Hold the Line used 60); each run picks one at random |
| Run timer | 45 minutes from entry; at zero the run ends and pays at the tier reached so far, only if the vault was looted |
| Lockout | None: run it as often as you like, with no weekly cap |
| Late joiners | Blocked once the first guard tick runs, so nobody can swap in fresh players mid-run |
| Go loud | Not offered; every run starts as a stealth run |

Both maps get the full four-ring layout below. Highkeep is a guarded keep with a casino and lord's quarters; Castle Mistmoore is a manor with long halls. A random map per run keeps groups from memorizing one route.

## Vault layout

The route runs through four security rings, each harder than the last, with side rooms that pay extra for a riskier detour. Doors between rings block line of sight, so a guard never sees across rings.

*Diagram: Four rings of rising security stand between the door and the vault (Heist route · 4 security rings, 2 side detours, 1 exit)*

**Cracking the vault.** The door has three tumblers. A player targets the door and starts a 20-second channel on one tumbler. Moving, casting or taking damage stops it and resets that tumbler. Rogues crack faster: Pick Lock skill cuts the time, down to half at max skill. One player per tumbler at a time. A watcher walks past the door every 45 seconds, so the group times each tumbler around it, mezzes it, or fights.

**Captain's keyring.** A keyring on the captain's desk removes one tumbler. Grabbing it means a detour through Ring 2's busiest crossing.

**Getting out.** After the vault, the group leaves by a service exit rather than the way it came. Night-shift patrols switch on along that path, and the stealth score keeps counting until the tally at the exit door.

## Guards and patrol paths

Four guard types share one detection system; each type changes what counters it. Guards never use normal aggro. The heist controller decides when someone is caught, so pulling, training and agro radius play no part.

| Guard | Moves | Detects by | Sees invis | Counters |
| --- | --- | --- | --- | --- |
| Patroller | Walks a looping grid path, pauses at waypoints | Sight cone | No | Invis, hide, cover, mez, lull, sap, noisemaker |
| Sentry | Stands still, turns between set headings on a timer | Sight cone | No | Timing its turns, invis, hide, mez, lull |
| Watcher | Short patrol or static | Narrow, short sight cone | Yes | Hide, mez, lull, illusion disguise; magic invis fails |
| Hound | Wanders a small leash area | Hearing radius, no sight | n/a | Sneak, mez, staying out of its radius |

**Patrol paths.** Patrollers use the zone's grid system (one grid per guard, with pause times at waypoints). Paths are drawn so two routes cross at each ring's chokepoint, which forces a timed gap rather than a straight walk.

**Night shift.** Some patrols stay switched off until the vault opens. During the exit, `exfil_extra_patrols` turns them on so the way out is not a free replay of the way in.

**Guard captain.** Inactive while things are quiet. The captain only spawns during an alarm (see the alarm section). Killing the captain ends an alarm early.

**Guard stats.** Guards have high HP and hit hard on purpose, so a straight fight is a choice with a cost, not the easy route.

## Detection: line of sight and what "seen" means

A player is **seen** when any guard's suspicion toward them reaches 100. Suspicion fills while the guard can see or hear you and drains when it can't, so a brief glimpse is survivable and a long stare is not.

**How a check runs (proposal).** One hidden controller NPC in the instance runs a timer every 500 ms. For each awake guard and each player in the instance:

1. Skip the player if they are farther than the guard's sight range (patroller 60, sentry 70, watcher 35).
2. Work out the angle between the guard's heading and the player. Skip if it falls outside the guard's cone (patroller and sentry 110 degrees wide, watcher 70).
3. Run the server's line-of-sight check from guard to player. Walls, doors and pillars block sight.
4. Apply concealment (next section). A concealed player is skipped or fills slower.
5. Add suspicion: 35 per tick inside `near_range` (20), 15 per tick beyond it. Heightened alert after an alarm multiplies both by 1.25.
6. Anyone who walks into a guard (inside `bump_range`, 6) fills to 100 at once, whatever their concealment.

When the guard loses you, suspicion drains 10 per tick.

**Hounds** skip steps 2 and 3. Any player inside the hound's hearing radius (25) who is not sneaking adds 30 per tick.

**Warnings.** At 50 the guard emotes and turns toward you ("A vault guard squints into the shadows."). At 75 it walks toward your last spot. At 100 it shouts, and the alarm starts.

**Glimpses.** The first time any one guard's suspicion toward a player passes 50, the run logs a glimpse. Glimpses cost stealth score even if the guard calms down.

**Who counts as a player.** Only players are checked. Guards ignore pets, swarm pets, bots and corpses.

**Cover spots.** Each ring has a few marked alcoves (a point and a radius in config). A player standing still in cover is unseen by sight-based guards. Cover is the stealth tool for groups with no invis at all.

## Stealth tools: invis, sneak, hide, mez and bard songs

Each tool works against some guards and not others, so a group mixes them instead of relying on one.

| Tool | Patroller and sentry | Watcher | Hound | Breaks when |
| --- | --- | --- | --- | --- |
| Invisibility (spell, song, potion) | Unseen | Seen normally | No effect | Casting, attacking, as usual |
| Hide (rogue) | Unseen | Unseen | No effect | As usual; moving keeps it only with sneak |
| Sneak | Fill rate x0.5 | Fill rate x0.5 | Silent | Casting or attacking |
| Cover spot (anyone) | Unseen while still | Unseen while still | No effect | Moving out of the radius |
| Mez | Guard frozen, sees nothing | Same | Same | Damage, or mez ends |
| Lull, pacify, harmony | Sight range and cone x0.5 for 30 s | Same | Hearing radius x0.5 | Duration ends |
| Memory wipe (Fading Memories, Memory Blur and similar) | Clears all suspicion on the caster or target | Same | Same | One use, instant |
| Illusion disguise (guard race) | Unseen beyond 15 | Unseen beyond 15 | No effect | Illusion fades or player attacks |
| Feign death | Still seen | Still seen | Still heard | n/a |

**Casting on guards.** Mez, lull and memory wipes land without giving normal aggro, because guards do not use aggro. A resisted spell on a guard adds 60 suspicion toward the caster from that guard, so a bad resist roll is a scare, not instant failure.

**Mez limits.** Each guard can be mezzed 3 times per run, then becomes immune. A watcher that sees a mezzed guard in its cone for 3 seconds gains 50 suspicion toward the nearest player, so mezzing in a watcher's view is risky. Both are config toggles.

**Bard songs.** Invis songs count as invisibility. Lullabies and calming songs count as lull. Fading Memories counts as a memory wipe. AE mez songs work on every guard they hit, which makes the bard the best answer to a crossing of two patrols.

**Rogue sap.** A hidden rogue who backstabs a patroller or sentry from behind knocks it out for 60 seconds with no alarm. Each run gets 3 saps for the whole group. Watchers and hounds can't be sapped. A failed sap (guard not behind, or rogue not hidden) is a normal attack and trips the alarm.

**Heist kit.** Stealth stays with the stealth classes, so other players get no smoke vials or noisemakers. A kit stays in config, switched off, in case it is ever wanted.

## The alarm and the timed fight

An alarm is a 3-minute survival fight; when it ends, the group goes back to sneaking under tighter watch. The run only turns into a pure brawl after the third alarm.

**What trips it**

- Any guard's suspicion reaching 100.
- Attacking a guard, or AE damage or a DoT landing on one (a clean rogue sap is the only exception). A pet attacking a guard counts too.

**How it plays out**

1. A bell rings and every player gets a zone message with a 180-second timer.
2. The guard that raised it and every guard in that ring drop their paths and attack.
3. Reinforcements come through two barracks doors every 30 seconds. Each wave has 1 guard plus 1 more for every 2 group members.
4. The guard captain arrives at 60 seconds. Killing the captain ends the alarm at once.
5. When the timer runs out or the captain dies, leftover reinforcements leave, surviving guards walk back to their paths, and suspicion resets to 0.
6. The rest of the run is on **heightened alert**: suspicion fills 25% faster.

**Repeat alarms.** The second alarm adds one guard per wave and brings the captain at 45 seconds. The third alarm is **lockdown**: every guard stays hostile, stealth is over, and the run pays the Loud tier at best.

**Alarm during the vault crack.** Tumbler progress is kept, so the group can fight, then finish the crack.

**Wipe.** If the whole group dies, the run fails with no payout. With no lockout, the group can start a new run right away.

## Stealth score and loot scaling

The run keeps one group stealth score that starts at 100; the score at the exit picks the payout tier. The vault's take is bagged as a group flag and only paid at the exit tally, so nothing can be carried out early.

**What lowers the score**

| Event | Score change |
| --- | --- |
| Glimpse (a guard passes 50 suspicion toward a player, first time per guard and player) | -3 |
| First alarm | -35 |
| Each later alarm | -25 |
| Every 30 seconds over par time (25 minutes) | -1 |
| Lockdown (third alarm) | Set to the Loud tier |

Saps, mez, memory wipes and cover cost nothing. They are the tools, not the mistakes.

**Payout tiers**

| Tier | Score | Marks multiplier | Vault chest |
| --- | --- | --- | --- |
| Ghost | 95 to 100, no alarm | x2.0 | 25% chance of a weekly chest roll, plus first-time Ghost title |
| Clean | 70 to 94, no alarm | x1.5 | 15% chance of a weekly chest roll |
| Messy | 40 to 69 (one alarm lands here) | x1.0 | 10% chance of a weekly chest roll |
| Loud | Under 40, or lockdown | x0.5 | 5% chance of a weekly chest roll |

Rewards are Hold the Line marks, with no weekly cap. Each player in the instance at the tally gets `base_marks` times the tier multiplier. The proposed default is 10 marks, so Ghost pays 20, Clean 15, Messy 10 and Loud 5; tune it at build time against what one Hold the Line run pays. The vault chest pays a small share of the weekly chest reward: a chance at one roll on the Hold the Line weekly chest's loot table, set per tier in config.

**Side stashes.** Up to three optional strongboxes sit off the main route behind harder patrols. Each one opened adds `stash_marks` (2) per player, paid at the tally. They do not change the score, so a greedy detour risks a glimpse but never pays less than skipping it, unless it trips an alarm.

## Jobs for rogues, bards, enchanters and everyone else

Each stealth class answers a guard type the others struggle with, and cover spots let any group reach the Clean tier with patience.

| Class | Best at | Signature moves |
| --- | --- | --- |
| Rogue | Watchers, single patrollers, the vault | Hide beats watchers; 3 group saps; Pick Lock cuts crack time by up to half; sneak silences hounds |
| Bard | Crossings of several guards, hounds | AE mez songs, lullabies shrink sight, Fading Memories wipes a bad glimpse, invis songs |
| Enchanter | Sentries, watchers in the antechamber | Single-target mez, Memory Blur, guard-race illusion as a disguise beyond 15 range |
| Everyone else | Following the route, the alarm fight | Cover spots, invis potions, and carrying the alarm fights |

**Not mandatory.** A group of warriors, clerics and wizards can still run it. Cover spots, timing and invis potions get them through Rings 1 and 2 cleanly. Watchers and hounds in Rings 3 and 4 are where they will probably take an alarm, which lands them in Messy. Even a run that gets caught three times still finishes at the Loud tier.

**Multiclass note.** Because characters on Voidforged can be multiclass, a single player may carry two of these kits. Abilities are checked by what the character can actually do (skill values, spells landing), not by a class label, so a hybrid gets credit for every tool they bring.

## Anti-exploit

Detection, scoring and payout all run server-side in the controller, and the take is only paid at the exit tally.

| Exploit | Guard against it |
| --- | --- |
| Pulling or training guards out of position | Guards use no normal aggro and never leave their path; only the controller sends them after anyone |
| Charming a guard | Guards are immune to charm |
| Endless mez | 3 mezzes per guard per run, then immune |
| Endless saps | 3 saps per run for the whole group |
| Evac, gate, succor or translocate out with the take | Blocked in the instance; the take only pays at the exit tally |
| Resetting a bad run | With no lockout there is nothing to dodge; leaving before the tally just forfeits that run's take |
| Swapping fresh players in | Entry closes at the first guard tick; only players in the instance at the tally get paid |
| Standing in walls or under the floor to break line of sight | Each ring has a height band and bounds; a player outside them for 2 checks is moved back to the ring's door with +50 suspicion from the nearest guard |
| Warp or speed hacks | Distance moved between checks above `max_move_per_tick` drops the run to Loud and logs the player |
| Feign death in sight | Feign death does not hide anyone |
| Pets or bots used as scouts | Guards ignore pets and bots, but a pet that attacks a guard trips the alarm |
| Re-running one character for repeat payouts | Allowed on purpose, with no caps; marks are paid per character at each tally |

## Configuration

Every number in this doc lives in one proposed module, `lua_modules/heist_config.lua`, next to the Hold the Line config. Defaults below match the doc; IDs marked `nil` get filled in at build time.

```lua
-- lua_modules/heist_config.lua (proposal)
local C = {}

-- Entry and instance
C.entry_npc_name        = "the Fence"
C.entry_zone            = "thevoida"
C.instance_zones        = { "highkeep", "mistmoore" }
C.zone_pick             = "random"
C.instance_versions     = { highkeep = nil, mistmoore = nil }
C.min_level             = 65
C.min_group             = 1
C.max_group             = 6
C.party_range           = 150
C.run_minutes           = 45
C.par_minutes           = 25
C.lockout_hours         = 0        -- 0 = no lockout, no weekly cap
C.lockout_on_entry      = false    -- false = set at the tally
C.wipe_sets_lockout     = false
C.allow_go_loud         = false
C.block_late_join       = true

-- Detection
C.tick_ms               = 500
C.near_range            = 20
C.bump_range            = 6
C.fill_near             = 35
C.fill_far              = 15
C.drain_per_tick        = 10
C.warn_at               = 50
C.investigate_at        = 75
C.caught_at             = 100
C.alert_fill_mult       = 1.25     -- after an alarm
C.guards = {
  patroller = { range = 60, cone = 110, see_invis = false, sappable = true  },
  sentry    = { range = 70, cone = 110, see_invis = false, sappable = true, turn_seconds = 8 },
  watcher   = { range = 35, cone = 70,  see_invis = true,  sappable = false },
  hound     = { hear_radius = 25, fill = 30, sappable = false },
}
C.pets_count            = false
C.feign_hides           = false
C.cover_spots           = {}       -- { ring = 1, x = 0, y = 0, z = 0, radius = 6 }

-- Stealth tools
C.sneak_fill_mult       = 0.5
C.hide_beats_watchers   = true
C.lull_mult             = 0.5
C.lull_seconds          = 30
C.lull_spell_ids        = {}
C.wipe_spell_ids        = {}       -- Fading Memories, Memory Blur, etc.
C.disguise_race_ids     = {}       -- guard races that count as a disguise
C.disguise_range        = 15
C.resist_suspicion      = 60
C.mez_per_guard         = 3
C.watcher_sees_mezzed   = true
C.watcher_mez_seconds   = 3
C.watcher_mez_suspicion = 50
C.sap_enabled           = true
C.sap_charges           = 3
C.sap_seconds           = 60
C.kit_enabled           = false    -- stealth stays with the classes
C.smoke_vials_each      = 1
C.smoke_seconds         = 6
C.noisemakers_group     = 2
C.noisemaker_seconds    = 20

-- Vault
C.tumblers              = 3
C.tumbler_seconds       = 20
C.picklock_min_mult     = 0.5      -- time at max Pick Lock skill
C.vault_watcher_seconds = 45
C.keyring_removes       = 1
C.exfil_extra_patrols   = true

-- Alarm
C.alarm_seconds         = 180
C.wave_seconds          = 30
C.wave_base             = 1
C.wave_per_members      = 2        -- +1 guard per this many members
C.captain_at            = 60
C.captain_at_repeat     = 45
C.repeat_wave_bonus     = 1
C.max_alarms            = 3        -- third alarm = lockdown

-- Score and rewards
C.score_start           = 100
C.glimpse_cost          = 3
C.first_alarm_cost      = 35
C.later_alarm_cost      = 25
C.overtime_cost         = 1
C.overtime_step_seconds = 30
C.tiers = {
  { name = "Ghost", min = 95, mult = 2.0, chest_chance = 0.25, title = "Ghost of the Vault" },
  { name = "Clean", min = 70, mult = 1.5, chest_chance = 0.15 },
  { name = "Messy", min = 40, mult = 1.0, chest_chance = 0.10 },
  { name = "Loud",  min = 0,  mult = 0.5, chest_chance = 0.05 },
}
C.mark_item_id          = nil      -- Hold the Line marks
C.weekly_chest_loottable = nil     -- Hold the Line weekly chest's table
C.base_marks            = 10
C.stash_count           = 3
C.stash_marks           = 2

-- Anti-exploit
C.blocked_spell_ids     = {}       -- evac, gate, succor, translocate
C.ring_bounds           = {}       -- per ring: min/max x, y, z
C.out_of_bounds_checks  = 2
C.oob_suspicion         = 50
C.max_move_per_tick     = nil      -- set from normal run speed plus a margin

return C
```

## Build-time checklist

These get confirmed against the server code when building starts. Anything missing gets added, either in Lua or as a small server change.

- [ ] Reuse Hold the Line's entry NPC, instance creation, party pull-in and mark payout code for the Fence.
- [ ] Set up Highkeep and Castle Mistmoore instance versions; confirm both have map files for line-of-sight and room for four rings.
- [ ] Lay patrol grids and waypoint pauses for each patroller; set sentry headings.
- [ ] Confirm Lua binds for a line-of-sight check between a mob and a client, mob heading, and heading-to-target.
- [ ] Confirm Lua can read invisibility state (and see-invis on the guard), hide, improved hide, sneak and feign death on a client.
- [ ] Confirm the spell-landed event fires on NPCs for mez, lull and memory wipes, and that a resist can be detected.
- [ ] Confirm a hook for backstab damage on an NPC, including whether the rogue was hidden and behind, for saps.
- [ ] Set guard special abilities: no normal aggro, immune to charm, immune to leash or pull.
- [ ] Confirm the Pick Lock skill ID and read it from Lua for crack time.
- [ ] Fill spell ID lists: lull and calm lines, memory wipes, evac and gate lines to block.
- [ ] Confirm illusion race can be read from a client for the disguise check.
- [ ] Leave the heist kit items unbuilt while the kit is switched off.
- [ ] Profile the 500 ms controller tick with 6 players and the full guard count; lower the tick rate or bucket guards by ring if it costs too much.
- [ ] Store the first-time Ghost title, run state and any optional cooldown in data buckets, the same way Hold the Line does.
- [ ] Point the vault chest at the Hold the Line weekly chest's loot table and set the marks item ID and amounts.
- [ ] Write zone emotes for warnings, the alarm bell and the exit tally.

## Open questions

None. Every design question is settled; what remains is in the build-time checklist.
