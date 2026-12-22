# The Hollow Library: install (staged 2026-12-22, GM-only test)

Ported from the staged package (Eric's design doc `The Hollow Library design doc.md`, settled Dec 12) into the repo,
checked against the live code. Nothing here is on the box yet. Only the ops session installs it, and only after the
user says yes.

## What it is, in plain English

- A non-combat puzzle instance. Players hail a **Reading Desk** to get a torn page, read its clue, work out which of
  six authors wrote it (the **Hollow Catalogue** and each **Hollow Shelf** tell the authors' bios), and hand the page
  to that shelf. Right shelf: +10 points. Wrong shelf: -3 and the page comes back; the third miss on a page destroys it.
  The **Hollow Librarian** gives hints (cost 1, 2, then 4 points, 30 s apart) and lets you `exit`.
- 8 sets of 6 authors and 8 pages each; a new set every Tuesday 10:00 server time (week 0 = 2027-01-05, then it loops).
- Solo or one group (up to 6, all within 150 of the host). No level needed. No combat (zone `cancombat=0`).
- **Entry is the Herald of Leisure in the Bazaar** (user 2026-12-22), not a Curator NPC of its own: say
  `hollow library` or click it in his "non-combat events" answer.
- **Pay: up to 800 Chronal Marks** (alt currency 4, the Hold the Line currency) for the first finish per character
  per week, sized by the event reward rule (user 2026-12-22: Siege rate, ~40 marks a minute at full success; a run is
  ~20 minutes). 75 per page restored (600 for all 8) + 200 for a perfect run. Pages that crumble pay nothing, so
  guessing costs marks. Later finishes that week are practice (no marks). Preview runs (GM) pay nothing.
- **Titles** from perfect runs (every page right, no misses, no hints), counted by distinct sets:
  the Page-Turner (1), the Well-Read (5), Archivist (10), Keeper of Lost Pages (25), the Hollow Librarian (all 8 sets).
  Archivist and Keeper need more sets written than the 8 that exist; they stay out of reach until then.
- **GM-only** for the test: `hollow_library_config.gm_only = true` (status 100+) and the zone row's `min_status` 100.
- **Hailstone-only** (rule 2026-12-03): on entry every member needs `nms_hailstone=1` (GMs 80+ pass), and
  `quests/vfhollow/player.lua` runs `hailstone_gate`, which sends a RoF2 client back to the Void after ~8 s.

## Hold the Line effect

- **Effect:** none on HtL itself (no shared code paths, no change to its waves, arena or config). The library only
  *reads* `laststand_config.reward.currency_id` (4) and pays Chronal Marks into the same wallet: at most 800 marks per
  character per week (about 20 minutes of Siege of Sebilis), spent at the same HtL vendors. Once a week only, so it
  adds less to the marks economy than one extra Siege run.
- **Suggestions:** HtL: none needed; if marks inflate, lower `currency_per_page` / `currency_perfect_bonus` here
  rather than touching HtL. Library: if runs take far more or less than ~20 minutes in the GM test, resize to 40 a
  minute (per page = 0.75 x total, bonus = the rest).

## Changes from the package (why)

| Package | Repo | Why |
|---|---|---|
| Own `Curator_of_the_Hollow` in The Void | Herald of Leisure hosts via `lua_modules/library_hub.lua` + a 6-line Herald patch; 1211000 stays a reserved base | user 12-22 |
| No Hailstone check | entry check per member + `hailstone_gate` in vfhollow | new zones are Hailstone-only |
| 10 marks flat | 75 a page + 200 perfect bonus (800 max) | event reward rule 12-22 (Siege rate, 40/min) |
| `enabled=false`, ids 0 | ids reserved, `enabled=true` + `gm_only=true` | GM test |
| Desks, Catalogue, shelves drawn as Gnome / Human / Barbarian... | race 127 nameplates over the desk and shelf geometry | the shelf author changes every week; fixed race bodies contradicted the bios |
| Missing player sent to `thevoida` | sent to `bazaar` (`fallback_zone`) | host is in the Bazaar |
| Host links `[enter]` | links say `library enter` etc. | the Herald routes only lines starting `library` |
| Zone row min_status 0 | 100 | GM-only |
| SQL wrote npc_types `hp_regen` (no such column), ROLLBACK only | `hp_regen_rate`; `--install` (COMMIT) and `--revert` modes, result SELECT; every column checked against the repositories | the install would have failed |
| Hard-coded zone kit path | `ZONEKIT_DIR` env var, same default | portability |

Checked and unchanged: every Lua API the scripts call exists in this build's zone source (`RemoveItem`,
`EnableTitleSet`, `NotifyNewTitlesAvailable`, `AddAlternateCurrencyValue`, `GetClientByCharID`, `MovePCInstance`,
`DeleteBucket`, `event_item_click_client` with `e.item_id`, etc.); `json` and `items` modules are the server's own.

**HtL weekly chest (12-22):** a finished run (not preview or practice) calls `vf_weekly_events.mark_finish(c, "library")`
from `rules.lua`, which adds +1 roll to that character's Hold the Line weekly chest once a week. The helper
(`rift/weekly_events`, owned by that session) is loaded with `pcall`: without it the library runs unchanged.

## Ids (registered in `../CUSTOM_REGISTRY.md` and `../CUSTOM_ZONES.md`)

| Table | Ids |
|---|---|
| zone | 940 `vfhollow` (copy of the arena v0 row) |
| npc_types | 1211000-1211020 (1211000 reserved base, 1211001 Librarian, 1211002 Catalogue, 1211003-08 shelves, 1211009-20 desks) |
| items | 984000-984011 Loose Page I-XII (No Trade, temporary, lore) |
| titles.title_set | 301000-301004 |
| data buckets | `hl_*` |

No spawn2 rows: the room's NPCs are spawned by `player.lua` when a player enters the instance.

## Art and licence

`build_zone.py` makes the whole zone from boxes and PIL-drawn textures with the user's own zone kit
(`C:\NMS\riftzones\zonekit`, `make_zone.py` + `azone.exe` for the server map). No model, texture or sound comes from
another game or outside source. Rebuilt 2026-12-22: byte-identical to the package's files. Nothing to credit.

## Files and md5s

Repo source: `utils/scripts/rift/hollow_library/` (`$HL`). Box runtime root: `~/voidforged/runtime/`.

| File in `$HL` | Live path | md5 |
|---|---|---|
| `quests/lua_modules/hollow_library_config.lua` | `lua_modules/` **and** `quests/lua_modules/` | 7741c3a9fda5e85307ff7d28da1eae95 |
| `quests/lua_modules/library_hub.lua` | same two folders | f156b0f3b5e27778109899469713b796 |
| `quests/lua_modules/hollow_library/event.lua` | `lua_modules/hollow_library/` + `quests/lua_modules/hollow_library/` | d0ff53dd613b72a8b69f77072aa5a1f1 |
| `quests/lua_modules/hollow_library/rules.lua` | same | b5a5202fd53063e6f5e88e5be646ee0e |
| `quests/lua_modules/hollow_library/validate.lua` | same | 83012ebff67e54b6fd7d67bc90601aad |
| `quests/lua_modules/hollow_library/sets/set_001.lua` | `.../hollow_library/sets/` | a27fda2209828e12d4b1bb006d41d3c8 |
| `.../sets/set_002.lua` | same | 58f1e6318faccb79bd9f885dfe3f797b |
| `.../sets/set_003.lua` | same | 7eeaab198ebecbf255b2ef568f04a71c |
| `.../sets/set_004.lua` | same | 546952ba43ec7029f170ad973a142b9c |
| `.../sets/set_005.lua` | same | 6dcb3cbd436e2cb142967f706cea3f94 |
| `.../sets/set_006.lua` | same | 697cbbf24bce174738d9b6a23421fd9b |
| `.../sets/set_007.lua` | same | d16d29a2a81ab22446d79e43855afde8 |
| `.../sets/set_008.lua` | same | d19870824b890222e70f9a728d6af1f1 |
| `quests/vfhollow/player.lua` | `quests/vfhollow/player.lua` | 0754b81975c7c18e69ec9df810bed16b |
| `quests/vfhollow/Hollow_Librarian.lua`, `Hollow_Catalogue.lua`, `Hollow_Shelf.lua`, `Reading_Desk.lua` | `quests/vfhollow/` | badfaaa89419f3ecb10d856047f469d8 (all four) |
| `herald_of_leisure.patch` | applied to `quests/bazaar/Herald_of_Leisure.lua` | 54f4792bcf029c6a5c80527a67cbc236 |
| `sql/2026_12_22_01_hollow_library.sql` | not copied; run against `peq` | 2542f0f7cfecdccb2c7c05485d328d78 |
| `sql/2026_12_22_01_hollow_library_revert.sql` | not copied | bd406e28cfefd5eb78e9dce840dff623 |
| zone kit out `vfhollow.map` (not in git) | `maps/base/vfhollow.map` | 71f697c9218a53711786db5a1e58b049 |
| zone kit out `vfhollow.eqg` (not in git) | client only, Sunday step 74 | 48954ecedfc5016e42308021f2ee688a |
| zone kit out `vfhollow.zon` (not in git) | client only, Sunday step 74 | cd26a806b071717fedbe4fc03384f315 |

The Herald patch was made against the repo's `angling/quests/bazaar/Herald_of_Leisure.lua` (md5
182eb7b25fa315d708fb7ad63e1bd0e4; patched result 3de36132bc9c69b3f1500bb5161f827d). If the live file differs, run
`patch --dry-run -p1` from `runtime/` first; it is three small hunks and easy to apply by hand. The hub is loaded with
`pcall`, so the Herald keeps working if `library_hub.lua` is missing.

