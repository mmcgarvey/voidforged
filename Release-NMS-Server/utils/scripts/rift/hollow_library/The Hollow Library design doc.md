# The Hollow Library: design doc

Dec 12, 2026 · @Eric

## Overview and goals

The Hollow Library is a non-combat instance where players restore scrambled lore pages to the right shelves by reading clues, with a new puzzle set each week, Hold the Line currency for finishing and titles for perfect runs.

Pages torn from old Norrathian books lie scattered across the library. Each page carries a clue about where it belongs ("the author who died in Sebilis"). Players read the page, work out which shelf keeper it belongs to, and hand it over. Restore every page and the set is complete.

Goals:

- **Something to do that is not combat.** Any level, any class, solo or with a group.
- **A weekly reason to log in.** One new set per week, with rewards tied to that week.
- **Reward reading, not guessing.** Wrong hand-ins cost something, so brute-forcing shelves is a bad plan.
- **Cheap to keep fresh.** A new week is a new data file, not new code.
- **Everything tunable.** All limits, costs and rewards live in one config module (see Configuration).

Non-goals: no combat, no timer, no leaderboard, no loot that changes stats.

Implementation notes in this doc are proposals. They follow EQEmu Lua conventions and the patterns from Hold the Line, but your repo has not been read for this doc, so the build-time checklist at the end lists what to check while coding.

## Entry and the instance

Players enter by hailing an NPC in The Void, which creates a private instance of the Hollow Library zone for one player or their group. The library is its own custom zone (decided Dec 12).

**Entry NPC:** an NPC in The Void, either a new one for the library or the same NPC that sends players to Duel of Echoes (to pick at build time). Hail options:

- `[enter]` starts or rejoins this week's run.
- `[practice]` starts a run with no rewards, open after the week's set is done (config).
- `[progress]` tells the player their perfect runs, titles and whether this week's paid run is done.
- GM-only options (status 100+, same as Hold the Line): `[force set]`, `[reset me]`, `[preview]`.

**Instance (proposal):**

