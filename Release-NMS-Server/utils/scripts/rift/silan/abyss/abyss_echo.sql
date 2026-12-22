-- Abyss of Ichor (rzabyss 915): Echo of the Past + level floor. Rerunnable.
-- Apply with the zone shut down (#zoneshutdown zone rzabyss): zone state saving restores saved NPCs on boot.
-- The Echo is a copy of the desert Echo (1240999): global Echo_of_the_Past.pl offers the Echo instance; lastname stays empty.
-- Group name 'rzabyss_echo' on purpose: gen_abyss_spawns.py deletes every 'abyss_*' group.
START TRANSACTION;
DELETE s2 FROM spawn2 s2 JOIN spawngroup g ON g.id = s2.spawngroupID WHERE g.name = 'rzabyss_echo';
DELETE se FROM spawnentry se JOIN spawngroup g ON g.id = se.spawngroupID WHERE g.name = 'rzabyss_echo';
DELETE FROM spawngroup WHERE name = 'rzabyss_echo';
DELETE FROM npc_types WHERE id = 1270999;
CREATE TEMPORARY TABLE nt AS SELECT * FROM npc_types WHERE id = 1240999;
UPDATE nt SET id = 1270999, lastname = '';
INSERT INTO npc_types SELECT * FROM nt; DROP TEMPORARY TABLE nt;
INSERT INTO spawngroup (name, spawn_limit) VALUES ('rzabyss_echo', 0); SET @g = LAST_INSERT_ID();
INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (@g, 1270999, 100);
-- 15 units from the safe point (-192.8, 1471.5, 63.3), like every other zone's Echo
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid)
VALUES (@g, 'rzabyss', 0, -177.8, 1471.5, 63.3, 384, 60, 0, 0);
UPDATE zone SET min_level = 65 WHERE short_name = 'rzabyss';   -- same floor as Silan; the script gate does the rest
DELETE FROM zone_state_spawns WHERE zone_id = 915 AND instance_id = 0;
COMMIT;
