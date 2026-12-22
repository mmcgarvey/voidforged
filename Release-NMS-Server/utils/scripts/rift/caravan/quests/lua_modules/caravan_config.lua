-- lua_modules/caravan_config.lua
local C = {}

-- Entry
C.npc_zone          = "thevoida"   -- shared event NPC lives here
C.use_shared_npc    = true         -- Caravan Run is an option on the shared event NPC
C.min_level         = 65
C.min_group_size    = 1
C.max_group_size    = 6
C.allow_raid        = false        -- solo or group only
C.party_range       = 150          -- members this close to the leader go in
C.instance_duration = 3600         -- seconds
C.prep_time         = 60           -- seconds before the wagon rolls
C.lockout_hours     = 0            -- 0 = no lockout, run as often as you like

-- Zones: one fixed route each (ids are placeholders)
C.zone_pick = "random"             -- "random" or "choose" (leader picks)
C.zones = {
  -- version 64: free on ecommons (CUSTOM_REGISTRY: 60 HtL, 61 Seb, 62 Exodus, 63 Duel). No grid: the route is
  -- driven by WalkTo from caravan_ecommons.lua, so nothing goes in grid/grid_entries.
  { short = "ecommons", zone_id = 22, instance_version = 64,
    waystations = {},      -- route point numbers (filled from caravan_ecommons.lua below)
    ambush_waypoints = {} },        -- 12 route point numbers
  -- more zones added here, same shape
}

-- Wagon
C.wagon_npc_id      = 0            -- set below from first_npc
C.wagon_base_hp     = 250000       -- for a group of 4
C.wagon_speed       = 0.6
C.waystation_stop   = 20           -- seconds
C.repair_pct        = 10           -- of max HP per waystation
C.repair_cast_time  = 8            -- seconds, broken by raider damage
C.allow_spell_heals = false        -- decided: repairs only
C.spell_heal_rate   = 0.25         -- used only if spell heals are on
C.block_range       = 15           -- raider this close stops the wagon
C.block_resume_delay = 3           -- seconds
C.escort_range      = 100
C.no_escort_fail    = 60           -- seconds without escort before fail
C.run_time_limit    = 1800         -- seconds
C.fail_return_delay = 30

-- Waves
C.wave_jitter       = 5            -- max random delay, seconds
C.telegraph_time    = 10
C.spawn_dist_min    = 90
C.spawn_dist_max    = 120
C.leash_range       = 200
C.raider_level      = 66
C.late_side_delay   = 20           -- extra sides past the group's cap
C.raider_loot       = false
C.patterns = {                     -- per leg; sides at once
  { "single", "single", "pincer" },
  { "single", "pincer", "cross" },
  { "pincer", "cross", "three" },
  { "three", "cross", "all_captain" },
}
C.raiders = {                      -- npc ids are filled in below from first_npc
  raider   = { npc_id = 0, target = "wagon" },
  sapper   = { npc_id = 0, target = "wagon", blast_pct = 6 },
  brute    = { npc_id = 0, target = "wagon" },
  archer   = { npc_id = 0, target = "wagon", range = 60, firebomb_radius = 20 },
  cutpurse = { npc_id = 0, target = "lowest_hp_player" },
  captain  = { npc_id = 0, target = "wagon", adds_every_pct = 20 },
}

-- Scaling by group size
C.scaling = {
  [1] = { per_side = 2, raider_hp = 0.60, wagon_hp = 0.70, max_sides = 2 },
  [2] = { per_side = 3, raider_hp = 0.75, wagon_hp = 0.80, max_sides = 2 },
  [3] = { per_side = 3, raider_hp = 0.90, wagon_hp = 0.90, max_sides = 3 },
  [4] = { per_side = 4, raider_hp = 1.00, wagon_hp = 1.00, max_sides = 3 },
  [5] = { per_side = 4, raider_hp = 1.15, wagon_hp = 1.10, max_sides = 4 },
  [6] = { per_side = 5, raider_hp = 1.30, wagon_hp = 1.20, max_sides = 4 },
}

-- Rewards (Hold the Line marks, no cap)
C.currency_id       = 4 -- laststand_config.reward.currency_id (Chronal Marks)
-- VF 2026-12-22 (user): reward guideline = Siege of Sebilis rate, 1200 marks per 30 min (40/min). A full-health
-- run is ~14 min, so Gold ~550; lower tiers keep the package's ratios (30/20/12/6, destroyed = half of Battered).
C.tiers = {                        -- checked top to bottom
  { name = "Gold",     min_pct = 90, marks = 550 },
  { name = "Silver",   min_pct = 65, marks = 365 },
  { name = "Bronze",   min_pct = 35, marks = 220 },
  { name = "Battered", min_pct = 1,  marks = 110 },
}
C.fail_pay_pct      = 0.5          -- share of the lowest tier when the wagon dies; no-escort and timeout fails pay 0
C.reward_range      = 150          -- from the wagon on arrival
C.min_wave_presence = 0.75         -- share of waves near the wagon
C.rejoin_window     = 120          -- seconds after a disconnect



-- VF 2026-12-22: staged GM-only. enabled = the event exists on the Herald of Events at all.
-- gm_only = true: only accounts at gm_min_status+ may START a run (members of a GM's group may be any status, so
-- the user's status-1 alts can fill a test group). Players here sit at status 1, so never test Admin() > 0.
-- route_verified: set true once a GM has walked the route; going public = gm_only false + route_verified true.
C.enabled = true
C.gm_only = true
C.gm_min_status = 80
C.route_verified = false
C.first_npc = 1210700     -- npc_types 1210700-1210708 (to 1210709 reserved), CUSTOM_REGISTRY.md
C.tick_ms = 500
C.save_seconds = 3
C.blast_range = 10
C.arrival_radius = 6
C.repair_range = 20
C.flare_effect = 252
C.ground_offset = 2
C.max_ground_delta = 40
C.arrow_damage = 900
C.arrow_interval = 4
C.firebomb_damage = 1100
C.firebomb_interval = 8
C.captain_adds = 2
C.start_hate = 1
C.pursuit_hate = 100
C.retention = "30d"
C.zones[1].route = require("caravan_ecommons")
for _,z in ipairs(C.zones) do
    for i,p in ipairs(z.route) do
        if p[4]=="station" then table.insert(z.waystations,i)
        elseif p[4]=="wave" then table.insert(z.ambush_waypoints,i) end
    end
end
C.types = {"wagon","wainwright","flare","raider","sapper","brute","archer","cutpurse","captain"}
C.ids = {}
for i,k in ipairs(C.types) do
    C.ids[k] = C.first_npc > 0 and C.first_npc+i-1 or 0
    if C.raiders[k] then C.raiders[k].npc_id=C.ids[k] end
end
C.wagon_npc_id=C.ids.wagon
-- Provisional creature balance and models. HP, min hit, max hit, speed, race.
C.stats = {
    wagon={C.wagon_base_hp,0,0,math.ceil(C.wagon_speed*40*2.65)/40,621},
    wainwright={1000,0,0,1,1}, flare={1000,0,0,1,69},
    raider={25000,250,600,1.35,1}, sapper={15000,100,250,0.85,1},
    brute={55000,600,1400,1.2,10}, archer={20000,200,400,1.3,1},
    cutpurse={18000,300,700,1.6,6}, captain={140000,750,1700,1.4,1}
}
C.specialists={"sapper","brute","archer","cutpurse"}
return C

