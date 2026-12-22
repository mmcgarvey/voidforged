-- Paradox Hunt: remove everything 2026_12_22_01_paradox_hunt.sql adds. Character buckets ph_* and
-- vf_contract_hunt_pay_* stay (delete them only to remove the event for good); items already handed
-- out stay in inventories until deleted from the items table below.
START TRANSACTION;
DELETE FROM npc_types WHERE id BETWEEN 1210800 AND 1210811;
DELETE FROM items WHERE id BETWEEN 985000 AND 985055;
DELETE FROM spells_new WHERE id BETWEEN 44980 AND 44989;
DELETE FROM titles WHERE title_set BETWEEN 300700 AND 300708;
DELETE FROM zone WHERE short_name='dreadlands' AND version=64;
DELETE FROM zone WHERE short_name='swampofnohope' AND version=64;
DELETE FROM zone WHERE short_name='burningwood' AND version=64;
DELETE FROM zone WHERE short_name='eastwastes' AND version=64;
DELETE FROM zone WHERE short_name='firiona' AND version=64;
DELETE FROM zone WHERE short_name='overthere' AND version=64;
COMMIT;
