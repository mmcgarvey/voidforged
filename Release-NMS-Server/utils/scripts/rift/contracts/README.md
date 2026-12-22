# Group contracts: shared layer for Paradox Hunt and Salvage Run

- `quests/lua_modules/vf_contract.lua`: group entry at the Herald (player group only, within 150, level check), one
  private instance per group, roster lock, rejoin (`return`), zone-in setup, death restore, bucket state. Installed with
  either event (same file).
- `herald/1210100.lua`: reference Herald_of_Events script = the Duel of Echoes herald plus the Paradox/Salvage hunk;
  `herald/herald_contracts.diff` is that hunk alone, for merging into the live script.
- `tests/sim.lua` (in-memory EQ for the event tests), `tests/sql_check.lua` (checks a content.lua's SQL),
  `tests/herald_test.lua` (Herald routing; run from this folder: `luajit tests/herald_test.lua`).
- `event_survey.py`, `build_handlers.ps1`: the author's tools to regenerate the map anchors and the thin per-zone
  handler scripts. Not needed to install.
- `INSTALL.md`: install, GM test plan, undo, Hold the Line effect, md5s.

The SQL helper both events use is `../event_content.lua`.
