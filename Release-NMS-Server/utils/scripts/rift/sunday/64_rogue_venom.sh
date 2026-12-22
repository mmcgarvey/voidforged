# Sunday step: Rogue tier poisons (user 2026-12-21, ideas sweep item 4, a player's idea). Five Rogue-only vials on the tier
# Weaponsmiths 1200044-48 (slot 145, beside the ranger arrows, same rift_deepest unlock, 15/30/60/120/240 shards). Each is
# a copy of Bite of the Shissar VII: a 2-hour click buff adding a single-target poison proc, unlimited uses, and it stays up
# from the clicky vault. Strike damage T1 500-1000 ... T5 1500-3000 (random roll). Items load at server start, so this runs
# in the Sunday window before the reboot. Install as ~/voidforged/sunday/queue/64_rogue_venom.sh with
# queue/64_rogue_venom.d/ (change.sql, revert.sql, dbstr.txt, build_client.py). Client files are built at apply time
# from whatever is live then (after 61_angling_client and 63_riftshot_setcrit).
RUN_AFTER_FAILURE=1

PATCH_LINE=' - Rogues: new poison vials on the tier Weaponsmiths, beside the arrows (they work from the clicky vault)'

live_obj() {  # live_obj <manifest path>: the live object file for it
	local m
	m=$(awk -F'\t' -v p="$1" '$1=="F" && $4==p {print $2}' $VF/patch/manifest.txt)
	echo "$VF/patch/objects/${m:0:2}/$m"
}

build_client() {  # build_client <out dir>
	python3 $D/build_client.py $D/dbstr.txt "$(live_obj spells_us.txt)" "$(live_obj dbstr_us.txt)" \
		"$(live_obj Resources/dbstr_us.txt)" "$1"
}

ready() {
	have_file $D/change.sql && have_file $D/revert.sql && have_file $D/dbstr.txt && have_file $D/build_client.py &&
	have_file "$(live_obj spells_us.txt)" && have_file "$(live_obj dbstr_us.txt)" && have_file "$(live_obj Resources/dbstr_us.txt)" &&
	expect "template spells 22060/22061 present" "$(db_value "SELECT COUNT(*) FROM spells_new WHERE (id = 22060 AND effectid11 = 419 AND effect_base_value11 = 22061) OR (id = 22061 AND name = 'Bite of the Shissar Poison Strike VII');")" 2 &&
	expect "template item 44537 present" "$(db_value "SELECT COUNT(*) FROM items WHERE id = 44537 AND clickeffect = 22060;")" 1 &&
	expect "spell ids free" "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id BETWEEN 44913 AND 44922;')" 0 &&
	expect "item ids free" "$(db_value 'SELECT COUNT(*) FROM items WHERE id IN (942901,947901,952901,957901,962901);')" 0 &&
	expect "vendor slot 145 free" "$(db_value 'SELECT COUNT(*) FROM merchantlist WHERE merchantid BETWEEN 1200044 AND 1200048 AND slot = 145;')" 0 &&
	expect "string ids free" "$(db_value 'SELECT COUNT(*) FROM db_str WHERE type = 6 AND id IN (1144913,1144915,1144917,1144919,1144921);')" 0 &&
	rm -rf /tmp/venom_check && build_client /tmp/venom_check >/dev/null && echo "  ok: client files build"
}

apply() {
	local out=$D/build old new day f m
	rm -rf $out
	build_client $out || return 1
	apply_sql $D/change.sql || return 1

	mkdir -p $out/patch
	for f in spells_us.txt dbstr_us.txt Resources/dbstr_us.txt; do
		m=$(md5sum "$out/$f" | cut -d' ' -f1)
		mkdir -p $out/patch/objects/${m:0:2}
		cp "$out/$f" $out/patch/objects/${m:0:2}/$m
	done
	old=$(grep -m1 $'^version\t' $VF/patch/manifest.txt | cut -f2)
	day=$(TZ=America/Chicago date +%Y.%m.%d)
	if [[ $old == $day.* ]]; then new=$day.$(( ${old##*.} + 1 )); else new=$day.1; fi
	awk -F'\t' -v OFS='\t' -v new=$new -v line="$PATCH_LINE" -v out=$out '
		function fl(p,   cmd, m, s) {
			cmd = "md5sum \"" out "/" p "\" | cut -d\" \" -f1"; cmd | getline m; close(cmd)
			cmd = "stat -c %s \"" out "/" p "\""; cmd | getline s; close(cmd)
			print "F", m, s, p
		}
		$1=="version" { print "version", new; next }
		$1=="F" && ($4=="spells_us.txt" || $4=="dbstr_us.txt" || $4=="Resources/dbstr_us.txt") { fl($4); next }
		$1=="message" && !done && $2 ~ /^Welcome/ {
			print; print "message", "Patch " new ":"; print "message", "CLIENT PATCH REQUIRED: run the patcher before you log in."
			print "message", line; print "message", ""; done=1; next }
		{ print }' $VF/patch/manifest.txt > $out/patch/manifest.txt
	publish_patch $out/patch
}

verify() {
	[ "$DRY" = 1 ] && return 0  # nothing was applied
	expect "venom spells" "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id BETWEEN 44913 AND 44922;')" 10 &&
	expect "venom items" "$(db_value 'SELECT COUNT(*) FROM items WHERE id IN (942901,947901,952901,957901,962901) AND classes = 256 AND maxcharges = -1;')" 5 &&
	expect "vendor rows" "$(db_value 'SELECT COUNT(*) FROM merchantlist WHERE merchantid BETWEEN 1200044 AND 1200048 AND slot = 145;')" 5 &&
	expect "strings" "$(db_value 'SELECT COUNT(*) FROM db_str WHERE type = 6 AND id IN (1144913,1144915,1144917,1144919,1144921);')" 5 &&
	expect "client spells in manifest" "$(awk -F'\t' '$1=="F" && $4=="spells_us.txt" {print $2}' $VF/patch/manifest.txt)" "$(md5sum $D/build/spells_us.txt | cut -d' ' -f1)"
}

undo() {
	apply_sql $D/revert.sql
	local old
	old=$(ls -t $VF/patch/manifest_*.bak 2>/dev/null | head -1)
	[ -n "$old" ] && grep -q "poison vials" $VF/patch/manifest.txt && cp "$old" $VF/patch/manifest.txt && echo "  manifest restored from $(basename $old)"
}
