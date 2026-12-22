# Salvage Run: design doc

Dec 15, 2026 · @Eric

## At a glance

Salvage Run sends a group of 1 to 6 into an alternate-timeline Qeynos or Freeport that is falling out of time: they loot Chronal Salvage while whole districts wink out, then reach an extraction portal to bank it as Hold the Line marks. Die, or get caught in a collapsing district, and you lose what you carried. Your own gear is never at risk, because salvage is a count, not items.

| Item | Default |
| --- | --- |
| Group size | 1 to 6, one instance per group |
| Length | 20 to 30 min, with portals at 8, 15, 22 and 28 min |
| Minimum level | 65 |
| Entry | The new shared event NPC that bundles events |
| Combat | Yes, PvE only |
| Rewards | HtL marks from banked salvage, with multipliers; ledger cosmetics |
| Weekly cap | None |
| Inspired by | Escape from Tarkov, Hunt: Showdown, Arc Raiders |

Every number in this doc is a default in one config file, `salvage_config.lua`, and can be changed without touching the scripts.

## Story and setting

In one torn timeline, a city didn't fall to war or plague. It fell out of time, a district at a time, and it's still falling. Quartermaster Dain Halloway, at the shared event NPC, sends crews in to pull out what they can before the last street is gone.

- **Where it happens:** a private instance of one city zone per run. The default pool is South Qeynos and West Freeport, picked at random or set by the week.
- **What it looks like:** the city's normal NPCs are gone, replaced by Unmade, half-erased guards and citizens who attack anything solid, and Salvage Caches glowing in houses and shops.
- **Districts:** each city is split into 5 districts by area. Districts wink out in a set order that changes each run, and the last district standing holds the final portal.

| District (South Qeynos example) | Holds |
| --- | --- |
| The Docks | Many small caches, few guards |
| Merchant Row | Shop caches and one named |
| The Temple Quarter | Relic caches, heavy guards |
| Guard Barracks | Two nameds, an armory cache |
| The Sewers | Rare caches, tight tunnels |

## How a run goes

A run starts when the group enters and ends when every member has extracted or lost their salvage.

1. **Entry:** a group member says "salvage" to the shared event NPC. Before entry, each player may stake up to 3 Tether tokens. The group is moved into a fresh city instance.
2. **Looting:** players open caches, kill named Unmade and pick up salvage piles. Salvage goes into a personal carried count.
3. **Collapse warnings:** at minutes 6, 12, 18 and 24, one district starts to collapse. Players there get a 60 second warning and a zone message.
4. **Collapse:** when the minute is up, the district winks out. Every Unmade in it despawns, and any player still inside is swept out of time: moved to the instance's start with their carried salvage gone.
5. **Extraction portals:** portals open at minutes 8, 15, 22 and 28, each in a district still standing, and stay open 90 seconds. Stepping into one banks your carried salvage and ends your run. Group members extract on their own.
6. **The end:** at minute 30 the last district collapses. Anyone still inside loses their carried salvage.

### The city gets harder as it shrinks

- **Crowding:** as districts vanish, the Unmade that remain grow denser and patrol wider.
- **Unmakers:** from minute 12, strong time-eater NPCs roam between districts.
- **The Archivist of Endings:** in the last 5 minutes, a named hunter walks toward the largest carried salvage count in the instance. Killing it pays a big salvage bonus.

### Heavy pockets

Carrying more than 400 salvage slows run speed by 15%. It's a nudge to extract early instead of hoarding, and it can be turned off.

## Salvage

Salvage is a per-character count in a data bucket, so nothing sits on a corpse and nobody can loot another player.

| Source | Salvage | Who gets it |
| --- | --- | --- |
| Salvage pile (ground spawn) | 5 | The player who clicks it |
| Salvage Cache | 20 to 40 | The player who opens it |
| Relic Cache (Temple and Sewers) | 60 to 100 | The player who opens it |
| Named Unmade | 50 | Every group member in range |
| Unmaker | 80 | Every group member in range |
| The Archivist of Endings | 250 | Every group member in range |

Each gain shows a message with the new carried total.

## Tethers and multipliers

Tethers let a player bet on themselves; late portals pay more for the risk of staying.

- **Tether tokens:** bought from the shared event NPC for 2 marks each. Up to 3 can be staked before entry. Staked Tethers are spent either way, and each one raises that player's payout by 25% if they extract.
- **Late extraction:**

| Portal | Payout multiplier |
| --- | --- |
| Minute 8 | 1.0 |
| Minute 15 | 1.15 |
| Minute 22 | 1.3 |
| Minute 28 | 1.5 |

The two multipliers stack. A player with 3 Tethers who extracts at minute 28 is paid at 1.75 times 1.5, so 2.6 times their banked salvage.

