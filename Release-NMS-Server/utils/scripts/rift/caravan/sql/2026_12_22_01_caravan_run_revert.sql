-- Caravan Run: remove everything 2026_12_22_01_caravan_run.sql installs (npc 1210700-1210708, ecommons v64).
-- First make sure no run is open: Herald "caravan close <id>" for any, or wait out the 1 h instance timer.
START TRANSACTION;
DELETE FROM npc_types WHERE id BETWEEN 1210700 AND 1210708;
DELETE FROM zone WHERE zoneidnumber=22 AND short_name='ecommons' AND version=64;
COMMIT;
-- Run data lives in data_buckets 'vf_caravan_*'. Owed pay is 'vf_caravan_pay_<charid>' (30-day TTL): pay or
-- reconcile those before deleting the buckets, and only delete them if the event is being removed for good:
-- DELETE FROM data_buckets WHERE `key` LIKE 'vf\_caravan\_%';
