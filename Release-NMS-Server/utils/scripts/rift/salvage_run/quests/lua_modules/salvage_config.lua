-- Salvage Run config (rift/salvage_run). Ids reserved in CUSTOM_REGISTRY.md 2026-12-22.
-- GM test mode: enabled + verified with gm_only = true: only status gm_min_status+ sees the hub link and can
-- start a run (the GM's group comes along). Set gm_only = false to open it to players.
return {
  instance_version=65, party_range=150,
  first_npc=1210900,     -- npc_types 1210900-1210909 (+0 Salvage_Warden, +1 Scrap_Pile, +2 Salvage_Cache, +3 Relic_Cache, +4 Unmade_Guard,
                         -- +5 Unmade_Citizen, +6 Unmade_Captain, +7 Unmaker, +8 Archivist_of_Endings, +9 Extraction_Portal)
  first_item=985100,     -- items 985100-985102 (Chronal Tether, Timeworn Backpack, Visage of the Unmade Guard)
  first_spell=44990,     -- spells_new 44990-44991 (Heavy Pockets, Unmade Guard illusion)
  first_title=300710,    -- title sets 300710-300713
  enabled = true,
  verified = true,
  gm_only = true,
  gm_min_status = 80,    -- same GM line as Duel of Echoes; also the status for "salvage test <city>" (no rewards)
  min_level            = 65,
  city_pool            = { 'qeynos', 'freportw' },
  min_group            = 1,
  max_group            = 6,

  kill_range=150, portal_range=12, loot_range=22, aggro_range=70,
  district_names={"Dockside","Market","Temple","Barracks","Old Quarter"},
  titles={"Salvager","Last One Out","Archivist's End","All In"},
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
  tether_cost_marks    = 110,   -- VF 12-22: x55 with the pay below (was 2)
  tether_max           = 3,
  tether_bonus_pct     = 25,

  -- rewards (HtL marks)
  -- VF 12-22 reward rule (Siege rate, ~40 marks per minute at full success): assumes a good run banks ~500 salvage at
  -- the minute-22 portal (the design's example) -> ~880 marks (22 x 40). Every design value x55: 1/40 salvage per mark
  -- -> 1.375 marks per salvage, bonus 2 -> 110. Retune after GM tests: if real hauls at minute 22 are H salvage, set
  -- marks_per_salvage = 880 / (H x 1.3).
  marks_per_salvage    = 1.375,
  first_extract_bonus  = 110,
  ledger_milestones    = { 5000, 15000, 30000, 60000 },
}


