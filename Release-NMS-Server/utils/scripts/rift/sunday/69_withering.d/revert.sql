-- Undo of 69_withering: the Withering spell and its description out (rift_config goes back from its backup)
START TRANSACTION;
DELETE FROM spells_new WHERE id = 44925;
DELETE FROM db_str WHERE type = 6 AND id = 1144925;
COMMIT;
