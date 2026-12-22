# Sunday step: client files for the five Severed Thread zones (user go to build 2026-12-21): rzsilan, rzdesert, rzverdant,
# rzwither, rzabyss (.eqg + .zon, from riftzones/zonekit/out/<zone>/, the same builds as the live server .map files,
# md5-checked 12-21) plus credits_ryzom.txt (Ryzom Core art, CC-BY-SA 3.0 / Free Art License 1.3).
# Zone files ship to everyone through the RoF2 patcher (Hailstone reads the RoF2 folder); only Hailstone can enter
# (rule 12-03). The zones stay GM-only (min_status 255) until the user opens them, so the note is generic.
# The creature models are already in the Hailstone pack (steps 45/47); the props (10308-10314) shipped in step 47.
# Install as ~/voidforged/sunday/queue/67_ryzom_zones.sh with 67_ryzom_zones.d/ (files/, files.md5).
# Binaries are not in git: copy files/ from the repo working folder (127 MB). Hold the Line effect: none.
RUN_AFTER_FAILURE=1

PATCH_LINE=' - New zone files for an upcoming expansion (Hailstone players; nothing to do yet)'

ready() {
	have_file $D/files.md5 || return 1
	(cd $D/files && md5sum -c --quiet ../files.md5) || { echo "  files/ does not match files.md5"; return 1; }
	expect "zone rows 911-915 exist" "$(db_value "SELECT COUNT(*) FROM zone WHERE zoneidnumber BETWEEN 911 AND 915;")" 5 &&
	expect "zone files not yet in the manifest" "$(grep -cE $'^F\t[0-9a-f]+\t[0-9]+\trz(silan|desert|verdant|wither|abyss)\\.(eqg|zon)$' $VF/patch/manifest.txt)" 0 &&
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
	[ -n "$old" ] && grep -q $'\trzsilan.eqg$' $VF/patch/manifest.txt && cp "$old" $VF/patch/manifest.txt && echo "  manifest restored from $(basename $old)"
}
