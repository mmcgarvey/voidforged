# Heist: install for a GM-only test (ops)

Two parts that go live separately. **Part A (Lua + SQL)** can go in any time the ops session chooses; it stays
switched off for everyone until **Part B (C++)** is in a box build, because the Herald hides [Heist] when it cannot
find the C++ bridge (`bridge_installed="auto"`). Nothing here is player-visible: `gm_only=true` and
`maps_verified=false`, so only status 80+ sees [Heist].

Repo folder: `utils/scripts/rift/heist/` (below: `$H`). Box runtime: `~/voidforged/runtime/` (below: `$RT`).

## A. Lua + SQL

### A1. Pre-check (read-only, live DB)

Run the pre-check SELECTs in the header of `$H/sql/2026_12_22_01_heist.sql`. All counts must be 0 (or rows from an
earlier Heist install); the three templates 1200000, 1200020, 1200050 must exist. In particular
`spawn2` rows for highkeep version -1/78 and mistmoore version -1/79 must be 0, and grids 7800-7814 must be free in
zones 6 and 59. Also check `$RT/lua_modules/json.lua` and `$RT/lua_modules/laststand_config.lua` exist (Heist needs both).

### A2. Files

Copy every Lua module into **both** lua_modules dirs (the server reads `$RT/lua_modules`; `$RT/quests/lua_modules` is
the second copy the Sunday look-guard syncs).

| Repo file (`$H/...`) | Live path(s) | md5 |
| --- | --- | --- |
| quests/lua_modules/heist.lua | $RT/lua_modules/ and $RT/quests/lua_modules/ | 25abdbb4a89f531ae5d9c06ee397544c |
| quests/lua_modules/heist_config.lua | both lua_modules | 2c56667eab717135462165bc4ae66e75 |
| quests/lua_modules/heist_entry.lua | both lua_modules | b43766cb692f7069736d748f984795ac |
| quests/lua_modules/heist_hub.lua | both lua_modules | f94d86492c3edcd2e8d0d50b86d83e1b |
| quests/lua_modules/heist_maps.lua | both lua_modules | 14f926e64853577b95fc72878491ab97 |
| quests/lua_modules/heist_rewards.lua | both lua_modules | 3f0c6087f20a961a5fd5c12131a025c0 |
| quests/lua_modules/heist_run.lua | both lua_modules | f99342868983d94646dddcefe36f2927 |
| quests/lua_modules/heist_watch.lua | both lua_modules | e3c278b5486a24ad7ced790345ddad0e |
| quests/global/Heist_Captain.lua | $RT/quests/global/ | cadd640baecb29f9d3834c4ce43fe8b7 |
| quests/global/Heist_Hound.lua | $RT/quests/global/ | cadd640baecb29f9d3834c4ce43fe8b7 |
| quests/global/Heist_Patroller.lua | $RT/quests/global/ | cadd640baecb29f9d3834c4ce43fe8b7 |
| quests/global/Heist_Sentry.lua | $RT/quests/global/ | cadd640baecb29f9d3834c4ce43fe8b7 |
| quests/global/Heist_Watcher.lua | $RT/quests/global/ | cadd640baecb29f9d3834c4ce43fe8b7 |
| quests/global/Heist_Controller.lua | $RT/quests/global/ | 78ca4f67be2c8b8d6c4c3b4bcc59c89d |
| quests/global/Heist_Exit.lua | $RT/quests/global/ | 9390f5a7f8884323ad23d425beba0856 |
| quests/global/Heist_Keyring.lua | $RT/quests/global/ | 9390f5a7f8884323ad23d425beba0856 |
| quests/global/Heist_Strongbox.lua | $RT/quests/global/ | 9390f5a7f8884323ad23d425beba0856 |
| quests/global/Heist_Vault.lua | $RT/quests/global/ | 9390f5a7f8884323ad23d425beba0856 |
| quests/highkeep/v78/player.lua | $RT/quests/highkeep/v78/player.lua (new dir) | 65c30bfe8a105b73a8a88be0423f93e4 |
| quests/mistmoore/v79/player.lua | $RT/quests/mistmoore/v79/player.lua (new dir) | 65c30bfe8a105b73a8a88be0423f93e4 |
| herald/1210100.heist.diff | merge into $RT/quests/thevoida/1210100.lua (see A3) | 1aa26715cf8bf27b4e5f449aef5da587 |
| herald/1210100.lua | reference only: the Duel of Echoes Herald (md5 3a9298fec10f3fe6473c32430518549d) + the diff | 13ecf02d8867e2b6eb3226d843fb1174 |

Neither `quests/highkeep/` nor `quests/mistmoore/` has a player.lua, default.lua or versioned folder today (checked in
Release-NMS-Quests), so the versioned player scripts only run inside the Heist copies.

### A3. The Herald