- A custom-built library zone, run as an instance. It needs indoor rooms with shelves, desks and room for six keepers.
- Created with the instance API on `[enter]`. Lifetime defaults to 2 hours.
- The run state (set id, where each page sits, pages restored, wrong count, hints used) is kept in instance-scoped data buckets so a disconnect does not lose progress.
- Solo or group. The group leader starts the run; members within range of the entry NPC come along (Hold the Line's `party_range` pattern, default 150).
- Group progress is shared: anyone can pick up, read and hand in any page.
- No level minimum by default, since nothing fights.

**Inside the library:**

- 6 shelf keepers (NPCs), one per shelf. Each keeper stands for one author or collection and tells their story when hailed.
- The Librarian NPC near the door gives hints and the run summary.
- A Catalogue (a readable book or an NPC) lists every keeper with a short bio, so clues can be solved from inside the library.
- Loose pages are placed around the room at the start of each run, in a shuffled order.

## The puzzle loop

A run is pick up a page, read its clue, find the keeper it belongs to, hand it in, and repeat until every page is home.

1. **Start.** The script loads this week's set, shuffles the pages and places them around the library.
2. **Pick up.** Players loot a loose page from a shelf, desk or floor.
3. **Read.** Clicking the page shows its text in chat: a short fragment of the book plus the clue line.
4. **Solve.** Players hail keepers, read the Catalogue, or ask the Librarian for a hint.
5. **Hand in.** Players give the page to the keeper they think owns it.
6. **Check.** Right keeper: the page is shelved, the keeper says a line, and the room announces progress ("5 of 8 pages restored"). Wrong keeper: the page comes back and the wrong count goes up (see Wrong answers and hints).
7. **Finish.** When every page is shelved, the Librarian gives the summary (pages, wrong hand-ins, hints) and rewards are granted.

**How the pieces work (proposal):**

| Piece | Proposed build |
| --- | --- |
| Pages | A fixed pool of generic page items (for example 12, "Loose Page" I to XII). Each set assigns its own text to each item, so no new items are needed per week. |
| Reading a page | An item click script (`event_item_click`) looks up the page's text in the current set and messages it to the player. |
| Scattering pages | Ground spawns created at run start from a list of spots, shuffled per run. |
| Shelf keepers | One NPC script shared by all keepers; each keeper's id maps to a shelf slot in the set. `event_trade` checks the page against the set's answer key. |
| Run state | Instance-scoped data buckets: set id, page placements, restored pages, wrong count per page, hints used, start time. |
| Answer key | Lives only in the set file on the server. The client never sees it. |

Page items are no-drop and no-trade, and the script deletes any left over when the instance closes, so pages never leave the library.

## Clues: how they are written and checked

Every clue must be solvable from what the library itself shows. No page needs outside EverQuest lore (decided Dec 12); knowing the lore only makes a run faster.

**What a page holds:**

- **Fragment:** two to four lines of the "book", for flavor.
- **Clue line:** one sentence that points to exactly one keeper.
- **Answer:** the keeper's shelf slot. Stored in the set file, never shown.
- **Hints:** three lines, from a nudge to the answer.

**What a keeper tells you when hailed:** name, where they lived, what they wrote about and how they died. The Catalogue repeats these bios in one place. Clues are written against these facts.

**Clue types** (each set mixes them, configurable per set):

| Type | How it works | Example |
| --- | --- | --- |
| Direct | Names a fact from one keeper's bio. | "The author who died in Sebilis." |
| Linked | Needs one step of lore, which the Catalogue or a placard supplies. | "The writer whose god rules the Plane of Hate." (Innoruuk, so the Neriak priestess) |
| Decoy | Mentions a place or name tied to a different keeper. | "A letter mocking the fool who went to Sebilis." (written by someone else) |
| Pair | Two pages that only make sense together; each says which other page to read. | "Read this with the page that smells of brimstone." |

**Writing rules for authors:**

- One clue, one keeper. Before a set ships, check each clue against all six bios and rule out every other keeper.
- Use in-game words only. No wiki trivia that the Catalogue or a placard does not also state.
- Name the fact, not the shelf. "The author who died in Sebilis", never "the Iksar shelf".
- Keep clue lines under about 120 characters so they show on one or two chat lines.

**Checking (proposal):** the keeper's `event_trade` reads the page item id, looks up the answer in the current set, and compares it with the keeper's own shelf slot. The validator script (see Weekly rotation) catches broken sets before they go live: a page with no answer, an answer pointing at a missing keeper, a keeper with no pages, or missing hints.

## Wrong answers and hints

A wrong hand-in returns the page and costs score, and three wrong tries on one page makes it crumble, so guessing through all six keepers never pays.

**Wrong hand-in (defaults, all configurable):**

- The keeper hands the page back with an in-character line ("This is not my hand. Look again at the ink.").
- The page's wrong count goes up by 1 and the run loses 3 points.
- At 3 wrong tries the page crumbles to dust. The run can still finish, but it can no longer be perfect, and the page counts as lost in the summary.
- Optional run-wide limit (off by default): after N total mistakes the library "closes" and the run ends.

Why crumble instead of a hard fail: a non-combat event should not throw away 20 minutes of work over one bad guess, but guessing should still cost the best rewards.

**Hints from the Librarian:**

- Hail the Librarian and say `[hint]`, then hand her the page (or say the page number).
- Each page has three hint tiers, given in order:
  1. Nudge: what kind of fact the clue is about ("This clue is about a death, not a birth.").
  2. Narrow: rules out keepers ("It is not the gnome or the barbarian.").
  3. Answer: names the keeper.
- Costs: 1, 2 and 4 points. A 30-second cooldown between hints stops spam.
- Any hint used means the run is not perfect.

**Scoring (defaults):** 10 points per page restored, minus wrong-answer and hint costs. A **perfect** run has every page restored, no wrong hand-ins and no hints. Rewards key off completion and perfection (see Rewards).

## Weekly rotation and authoring

Each week the library loads the next set from a list of Lua set files, so a new week means writing one file and adding its id to the rotation.

**How the week is chosen (proposal):**

- Week number = whole weeks since a configured start date, counted from the reset time (default Tuesday 10:00 server time).
- The set for the week = `rotation[(week % #rotation) + 1]`, so the list loops when it runs out.
- A GM override bucket (`hl_set_override`) forces a set for testing or an event week. Empty means use the rotation.
- A run keeps the set it started with, even if the reset happens mid-run.

**Where sets live (proposal):** one file per set in `lua_modules/hollow_library/sets/`, for example `set_001_old_norrath.lua`. Plain Lua tables, easy to diff and keep in the repo. A set file holds:

```lua
return {
  id = "001",
  name = "Whispers of Old Norrath",
  keepers = {               -- shelf slot -> who stands there
    [1] = { name = "Ossra Kel", bio = "Iksar chronicler. Died copying records in Sebilis." },
    -- ... six keepers
  },
  pages = {                 -- page item slot -> text, answer, hints
    [1] = {
      fragment = "...the ink runs where the scales of the great wyrm shadowed the desk...",
      clue = "The author who died in Sebilis.",
      answer = 1,
      type = "direct",
      hints = { "This is about where the author died.",
                "Not a human, not a gnome.",
                "Ossra Kel." },
    },
    -- ... 8 pages
  },
  reward = { title_tag = "old_norrath" },
}
```

**Authoring steps:**

1. Copy the template set file and fill in six keepers and the pages.
2. Run the validator (`hollow_library/validate.lua`, run from a GM command or a small script). It checks: every page has a fragment, clue, answer and three hints; every answer points to a real keeper; every keeper owns at least one page; no clue repeats a keeper name.
3. Preview in-game with the GM `[preview]` option, which loads the set in a practice run.
4. Add the id to `rotation` in the config.

**Keeper NPCs:** the six keeper NPCs stay the same across weeks; their names and bios come from the set file each run (the NPC says the set's keeper name and bio). If renaming NPCs per run is not possible on your build, keepers keep fixed names like "the First Shelf Keeper" and speak for their author. This is on the build-time checklist.

**Content pace:** 8 sets cover two months before the rotation loops. A looped set still pays currency once per week, and a perfect run on it counts toward titles only the first time.

## Rewards

Every completed run pays the same currency as Hold the Line, and titles come only from perfect runs; there are no glamour looks (decided Dec 12).

**Currency:** the first completed run each week pays the Hold the Line currency, with an optional bonus for a perfect run. The currency's item or bucket and the amounts come from Hold the Line's config at build time, so both events pay from one place.

**Titles (perfect runs only; names are placeholders):**

| Title | Earned by |
| --- | --- |
| the Page-Turner | First perfect run |
| the Well-Read | 5 perfect runs on different sets |
| Archivist | 10 perfect runs on different sets |
| Keeper of Lost Pages | 25 perfect runs |
| the Hollow Librarian | A perfect run on every set in the rotation |

Titles use the server's title system (title sets granted by script). Players pick them at the title NPC or through the normal title window.

**Tracking (per character, data buckets):**

| Bucket | Holds |
| --- | --- |
| `hl_perfect_<setid>` | 1 once the character has a perfect run on that set |
| `hl_week_<week>` | Set when this week's paid run is done, so later runs that week are practice |
| `hl_perfect_sets` | Count of distinct sets with a perfect run |
| `hl_perfect_count` | Count of all perfect runs |
| `hl_best_<setid>` | Best score on that set |

Rules (defaults): one paid run per character per week; replays that week are practice with no currency, though a first perfect run on a set still counts toward titles. In a group, every member present at the finish gets the currency and the perfect-run credit.

## Sample puzzles

Set 001, "Whispers of Old Norrath", shows six invented authors and eight pages that use every clue type. The authors are made up, so their bios can say anything the clues need; the places and gods are real lore.

**Keepers (what each says when hailed):**

| Shelf | Keeper | Bio |
| --- | --- | --- |
| 1 | Ossra Kel | Iksar chronicler of Kunark. Died copying records in Sebilis, in the shadow of the wyrm Trakanon. |
| 2 | Brother Tamsin Weller | Priest of Karana from Qeynos. Wrote hymns and sharp letters. Died in a storm on the plains. |
| 3 | Magistra Ilvane | Erudite scholar who left Erudin for Paineel. Wrote on forbidden magic. |
| 4 | Fizzlecog Ninebolt | Gnome tinkerer of Ak'Anon. Died when his clockwork scribe exploded. |
| 5 | Hrothgar Icebeard | Barbarian skald of Halas. Sang sagas for the Tribunal's feasts. |
| 6 | Sister Neveth | Teir'Dal priestess of Neriak, servant of Innoruuk. |

**Pages:**

| Page | Clue line (fragment hint in brackets) | Shelf | Type |
| --- | --- | --- | --- |
| I | "The author who died in Sebilis." | 1 | Direct |
| II | "The writer whose god rules the Plane of Hate." | 6 | Linked |
| III | "A letter mocking the fool who went to Sebilis." (fragment: written "under the Rainkeeper's thunder") | 2 | Decoy |
| IV | "A hymn the Rainkeeper might hum." | 2 | Linked |
| V | "Notes from one who left the city of scholars for the city of heretics." | 3 | Direct |
| VI | "The last plan of a writer undone by their own invention." | 4 | Direct |
| VII | "A saga sung where the Tribunal judges and the snow never melts." | 5 | Linked |
| VIII | "The second half of the account of the wyrm's shadow." (pairs with page I) | 1 | Pair |

**Hints for page III (example of the three tiers):**

1. "Read the fragment, not just the clue. Where was this letter written?"
2. "It is not the Iksar. The writer never went to Sebilis."
3. "Brother Tamsin Weller."

Page III is the trap of the set: a player who matches "Sebilis" to Ossra loses a try, which is the point of decoys.

## Configuration

Every tunable lives in one proposed module, `lua_modules/hollow_library_config.lua`; ids and coordinates are placeholders until the zone is picked.

```lua
-- hollow_library_config.lua (proposal; all values are defaults)
local cfg = {}

-- On/off and access
cfg.enabled            = true
cfg.gm_status_min      = 100      -- GM options on the entry NPC (same as Hold the Line)
cfg.min_level          = 1        -- non-combat, open to all
cfg.allow_group        = true
cfg.max_players        = 6
cfg.party_range        = 150      -- members this close to the entry NPC come along

-- Instance
cfg.zone_short_name    = "TBD"    -- the custom library zone
cfg.instance_version   = 0
cfg.instance_minutes   = 120
cfg.entry_npc_id       = 0        -- NPC in The Void (new, or shared with Duel of Echoes)
cfg.librarian_npc_id   = 0
cfg.keeper_npc_ids     = { 0, 0, 0, 0, 0, 0 }  -- shelf slot 1..6
cfg.page_item_ids      = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }  -- Loose Page I..XII
cfg.page_spots         = { }      -- {x, y, z, h} spots for loose pages
cfg.shuffle_pages      = true

-- Weekly rotation
cfg.reset_weekday      = 3        -- 1 = Sunday, so 3 = Tuesday
cfg.reset_hour         = 10       -- server time
cfg.rotation_start     = "2027-01-05"  -- week 0
cfg.rotation           = { "001", "002", "003", "004", "005", "006", "007", "008" }
cfg.override_bucket    = "hl_set_override"
cfg.keep_set_on_reset  = true     -- a run keeps the set it started with

-- Puzzle rules
cfg.pages_per_run      = 0        -- 0 = every page in the set
cfg.wrong_limit_page   = 3        -- tries before a page crumbles (decided Dec 12)
cfg.on_wrong_limit     = "crumble" -- "crumble" | "return" (no limit effect)
cfg.run_mistake_limit  = 0        -- 0 = off; else the run ends at this many
cfg.allow_practice     = true     -- replays after the paid run

-- Hints
cfg.hints_enabled      = true
cfg.hint_costs         = { 1, 2, 4 }  -- points per tier
cfg.hint_cooldown_sec  = 30
cfg.max_hints_per_run  = 0        -- 0 = no cap

-- Scoring
cfg.points_per_page    = 10
cfg.wrong_penalty      = 3
cfg.perfect_needs      = { no_wrong = true, no_hints = true, no_crumble = true }

-- Rewards (no timer, no leaderboard, no glamour looks: decided Dec 12)
cfg.paid_runs_week     = 1
cfg.currency           = "htl"    -- use Hold the Line's currency from laststand_config
cfg.currency_per_run   = 0        -- TBD at build time
cfg.currency_perfect_bonus = 0    -- extra for a perfect run; 0 = none
cfg.group_credit       = "present" -- "present" at finish | "all" in instance
cfg.titles = {                    -- perfect runs only
  { id = "page_turner", text = "the Page-Turner",      need = { perfect = 1 } },
  { id = "well_read",   text = "the Well-Read",        need = { perfect_sets = 5 } },
  { id = "archivist",   text = "Archivist",            need = { perfect_sets = 10 } },
  { id = "keeper",      text = "Keeper of Lost Pages", need = { perfect = 25 } },
  { id = "librarian",   text = "the Hollow Librarian", need = { perfect_all = true } },
}

-- Data bucket names
cfg.bucket = {
  perfect_set  = "hl_perfect_",      -- .. setid
  week         = "hl_week_",         -- .. week number
  perfect_sets = "hl_perfect_sets",
  perfect      = "hl_perfect_count",
  best         = "hl_best_",         -- .. setid
  run_prefix   = "hl_run_",          -- .. instance id (run state)
}

cfg.debug = false
return cfg
```

## Decisions and build-time checks

Eric settled the design questions on Dec 12; what is left gets picked while the code is written.

**Decisions settled (Dec 12):**

1. **Zone:** a custom-built library zone.
2. **Entry:** an NPC in The Void, either its own or the one that runs Duel of Echoes.
3. **Lore:** no page needs outside EverQuest lore; every clue is solvable in the library.
4. **Wrong answers:** 3 tries per page, then it crumbles.
5. **Rewards:** titles only for perfect runs, plus the Hold the Line currency for finishing. No glamour looks.
6. **Timer and leaderboard:** none.

Still to pick at build time: the entry NPC (new or shared), the currency amounts, the reset day and time, final title names, and how many sets to write before launch (8 covers two months). Titles stay per character unless you say otherwise.

**Build-time checklist (checked while coding):**

1. Item click scripts (`event_item_click`) work on page items on your build, so clicking a page can print set text.
2. Ground spawns can be created by script at run start (or pick another way to scatter pages, such as keepers handing them out).
3. A keeper NPC can take its display name from the set file at spawn; if not, keepers keep fixed names and speak for their author.
4. The title API: granting title sets by script and how titles show in the title window.
5. How Hold the Line pays its currency, so the library calls the same code.
6. Instance-scoped data buckets clear when the instance ends.
7. Chat line length for page text, so fragments and clues are not cut off.
