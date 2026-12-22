# Sunday step: VoidPatcher 1.5.0 + Hailstone flora for Silan and Verdant Heights (user go 2026-12-21: "they are open
# source", so no Discord zip). Hailstone reads zone plant rules only from flora/<zone>.txt in its own install folder,
# which 1.4.x can't write. 1.5.0 adds manifest "L md5 size path" lines: kept matching inside the Hailstone folder,
# only flora/<file> (anything else is skipped), only when a Hailstone folder is set. Older patchers skip L lines and
# self-update to 1.5.0 first anyway. The plants come from rzsilan.eqg / rzverdant.eqg (step 67).
# Tested 12-21 on a local patch server: flora files installed byte-identical, maps/ and flora/sub/ lines skipped,
# rerun UpToDate, no Hailstone folder = skipped, 1.4.1 against the same manifest patches normally.
# Install as ~/voidforged/sunday/queue/68_hailstone_flora.sh with 68_hailstone_flora.d/ (VoidPatcher.exe, flora/,
# files.md5). VoidPatcher.exe is not in git: copy it from the repo working folder. Hold the Line effect: none.
RUN_AFTER_FAILURE=1

PATCH_LINE=' - Patcher 1.5.0: Hailstone players now also get zone plants for the new zones (set your Hailstone folder in the patcher once)'

ready() {
	have_file $D/files.md5 && have_file $D/VoidPatcher.exe || return 1
	(cd $D && md5sum -c --quiet files.md5) || { echo "  files do not match files.md5"; return 1; }
	echo "  ok: patcher $(md5sum < $D/VoidPatcher.exe | cut -c1-8), $(ls $D/flora | wc -l) flora files"
}

apply() {
	local out=$D/build m s f old new day
	rm -rf $out && mkdir -p $out
	m=$(md5sum < $D/VoidPatcher.exe | cut -d' ' -f1); s=$(stat -c %s $D/VoidPatcher.exe)
	mkdir -p $out/objects/${m:0:2} && cp $D/VoidPatcher.exe $out/objects/${m:0:2}/$m
	: > $D/llines.txt
	for f in $D/flora/*; do
		m2=$(md5sum < "$f" | cut -d' ' -f1); s2=$(stat -c %s "$f")
		mkdir -p $out/objects/${m2:0:2} && cp "$f" $out/objects/${m2:0:2}/$m2
		printf 'L\t%s\t%s\tflora/%s\n' "$m2" "$s2" "$(basename "$f")" >> $D/llines.txt
	done
	old=$(grep -m1 $'^version\t' $VF/patch/manifest.txt | cut -f2)
	day=$(TZ=America/Chicago date +%Y.%m.%d)
	if [[ $old == $day.* ]]; then new=$day.$(( ${old##*.} + 1 )); else new=$day.1; fi
	awk -F'\t' -v OFS='\t' -v new=$new -v line="$PATCH_LINE" -v m=$m -v s=$s -v lf="$D/llines.txt" '
		$1=="version" { print "version", new; next }
		$1=="patcher" { print "patcher", m, s; done_p=1; next }
		$1=="L" { next }   # rerun: the step owns every L line
		$1=="message" && !done && $2 ~ /^Welcome/ {
			print; print "message", "Patch " new ":"; print "message", line; print "message", ""; done=1; next }
		{ print }
		END { if (!done_p) print "patcher", m, s; while ((getline ll < lf) > 0) print ll }' $VF/patch/manifest.txt > $out/manifest.txt
	publish_patch $out
}

verify() {
	[ "$DRY" = 1 ] && return 0
	expect "patcher in manifest" "$(awk -F'\t' '$1=="patcher"{print $2}' $VF/patch/manifest.txt)" "$(md5sum < $D/VoidPatcher.exe | cut -d' ' -f1)" &&
	expect "L lines in manifest" "$(grep -c $'^L\t' $VF/patch/manifest.txt)" "$(ls $D/flora | wc -l)"
}

undo() {
	local old
	old=$(ls -t $VF/patch/manifest_*.bak 2>/dev/null | head -1)
	[ -n "$old" ] && grep -q $'^L\t' $VF/patch/manifest.txt && cp "$old" $VF/patch/manifest.txt && echo "  manifest restored from $(basename $old)"
}
