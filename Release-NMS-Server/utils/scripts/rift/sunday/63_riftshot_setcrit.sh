# Sunday step (run early 12-22 instead of 12-27, user 12-21): Riftshot -> archery strike (spells 44430-44434) and
# armor set damage crit CHANCE -> crit DAMAGE at 2x (armor_set_bonuses), both live DB, then one client patch with
# the Riftshot spell fields + descriptions and the notes for tonight's build (Hail of Arrows, Seb + HtL crash fixes).
# Each SQL part is skipped when it has already been applied (a second run would overwrite its backup table).
# Install as ~/voidforged/sunday/queue/63_riftshot_setcrit.sh with queue/63_riftshot_setcrit.d/
# (the two SQL files + build_client.py). Runs after 61_angling_client, so it builds on that step's spells_us.txt.
RUN_AFTER_FAILURE=1

PATCH_LINES=(
	" - Riftshot is now an archery strike: it scales with your bow and archery skill instead of spell damage (idea from Corpus)"
	" - Damage set bonuses that gave critical hit chance now give critical damage instead (twice the old value). Healing critical chance is unchanged"
	" - Hail of Arrows from the Wildstalker set now lands on its targets (thanks to Bonehead)"
	" - Fixed zone crashes in Siege of Sebilis and Hold the Line"
	" - Changing classes now removes Alternate Advancement abilities your new classes can't use"
	" - Spells from classes you no longer have are set aside instead of filling your spell book, so new spells can be scribed. They come back if you take that class again"
	" - Weapon skill % rolls on Void gear (1H Blunt %, Piercing %, Archery % and the rest) now also add damage for that weapon type"
	" - Rogues can now roll Poison damage % on new Void gear"
	" - Belt Pouches of Bartering are no longer Lore"
)

RS_COLS='effectid1, effect_base_value1, effect_limit_value1, max1, formula1, resisttype, skill'
CHANCE_SQL="SELECT COUNT(*) FROM armor_set_bonuses WHERE affix IN ('melee_crit_chance_pct','archery_crit_chance_pct','spell_crit_chance_pct','dot_crit_chance_pct');"

live_obj() {
	local m
	m=$(awk -F'\t' -v p="$1" '$1=="F" && $4==p {print $2}' $VF/patch/manifest.txt)
	echo "$VF/patch/objects/${m:0:2}/$m"
}

riftshot_done() { [ "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id BETWEEN 44430 AND 44434 AND effectid1=193 AND skill=7;')" = 5 ]; }

build_client() {  # build_client <out dir>
	local old_src=spells_new
	mkdir -p "$1"
	riftshot_done && db_value 'SELECT COUNT(*) FROM spells_new_bak_2026_12_21_riftshot;' >/dev/null 2>&1 && old_src=spells_new_bak_2026_12_21_riftshot
	echo "SELECT column_name FROM information_schema.columns WHERE table_schema='peq' AND table_name='spells_new' ORDER BY ordinal_position;" | dbq > "$1/cols.txt" || return 1
	echo "SELECT id, $RS_COLS FROM spells_new WHERE id BETWEEN 44430 AND 44434;" | dbq > "$1/spells.tsv" || return 1
	echo "SELECT id, $RS_COLS FROM $old_src WHERE id BETWEEN 44430 AND 44434;" | dbq > "$1/old.tsv" || return 1
	echo "SELECT id, type, value FROM db_str WHERE type = 6 AND id BETWEEN 1144430 AND 1144434;" | dbq > "$1/dbstr.tsv" || return 1
	python3 $D/build_client.py "$1/cols.txt" "$1/spells.tsv" "$1/old.tsv" "$1/dbstr.tsv" "$(live_obj spells_us.txt)" \
		"$(live_obj dbstr_us.txt)" "$(live_obj Resources/dbstr_us.txt)" "$1"
}

ready() {
	have_file $D/build_client.py && have_file $D/2026_12_21_01_riftshot_archery.sql && have_file $D/2026_12_21_02_set_crit_chance_to_dmg.sql &&
	have_file "$(live_obj spells_us.txt)" && have_file "$(live_obj dbstr_us.txt)" && have_file "$(live_obj Resources/dbstr_us.txt)" &&
	expect "Riftshot rows" "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id BETWEEN 44430 AND 44434;')" 5 &&
	expect "Riftshot strings" "$(db_value 'SELECT COUNT(*) FROM db_str WHERE type=6 AND id BETWEEN 1144430 AND 1144434;')" 5 &&
	echo "  info: Riftshot $(riftshot_done && echo 'already archery' || echo 'still a spell nuke'), set chance lines $(db_value "$CHANCE_SQL")" &&
	rm -rf /tmp/riftshot_check && build_client /tmp/riftshot_check && echo "  ok: client files build"
}