## Install (GM-only test)

1. Backup (normal DB backup).
2. SQL: `sql/2026_12_22_01_hollow_library.sql` against `peq`. One transaction. It stops on its first INSERT if any id is
   taken (duplicate key on `hl_guard`), then ends with a SELECT that should show `zone_row_1=1, npc_types_20=20,
   items_12=12, titles_5=5`. Check first that alt currency 4 exists (the SQL does not create it).
3. Server map: `vfhollow.map` -> `runtime/maps/base/`. No nav or water file is needed (no NPC walks).
4. Lua: copy the files above (both `lua_modules` folders, per the lua-modules rule), and apply the Herald patch.
5. Zone row 940 loads at world start: restart world (or wait for the weekly reboot), then `#reloadquest` in the Bazaar.
6. Client files: the user copies `vfhollow.eqg` + `vfhollow.zon` into their own client for the test (below). Players get
   them only from Sunday step `sunday/74_hollow_library.sh` (draft, not queued).

Revert: `sql/2026_12_22_01_hollow_library_revert.sql`, delete `runtime/quests/vfhollow/`, the `hollow_library*` and
`library_hub.lua` modules and `maps/base/vfhollow.map`, and reverse the Herald patch (`patch -R -p1`).

## GM test (local client)

1. Copy `C:\NMS\riftzones\zonekit\out\vfhollow\vfhollow.eqg` and `vfhollow.zon` into the RoF2 client folder Hailstone
   uses. Launch without VoidPatcher (`eqgame.exe patchme`), so it doesn't touch the folder.
