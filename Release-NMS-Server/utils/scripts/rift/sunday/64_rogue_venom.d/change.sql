-- Rogue tier poisons (user 2026-12-21, ideas sweep item 4, a player's idea): single target only (no AoE), sold on the tier
-- Weaponsmiths next to the ranger arrows with the same unlock. Each vial is a copy of Bite of the Shissar VII (44537):
-- a Rogue-only click buff (copy of spell 22060, 2 hours) whose SPA 419 adds a melee proc (copy of strike 22061).
-- Strike damage is a random roll (formula 123): T1 500-1000, T2 750-1500, T3 1000-2000, T4 1250-2500, T5 1500-3000.
-- Vials have unlimited uses (maxcharges -1) and work from the clicky vault like Bite of the Shissar (the vault keeps
-- permanent beneficial buffs up). No Trade, not Lore. Ids checked free on live 12-21: spells 44913-44922,
-- items 942901/947901/952901/957901/962901, Weaponsmith slot 145, descriptions 1144913/15/17/19/21 (type 6).
START TRANSACTION;
-- T1 Chronal Venom
CREATE TEMPORARY TABLE vs SELECT * FROM spells_new WHERE id = 22061;
UPDATE vs SET id = 44914, name = 'Chronal Venom Strike', effect_base_value1 = -500, max1 = 1000, formula1 = 123;
INSERT INTO spells_new SELECT * FROM vs; DROP TEMPORARY TABLE vs;
CREATE TEMPORARY TABLE vb SELECT * FROM spells_new WHERE id = 22060;
UPDATE vb SET id = 44913, name = 'Chronal Venom', effect_base_value11 = 44914, descnum = 1144913;
INSERT INTO spells_new SELECT * FROM vb; DROP TEMPORARY TABLE vb;
CREATE TEMPORARY TABLE vi SELECT * FROM items WHERE id = 44537;
UPDATE vi SET id = 942901, Name = 'Chronal Venom', lore = 'Chronal Venom', clickeffect = 44913, classes = 256, nodrop = 0,
  loregroup = 0, maxcharges = -1, stacksize = 1, price = 0;
INSERT INTO items SELECT * FROM vi; DROP TEMPORARY TABLE vi;
INSERT INTO merchantlist (merchantid, slot, item, alt_currency_cost, classes_required, bucket_name, bucket_value, bucket_comparison)
  VALUES (1200044, 145, 942901, 15, 256, 'rift_deepest', '75', 2);
INSERT INTO db_str (id, type, value) VALUES (1144913, 6, 'Adds a poison proc to your melee attacks that deals 500 to 1,000 poison damage. Lasts 2 hours, and stays up while the vial sits in your clicky vault.');
-- T2 Tempered Venom
CREATE TEMPORARY TABLE vs SELECT * FROM spells_new WHERE id = 22061;
UPDATE vs SET id = 44916, name = 'Tempered Venom Strike', effect_base_value1 = -750, max1 = 1500, formula1 = 123;
INSERT INTO spells_new SELECT * FROM vs; DROP TEMPORARY TABLE vs;
CREATE TEMPORARY TABLE vb SELECT * FROM spells_new WHERE id = 22060;
UPDATE vb SET id = 44915, name = 'Tempered Venom', effect_base_value11 = 44916, descnum = 1144915;
INSERT INTO spells_new SELECT * FROM vb; DROP TEMPORARY TABLE vb;
CREATE TEMPORARY TABLE vi SELECT * FROM items WHERE id = 44537;
UPDATE vi SET id = 947901, Name = 'Tempered Venom', lore = 'Tempered Venom', clickeffect = 44915, classes = 256, nodrop = 0,
  loregroup = 0, maxcharges = -1, stacksize = 1, price = 0;
INSERT INTO items SELECT * FROM vi; DROP TEMPORARY TABLE vi;
INSERT INTO merchantlist (merchantid, slot, item, alt_currency_cost, classes_required, bucket_name, bucket_value, bucket_comparison)
  VALUES (1200045, 145, 947901, 30, 256, 'rift_deepest', '175', 2);
INSERT INTO db_str (id, type, value) VALUES (1144915, 6, 'Adds a poison proc to your melee attacks that deals 750 to 1,500 poison damage. Lasts 2 hours, and stays up while the vial sits in your clicky vault.');
-- T3 Exalted Venom
CREATE TEMPORARY TABLE vs SELECT * FROM spells_new WHERE id = 22061;
UPDATE vs SET id = 44918, name = 'Exalted Venom Strike', effect_base_value1 = -1000, max1 = 2000, formula1 = 123;
INSERT INTO spells_new SELECT * FROM vs; DROP TEMPORARY TABLE vs;
CREATE TEMPORARY TABLE vb SELECT * FROM spells_new WHERE id = 22060;
UPDATE vb SET id = 44917, name = 'Exalted Venom', effect_base_value11 = 44918, descnum = 1144917;
INSERT INTO spells_new SELECT * FROM vb; DROP TEMPORARY TABLE vb;
CREATE TEMPORARY TABLE vi SELECT * FROM items WHERE id = 44537;
UPDATE vi SET id = 952901, Name = 'Exalted Venom', lore = 'Exalted Venom', clickeffect = 44917, classes = 256, nodrop = 0,
  loregroup = 0, maxcharges = -1, stacksize = 1, price = 0;
INSERT INTO items SELECT * FROM vi; DROP TEMPORARY TABLE vi;
INSERT INTO merchantlist (merchantid, slot, item, alt_currency_cost, classes_required, bucket_name, bucket_value, bucket_comparison)
  VALUES (1200046, 145, 952901, 60, 256, 'rift_deepest', '275', 2);
INSERT INTO db_str (id, type, value) VALUES (1144917, 6, 'Adds a poison proc to your melee attacks that deals 1,000 to 2,000 poison damage. Lasts 2 hours, and stays up while the vial sits in your clicky vault.');
-- T4 Eternal Venom
CREATE TEMPORARY TABLE vs SELECT * FROM spells_new WHERE id = 22061;
UPDATE vs SET id = 44920, name = 'Eternal Venom Strike', effect_base_value1 = -1250, max1 = 2500, formula1 = 123;
INSERT INTO spells_new SELECT * FROM vs; DROP TEMPORARY TABLE vs;
CREATE TEMPORARY TABLE vb SELECT * FROM spells_new WHERE id = 22060;
UPDATE vb SET id = 44919, name = 'Eternal Venom', effect_base_value11 = 44920, descnum = 1144919;
INSERT INTO spells_new SELECT * FROM vb; DROP TEMPORARY TABLE vb;
CREATE TEMPORARY TABLE vi SELECT * FROM items WHERE id = 44537;
UPDATE vi SET id = 957901, Name = 'Eternal Venom', lore = 'Eternal Venom', clickeffect = 44919, classes = 256, nodrop = 0,
  loregroup = 0, maxcharges = -1, stacksize = 1, price = 0;
INSERT INTO items SELECT * FROM vi; DROP TEMPORARY TABLE vi;
INSERT INTO merchantlist (merchantid, slot, item, alt_currency_cost, classes_required, bucket_name, bucket_value, bucket_comparison)
  VALUES (1200047, 145, 957901, 120, 256, 'rift_deepest', '375', 2);
INSERT INTO db_str (id, type, value) VALUES (1144919, 6, 'Adds a poison proc to your melee attacks that deals 1,250 to 2,500 poison damage. Lasts 2 hours, and stays up while the vial sits in your clicky vault.');
-- T5 Timeless Venom
CREATE TEMPORARY TABLE vs SELECT * FROM spells_new WHERE id = 22061;
UPDATE vs SET id = 44922, name = 'Timeless Venom Strike', effect_base_value1 = -1500, max1 = 3000, formula1 = 123;
INSERT INTO spells_new SELECT * FROM vs; DROP TEMPORARY TABLE vs;
CREATE TEMPORARY TABLE vb SELECT * FROM spells_new WHERE id = 22060;
UPDATE vb SET id = 44921, name = 'Timeless Venom', effect_base_value11 = 44922, descnum = 1144921;
INSERT INTO spells_new SELECT * FROM vb; DROP TEMPORARY TABLE vb;
CREATE TEMPORARY TABLE vi SELECT * FROM items WHERE id = 44537;
UPDATE vi SET id = 962901, Name = 'Timeless Venom', lore = 'Timeless Venom', clickeffect = 44921, classes = 256, nodrop = 0,
  loregroup = 0, maxcharges = -1, stacksize = 1, price = 0;
INSERT INTO items SELECT * FROM vi; DROP TEMPORARY TABLE vi;
INSERT INTO merchantlist (merchantid, slot, item, alt_currency_cost, classes_required, bucket_name, bucket_value, bucket_comparison)
  VALUES (1200048, 145, 962901, 240, 256, 'rift_deepest', '475', 2);
INSERT INTO db_str (id, type, value) VALUES (1144921, 6, 'Adds a poison proc to your melee attacks that deals 1,500 to 3,000 poison damage. Lasts 2 hours, and stays up while the vial sits in your clicky vault.');
COMMIT;
