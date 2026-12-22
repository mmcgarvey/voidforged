-- Riftshot I-V (44430-44434): spell nuke -> archery skill attack (user 2026-12-21, bug sweep 2026-12-21.md item 4).
-- Before: SPA 0 direct damage -700..-2100, corruption resist, so it scaled off spell crit / spell damage (wizard
-- multiclass got more out of it than rangers). After: SPA 193 skill attack, skill 7 Archery, weapon damage
-- 28/41/55/69/82 (half a Hail of Arrows arrow per tier), limit 10000 = always hits, no resist.
-- It now scales off archery skill, archery crits, ranger double damage and bow stats. Beam shape is unchanged.
-- Same values as gen_weapon_procs.py; descriptions as gen_spell_descriptions.py.
-- Spells load at boot: live after the next restart. Client text (spells_us.txt + dbstr) goes in a Sunday patch.
-- Undo: 2026_12_21_01_riftshot_archery_revert.sql

START TRANSACTION;

DROP TABLE IF EXISTS spells_new_bak_2026_12_21_riftshot;
CREATE TABLE spells_new_bak_2026_12_21_riftshot AS SELECT * FROM spells_new WHERE id BETWEEN 44430 AND 44434;
DROP TABLE IF EXISTS db_str_bak_2026_12_21_riftshot;
CREATE TABLE db_str_bak_2026_12_21_riftshot AS SELECT * FROM db_str WHERE type = 6 AND id BETWEEN 1144430 AND 1144434;

UPDATE spells_new SET effectid1 = 193, effect_limit_value1 = 10000, max1 = 0, formula1 = 100, resisttype = 0, skill = 7,
    effect_base_value1 = CASE id WHEN 44430 THEN 28 WHEN 44431 THEN 41 WHEN 44432 THEN 55 WHEN 44433 THEN 69 WHEN 44434 THEN 82 END
WHERE id BETWEEN 44430 AND 44434;

UPDATE db_str SET value = CONCAT('The arrow tears a rift through your target and every enemy in a line behind it: a bow strike with ',
    CASE id WHEN 1144430 THEN '28' WHEN 1144431 THEN '41' WHEN 1144432 THEN '55' WHEN 1144433 THEN '69' WHEN 1144434 THEN '82' END,
    ' weapon damage that always hits. Uses your archery skill and archery critical hits.')
WHERE type = 6 AND id BETWEEN 1144430 AND 1144434;

-- Expect 5 rows each, effectid1 193, skill 7
SELECT id, name, effectid1, effect_base_value1, effect_limit_value1, resisttype, skill, targettype FROM spells_new WHERE id BETWEEN 44430 AND 44434;
SELECT id, value FROM db_str WHERE type = 6 AND id BETWEEN 1144430 AND 1144434;

COMMIT;
