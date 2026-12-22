# Paradox Hunt: design doc

Dec 15, 2026 · @Eric

## At a glance

Paradox Hunt sends a group of 3 to 6 after a beast torn from a lost era: they track it by clicking traces until it's revealed, fight it through phases as it flees twice, and break its horn, tail and wings for parts. Parts combine into a hunter's armor set or an illusion for that beast, and each hunt pays Hold the Line marks. Research on each beast builds across hunts, so tracking gets faster and its weaknesses show.

| Item | Default |
| --- | --- |
| Group size | 3 to 6, one instance per group |
| Length | 20 to 30 min, 35 min limit |
| Minimum level | 65 |
| Entry | A Hunt Contract from the new shared event NPC that bundles events |
| Combat | Yes |
| Rewards | HtL marks, beast parts for armor and illusions |
| Weekly cap | None |
| Inspired by | Monster Hunter World |

Every number in this doc is a default in one config file, `paradoxhunt_config.lua`, and can be changed without touching the scripts.

## Story and setting

The tears don't only carry people and places. Sometimes a beast that died out ages ago steps through and finds itself in a world that doesn't know it. Huntmaster Corra Thane, at the shared event NPC, posts contracts on each one before it does real harm, and keeps a field guide that fills in with every hunt.

- **Where it happens:** a private instance of a 65+ outdoor zone, with the beast, its traces and only light normal spawns.
- **The beasts:** six at launch, one from each lost era the other events use, so a hunter can follow the same ages through Timestorm and Timestream Angling.

| Beast | Era | Hunt zone (default) | How it fights |
| --- | --- | --- | --- |
| Velkaroth, Elder of Scales | Age of Scale | Dreadlands | Fire breath cone, tail sweep, charges |
| Ssyrix the Coil Tyrant | The Shissar Empire | Swamp of No Hope | Poison spit, constricts one player |
| The Combine Siegebeetle | The Combine Empire | Burning Woods | Heavy armor, burrows and resurfaces |
| Frostmaw, the Last Mammoth | Velious in the long winter | Eastern Wastes | Stomps, an ice wall that splits the group |
| Nocgraveth the Ravager | Mata Muram's Discord | Firiona Vie | Frenzy at low health, calls noc packs |
| The Ashen Wyrm | Ashen Tomorrow | The Overthere | Ash clouds that blind, flies between perches |

## How a hunt runs

A hunt starts when the group takes a contract and ends when the beast is slain, sent home or escapes.

1. **Contract:** a group member says "hunt" to the shared event NPC and picks a beast, or takes the beast of the day for a bonus. The group is moved to the hunt zone's instance.
2. **Tracking:** traces are scattered around the zone. Clicking one adds to the hunt's research.
3. **Revealed:** once the group finds enough traces, the beast's location is given and it's marked for the hunt.
4. **The fight, first phase:** at 66% health, the beast flees to another lair spot and leaves a short trail of fresh traces.
5. **Second phase:** at 33% it flees again, this time enraged.
6. **Last phase:** the beast fights to the end, or limps when weak enough to be sent home.
7. **The end:** rewards are paid and the group is moved back to the event NPC.

### Failing a hunt

- **Three falls:** the hunt fails if the whole group wipes 3 times.
- **Time:** the hunt fails after 35 minutes, as the beast slips back into its era.
- Either way, the group keeps any parts already broken and gets no completion marks.

## Tracking

Traces are clickable ground objects: claw marks, shed scales, scorched earth, a half-eaten carcass. Each beast has its own kinds.

| Traces found | What the group learns |
| --- | --- |
| 3 | The direction to the beast, as a compass heading |
| 6 | The beast's /loc, and it's marked for the hunt |
| 2, after a flee | The new lair's /loc |

### Research levels

Every beast has a research level for each character, raised by hunting it. Higher research means fewer traces and more knowledge.

| Research level | Hunts to reach | Effect |
| --- | --- | --- |
| 1 | 1 | Field guide entry for the beast |
| 2 | 3 | Reveal needs 5 traces instead of 6 |
| 3 | 6 | Weak points named in the field guide |
| 4 | 10 | Reveal needs 4 traces, and the beast's resists are shown |
| 5 | 15 | The beast's flee spot is called out as it flees |

The group uses the highest research level among its members, so a veteran helps a new hunter.

## Weak points and breaks

Each beast has three weak points. They're separate add NPCs that stay at the beast's side and move with it, so players can target them without any need for real body-part targeting.

| Weak point | If broken |
| --- | --- |
| Horn (or head) | No more charge or breath attack |
| Tail | No more tail sweep, and one extra tail part |
| Wings (or legs for beasts without wings) | Its flees are shorter, and it can't flee at 33% |

- Breaking a weak point earns that part for every group member and weakens the beast.
- Weak points have their own health and heal back if left alone for 60 seconds.

### Sending it home

When a beast drops below 15% health, it starts to limp. A player can use a Chronal Snare on it, an item bought from the event NPC, to send it back to its era instead of killing it. Sending it home pays one extra common part and double research, but no Paradox Gem chance.

