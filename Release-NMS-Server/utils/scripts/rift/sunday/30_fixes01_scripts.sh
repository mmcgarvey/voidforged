# Sunday step: Voidforged Fixes patch 01 scripts (user go 2026-12-20). Its C++ (and patch 00, every pet gets pet-bag
# rolls/sets - user wants 3 fully kitted pets) is in the Wed 12-23 image; these scripts must go live with that image:
# Rift Skip Ticket / Fortune locked at clear (rift_core.lua + raid_portal.pl, new queue fields), multiclass-aware
# class checks and timer fixes in 10 quests, group_utility.pl caster group/distance. Patch 02 is held (tabled).
# Install as ~/voidforged/sunday/queue/30_fixes01_scripts.sh with queue/30_fixes01_scripts.d/ (files/, map.tsv).
# Hold the Line effect: none (tickets and potions are bought with HtL marks; they now count at the clear).
RUN_AFTER_FAILURE=1

ready() {
	have_file $D/map.tsv || return 1
	local n live
	while IFS=$'\t' read -r n live; do have_file $D/files/$n || return 1; done < $D/map.tsv
	# the Wed 12-23 build carries patch 00/01 C++ together with the trio AA check (same source drop)
	image_has 'Trio AA check'
}

apply() {
	local n live
	while IFS=$'\t' read -r n live; do deploy $D/files/$n "$live" || return 1; done < $D/map.tsv
}

verify() {
	local n live
	while IFS=$'\t' read -r n live; do
		cmp -s $D/files/$n $RT/$live || { echo "  NOT LIVE: $live"; return 1; }
	done < $D/map.tsv
	echo "  ok: $(wc -l < $D/map.tsv) scripts live (users: #reload quest not needed, the zones start after this)"
}

undo() {
	local n live
	while IFS=$'\t' read -r n live; do undeploy "$live"; done < $D/map.tsv
}
