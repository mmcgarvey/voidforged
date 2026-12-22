-- lua_modules/heist_config.lua
local C = {}

-- Entry and instance
C.entry_npc_name        = "the Fence"
C.entry_zone            = "thevoida"
C.instance_zones        = { "highkeep", "mistmoore" }
C.zone_pick             = "random"
C.instance_versions     = { highkeep = 78, mistmoore = 79 }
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
-- VF 12-22 reward rule (~40 Chronal Marks per minute at full success, Siege's rate): a Ghost run is ~25 min
-- (par) -> 1000. Tiers: Ghost 1000, Clean 750, Messy 500, Loud 250. No weekly cap: no lockout by design, and the
-- rate per minute is the same as Siege's however often it is run.
C.base_marks            = 500
C.stash_count           = 3
C.stash_marks           = 50       -- per strongbox: each detour costs ~1-2 min plus the risk

-- Anti-exploit
C.blocked_spell_ids     = {}       -- evac, gate, succor, translocate
C.ring_bounds           = {}       -- per ring: min/max x, y, z
C.out_of_bounds_checks  = 2
C.oob_suspicion         = 50
-- Distance per 500 ms check above this = warp/speed hack (run drops to Loud). VF 12-22 provisional: 60 units per
-- check (120/s) is far above any run speed with Selo's + SoW, so only teleports trip it. Measure in the GM test.
C.max_move_per_tick     = 60
C.move_grace_ticks      = 3        -- checks ignored after the server moves a player (bounds correction, entry)


-- Deployment values (VF 2026-12-22, ids in utils/scripts/rift/CUSTOM_REGISTRY.md).
-- GM test mode: enabled + gm_only. Only status gm_min_status+ sees [Heist] on the Herald and may start a run.
-- maps_verified=false keeps it GM-only even if gm_only is turned off: the layouts are drafts until walked in game.
C.enabled=true
C.gm_only=true
C.gm_min_status=80
C.maps_verified=false
-- "auto": the C++ bridge (cpp/heist-hooks.patch: Client:IsHeistHidden/IsHeistSneaking, sap + spell payloads) is
-- detected on the asking client. Without it the Herald says no jobs; true/false force it.
C.bridge_installed="auto"
C.first_npc=1210600   -- 1210600-1210611 (C.npcs order); 1210612-1210699 spare
C.first_grid=7800     -- grid ids 7800-7814 in highkeep (6) and mistmoore (59)
C.title_set=300600    -- "Ghost of the Vault"
C.currency_id=4       -- Chronal Marks (Hold the Line's currency, alternate_currency 4)
-- Vault chest: one roll on Hold the Line's Best Line of the Week pool (laststand_config.chest.pool, weighted).
-- The weekly chest is not a loottable, so weekly_chest_loottable stays nil. "none" turns the chest roll off.
C.chest_pool="laststand"
-- User 12-22: Heist has no cap, so its roll leaves out HtL's rare tokens: Rift Skip Ticket 810015,
-- Lockout Reset Token 810016, Rift Reroll Token 810017. The rest of the pool keeps its weights.
C.chest_exclude={810015,810016,810017}
C.zone_ids={ highkeep=6, mistmoore=59 }
C.picklock_skill=35
C.interact_range=16
C.move_tolerance=0.25
C.cover_radius=6
C.pause_seconds=2
C.watcher_walk_seconds=15 -- tune to measured loop transit
C.instance_padding=180
C.checkpoint_ticks=10
C.guard_level=65
C.guard_hp=85000
C.guard_damage={300,850}
C.captain_hp=170000
C.guard_race=1
C.hound_race=42
C.disguise_race_ids={C.guard_race}
C.npcs={"Controller","Patroller","Sentry","Watcher","Hound","Captain","Reserve","Vault","Keyring","Strongbox","Exit","Cover"}
C.ids={}
for i,name in ipairs(C.npcs) do C.ids[name:lower()]=C.first_npc+i-1 end
C.maps=require("heist_maps")
return C

