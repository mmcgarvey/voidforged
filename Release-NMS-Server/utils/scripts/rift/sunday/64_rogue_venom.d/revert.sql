-- Undo change.sql (Rogue tier poisons). Bought vials vanish from inventories/vaults when the item rows go: run before
-- anyone buys one, or also clear them: DELETE FROM inventory WHERE item_id IN (942901,947901,952901,957901,962901); (and
-- character_nms_vault). Buffs already on players fade on their own (2 hours).
START TRANSACTION;
DELETE FROM merchantlist WHERE merchantid BETWEEN 1200044 AND 1200048 AND slot = 145 AND item IN (942901,947901,952901,957901,962901);
DELETE FROM items WHERE id IN (942901,947901,952901,957901,962901);
DELETE FROM spells_new WHERE id BETWEEN 44913 AND 44922;
DELETE FROM db_str WHERE type = 6 AND id IN (1144913,1144915,1144917,1144919,1144921);
COMMIT;
