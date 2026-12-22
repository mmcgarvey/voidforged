# Sunday step: Withering at the designed 30% (user 2026-12-22). The tier 501+ Withering champion affix (deep_501, live
# 12-22) uses stock Hand of Decay 11303, -25% healing received. This adds spell 44925 "Withering" (a copy of 11303:
# -30%, hate slot cleared, no resist roll, own messages and description), publishes the client spell file with it,
# and points rift_config's withering.spell at it in both live copies. Runs after the reboot, before the zones boot,
# so every rift loads the new value. Install as ~/voidforged/sunday/queue/69_withering.sh with
# queue/69_withering.d/ (change.sql, revert.sql, dbstr.txt, build_client.py). Client files are built at apply time
# from whatever is live then.
# Hold the Line effect: none (HtL never rolls the tier 501+ pool).
RUN_AFTER_FAILURE=1

PATCH_LINE=' - Rifts 501+: the Withering champion now cuts healing by 30% (it was 25%)'
CONFIGS="lua_modules/rift_config.lua quests/lua_modules/rift_config.lua"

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
	local f
	have_file $D/change.sql && have_file $D/revert.sql && have_file $D/dbstr.txt && have_file $D/build_client.py &&
	have_file "$(live_obj spells_us.txt)" && have_file "$(live_obj dbstr_us.txt)" && have_file "$(live_obj Resources/dbstr_us.txt)" &&
	expect "template spell 11303 present" "$(db_value "SELECT COUNT(*) FROM spells_new WHERE id = 11303 AND name = 'Hand of Decay' AND effectid1 = 120 AND effect_base_value1 = -25;")" 1 &&
	expect "spell id free" "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id = 44925;')" 0 &&
	expect "string id free" "$(db_value 'SELECT COUNT(*) FROM db_str WHERE type = 6 AND id = 1144925;')" 0 || return 1
	for f in $CONFIGS; do
		have_file $RT/$f || return 1
		expect "withering line in $f" "$(grep -c 'spell = 11303,' $RT/$f)" 1 || return 1
	done
	rm -rf /tmp/withering_check && build_client /tmp/withering_check >/dev/null && echo "  ok: client files build"
}

apply() {
	local out=$D/build old new day f m
	rm -rf $out
	build_client $out || return 1
	apply_sql $D/change.sql || return 1
	expect "no NULL text on 44925" "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id = 44925 AND (teleport_zone IS NULL OR you_cast IS NULL OR other_casts IS NULL OR cast_on_you IS NULL OR cast_on_other IS NULL OR spell_fades IS NULL);')" 0 || return 1

	if [ "$DRY" != 1 ]; then
		for f in $CONFIGS; do
			cp -p $RT/$f $RT/$f.bak_${STAMP}_sunday && sed -i 's/spell = 11303, /spell = 44925, /' $RT/$f || return 1
		done
	fi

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
	local f
	[ "$DRY" = 1 ] && return 0  # nothing was applied
	expect "withering spell" "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id = 44925 AND effectid1 = 120 AND effect_base_value1 = -30 AND effectid2 = 254;')" 1 &&
	expect "string" "$(db_value 'SELECT COUNT(*) FROM db_str WHERE type = 6 AND id = 1144925;')" 1 || return 1
	for f in $CONFIGS; do expect "config points at 44925 in $f" "$(grep -c 'spell = 44925,' $RT/$f)" 1 || return 1; done
	expect "client spells in manifest" "$(awk -F'\t' '$1=="F" && $4=="spells_us.txt" {print $2}' $VF/patch/manifest.txt)" "$(md5sum $D/build/spells_us.txt | cut -d' ' -f1)"
}

undo() {
	local f old
	apply_sql $D/revert.sql
	for f in $CONFIGS; do
		[ -e $RT/$f.bak_${STAMP}_sunday ] && cp -p $RT/$f.bak_${STAMP}_sunday $RT/$f && echo "  restored $f"
	done
	old=$(ls -t $VF/patch/manifest_*.bak 2>/dev/null | head -1)
	[ -n "$old" ] && grep -q "Withering champion now cuts healing" $VF/patch/manifest.txt && cp "$old" $VF/patch/manifest.txt && echo "  manifest restored from $(basename $old)"
}
