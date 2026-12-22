-- We Still Keep the Gate (Abyss of Ichor, zone 915). GPT draft (Ryzom folder, Task 6), placed by Claude 2026-12-21.
-- Ids match abyss/gen_abyss_quest.py / abyss_quest.sql. Points sit on live Abyss spawn points; the cave floor is ~62.
-- TODO(rune): no rewards; the Severed Thread Flag (bucket abyss_severed_thread_flag) is the only grant.
return {
    enabled = true, task_id = nil, zone_id = 915,   -- journal stays off (no task id)
    bind = { -200.0, 1470.0, 63.3, 0 },             -- the Last Watch
    witherings = { 914, 605.0, -3040.0, 487.8, 0 }, -- the Ichor guide at the Witherings descent
    -- npc type ids spawned by abyss_fight.lua (chain and anchor are noncombat props)
    npcs = { chain = 1270940, anchor = 1270941, mason = 1270942, carrier = 1270943, mimic = 1270944,
             hand = 1270945, guard = 1270946 },
    -- {x,y,z,h}. "<fight>_<role>" wins over "<role>" (both fights use a carrier, in different places).
    spawns = {
        mason = { -5.0, 763.0, 61.9, 128 },        -- patrol door (latch at 49, 695)
        guard = { -40.0, 860.0, 63.2, 128 },
        mason_carrier = { -143.0, 688.0, 61.2, 128 },
        chain = { 210.0, -1770.0, 61.2, 0 },       -- Binding Gate centre: the whole arena + retreat within credit range
        carrier = { 270.0, -1640.0, 59.2, 0 },     -- by the sealed gate / brace side
        mimic = { 350.0, -1830.0, 61.6, 0 },       -- tugging at the return lens
        hand = { 190.0, -1780.0, 61.2, 0 },
        anchor = { 57.0, -1944.0, 61.7, 0 },       -- the false passage
        retreat = { 70.0, -1930.0, 61.7, 0 },
    },
    marker_range = 40, credit_range = 350,
    attempt_seconds = 900, check_ms = 5000,        -- 15 min limit; wipe check every 5 s
    copy_hp = 70, retreat_hp = 35,                 -- Hand: steals a voice at 70%, retreats into the copy at 35%
    goo_radius = 30, goo_damage = 3000, pulse_ms = 3000, repair_heal = 15000,
    damage_spell = 65535, damage_skill = 0,        -- SPELL_UNKNOWN: plain damage from the Hand
}
