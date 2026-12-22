-- Rune Words phase 4: which NPCs give runes (read by zone/nms_runewords.cpp, one zone's rows per zone process).
-- npc_name = the NPC's clean name (underscores as spaces); items = comma list of loose rune item ids, one picked
-- at random; chance = percent per kill (corpse item); first_kill = 1: once per character, given to every
-- credited player instead (bucket rw_first_<zone>_<name>). Rerunnable.
CREATE TABLE IF NOT EXISTS nms_rune_drops (
  id          INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
  zone        VARCHAR(32)  NOT NULL,
  npc_name    VARCHAR(64)  NOT NULL,
  chance      DOUBLE       NOT NULL DEFAULT 0,
  items       VARCHAR(255) NOT NULL DEFAULT '',
  first_kill  TINYINT UNSIGNED NOT NULL DEFAULT 0,
  enabled     TINYINT UNSIGNED NOT NULL DEFAULT 1,
  note        VARCHAR(64)  NOT NULL DEFAULT '',
  KEY zone_idx (zone)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
