-- User 2026-12-21: remove the guild hall NPCs from the Bazaar (guild halls are paused). Spawn points only;
-- npc_types 1200118/1200124 and their spawngroups stay so they can come back (revert.sql re-inserts the two rows).
START TRANSACTION;
DELETE FROM spawn2 WHERE id IN (3406321, 3406322) AND zone = 'bazaar';
DELETE FROM zone_state_spawns WHERE zone_id = (SELECT zoneidnumber FROM zone WHERE short_name = 'bazaar' LIMIT 1) AND instance_id = 0;
COMMIT;
