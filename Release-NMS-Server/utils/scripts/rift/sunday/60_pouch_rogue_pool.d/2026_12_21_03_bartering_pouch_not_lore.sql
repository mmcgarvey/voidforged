-- Ideas sweep 2026-12-21 item 5 (Vonova, user "go ahead and change"): Belt Pouches of Bartering (500031, 100 slots,
-- sold by Collector_of_Curios for ~28,571 pp) is no longer Lore, so a character can own more than one.
-- Was loregroup -1. Items load into shared memory: live at the next server restart. Back up first.
-- Revert: UPDATE items SET loregroup = -1 WHERE id = 500031;
UPDATE items SET loregroup = 0 WHERE id = 500031 AND loregroup = -1;
