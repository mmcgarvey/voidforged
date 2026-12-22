# Abyss of Ichor (rzabyss 915) - Echo + entry gate

Staged 2026-12-21. Fauna is separate (../gen_abyss_spawns.py, abyss_spawns.sql, handed to ops the same day).

## What it adds
- **Echo of the Past** 1270999: a copy of the desert Echo (1240999), race 10400, empty lastname, 15 units from the safe point (-177.8, 1471.5, 63.3).
  - Group `rzabyss_echo`. Not `abyss_*`, because gen_abyss_spawns.py deletes those.
- **zone.min_level = 65** for rzabyss. The zone stays min_status 255 (GM-only).
- **player.lua**:
  - Hailstone gate.
  - Entry gate: level 65, Rift 500 clear AND the Ichor Passage Flag (bucket `wither_ichor_passage_flag`, from the Witherings' The Other Side of the Oath). Anyone else goes to the Void hub. Status 80+ passes.
  - No walk-through gate. The way in will be the Ichor guide at the Witherings descent once the Abyss quest is wired.

## Install (ops session)
1. `#zoneshutdown zone rzabyss` FIRST (zone state saving).
2. Backup, then apply `abyss_echo.sql` (it also clears rzabyss's zone_state_spawns).
3. Copy `quests/rzabyss/player.lua` to the live `quests/rzabyss/` (none there today).
4. Append `custom_looks_abyss.tsv` to `sunday/checks/custom_looks.tsv` (repo + box copy).
5. Zone in.

## Checks
- Echo at the zone-in with no "(Plane of Disease)" tag, offering the instance.
- GM passes. A non-GM without the flag is sent to the hub.
- Hold the Line: no effect.


# We Still Keep the Gate (Abyss quest line) - staged 2026-12-21

GPT drafted the story, modules and scripts (STORY_TASKS Task 6). Claude placed them and wired them the same way as the other zones.

## What it adds
- **No quest items.** The lamp, recording and roll are character buckets (`abyss_*`).
- **NPCs** 1270910-1270947, on or beside live spawn points (the cave floor is flat, height about 62):

  | Area | NPCs |
  |---|---|
  | Last Watch (zone-in) | Keeper Seli, Ascent Guide, Watch Soulbinder, Spearholder Ren; muffled bell, floor crack, evacuation exit, relay lever |
  | Resin Shelf | milestone underside, wet resin trail, 2 Kipesta sentries (static, warn the nest) |
  | Patrol door (49, 695) | blocked latch: starts **The Mason Below** (400k base, 71) with a gate guard and a resin carrier |
  | Borrowed Road (-929, 241) | Kami envoy, rope scar |
  | Glass Walk (860, 51) | Karavan envoy, relay lens; resin house (607, 400) |
  | Muster Hollow (17, -188) | Spearholder Ren, 3 patrol survivors, live root, sheltered bend, shelf bend |
  | Binding Gate (~200, -1760) | gate envoys, sealed gate, dispatch recording, root brace, return lens, empty signal point; **Zebuxoruk's Hand** fight (600k base, 71, size 6) |

- **Fights:** one at a time per zone, 15 minutes, retry at the latch or the gate Kami envoy.
  - Hand phases: brace + lens, signal, then the Hand. At 70% it steals a voice (Goo under that player, plus a carrier that heals it). At 35% it hides in the false passage.
  - Hard gate (Claude): while hiding, the Hand can't be hurt or move until the anchor is closed.
- **Flag:** Seli gives the **Severed Thread Flag** (bucket `abyss_severed_thread_flag`) on [we still keep the gate]. Nothing reads it yet; the rift 501-700 gate is still to build.
- **Travel:** the Witherings Ichor guide now goes to the Last Watch (wither_config `abyss`). The Ascent Guide offers [the Witherings] back.
- **Fauna:** removes the Abyss fauna in the quest areas (18 points). **Apply after abyss_spawns.sql** (already live).
- **Looks:** the Hand uses Goo Kitinocto (10032) and the Mason the Kitin Queen (10004). Both are placeholders.
- Rewards: none (Rune Words). Hold the Line: no effect.

## Install (ops session)
1. `#zoneshutdown zone rzabyss` FIRST.
2. Backup, then apply `abyss_quest.sql`. It clears rzabyss's zone_state_spawns.
3. Copy `lua_modules/abyss_{config,core,npcs,fight,journal}.lua` to runtime/lua_modules. Re-copy `../wither/lua_modules/wither_config.lua` (`abyss` is now set; it also has the colors and price).
4. Copy `quests/rzabyss/12709*.lua` (36 scripts) to the live quests/rzabyss/ (player.lua is already there).
5. Append `custom_looks_abyss_quest.tsv` to sunday/checks/custom_looks.tsv (repo + box copy).
6. Zone in; `#reloadquest` in rzwither so the Ichor guide picks up the road.
