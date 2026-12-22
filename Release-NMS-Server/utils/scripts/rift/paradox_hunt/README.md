# Paradox Hunt

A group of 3 to 6 (level 65+) tracks a beast torn from a lost era, fights it through three phases while it flees
twice, and breaks its horn, tail and wings for parts. Parts make a 4-piece hunter's set and an illusion per beast.
Each hunt pays Chronal Marks (Hold the Line's currency). Design: `Paradox Hunt design doc.md` (unchanged).
Install: `../contracts/INSTALL.md`. Ported to Voidforged 2026-12-22; staged GM-only, not installed.

## How it plays

- Hail the **Herald of Events** in The Void and click **[Paradox Hunt]** (or say `hunt`). The group leader says
  `hunt velkaroth` (or ssyrix, siegebeetle, frostmaw, nocgraveth, ashen_wyrm). The whole player group must stand
  within 150 of the Herald. No bots or mercenaries. The day's beast pays 250 extra marks.
- Inside: hail the trace markers named in group chat. 6 reveal the beast (5 at research 2, 4 at research 4); after 3,
  a compass word points the way. At 66% and 33% the beast escapes and leaves 2 new traces (1 if its wings are broken;
  broken wings also cancel the second escape).
- Its **Horn, Tail and Wings** are separate targets beside it. Breaking one earns that part for everyone and turns
  off an attack (horn: charge and breath; tail: sweep). They heal back if left alone for 60 seconds.
- Below 15%: click a **Chronal Snare** (`hunt snare` buys one for 125 marks) on the beast within 40 to send it home:
  one extra hide and double research, but no Paradox Gem roll.
- A fall sends you to camp for 30 seconds (no corpse, no XP loss). Three whole-group wipes or 35 minutes end the hunt
  with broken parts only. Anyone away when it ends collects at the Herald (any hail) for 30 days.
- Hand parts to the Herald (up to four at a time) to bank them, then `hunt craft velkaroth head` (chest, arms, legs,
  illusion). Add `gem` to spend a Paradox Gem for up to five missing parts. `hunt guide` shows research and parts.
- Pay (VF 12-22 reward rule, ~40 marks/min at full success, assuming a ~25 minute full hunt): 625 marks for a slain or
  sent-home beast, +125 per break, +250 for the day's beast, so 1000 for a full hunt. The design's 5/1/2 x125. No
  weekly cap. Retune after GM tests by scaling the `marks_*` values by (real minutes / 25).
- GM: `hunt test <beast>` starts a test hunt (no rewards, may be solo). While `gm_only` is on, only status 80+ sees
  the link; members of a GM's group come along and can always say `hunt return`.

## What changed in the Voidforged port (2026-12-22)

- Ids reserved and logged in `CUSTOM_REGISTRY.md`: npc 1210800-1210811, items 985000-985055, client spells
  44980-44989, title sets 300700-300708, instance version 64 of the six hunt zones.
- Hosted by Herald_of_Events (`../contracts/herald/1210100.lua`), not a new NPC. GM-only switch added.
- Beast races fixed and checked against the client's per-zone model lists: Frostmaw was 41 (Gorilla) -> 107 Mammoth;
  Ssyrix 130 (Vah Shir) -> 37 Giant Snake; Nocgraveth 396 (Kyv, not drawn in Firiona) -> 133 Drolvarg; the
  Siegebeetle 22 (not drawn in Burning Woods) -> 276 Clockwork Beetle; the Ashen Wyrm 49 (not drawn in The Overthere)
  -> 89 Drake. Beasts show proper names.
- The Chronal Snare had no click effect, so the client could never send the click: it now casts a no-op spell (44989).
- Nocgraveth's pack calls were unbounded (2 more every 14 s): capped at 6 Scavengers alive.
- Hunter armor is item type 10 (armor) and named Helm / Breastplate / Sleeves / Leggings. Cosmetic only (user 12-22):
  no AC, stats or resists.
- Shared SQL helper fixes (`../event_content.lua`): npc column `hp_regen_rate` (the old `hp_regen` failed), spell text
  columns written as '' (NULL spell text crashed the server at boot on 12-20), spells unscribable by any class.

## Tests

`luajit tests/run.lua` (from this folder; optional arg: a server lua_modules dir, default the repo's
Release-NMS-Quests copy). Covers research, gem substitution, group entry, tracking, both flees, breaks, payout,
capture, three wipes, the GM gate, solo GM test, bot refusal, the Scavenger cap and the SQL (columns, reserved id
blocks, commit and revert). The herald routing test is `../contracts/tests/herald_test.lua`. Not covered offline:
live combat feel, cone directions, hitboxes of the attached parts, marker looks, balance.
