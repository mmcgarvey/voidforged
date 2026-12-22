# Sunday step: Rune Words phase 2 (user go 2026-12-21). Content for the rune engine staged in phase 1
# (zone/nms_runewords.cpp, needs the box build that carries it): 160 rune items 983000-983159 (Lesser/Greater x
# Loose/Bound for 20 A + 20 B runes, level 65, rings only), 38 effect spells 44930-44967 + descriptions
# 1144930-1144967, Rune Wolves 1210501-1210502, 40 nms_rune_words rows, and empty A/B sockets (3 = A, 4 = B) on the
# 80 rift-tier rings, plus phase 4's nms_rune_drops (39 rows: which Ryzom NPCs drop runes). Players see nothing new: the engine stays off (RuneWords:RuneEnabled false) and nothing drops
# runes yet. GENERATED content: utils/scripts/rift/runewords/gen_runewords.py -> 66_rune_words.d/.
# Items/spells load at server start, so this runs in the Sunday window before the reboot. Client files are built at
# apply time from whatever is live then.
RUN_AFTER_FAILURE=1

PATCH_LINE=' - Behind the scenes: groundwork for The Severed Thread loot (nothing to see yet)'

live_obj() {  # live_obj <manifest path>: the live object file for it
	local m
	m=$(awk -F'\t' -v p="$1" '$1=="F" && $4==p {print $2}' $VF/patch/manifest.txt)
	echo "$VF/patch/objects/${m:0:2}/$m"
}

build_client() {  # build_client <out dir>
	python3 $D/build_client.py $D/client_spells.json $D/dbstr.txt "$(live_obj spells_us.txt)" "$(live_obj dbstr_us.txt)" \
		"$(live_obj Resources/dbstr_us.txt)" "$1"
}

ready() {
	have_file $D/change.sql && have_file $D/revert.sql && have_file $D/dbstr.txt && have_file $D/build_client.py &&
	have_file $D/client_spells.json &&
	have_file "$(live_obj spells_us.txt)" && have_file "$(live_obj dbstr_us.txt)" && have_file "$(live_obj Resources/dbstr_us.txt)" &&
	image_has nms_rune_words &&
	expect "spells_new column count" "$(db_value "SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'spells_new';")" 237 &&
	expect "template spells present" "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id IN (15,145,1744,40,26,60,481,332,3463,267,39,278,752,1221,502,38,348,281,512);')" 19 &&
	expect "wolf template present" "$(db_value "SELECT COUNT(*) FROM npc_types WHERE id = 676 AND name = 'SumDireWolf';")" 1 &&
	expect "item ids free" "$(db_value 'SELECT COUNT(*) FROM items WHERE id BETWEEN 983000 AND 983159;')" 0 &&
	expect "spell ids free" "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id BETWEEN 44930 AND 44969;')" 0 &&
	expect "npc ids free" "$(db_value 'SELECT COUNT(*) FROM npc_types WHERE id IN (1210501,1210502);')" 0 &&
	expect "string ids free" "$(db_value 'SELECT COUNT(*) FROM db_str WHERE type = 6 AND id BETWEEN 1144930 AND 1144969;')" 0 &&
	expect "tier ring sockets 3/4 empty" "$(db_value 'SELECT COUNT(*) FROM items WHERE id BETWEEN 941701 AND 961716 AND MOD(id - 940000, 5000) BETWEEN 1701 AND 1716 AND augslot3type = 0 AND augslot4type = 0;')" 80 &&
	rm -rf /tmp/runewords_check && build_client /tmp/runewords_check >/dev/null && echo "  ok: client files build"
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
	expect "rune items" "$(db_value 'SELECT COUNT(*) FROM items WHERE id BETWEEN 983000 AND 983159 AND reqlevel = 65;')" 160 &&
	expect "rune spells" "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id BETWEEN 44930 AND 44967;')" 38 &&
	expect "no NULL spell text" "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id BETWEEN 44930 AND 44967 AND (name IS NULL OR player_1 IS NULL OR teleport_zone IS NULL OR you_cast IS NULL OR other_casts IS NULL OR cast_on_you IS NULL OR cast_on_other IS NULL OR spell_fades IS NULL);')" 0 &&
	expect "strings" "$(db_value 'SELECT COUNT(*) FROM db_str WHERE type = 6 AND id BETWEEN 1144930 AND 1144967;')" 38 &&
	expect "wolves" "$(db_value 'SELECT COUNT(*) FROM npc_types WHERE id IN (1210501,1210502);')" 2 &&
	expect "rune rows" "$(db_value 'SELECT COUNT(*) FROM nms_rune_words;')" 40 &&
	expect "rune drop rows" "$(db_value 'SELECT COUNT(*) FROM nms_rune_drops;')" 39 &&
	expect "ring sockets" "$(db_value 'SELECT COUNT(*) FROM items WHERE augslot3type = 28 AND augslot4type = 29;')" 80 &&
	expect "client spells in manifest" "$(awk -F'\t' '$1=="F" && $4=="spells_us.txt" {print $2}' $VF/patch/manifest.txt)" "$(md5sum $D/build/spells_us.txt | cut -d' ' -f1)"
}

undo() {
	apply_sql $D/revert.sql
	local old
	old=$(ls -t $VF/patch/manifest_*.bak 2>/dev/null | head -1)
	[ -n "$old" ] && grep -q "Severed Thread loot" $VF/patch/manifest.txt && cp "$old" $VF/patch/manifest.txt && echo "  manifest restored from $(basename $old)"
}
