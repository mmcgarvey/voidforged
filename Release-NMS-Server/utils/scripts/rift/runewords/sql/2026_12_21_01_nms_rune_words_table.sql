-- Rune Words phase 1: the tuning table the zone engine (zone/nms_runewords.cpp) reads.
-- Creates an EMPTY table only. No rows, no items, no spells. Safe to run twice.
-- With no rows (or rule RuneWords:RuneEnabled = false, the default) nothing counts or fires.
--
-- rune_index 1-20 = A runes (triggers), 21-40 = B runes (effects); item ids are derived from
-- rule RuneWords:RuneFirstItemID (983000): id = first + (rune_index - 1) * 4 + (quality - 1) * 2 + bound.
--
-- A rows: trigger_type 1-20 (RuneTrigger in nms_runewords.h), lesser/greater = threshold,
--         lesser_extra/greater_extra = lockout seconds (Desperation only).
-- B rows: effect 0 = cast spell id lesser/greater, effect 1 = swarm pet npc_types id lesser/greater
--         for lesser_extra/greater_extra seconds; target 0 self, 1 current enemy;
--         cooldown_seconds 0 = rule RuneWords:RuneCooldownSeconds.
-- Rows are filled in phase 2 (with items 983000-983159 and spells 44930-44969).

CREATE TABLE IF NOT EXISTS `nms_rune_words` (
  `rune_index`       TINYINT UNSIGNED NOT NULL,
  `name`             VARCHAR(32)      NOT NULL DEFAULT '',
  `trigger_type`     TINYINT UNSIGNED NOT NULL DEFAULT 0,
  `lesser`           BIGINT           NOT NULL DEFAULT 0,
  `greater`          BIGINT           NOT NULL DEFAULT 0,
  `lesser_extra`     BIGINT           NOT NULL DEFAULT 0,
  `greater_extra`    BIGINT           NOT NULL DEFAULT 0,
  `target`           TINYINT UNSIGNED NOT NULL DEFAULT 0,
  `effect`           TINYINT UNSIGNED NOT NULL DEFAULT 0,
  `cooldown_seconds` INT              NOT NULL DEFAULT 0,
  `enabled`          TINYINT UNSIGNED NOT NULL DEFAULT 1,
  PRIMARY KEY (`rune_index`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
