-- Armor set bonuses: damage crit CHANCE lines -> crit DAMAGE at 2x the value (user 2026-12-21, after bug sweep
-- 2026-12-21.md item 3: crit chance sits at the 50 dynamic cap / 100% bow crits, so the lines did nothing).
--   melee_crit_chance_pct, archery_crit_chance_pct -> melee_crit_dmg_pct ("Physical Crit Damage %", also bow crits,
--                                                     zone/mob.cpp GetCritDmgMod all-skills slot)
--   spell_crit_chance_pct -> spell_crit_dmg_pct,  dot_crit_chance_pct -> dot_crit_dmg_pct
-- heal_crit_chance_pct is NOT touched (user: leave healing for now). Worn spells (Cleave, Divine Insight) untouched.
-- Where the same set + piece count already has the crit damage line (Wizard, Necro, Berserker visible sets), 2x the
-- chance is added onto it; Ranger's archery + melee chance lines merge into one Physical Crit Damage line.
-- Expect (dry run 12-21 on a temporary shadow copy of live): 81 chance lines gone; 15 existing damage lines raised
-- (classes 11/12/16); 61 converted in place; 20 rows removed; heal_crit lines still 15. Live had 884 rows.
-- Crit damage has no dynamic cap live (Custom:DynamicItemPctCap 0).
-- Set bonuses load at zone boot: live after the next restart. Undo: 2026_12_21_02_set_crit_chance_to_dmg_revert.sql
-- Repo sources (class_sets.json, tier_gear.json nonvis_bonuses) changed to match at tier 1; a regenerate can differ
-- by 1 point on some tiers (rounding of tier 1 x multiplier) - this file doubles the live values exactly.

DROP TABLE IF EXISTS armor_set_bonuses_bak_2026_12_21_critdmg;
CREATE TABLE armor_set_bonuses_bak_2026_12_21_critdmg AS SELECT * FROM armor_set_bonuses;

START TRANSACTION;

CREATE TEMPORARY TABLE critconv AS
SELECT set_id, min_pieces, class_mask,
       CASE affix WHEN 'spell_crit_chance_pct' THEN 'spell_crit_dmg_pct'
                  WHEN 'dot_crit_chance_pct'   THEN 'dot_crit_dmg_pct'
                  ELSE 'melee_crit_dmg_pct' END AS tgt,
       2 * SUM(stat_value) AS add_v, MIN(id) AS first_id, 0 AS has_tgt
FROM armor_set_bonuses
WHERE affix IN ('melee_crit_chance_pct', 'archery_crit_chance_pct', 'spell_crit_chance_pct', 'dot_crit_chance_pct')
GROUP BY set_id, min_pieces, class_mask, tgt;

UPDATE critconv c JOIN armor_set_bonuses b
  ON b.set_id = c.set_id AND b.min_pieces = c.min_pieces AND b.class_mask = c.class_mask AND b.affix = c.tgt
SET c.has_tgt = 1;

-- Sets that already carry the damage line: add onto it
UPDATE armor_set_bonuses b JOIN critconv c
  ON b.set_id = c.set_id AND b.min_pieces = c.min_pieces AND b.class_mask = c.class_mask AND b.affix = c.tgt
SET b.stat_value = b.stat_value + c.add_v
WHERE c.has_tgt = 1;

-- The rest: turn the first chance line into the damage line
UPDATE armor_set_bonuses b JOIN critconv c ON b.id = c.first_id
SET b.affix = c.tgt, b.stat_value = c.add_v
WHERE c.has_tgt = 0;

DELETE FROM armor_set_bonuses
WHERE affix IN ('melee_crit_chance_pct', 'archery_crit_chance_pct', 'spell_crit_chance_pct', 'dot_crit_chance_pct');

-- Checks: 0 damage-type chance lines left, heal lines still 15, damage lines by class/tier
SELECT COUNT(*) AS chance_lines_left FROM armor_set_bonuses
WHERE affix IN ('melee_crit_chance_pct', 'archery_crit_chance_pct', 'spell_crit_chance_pct', 'dot_crit_chance_pct');
SELECT COUNT(*) AS heal_crit_lines FROM armor_set_bonuses WHERE affix = 'heal_crit_chance_pct';
SELECT (SELECT COUNT(*) FROM armor_set_bonuses_bak_2026_12_21_critdmg) - (SELECT COUNT(*) FROM armor_set_bonuses) AS rows_removed;
SELECT set_id % 100 AS cls, min_pieces, affix, GROUP_CONCAT(CONCAT(set_id, '=', stat_value) ORDER BY set_id SEPARATOR ' ') AS vals
FROM armor_set_bonuses WHERE affix IN ('melee_crit_dmg_pct', 'spell_crit_dmg_pct', 'dot_crit_dmg_pct')
GROUP BY cls, min_pieces, affix ORDER BY cls, min_pieces, affix;

DROP TEMPORARY TABLE critconv;
COMMIT;
