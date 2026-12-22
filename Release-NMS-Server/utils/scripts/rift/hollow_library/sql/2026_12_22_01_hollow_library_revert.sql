-- Hollow Library revert: removes zone 940 (vfhollow), npc_types 1211000-1211020, items 984000-984011, title sets 301000-301004.
-- Run data lives in data_buckets 'hl_*' (runs, weekly flags, perfect counts, titles); delete them only when removing
-- the event for good: DELETE FROM data_buckets WHERE `key` LIKE 'hl\_%';
-- Characters keep a granted title set in player_titlesets until you also run:
--   DELETE FROM player_titlesets WHERE title_set BETWEEN 301000 AND 301004;
START TRANSACTION;
DELETE FROM zone WHERE zoneidnumber=940 AND short_name='vfhollow';
DELETE FROM npc_types WHERE id BETWEEN 1211000 AND 1211020;
DELETE FROM items WHERE id BETWEEN 984000 AND 984011;
DELETE FROM titles WHERE title_set BETWEEN 301000 AND 301004;
COMMIT;