## Parts and crafting

| Part | Source | Chance |
| --- | --- | --- |
| Hide or scale | Every completed hunt | 2 to 3 each |
| Horn, tail or wing | Breaking that weak point | 1 each break |
| Paradox Gem | Slaying the beast | 3% |

Parts are handed to Huntmaster Thane to make gear. Each beast has a 4-piece hunter's set (head, chest, arms and legs) with stats themed to the beast, and an illusion of the beast itself. The Paradox Gem is needed for the illusion and can be used in place of any 5 parts.

| Piece | Parts needed (default) |
| --- | --- |
| Head | 4 hide, 1 horn |
| Chest | 6 hide, 1 wing |
| Arms | 4 hide, 1 tail |
| Legs | 5 hide, 1 tail, 1 wing |
| Beast illusion | 1 Paradox Gem, 1 of each weak-point part |

## Rewards

Marks are paid at the end of each hunt, with no weekly cap. A group that slays its beast and breaks all three weak points earns 8 marks each with these defaults.

| Source | Marks (default) |
| --- | --- |
| Completed hunt (slain or sent home) | 5 |
| Each weak point broken | 1 |
| Beast of the day | 2 bonus |

The mark values are placeholders; the real numbers should match what you pay for a Hold the Line run.

### Titles

- **Paradox Hunter:** complete a hunt on every beast.
- **Breaker:** break all three weak points in one hunt.
- **Keeper of the Field Guide:** reach research level 5 on every beast.
- **One per beast:** finish that beast's set, for example Scourge of Velkaroth.

## Configuration

Every tunable value lives in `lua_modules/paradoxhunt_config.lua`, in the same style as `laststand_config.lua`. Item and NPC IDs are left as zeros until they're made.

```lua
return {
  enabled              = true,
  min_level            = 65,
  min_group            = 3,
  max_group            = 6,
  time_limit_min       = 35,
  max_wipes            = 3,

  beasts = {
    velkaroth  = { era = 'age_of_scale',   zone = 'dreadlands' },
    ssyrix     = { era = 'shissar',        zone = 'swampofnohope' },
    siegebeetle = { era = 'combine',       zone = 'burningwood' },
    frostmaw   = { era = 'coldain_winter', zone = 'eastwastes' },
    nocgraveth = { era = 'discord',        zone = 'firiona' },
    ashen_wyrm = { era = 'ashen_tomorrow', zone = 'overthere' },
  },
  beast_of_the_day     = true,

  -- tracking
  traces_for_direction = 3,
  traces_for_reveal    = 6,
  traces_after_flee    = 2,
  research_hunts       = { 1, 3, 6, 10, 15 },

  -- fight
  flee_at_pct          = { 66, 33 },
  weakpoint_regen_sec  = 60,
  snare_below_pct      = 15,
  snare_cost_marks     = 1,

  -- parts
  common_parts         = { 2, 3 },
  gem_chance_pct       = 3,
  gem_counts_as_parts  = 5,

  -- rewards (HtL marks)
  marks_complete       = 5,
  marks_per_break      = 1,
  marks_beast_of_day   = 2,
}
```

## Build checklist

Nothing here looks like it needs a server source change; these are the checks to make and the pieces to script when the build starts.

### Server checks

- [ ] Confirm ground spawns can carry a click event that a hunt script reads, for traces.
- [ ] Confirm a health-threshold event fires at 66% and 33% so the beast can despawn and respawn at a new lair with the same health.
- [ ] Check that weak-point adds can follow the beast closely enough to look attached.
- [ ] Confirm an item click can check the target's health, for the Chronal Snare.
- [ ] Check which illusion races the client can show for the six beast illusions.
- [ ] Confirm a script can count group wipes in an instance.

### Pieces to build

- [ ] Instance versions of the six hunt zones with light spawns.
- [ ] Trace spots and lair spots per zone. Pick the /locs in game.
- [ ] Hunt controller script: traces, reveal, flees, wipes, time limit and payout.
- [ ] Six beast NPCs with their abilities, and three weak-point adds each.
- [ ] Huntmaster Thane's crafting hand-ins for 6 sets and 6 illusions.
- [ ] Items: parts per beast, Paradox Gem, Chronal Snare, 24 armor pieces and 6 illusions.
- [ ] Shared event NPC entries: "hunt" contracts, beast of the day, field guide readout and the GM commands.
- [ ] Data buckets: per-character research per beast and titles; per-hunt traces, phase and wipes.
- [ ] `paradoxhunt_config.lua` with every value above.

## Open questions

Answer by number; every default above stands until you change it.

1. Should hunts be private instances, or should beasts roam the live zones for anyone to find?
2. Is a minimum of 3 players right, or should small groups and solo players be able to hunt?
3. Do the six beasts and their zones suit Voidforged, or would you swap any?
4. Should hunter's armor be real gear with stats, or cosmetic only?
5. Should parts be tradeable?
6. Should sending a beast home be in at launch?
7. How many marks should a hunt pay compared to one Hold the Line run? The defaults pay 8 for a full hunt.