Other event ports (Caravan Run, Contracts...) also add a hub to the Herald. Do not copy `herald/1210100.lua` over the
live file blindly: diff live against the Duel copy (md5 above), then add the three Heist pieces from
`herald/1210100.heist.diff` (a `pcall(require, "heist_hub")` near the top, one `on_say` line after duel's, one
`menu_link` pair after duel's). Without `heist_hub.lua` the pcall leaves the Herald as it is.

### A4. SQL

Back up the DB, then apply `$H/sql/2026_12_22_01_heist.sql` (md5 66eab6c1c2eec7358eef30950f0d8ecb; one transaction,
deletes its own rows first, safe to rerun). The last SELECT must show npc_types 12, one zone row per map,
`spawns_*_must_be_0` = 0, grids 26, waypoints 69, titles 1. Then restart (zone rows, doors, zone points, grids and
titles are read at start, as for Exodus). Lua-only updates afterwards need only `#reload quest`.

`$H/content.lua` regenerates both SQL files from `heist_config.lua` / `heist_maps.lua`
(`luajit content.lua install|rehearse|revert`; `rehearse` ends in ROLLBACK for a dry run).

### A5. Revert

Apply `$H/sql/2026_12_22_01_heist_revert.sql` (md5 dc71f2ef73d7fd6dc2832552aecbf8b7), remove the files in A2 and the
three Herald pieces, restart. Kept on purpose: `vf_heist_*` buckets (payment audit, Ghost unlocks) and earned
character titles. To close without removing anything: `C.enabled=false` in heist_config.lua (both lua_modules) +
`#reload quest`; running jobs end at their timer (45 min + 3 min padding).

## B. C++ bridge (box build only, Wed/Sat)

`$H/cpp/heist-hooks.patch` (md5 06f086611381adb1f581cb96df9ba32a). The outside package's patch did not apply to our
tree (it was written against stock EQEmu); this is a rebase onto HEAD (`zone/` = the 12-21 box build). It changes
`zone/lua_client.h`, `zone/lua_client.cpp`, `zone/special_attacks.cpp`, `zone/spells.cpp` and adds `zone/nms_heist.h`:

1. `Client:IsHeistHidden()` / `Client:IsHeistSneaking()` (Lua, read-only: `hidden || improved_hidden`, `sneaking`).
2. Sap (`Mob::TryBackstab`, after the weapon check): a hidden client behind a guard marked `vf_heist_guard=1`, in a Heist
   zone, and only if the guard has an EVENT_PAYLOAD sub, asks the guard's script (payload 7801). A return of 1 cancels
   the backstab and breaks the rogue's hide. The reuse timer still applies (set after TryBackstab returns).
3. Full resist on a guard -> payload 7802 to the guard (adds suspicion).
4. A client spell that landed (after resist, level and stacking checks, next to `NmsRuneWordsOnSpellLanded`) ->
   7803 to a guard or 7804 to a crew member (mez count, lull, memory wipe, damage = alarm).

Every hook is gated by `NmsHeistZone()` (highkeep 6 / v78, mistmoore 59 / v79, instance only); elsewhere it costs one
integer compare. **Crash review:** the Lua handlers behind 7801-7804 only update Lua state, stun the guard, set a
special ability or add hate. None depops or kills, so `other` / `spelltar` stay valid for the engine code after the
call (the same assumption the existing `NmsRuneWordsOnSpellLanded` and `CastSpellOnLand` calls already make there).
The hooks hold no mob pointer past the call and never walk the entity list (the Seb freed-mob path).

Checks done here: `git apply --check --cached` clean on HEAD; MSVC `/Zs` syntax check of the three patched .cpp files
clean (`cpp/check_hooks.py`). Not built or linked. On the box: `git apply --check` (or `patch --dry-run -p1`) against
the box source first, because the Wed build also changes spells.cpp (Hail of Arrows) and entity.cpp; the hunks are
context-only and do not touch those areas.

**Fight-test only on a build that has the entity free-id and freed-mob fixes** (Wed 2026-12-23 build onwards): alarm
reserves are lootless fast kills, the same pattern behind the Seb siege crashes.

## C. GM test (after A and B)

1. As a GM, hail the Herald: [Heist] shows; a non-GM sees no [Heist]. "heist start" solo.
2. Walk both maps (narrow `instance_zones` to one map at a time in heist_config, `#reload quest`): spawn spots,
   ring bounds (no false "moved back to the door"), cover markers, sentry turns, hound loops, vault watcher loop ~45 s,
   night shift after the take, service exit. Fix `heist_maps.lua` (or `tests/layout.py`) and regenerate the SQL grids.
3. Stealth tools: invis vs watcher, hide, sneak past hounds, mez x3 then immune, lull, Fading Memories, rogue sap from
   behind (3 per run), resist adds suspicion. A multiclass rogue's backstab must reach the sap hook.
4. Alarms 1-3, captain kill ends an alarm, lockdown, wipe (no pay), timeout, leave/return, link-dead, a second job
   blocked while one is open, a GM observer.
5. Pay: Chronal Marks per tier, strongboxes, chest roll item, Ghost title once, nothing twice after zoning.
6. Then the user decides on `maps_verified=true` and `gm_only=false`.

## Hold the Line effect

Heist does not touch Hold the Line's code, instances (anguish v60), waves, records or weekly chest claims. It adds a
second way to earn **Chronal Marks** (HtL's currency, spent at the Warden) and a chance at **items from HtL's weekly
chest pool** (potions, Feast, Tribute Token, Rift Skip / Lockout Reset / Rift Reroll tokens), with no weekly cap.

- Pay follows the VF event rule (12-22, ~40 marks per minute at full success, Siege's rate): Ghost 1000, Clean 750,
  Messy 500, Loud 250, +50 per strongbox, for a ~25 minute run. No weekly cap (no lockout by design; the per-minute
  rate is Siege's however often it is run). One HtL wave at tier 250 pays about 26 marks, so Heist out-earns HtL
  per minute, as Siege, Caravan and Hollow Library already do.
- Suggestions for Heist: re-time a real Ghost run in the GM test and adjust `base_marks` (= Ghost pay / 2); consider
  Heist's chest roll leaves out the rare tokens (Rift Skip, Lockout Reset, Rift Reroll; user 12-22) because Heist
  has no cap.
- Suggestions for HtL: none needed; if Heist pay is raised, watch the Warden vendor's mark sinks.
