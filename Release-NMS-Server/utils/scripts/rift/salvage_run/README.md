# Salvage Run

1 to 6 players (level 65+) loot an alternate South Qeynos or West Freeport that is falling out of time, district by
district, and must reach an extraction portal to bank their salvage as Chronal Marks (Hold the Line's currency).
Death or a collapsing district costs only the salvage you carry, never gear. Design: `Salvage Run design doc.md`
(unchanged). Install: `../contracts/INSTALL.md`. Ported to Voidforged 2026-12-22; staged GM-only, not installed.

## How it plays

- Hail the **Herald of Events** in The Void and click **[Salvage Run]** (or say `salvage`). Optional: `salvage tether`
  buys a Chronal Tether for 110 marks; `salvage stake 0`..`3` picks how many to stake (+25% payout each, spent either way).
  The solo player or group leader says `salvage start`. No bots or mercenaries.
- Inside: hail Scrap Piles (5), Salvage Caches (20-40) and Relic Caches (60-100). Named Unmade (50), Unmakers (80,
  from minute 12) and the Archivist of Endings (250, last 5 minutes, hunts the richest carrier) pay everyone within 150.
- Districts warn at minutes 6, 12, 18 and 24 and vanish 60 seconds later; anyone inside loses carried salvage and is
  moved to safety. Death does the same (no corpse, no XP loss). Zoning out forfeits the run.
- Portals open for 90 seconds at minutes 8, 15, 22 and 28 (x1, x1.15, x1.3, x1.5). Walk within 12 of the announced
  spot to extract. Pay = salvage x multipliers x 1.375, rounded down, +110 on the day's first extraction. No weekly cap.
  VF 12-22 reward rule (~40 marks/min at full success): assumes a good run banks ~500 salvage at the minute-22 portal
  (x1.3) -> ~890 marks; the design's 1/40 and +2 scaled x55. Retune after GM tests via `marks_per_salvage`.
- Over 400 carried: Heavy Pockets, -15% run speed. Lifetime ledger: titles at 5,000 and 30,000, a Timeworn Backpack
  at 15,000, a Visage of the Unmade Guard at 60,000. `salvage` shows your ledger; `salvage return` rejoins.
- GM: `salvage test qeynos` / `salvage test freportw` (no stakes, no rewards). While `gm_only` is on, only status 80+
  sees the link; members of a GM's group come along and can always say `salvage return`.

## What changed in the Voidforged port (2026-12-22)

- Ids reserved and logged in `CUSTOM_REGISTRY.md`: npc 1210900-1210909, items 985100-985102, client spells
  44990-44991, title sets 300710-300713, instance version 65 of qeynos and freportw.
- Hosted by Herald_of_Events (`../contracts/herald/1210100.lua`). GM-only switch added.
- `salvage stake N` above what you carry now says why instead of showing the help line.
- Shared SQL helper fixes as listed in `../paradox_hunt/README.md`.

## Tests

`luajit tests/run.lua` from this folder. Covers both cities, district membership, portal windows, stakes, one-use
caches, death, the collapse sweep, extraction pay, the Archivist, timeout, the GM gate, Tether purchase and the SQL.
Not covered offline: city streets and interiors, the safe point after a sweep, portal look, Heavy Pockets stacking.
