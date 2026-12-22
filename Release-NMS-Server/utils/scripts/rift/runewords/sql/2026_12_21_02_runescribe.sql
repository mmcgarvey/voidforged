-- Rune Words phase 3 (user go 2026-12-21: Ryzom look, beside the Soulbinder, free, spawn now).
-- The Runescribe (npc 1210500) in The Void: binds loose runes into rift-tier rings, lifts them out, reads them.
-- Script: quests/thevoida/1210500.lua + lua_modules/runewords_text.lua. Needs no restart and no client patch:
-- run this, copy the quest files, then reload The Void (#zoneshutdown thevoida, or wait for the Sunday reboot).
-- While RuneWords:RuneEnabled is off it only says the runes are dormant and reads runes handed to it.
-- Uses: npc_types 1210500, spawngroup 1210500 (both checked free 2026-12-21). Rerunnable.
START TRANSACTION;

DELETE FROM spawn2     WHERE spawngroupID = 1210500;
DELETE FROM spawnentry WHERE spawngroupID = 1210500;
DELETE FROM spawngroup WHERE id = 1210500;
DELETE FROM npc_types  WHERE id = 1210500;

-- A copy of the Herald of Events (same immune, stationary Void NPC), with the Kami Envoy's Zorai look (race 10411)
CREATE TEMPORARY TABLE rw_npc SELECT * FROM npc_types WHERE id = 1210100;
UPDATE rw_npc SET id = 1210500, name = 'Runescribe', lastname = 'Rune Words', race = 10411, gender = 1, texture = 0,
  helmtexture = 0, size = 6;
INSERT INTO npc_types SELECT * FROM rw_npc;
DROP TEMPORARY TABLE rw_npc;

-- Beside Soulbinder Ilsara (85, -12), facing the same way
INSERT INTO spawngroup (id, name) VALUES (1210500, 'thevoida_runescribe');
INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (1210500, 1210500, 100);
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime) VALUES
  (1210500, 'thevoida', 0, 85.00, 6.00, 4.20, 420.00, 30);

-- The Void's saved zone state would otherwise bring back the old spawn list without the Runescribe
DELETE FROM zone_state_spawns WHERE zone_id = 459 AND instance_id = 0;

COMMIT;

-- Check: expect 1, 10411, 1
SELECT (SELECT COUNT(*) FROM npc_types WHERE id = 1210500) AS npc,
       (SELECT race FROM npc_types WHERE id = 1210500) AS race,
       (SELECT COUNT(*) FROM spawn2 WHERE spawngroupID = 1210500) AS spawn;
