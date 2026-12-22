# Rune Words (The Severed Thread loot layer)

Design: user's "Rune Word augs design doc" (Desktop/Voidforged Work/Rune Words, 2026-12-12).
User decisions 2026-12-21: native C++ engine (no Perl), rings only (2 words max, left ring wins
duplicates), works everywhere incl. rifts and Hold the Line (Riftbound counts HTL kills), players may
move bound runes between their own rings. Drop rates / quest-vs-boss split: on hold.

## Phase 1 (staged 2026-12-21): engine, dark

- `zone/nms_runewords.cpp/.h`: per-character word cache (rings 15/16, sockets with aug type 28 = A,
  29 = B), 20 triggers, 1 s tick (steps, combat time, stillness, sneak/invis), fires B as a real spell
  (SpellFinished, isproc) or a swarm pet, 30 s cooldown per word in bucket `rw_cd_<a>_<b>`, enemy
  effects wait up to 60 s for a target, `!runes` progress (`!runes reload` for status 80+).
- Hooks: attack.cpp (damage dealt/taken, avoids, kill credit list), spells.cpp (cast scope +
  landed after resists), special_attacks.cpp (combat abilities), client_packet.cpp (taunt),
  corpse.cpp (loot), client_process.cpp (tick), client.cpp (say, cleanup), lua_client
  (`client:RuneBind(ring, loose_rune_id)` for the Runescribe).
- Rules `RuneWords:Rune*` (common/ruletypes.h), `RuneEnabled` false by default.
- SQL: `sql/2026_12_21_01_nms_rune_words_table.sql` (empty table).

## Phase 2 (staged 2026-12-21): content, still dark
- Edit `runewords.json` (names, thresholds, effect values, wolves), run `python gen_runewords.py`; it writes
  Sunday step `../sunday/66_rune_words.d/` (change.sql, revert.sql, dbstr.txt, client_spells.json; build_client.py
  and `66_rune_words.sh` are hand-written). `spells_new_columns.txt` / `spells_new_nullable.txt` = live schema
  2026-12-21 (the step's ready() checks the 237-column count).
- A thresholds/cooldowns can be tuned live in `nms_rune_words` + `!runes reload`; B effect sizes are spells, so
  they need the JSON + a client patch.
- Tier rings: sockets 3 (A) / 4 (B) also in dynamic_items/tier_gear.json (Ring piece `fields`) so regen keeps them.
- Tested 2026-12-21: change.sql against temporary copies of the live tables (rolled back): 160 items, 38 spells,
  no NULL text, 38 strings, 2 wolves, 40 rows, 80 rings. build_client.py against the live client files: 38 lines
  added, rerun identical.

## Phase 3 (staged 2026-12-21): the Runescribe
User 12-21: Ryzom look, beside the Soulbinder, free, spawn now.
- npc 1210500 `Runescribe` (copy of the Herald of Events, race 10411 Kami Envoy look) at 85, 6 in The Void:
  `sql/2026_12_21_02_runescribe.sql` (+ `_revert`). Look listed in `sunday/checks/custom_looks.tsv`.
- Script `quests/thevoida/1210500.lua` + generated `quests/lua_modules/runewords_text.lua` (gen_runewords.py,
  from each rune's `how` / `desc` in runewords.json).
- Hand in ring + loose rune = bind (a rune already in that socket comes back bound: swap); ring alone = unbind
  (ring back empty + its bound runes); one rune = read it. Free. Bound runes also fit by the normal aug window.
- C++: `NmsRuneWordsBind` now swaps, new `NmsRuneWordsUnbind`, Lua `client:RuneUnbind(ring)`; both refuse while
  RuneEnabled is off or below RuneMinStatus. Needed because stock aug removal destroys a rune without a distiller.
- Tested 2026-12-21: SQL on temporary copies of the live tables, rolled back. Lua not compiled (no Lua on this PC or
  the box): run luacheck.py if a lua51.dll is handy.

## Phase 4 (staged 2026-12-21): where runes come from
User 12-21: themes OK, Silan starter word yes, quest = player's choice, chances as proposed, no rift/HTL drops.
- `runewords.json` `zones`: each Ryzom zone owns 8 runes (4 A + 4 B; all 40 used once). `drops`: Lesser 10% from
  each zone's named / Elders / 10-min quest named; Kirosta Matriarch 100% Greater, Brood-Scout 50% Greater; quest
  bosses (Breach Warden, Road-Eater, Inkseeker, Last Drummer) a Greater once per character (`first_kill`).
  Generated into step 66's change.sql as table `nms_rune_drops` (`sql/2026_12_21_03_nms_rune_drops_table.sql`).
- C++: `NmsRuneWordsOnDeath` (attack.cpp, just before the NPC corpse) rolls the zone's rows by clean NPC name and
  adds plain corpse items (personal loot leaves them alone); first-kill rows go from `NmsRuneWordsOnKill` straight
  to each credited player (bucket `rw_first_<zone>_<Name>`). Nothing drops while RuneEnabled is off or for a credited
  player below RuneMinStatus. Chances can be edited live in nms_rune_drops + `!runes reload`.
- Quest rewards are claimed at the Runescribe (`quests/lua_modules/runewords_rewards.lua`, generated): once the
  quest's flag bucket is 1, hail shows [Claim it]; Silan gives Lesser Wayfarer + Lesser Mending, the desert,
  Verdant and Witherings a Lesser rune of the player's choice from that zone's 8. Bucket `rw_quest_<key>`.
  Works for players who finished a quest before runes existed.

## Phase 5: GM-only test, then open
- Needs the Wed 12-23 build (phases 1, 3, 4 C++ + GM kit), step 66 + its reboot, and the client patch.
- On for GMs: `#rules set RuneWords:RuneEnabled true` + `RuneMinStatus 80`. Everything else (drops, bind, claims,
  `!runes`, the quest lines' Runescribe pointer) checks both, so players see nothing.
- GM kit (status 80+, while RuneEnabled is on): `!runes charge` fills every active word now (enemy effects need an
  enemy target); `!runes kit <silan|desert|verdant|wither|abyss> [lesser|greater]` gives that zone's 8 loose runes
  (read from nms_rune_drops' generated notes). `!runes reload` after editing nms_rune_words / nms_rune_drops.
- Checklist: Runescribe (hail, claims, bind, swap, unbind, read, wrong items), each A trigger counts in `!runes`
  (incl. Riftbound in a rift + Hold the Line), each B effect fires once, duplicate line, drops (an Elder at 100% then
  back; quest boss first kill once), off switch. Note weak B effects for retuning in runewords.json.
- Open: `RuneMinStatus 0` + a patch notes line.
