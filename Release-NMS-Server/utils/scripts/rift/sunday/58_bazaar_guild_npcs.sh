# Sunday step (run early 12-22, user "yes, remove both at midnight" 12-21): delete the Bazaar spawns of
# Guild_Hall_Porter (1200118, spawn2 3406322) and Guild_Steward (1200124, spawn2 3406321). Runs with the server down,
# so the Bazaar's saved zone state is cleared without moving anyone. NPC rows and spawngroups stay; .d/revert.sql
# puts the two spawns back. Hold the Line: no effect.
RUN_AFTER_FAILURE=1

GUILD_SPAWNS="SELECT COUNT(*) FROM spawn2 s JOIN spawnentry e ON e.spawngroupID=s.spawngroupID WHERE s.zone='bazaar' AND e.npcID IN (1200118,1200124);"

ready() {
	have_file $D/change.sql && have_file $D/revert.sql &&
	echo "  info: guild hall npc spawns in the bazaar now $(db_value "$GUILD_SPAWNS")"
}

apply() {
	apply_sql $D/change.sql
}

verify() {
	[ "$DRY" = 1 ] && return 0
	expect "guild hall npc spawns left" "$(db_value "$GUILD_SPAWNS")" 0
}
