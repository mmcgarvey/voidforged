# Sunday step 72 (12-27): Hold the Line weekly chest bonus for event finishes (utils/scripts/rift/weekly_events,
# user decisions 12-22). Each different Herald event a character finishes in a week adds one prize roll to their Hold
# the Line weekly chest, and event finishes alone (no HtL run) now earn a chest with just those rolls. Events counted:
# Siege of Sebilis, Exodus, Duel of Echoes, Timestream Angling, plus the GM-only Caravan Run, Heist, Hollow Library,
# Paradox Hunt and Salvage Run once those are in (steps 73-77 ship their own hook files).
# What it changes: adds the helper vf_weekly_events.lua (both lua_modules folders), the HtL chest code
# (laststand_core.lua, laststand_config.lua chest.event_rolls = 1, the Warden 1210000.lua), and one-line finish hooks
# in seb_core.lua, exodus_core.lua, echo_records.lua and angling_store.lua. No SQL, no restart beyond the reboot.
# How each file goes in: if the live file is still the 12-22 "before" copy (md5 in files.tsv), the staged full copy;
# if it changed since (e.g. the angling session's deck work), the hook-only patch from patches/ when it applies
# cleanly; if neither, the step is NOT READY and changes nothing. A file that already has the new md5 is left alone.
# NOT GM-only: the chest bonus is live for players from the reboot (Seb, Exodus, Duel and Angling finishes count).
# Off switch: chest.event_rolls = 0 in lua_modules/laststand_config.lua (no bonus rolls, no event-only chests).
# The reboot ends ~06:05 Central = just after Sunday 12:00 UTC, the HtL week boundary: finishes from 12-27 on count,
# and the first event rolls are on the chests claimed from Sunday 01-03.
# Hold the Line effect: wave pay, records and titles unchanged. The weekly chest gets up to +9 rolls (one per event)
# and players who only did events get a chest. Suggestions: watch how fast the rare tokens (Lockout Reset, Reroll,
# Skip) come in; if too fast, give event rolls a consumables-only pool or cap event rolls per week. Rifts: no change.
RUN_AFTER_FAILURE=1

declare -A PLAN SRC
DEPLOYED="" PATCHED=""

sum5() { md5sum < "$1" | cut -d' ' -f1; }

ready() {
	local live src before after pf cur bad=0
	have_file $D/files.tsv || return 1
	PATCHED=$(mktemp -d /tmp/wkev_XXXXXX) || return 1
	while IFS=$'\t' read -r live src before after pf; do
		[[ -z "$live" || "$live" == \#* ]] && continue
		if [ ! -e "$D/$src" ]; then echo "  MISSING: $src"; bad=1; continue; fi
		[ "$(sum5 "$D/$src")" = "$after" ] || { echo "  MD5 MISMATCH: $src"; bad=1; continue; }
		if [ ! -e "$RT/$live" ]; then
			if [ "$before" = - ]; then PLAN[$live]=copy; SRC[$live]=$D/$src; echo "  ok: $live is new"
			else echo "  MISSING live file: $live"; bad=1; fi
			continue
		fi
		cur=$(sum5 "$RT/$live")
		if [ "$cur" = "$after" ]; then
			PLAN[$live]=skip; echo "  ok: $live already has the change"
		elif [ "$cur" = "$before" ]; then
			PLAN[$live]=copy; SRC[$live]=$D/$src; echo "  ok: $live is the 12-22 copy: full copy"
		elif [ "$pf" != - ] && mkdir -p "$PATCHED/$(dirname "$live")" &&
			patch --forward --batch -s -o "$PATCHED/$live" "$RT/$live" < "$D/$pf" >/dev/null 2>&1; then
			PLAN[$live]=patch; SRC[$live]=$PATCHED/$live
			echo "  NOTE: $live changed since 12-22 (now $cur): the hook patch applies cleanly, using it"
		else
			echo "  NOT READY: $live is $cur (wanted $before) and the hook patch does not apply"; bad=1
		fi
	done < $D/files.tsv
	[ $bad = 0 ]
}

apply() {
	local live
	# the helper first (everything else loads it with pcall, so the order is only tidiness)
	for live in $(grep -v '^#' $D/files.tsv | cut -f1 | grep vf_weekly_events) $(grep -v '^#' $D/files.tsv | cut -f1 | grep -v vf_weekly_events); do
		case "${PLAN[$live]}" in
			skip) echo "  unchanged: $live" ;;
			copy|patch)
				DEPLOYED="$live $DEPLOYED"
				deploy "${SRC[$live]}" "$live" || return 1 ;;
			*) echo "  NO PLAN for $live"; return 1 ;;
		esac
	done
	[ "$DRY" = 1 ] && rm -rf "$PATCHED"
	return 0
}

verify() {
	[ "$DRY" = 1 ] && return 0
	local live src before after pf bad=0
	while IFS=$'\t' read -r live src before after pf; do
		[[ -z "$live" || "$live" == \#* ]] && continue
		case "${PLAN[$live]}" in
			patch) cmp -s "${SRC[$live]}" "$RT/$live" && echo "  ok: $live (patched)" || { echo "  WRONG: $live"; bad=1; } ;;
			*) expect "$live" "$(sum5 "$RT/$live")" "$after" || bad=1 ;;
		esac
	done < $D/files.tsv
	[ $bad = 0 ] && rm -rf "$PATCHED"
	[ $bad = 0 ]
}

undo() {
	local p
	for p in $DEPLOYED; do undeploy "$p"; done
	rm -rf "$PATCHED"
}
