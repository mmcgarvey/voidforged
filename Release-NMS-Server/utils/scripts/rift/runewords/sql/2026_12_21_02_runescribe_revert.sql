-- Removes the Runescribe (phase 3). Then #zoneshutdown thevoida and delete quests/thevoida/1210500.lua.
START TRANSACTION;
DELETE FROM spawn2     WHERE spawngroupID = 1210500;
DELETE FROM spawnentry WHERE spawngroupID = 1210500;
DELETE FROM spawngroup WHERE id = 1210500;
DELETE FROM npc_types  WHERE id = 1210500;
DELETE FROM zone_state_spawns WHERE zone_id = 459 AND instance_id = 0;
COMMIT;
