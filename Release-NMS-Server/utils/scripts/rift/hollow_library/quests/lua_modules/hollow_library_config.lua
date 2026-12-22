-- Hollow Library (utils/scripts/rift/hollow_library): every tunable. Ids reserved in CUSTOM_REGISTRY.md 2026-12-22.
-- Host: Herald of Leisure (npc 1210303, Bazaar), the shared host for no-level events (user 2026-12-22);
-- lua_modules/library_hub.lua adds the library to his lines. No Curator NPC: first_npc is a reserved base.
local cfg = {}

-- On/off and access
cfg.enabled            = true
cfg.gm_only            = true     -- GM test: only status >= gm_status_min can enter (flip to open)
cfg.hailstone_only     = true     -- new zones are Hailstone-only (rule 2026-12-03): every member needs nms_hailstone
cfg.gm_status_min      = 100      -- GM options on the entry NPC (same as Hold the Line)
cfg.min_level          = 1        -- non-combat, open to all
cfg.allow_group        = true
cfg.max_players        = 6
cfg.party_range        = 150      -- members this close to the entry NPC come along

-- Instance
cfg.zone_short_name    = "vfhollow"    -- the custom library zone
cfg.instance_version   = 0
cfg.instance_minutes   = 120
cfg.keeper_npc_ids     = {}
cfg.page_item_ids      = {}
cfg.page_spots         = { }      -- {x, y, z, h} spots for loose pages
cfg.shuffle_pages      = true

-- Weekly rotation
cfg.reset_weekday      = 3        -- 1 = Sunday, so 3 = Tuesday
cfg.reset_hour         = 10       -- server time
cfg.rotation_start     = "2027-01-05"  -- week 0
cfg.rotation           = { "001", "002", "003", "004", "005", "006", "007", "008" }
cfg.override_bucket    = "hl_set_override"
cfg.keep_set_on_reset  = true     -- a run keeps the set it started with

-- Puzzle rules
cfg.pages_per_run      = 0        -- 0 = every page in the set
cfg.wrong_limit_page   = 3        -- tries before a page crumbles (decided Dec 12)
cfg.on_wrong_limit     = "crumble" -- "crumble" | "return" (no limit effect)
cfg.run_mistake_limit  = 0        -- 0 = off; else the run ends at this many
cfg.allow_practice     = true     -- replays after the paid run

-- Hints
cfg.hints_enabled      = true
cfg.hint_costs         = { 1, 2, 4 }  -- points per tier
cfg.hint_cooldown_sec  = 30
cfg.max_hints_per_run  = 0        -- 0 = no cap

-- Scoring
cfg.points_per_page    = 10
cfg.wrong_penalty      = 3
cfg.perfect_needs      = { no_wrong = true, no_hints = true, no_crumble = true }

-- Rewards (no timer, no leaderboard, no glamour looks: decided Dec 12)
cfg.paid_runs_week     = 1
cfg.currency           = "htl"    -- use Hold the Line's currency from laststand_config
-- Chronal Marks, first finish per character per week. Sized to the event reward rule (user 2026-12-22): Siege rate,
-- ~40 marks per minute at full success. A run is ~20 minutes, so a perfect 8-page run pays 800:
-- 75 per page restored (600) + 200 perfect bonus. Crumbled pages pay nothing, so guessing costs marks too.
cfg.currency_per_run   = 0        -- flat part, paid on any finish
cfg.currency_per_page  = 75       -- per page restored
cfg.currency_perfect_bonus = 200  -- extra for a perfect run (no misses, no hints, no lost pages)
cfg.group_credit       = "present" -- "present" at finish | "all" in instance
cfg.titles = {                    -- perfect runs only
  { id = "page_turner", text = "the Page-Turner",      need = { perfect = 1 } },
  { id = "well_read",   text = "the Well-Read",        need = { perfect_sets = 5 } },
  { id = "archivist",   text = "Archivist",            need = { perfect_sets = 10 } },
  { id = "keeper",      text = "Keeper of Lost Pages", need = { perfect = 25 } },
  { id = "librarian",   text = "the Hollow Librarian", need = { perfect_all = true } },
}

-- Data bucket names
cfg.bucket = {
  perfect_set  = "hl_perfect_",      -- .. setid
  week         = "hl_week_",         -- .. week number
  perfect_sets = "hl_perfect_sets",
  perfect      = "hl_perfect_count",
  best         = "hl_best_",         -- .. setid
  run_prefix   = "hl_run_",          -- .. instance id (run state)
}

cfg.debug = false


cfg.first_npc=1211000       -- 1211000 reserved base (no Curator), +1 librarian, +2 catalogue, +3..+8 shelves, +9..+20 desks
cfg.first_item=984000      -- Loose Page I..XII = 984000-984011
cfg.first_title_set=301000 -- 301000-301004, order of cfg.titles
cfg.zone_id=940            -- vfhollow (Hailstone-only)
cfg.host_npc_id=1210303    -- Herald of Leisure (Bazaar)
cfg.fallback_zone="bazaar" -- where a player with no valid visit is sent
cfg.entry_npc_id=cfg.first_npc
cfg.librarian_npc_id=cfg.first_npc+1
for i=1,6 do cfg.keeper_npc_ids[i]=cfg.first_npc+2+i end
for i=1,12 do cfg.page_item_ids[i]=cfg.first_item+i-1 end
for _,y in ipairs({-65,-23,23,65}) do
    for _,x in ipairs({-60,0,60}) do table.insert(cfg.page_spots,{x+6,y,2,384}) end
end
return cfg
