-- Withering (spell 44925): the tier 501+ Withering champion affix's debuff, healing received -30% (user 2026-12-22).
-- A copy of Hand of Decay 11303 (-25% heal received + hate) with the heal cut at 30%, the hate slot cleared, no resist
-- roll, and its own name, messages and description. Spells load at server start; this runs before the zones boot.
START TRANSACTION;
CREATE TEMPORARY TABLE wi SELECT * FROM spells_new WHERE id = 11303;
UPDATE wi SET id = 44925, name = 'Withering', descnum = 1144925, resisttype = 0,
  effect_base_value1 = -30, effect_limit_value1 = 0, max1 = 0,
  effectid2 = 254, effect_base_value2 = 0, effect_limit_value2 = 0, max2 = 0,
  you_cast = '', other_casts = '', teleport_zone = '',
  cast_on_you = 'The void withers you. Healing finds you weaker.', cast_on_other = ' withers in the void.',
  spell_fades = 'The withering passes.';
INSERT INTO spells_new SELECT * FROM wi;
DROP TEMPORARY TABLE wi;
DELETE FROM db_str WHERE type = 6 AND id = 1144925;
INSERT INTO db_str (id, type, value) VALUES
(1144925, 6, 'Healing you receive is 30% weaker while you stay near a Withering rift champion.');
COMMIT;
