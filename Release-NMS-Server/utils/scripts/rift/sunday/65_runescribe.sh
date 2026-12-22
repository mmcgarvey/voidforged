# Sunday step (run early 12-22, user "Runescribe at midnight" 12-21, Rune Words phase 3): spawn the Runescribe
# (npc 1210500, Zorai race 10411) beside the Soulbinder in The Void. Runs with the server down so The Void's saved
# zone state can be cleared without moving anyone. Quest files (thevoida/1210500.lua, runewords_text.lua) were copied
# live 12-21. Dormant until Rune Words phase 1 (Wed build) + RuneWords:RuneEnabled. Hold the Line: no effect.
RUN_AFTER_FAILURE=1

ready() {
	have_file $D/2026_12_21_02_runescribe.sql && have_file $D/looks_row.tsv &&
	expect "Herald template npc" "$(db_value 'SELECT COUNT(*) FROM npc_types WHERE id=1210100;')" 1 &&
	echo "  info: runescribe rows now $(db_value 'SELECT COUNT(*) FROM npc_types WHERE id=1210500;')"
}

apply() {
	apply_sql $D/2026_12_21_02_runescribe.sql || return 1
	[ "$DRY" = 1 ] && return 0
	f=$SUNDAY/checks/custom_looks.tsv
	grep -q "^1210500	" $f || cat $D/looks_row.tsv >> $f
}

verify() {
	[ "$DRY" = 1 ] && return 0
	expect "runescribe npc" "$(db_value 'SELECT COUNT(*) FROM npc_types WHERE id=1210500 AND race=10411;')" 1 &&
	expect "runescribe spawn" "$(db_value "SELECT COUNT(*) FROM spawn2 WHERE spawngroupID=1210500 AND zone='thevoida';")" 1 &&
	expect "runescribe NULL text" "$(db_value 'SELECT COUNT(*) FROM npc_types WHERE id=1210500 AND (name IS NULL OR lastname IS NULL OR special_abilities IS NULL);')" 0 &&
	expect "void saved state" "$(db_value 'SELECT COUNT(*) FROM zone_state_spawns WHERE zone_id=459 AND instance_id=0;')" 0
}