## Rewards

Banked salvage converts to marks at 1 mark per 40 salvage, after multipliers, with no weekly cap. A player who banks 500 salvage at the minute 22 portal with no Tethers earns about 16 marks with these defaults.

| Source | Marks (default) |
| --- | --- |
| Banked salvage | 1 per 40, after multipliers |
| First extraction of the day | 2 bonus |

The mark values are placeholders; the real numbers should match what you pay for a Hold the Line run.

### The Salvager's Ledger

Every character's lifetime banked salvage is kept in a ledger, and milestones pay cosmetics:

| Lifetime salvage banked | Reward |
| --- | --- |
| 5,000 | Title: Salvager |
| 15,000 | A Timeworn backpack cosmetic |
| 30,000 | Title: Last One Out |
| 60,000 | An illusion of an Unmade guard |

### Titles

- **Salvager** and **Last One Out:** from the ledger.
- **Archivist's End:** kill the Archivist of Endings.
- **All In:** extract at minute 28 with 3 Tethers staked.

## Configuration

Every tunable value lives in `lua_modules/salvage_config.lua`, in the same style as `laststand_config.lua`. Item and NPC IDs are left as zeros until they're made.

```lua
return {
  enabled              = true,
  min_level            = 65,
  city_pool            = { 'qeynos', 'freportw' },
  instance_version     = 0,      -- dedicated event-only version
  min_group            = 1,
  max_group            = 6,

  -- run shape
  run_length_min       = 30,
  district_count       = 5,
  collapse_at_min      = { 6, 12, 18, 24 },
  collapse_warning_sec = 60,
  portals_at_min       = { 8, 15, 22, 28 },
  portal_open_sec      = 90,
  portal_multiplier    = { 1.0, 1.15, 1.3, 1.5 },

  -- threats
  unmakers_from_min    = 12,
  archivist_last_min   = 5,

  -- salvage
  salvage = { pile = 5, cache = { 20, 40 }, relic = { 60, 100 },
              named = 50, unmaker = 80, archivist = 250 },
  heavy_pockets_enabled = true,
  heavy_pockets_over   = 400,
  heavy_pockets_snare_pct = 15,

  -- tethers
  tether_cost_marks    = 2,
  tether_max           = 3,
  tether_bonus_pct     = 25,

  -- rewards (HtL marks)
  salvage_per_mark     = 40,
  first_extract_bonus  = 2,
  ledger_milestones    = { 5000, 15000, 30000, 60000 },
}
```

## Build checklist

Nothing here looks like it needs a server source change; these are the checks to make and the pieces to script when the build starts.

### Server checks

- [ ] Check whether death in the event instance can skip the normal experience loss and corpse. Fallback: tune the run so deaths are rare and say so at the NPC.
- [ ] Confirm a script can tell which district a player is in, using area boxes or distance from district centers.
- [ ] Confirm a script can move a single player inside an instance, for the collapse sweep.
- [ ] Check that a portal NPC can detect players stepping close, with a proximity event.
- [ ] Check whether a script can apply and remove a run speed debuff for heavy pockets.
- [ ] Confirm a city zone instance version can run with none of its normal NPCs.

### Pieces to build

- [ ] Instance versions of South Qeynos and West Freeport with no normal spawns.
- [ ] District maps for each city: 5 districts, their caches, piles, nameds and portal spots. Pick the /locs in game.
- [ ] Run controller script: timers, collapses, portals, Unmakers, the Archivist and cleanup.
- [ ] Player script: carried salvage, heavy pockets, death loss, collapse sweep and banking.
- [ ] Unmade NPC rows: guards, citizens, nameds, Unmakers and the Archivist of Endings.
- [ ] Cache and pile objects with click events.
- [ ] Shared event NPC entries: "salvage" entry, Tether vendor, ledger readout and the GM commands.
- [ ] Items: Tether token and the ledger cosmetics.
- [ ] Data buckets: per-character carried salvage, ledger and titles; per-instance run state.
- [ ] `salvage_config.lua` with every value above.

## Open questions

Answer by number; every default above stands until you change it.

1. Should death in a run cost experience as usual, or should the run's only penalty be the lost salvage?
2. Should a player caught in a collapse be swept out and lose salvage, or die?
3. Are South Qeynos and West Freeport the right cities, or do you want others in the pool?
4. Should extracting end your run, or can a player bank at one portal and keep going?
5. Should Tethers cost marks, platinum, or be free?
6. How many marks should a run pay compared to one Hold the Line run? The defaults pay about 16.
7. Should solo players get any help, such as fewer Unmade, or the same city as a group?
8. Should heavy pockets be in at launch?
