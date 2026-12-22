# Sunday step (run early 12-22, user "apply all 5" 12-21, ideas sweep): Belt Pouches of Bartering (500031) no longer Lore,
# and Rogue pool version 3 (class 9 spell_poison_pct 1-4). Both load at server start. Each part is skipped if already
# applied. Patch note lines live in 63_riftshot_setcrit. Install as ~/voidforged/sunday/queue/60_pouch_rogue_pool.sh
# with queue/60_pouch_rogue_pool.d/ (the two SQL files).
RUN_AFTER_FAILURE=1

POOL_SQL="SELECT COUNT(*) FROM dynamic_affix_pool WHERE class_id=9 AND affix='spell_poison_pct' AND added_version=3;"

ready() {
	have_file $D/2026_12_21_03_bartering_pouch_not_lore.sql && have_file $D/2026_12_21_rogue_poison_pool_v3.sql &&
	expect "pouch row" "$(db_value 'SELECT COUNT(*) FROM items WHERE id=500031;')" 1 &&
	expect_at_least "pool version now" "$(db_value 'SELECT MAX(added_version) FROM dynamic_affix_pool;')" 2 &&
	echo "  info: pouch loregroup $(db_value 'SELECT loregroup FROM items WHERE id=500031;'), rogue v3 rows $(db_value "$POOL_SQL")"
}

apply() {
	apply_sql $D/2026_12_21_03_bartering_pouch_not_lore.sql || return 1
	if [ "$(db_value "$POOL_SQL")" != 0 ]; then echo "  rogue pool v3 row already there, skipped"
	else apply_sql $D/2026_12_21_rogue_poison_pool_v3.sql || return 1; fi
}

verify() {
	[ "$DRY" = 1 ] && return 0
	expect "pouch not Lore" "$(db_value 'SELECT loregroup FROM items WHERE id=500031;')" 0 &&
	expect "rogue v3 row" "$(db_value "$POOL_SQL")" 1 &&
	expect "pool version" "$(db_value 'SELECT MAX(added_version) FROM dynamic_affix_pool;')" 3
}
