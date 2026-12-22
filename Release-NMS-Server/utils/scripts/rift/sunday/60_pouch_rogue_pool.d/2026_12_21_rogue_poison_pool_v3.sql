-- Pool version 3 (user 2026-12-21, ideas sweep item 2, Vonova): Rogue (class 9) can roll spell_poison_pct 1-4
-- ("of Venom", same range as the hybrids). Their Strike of Venom set procs are poison resist type, so it boosts them.
-- Items keep the pool version they were bought with (dyn_pv), so owned items do not change. No C++ needed: the
-- affix already exists. The same day's C++ change (weapon skill % lines also add damage) needs no SQL.
-- Revert (only before any v3 item has been sold): 2026_12_21_rogue_poison_pool_v3_revert.sql
START TRANSACTION;
INSERT INTO dynamic_affix_pool (class_id, affix, guaranteed, weight, min_value, max_value, slot_mask, added_version, retired_version) VALUES
(9, 'spell_poison_pct', 0, 100, 1, 4, 0, 3, 0);
COMMIT;
