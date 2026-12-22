# Sunday step (DRAFT, not queued): client files for The Hollow Library, zone 940 vfhollow (non-combat lore puzzle,
# utils/scripts/rift/hollow_library). vfhollow.eqg + vfhollow.zon, built by hollow_library/build_zone.py from the user's
# own zone kit (procedural geometry, PIL-drawn textures: no outside art, nothing to credit). The same build as the
# server's maps/base/vfhollow.map (md5s in hollow_library/INSTALL.md).
# Zone files ship to everyone through the RoF2 patcher (Hailstone reads the RoF2 folder); only Hailstone can enter
# (rule 12-03; the library checks nms_hailstone on entry and hailstone_gate sends RoF2 clients home). The zone stays
# GM-only (zone.min_status 100 + hollow_library_config gm_only) until the user opens it, so the note is generic.
# Needs: install SQL 2026_12_22_01_hollow_library.sql applied first (zone row 940). Number 74 is a draft: renumber to
# fit the box queue. Install as ~/voidforged/sunday/queue/74_hollow_library.sh with 74_hollow_library.d/ (files/,
# files.md5). Binaries are not in git: copy files/ from C:\NMS\riftzones\zonekit\out\vfhollow\ (the .eqg and .zon only).
# Hold the Line effect: none (client files only).
RUN_AFTER_FAILURE=1

PATCH_LINE=' - New zone files for an upcoming event (Hailstone players; nothing to do yet)'

ready() {
	have_file $D/files.md5 || return 1
	(cd $D/files && md5sum -c --quiet ../files.md5) || { echo "  files/ does not match files.md5"; return 1; }
	expect "zone row 940 vfhollow exists" "$(db_value "SELECT COUNT(*) FROM zone WHERE zoneidnumber=940 AND short_name='vfhollow';")" 1 &&
	expect "zone files not yet in the manifest" "$(grep -cE $'^F\t[0-9a-f]+\t[0-9]+\tvfhollow\\.(eqg|zon)$' $VF/patch/manifest.txt)" 0 &&
	echo "  ok: $(ls $D/files | wc -l) files, $(du -sh $D/files | cut -f1)"
}

apply() {
	local out=$D/build f m s old new day
	rm -rf $out && mkdir -p $out
	: > $D/flines.txt
	for f in $D/files/*; do
		m=$(md5sum < "$f" | cut -d' ' -f1); s=$(stat -c %s "$f")
		mkdir -p $out/objects/${m:0:2} && cp "$f" $out/objects/${m:0:2}/$m
		printf 'F\t%s\t%s\t%s\n' "$m" "$s" "$(basename "$f")" >> $D/flines.txt
	done
	old=$(grep -m1 $'^version\t' $VF/patch/manifest.txt | cut -f2)
	day=$(TZ=America/Chicago date +%Y.%m.%d)
	if [[ $old == $day.* ]]; then new=$day.$(( ${old##*.} + 1 )); else new=$day.1; fi
	awk -F'\t' -v OFS='\t' -v new=$new -v line="$PATCH_LINE" -v ff="$D/flines.txt" '
		BEGIN { while ((getline fl < ff) > 0) { split(fl, a, "\t"); ship[a[4]] = fl } }
		$1=="version" { print "version", new; next }
		$1=="F" && ($4 in ship) { next }   # rerun: drop any older line for the same file
		$1=="message" && !done && $2 ~ /^Welcome/ {
			print; print "message", "Patch " new ":"; print "message", line; print "message", ""; done=1; next }
		{ print }
		END { for (p in ship) print ship[p] }' $VF/patch/manifest.txt > $out/manifest.txt
	publish_patch $out
}

verify() {
	[ "$DRY" = 1 ] && return 0
	local f m n=0
	for f in $D/files/*; do
		m=$(md5sum < "$f" | cut -d' ' -f1)
		awk -F'\t' -v m=$m -v p="$(basename "$f")" '$1=="F" && $2==m && $4==p {found=1} END {exit !found}' $VF/patch/manifest.txt \
			|| { echo "  NOT IN MANIFEST: $(basename "$f")"; return 1; }
		[ -e $VF/patch/objects/${m:0:2}/$m ] || { echo "  OBJECT MISSING: $(basename "$f")"; return 1; }
		n=$((n + 1))
	done
	echo "  ok: $n files in the manifest with their objects"
}

undo() {
	local old
	old=$(ls -t $VF/patch/manifest_*.bak 2>/dev/null | head -1)
	[ -n "$old" ] && grep -q $'\tvfhollow.eqg$' $VF/patch/manifest.txt && cp "$old" $VF/patch/manifest.txt && echo "  manifest restored from $(basename $old)"
}