apply() {
	local out=$D/build old new day f m
	if riftshot_done; then echo "  Riftshot already archery, SQL skipped"; else apply_sql $D/2026_12_21_01_riftshot_archery.sql || return 1; fi
	if [ "$(db_value "$CHANCE_SQL")" = 0 ]; then echo "  set crit chance already converted, SQL skipped"
	else apply_sql $D/2026_12_21_02_set_crit_chance_to_dmg.sql || return 1; fi
	rm -rf $out
	build_client $out || return 1
	mkdir -p $out/patch
	for f in spells_us.txt dbstr_us.txt Resources/dbstr_us.txt; do
		m=$(md5sum "$out/$f" | cut -d' ' -f1)
		mkdir -p $out/patch/objects/${m:0:2}
		cp "$out/$f" $out/patch/objects/${m:0:2}/$m
	done
	old=$(grep -m1 $'^version\t' $VF/patch/manifest.txt | cut -f2)
	day=$(TZ=America/Chicago date +%Y.%m.%d)
	if [[ $old == $day.* ]]; then new=$day.$(( ${old##*.} + 1 )); else new=$day.1; fi
	printf '%s\n' "${PATCH_LINES[@]}" > $out/lines.txt
	awk -F'\t' -v OFS='\t' -v new=$new -v out=$out '
		function fl(p,   cmd, m, s) {
			cmd = "md5sum \"" out "/" p "\" | cut -d\" \" -f1"; cmd | getline m; close(cmd)
			cmd = "stat -c %s \"" out "/" p "\""; cmd | getline s; close(cmd)
			print "F", m, s, p
		}
		$1=="version" { print "version", new; next }
		$1=="F" && ($4=="spells_us.txt" || $4=="dbstr_us.txt" || $4=="Resources/dbstr_us.txt") { fl($4); next }
		$1=="message" && !done && $2 ~ /^Welcome/ {
			print; print "message", "Patch " new ":"; print "message", "CLIENT PATCH REQUIRED: run the patcher before you log in."
			while ((getline l < (out "/lines.txt")) > 0) print "message", l
			print "message", ""; done=1; next }
		{ print }' $VF/patch/manifest.txt > $out/patch/manifest.txt
	publish_patch $out/patch
}

verify() {
	[ "$DRY" = 1 ] && return 0
	expect "Riftshot is archery" "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id BETWEEN 44430 AND 44434 AND effectid1=193 AND skill=7 AND resisttype=0;')" 5 &&
	expect "Riftshot NULL text" "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id BETWEEN 44430 AND 44434 AND (name IS NULL OR player_1 IS NULL OR you_cast IS NULL OR other_casts IS NULL OR cast_on_you IS NULL OR cast_on_other IS NULL OR spell_fades IS NULL);')" 0 &&
	expect "set crit chance lines left" "$(db_value "$CHANCE_SQL")" 0 &&
	expect "heal crit lines kept" "$(db_value "SELECT COUNT(*) FROM armor_set_bonuses WHERE affix='heal_crit_chance_pct';")" 15 &&
	expect "set rows removed" "$(db_value 'SELECT (SELECT COUNT(*) FROM armor_set_bonuses_bak_2026_12_21_critdmg) - (SELECT COUNT(*) FROM armor_set_bonuses);')" 20 &&
	expect "patch notes" "$(grep -c "Riftshot is now an archery strike" $VF/patch/manifest.txt)" 1 &&
	expect "client spells in manifest" "$(awk -F'\t' '$1=="F" && $4=="spells_us.txt" {print $2}' $VF/patch/manifest.txt)" "$(md5sum $D/build/spells_us.txt | cut -d' ' -f1)"
}

undo() {  # client patch only: the SQL is committed; its _revert.sql files are in utils/scripts/rift/sql
	local old
	old=$(ls -t $VF/patch/manifest_*.bak 2>/dev/null | head -1)
	[ -n "$old" ] && grep -q "Riftshot is now an archery strike" $VF/patch/manifest.txt && cp "$old" $VF/patch/manifest.txt && echo "  manifest restored from $(basename $old)"
}