2. On a GM (status 100+), in the Bazaar: hail the Herald of Leisure, say `relax`, then `non-combat events`: the library
   line shows. Say `hollow library`: status line plus links. On a status-1 character it must say the stacks are being
   catalogued.
3. `library preview` (GM-only run, no credit) or `library enter`. You land at the door (-83, 0).
4. Check: lighting, walls and floor collision, the Librarian + Catalogue by the door, 6 shelves (3 each end wall), 8
   desks with nameplates. Hail a desk: you get "Loose Page N" and its text. **Right-click the page**: its text should
   print again (if nothing happens, `read N` to the Librarian is the fallback: tell me and I'll change the page items).
5. Give a page to the wrong shelf (returns, -3), three times on one page (it crumbles), ask the Librarian `hint 3` twice
   inside 30 s (second refused), finish the set. Summary line, 800 marks on a perfect non-preview finish (75 a restored page otherwise), and the Page-Turner
   title only on a perfect run.
6. `exit` to the Librarian returns you where you started. Camp inside and log back in: you come back into the run and
   your held page is gone (rehail its desk). `library force set 003`, `library force set clear`, `library reset me`.
7. Group: two characters in a group, leader says `library enter` within 150 of the Herald; a member out of range or
   without Hailstone blocks the start with a message.

## Offline checks (run 2026-12-22, all pass)

```
$lua = 'C:/EQEMU/build/vcpkg_installed/x64-windows/tools/luajit/luajit.exe'
& $lua tests/run.lua C:/NMS/NMS-Release-clean/Release-NMS-Quests/lua_modules   # 8 sets, 64 pages, rules, hub, GM/Hailstone gates
python -B tests/geometry.py    # from a folder holding zone/vfhollow.map: desk tops + spawn clearance
python -B build_zone.py        # rebuilds zone/ (gitignored), md5s match the table above
```
