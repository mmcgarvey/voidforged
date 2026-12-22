-- Salvage Run: remove everything 2026_12_22_02_salvage_run.sql adds. Character buckets sr_* and
-- vf_contract_* run buckets stay (they expire or can be deleted to remove the event for good).
START TRANSACTION;
DELETE FROM npc_types WHERE id BETWEEN 1210900 AND 1210909;
DELETE FROM items WHERE id BETWEEN 985100 AND 985102;
DELETE FROM spells_new WHERE id BETWEEN 44990 AND 44991;
DELETE FROM titles WHERE title_set BETWEEN 300710 AND 300713;
DELETE FROM zone WHERE short_name='qeynos' AND version=65;
DELETE FROM zone WHERE short_name='freportw' AND version=65;
COMMIT;
