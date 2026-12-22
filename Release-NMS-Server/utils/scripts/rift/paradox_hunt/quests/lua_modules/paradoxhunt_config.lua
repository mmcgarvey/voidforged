-- Paradox Hunt config (rift/paradox_hunt). Ids reserved in CUSTOM_REGISTRY.md 2026-12-22.
-- GM test mode: enabled + verified with gm_only = true: only status gm_min_status+ sees the hub link and can
-- start a hunt (the GM's group comes along). Set gm_only = false to open it to players.
return {
  instance_version=64, party_range=150,
  first_npc=1210800,     -- npc_types 1210800-1210811 (+0 Hunt_Warden, +1 Chronal_Trace, +2..+7 Paradox_Beast, +8..+10 Beast_Part, +11 Paradox_Scavenger)
  first_item=985000,     -- items 985000-985055 (parts +0..+23, gem +24, snare +25, crafted +26..+55)
  first_spell=44980,     -- spells_new 44980-44989 (visages +0..+5, Coil Venom +6, Chronal Restraint +7, Ash Cloud +8, Chronal Snare click +9)
  first_title=300700,    -- title sets 300700-300708
  enabled = true,
  verified = true,
  gm_only = true,
  gm_min_status = 80,    -- same GM line as Duel of Echoes; also the status for "hunt test <beast>" (no rewards)
  min_level            = 65,
  min_group            = 3,
  max_group            = 6,
  time_limit_min       = 35,
  max_wipes            = 3,

  -- VF 12-22: races checked against the client's zone model lists (client_models.py): 41 was Gorilla, 130 Vah Shir,
  -- 396 Kyv. Beetle 22 and Lava Dragon 49 are not drawn in Burning Woods / The Overthere: Clockwork Beetle 276, Drake 89.
  order={"velkaroth","ssyrix","siegebeetle","frostmaw","nocgraveth","ashen_wyrm"},
  races={49,37,276,107,133,89},
  names={"Velkaroth","Ssyrix the Coil Tyrant","The Combine Siegebeetle","Frostmaw","Nocgraveth the Ravager","The Ashen Wyrm"},
  resists={"Fire","Poison","Magic","Cold","Disease","Fire"},
  trace={"Scorched Scales","Venom Trail","Burrow Marks","Frozen Tracks","Torn Carcass","Ash Feathers"},
  titles={"Paradox Hunter","Breaker","Keeper of the Field Guide"},
  beast_hp=1200000, part_hp=85000, hit=1300, ability_damage=2700, ability_interval=14,
  down_seconds=30,
  max_adds=6,            -- VF 12-22: Nocgraveth's pack calls stop at this many living Scavengers (was unbounded)
  recipes={head={4,1,0,0},chest={6,0,0,1},arms={4,0,1,0},legs={5,0,1,1},illusion={0,1,1,1}},
  pieces={"head","chest","arms","legs","illusion"},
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
  snare_cost_marks     = 125,   -- VF 12-22: x125 with the pay below (was 1)

  -- parts
  common_parts         = { 2, 3 },
  gem_chance_pct       = 3,
  gem_counts_as_parts  = 5,

  -- rewards (HtL marks)
  -- VF 12-22 reward rule (Siege rate, ~40 marks per minute at full success): assumes a full hunt (slain + all three
  -- breaks) takes ~25 minutes -> 1000 marks. Every design value x125 (5/1/2 -> 625/125/250). Retune after GM tests:
  -- if full hunts run T minutes, scale these by T/25.
  marks_complete       = 625,
  marks_per_break      = 125,
  marks_beast_of_day   = 250,
}


