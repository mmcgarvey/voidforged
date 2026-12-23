-- Tests for vf_weekly_events + the Hold the Line chest event bonus (2026-12-22).
-- Run from utils/scripts/rift:  luajit weekly_events/tests/run.lua
-- Uses the real laststand_core chest code (rift_core / rift_appearances stubbed) and the real laststand_config.
package.path = "weekly_events/lua_modules/?.lua;hold_the_line/lua_modules/?.lua;" .. package.path

-- ------------------------------------------------------------------ mock world
local T = 1764504000 + 3 * 604800 + 3600     -- week 3, Sunday 13:00 UTC
local real_time = os.time
os.time = function(t) if t then return real_time(t) end return T end

local store = {}                               -- key -> { v, expires }
eq = {}
function eq.get_data(k)
    local e = store[k]
    if not e then return "" end
    if e.exp and T >= e.exp then store[k] = nil; return "" end
    return e.v
end
function eq.set_data(k, v, ttl) store[k] = { v = v, exp = ttl and (T + tonumber(ttl)) or nil } end
function eq.delete_data(k) store[k] = nil end
function eq.debug() end

local function client(id)
    local c = { valid = true, id = id, msgs = {}, items = {}, marks = 0 }
    function c:CharacterID() return self.id end
    function c:Message(_, s) self.msgs[#self.msgs + 1] = s end
    function c:SummonItem(item, n) self.items[#self.items + 1] = item end
    function c:AddAlternateCurrencyValue(_, n) self.marks = self.marks + n end
    return c
end

package.preload["rift_core"] = function() return setmetatable({}, { __index = function() return function() end end }) end
package.preload["rift_appearances"] = function() return {} end

local W = require("vf_weekly_events")
local ls = require("laststand_core")
local cfg = ls.cfg

local pass, fail = 0, 0
local function check(name, cond)
    if cond then pass = pass + 1 else fail = fail + 1; print("FAIL: " .. name) end
end
local function count_matching(list, pat) local n = 0; for _, s in ipairs(list) do if s:find(pat) then n = n + 1 end end return n end

-- ------------------------------------------------------------------ 0. queued switched off (ops 12-22)
check("config ships off", cfg.chest.event_rolls == 0 and W.enabled() == false)
local z = client(909)
check("off: finish still recorded", W.mark_finish(z, "seb") == true and #W.finishes(909) == 1)
check("off: player told nothing", #z.msgs == 0)
check("off: no event finishes for the chest", #ls.event_finishes(909, W.week_now()) == 0)
cfg.chest.event_rolls = 1                       -- switched on for the rest of the tests
check("on: enabled", W.enabled() == true)

-- ------------------------------------------------------------------ 1. same week numbers as Hold the Line
check("anchor matches laststand_core", W.week_now() == ls.week_now())
check("week is 3", W.week_now() == 3)

-- ------------------------------------------------------------------ 2. double finish counts once
local a = client(101)
check("first seb counts", W.mark_finish(a, "seb") == true)
check("second seb ignored", W.mark_finish(a, "seb") == false)
check("char id form, same event ignored", W.mark_finish(101, "seb") == false)
check("exodus by char id (away) counts", W.mark_finish(101, "exodus") == true)
check("player told once", count_matching(a.msgs, "counts toward") == 1)
local f = W.finishes(101)
check("two finishes, sorted", #f == 2 and f[1] == "exodus" and f[2] == "seb")
check("bad key refused", W.mark_finish(a, "Bad Key!") == false and #W.finishes(101) == 2)
check("nil client refused", W.mark_finish(nil, "seb") == false)
check("never raises on a broken client", W.mark_finish({ valid = true, CharacterID = function() error("boom") end }, "seb") == false)

-- ------------------------------------------------------------------ 3. week rollover
T = 1764504000 + 4 * 604800 - 1                -- last second of week 3 (Sunday 11:59:59 UTC)
check("still week 3", W.week_now() == 3)
check("duel late in week 3 counts", W.mark_finish(a, "duel") == true)
T = T + 1                                       -- Sunday 12:00:00 UTC: week 4
check("now week 4", W.week_now() == 4 and ls.week_now() == 4)
check("week 4 starts empty", #W.finishes(101) == 0)
check("seb counts again in a new week", W.mark_finish(a, "seb") == true)
check("week 3 kept 3 events", #W.finishes(101, 3) == 3)

-- ------------------------------------------------------------------ 4. HtL-plus-events chest (claimed in week 4 for week 3)
eq.set_data(ls.key_my_week(3, 101), "250")     -- best tier 250 in week 3: 5 rolls + 250 marks
local tier, week, ev = ls.chest_for(101)
check("chest found", tier == 250 and week == 3 and #ev == 3)
check("rolls = 5 run + 3 events", ls.chest_rolls(250, 3) == 8)
a.msgs, a.items, a.marks = {}, {}, 0
check("claim works", ls.claim_chest(a) == true)
check("8 items", #a.items == 8)
check("250 marks", a.marks == 250)
check("chest lists events", count_matching(a.msgs, "Events finished last week %(%+3 rolls%): Duel of Echoes, Exodus, Siege of Sebilis") == 1)
check("no second claim", ls.claim_chest(a) == false and ls.chest_for(101) == nil)

-- ------------------------------------------------------------------ 5. event-only chest
local b = client(202)
T = 1764504000 + 4 * 604800 + 100              -- week 4
W.mark_finish(b, "caravan"); W.mark_finish(b, "heist"); W.mark_finish(b, "heist")
T = 1764504000 + 5 * 604800 + 100              -- week 5: claim week 4
local bt, bw, bev = ls.chest_for(202)
check("event-only chest exists", bt == 0 and bw == 4 and #bev == 2)
b.msgs, b.items, b.marks = {}, {}, 0
check("event-only claim", ls.claim_chest(b) == true)
check("event-only: 2 rolls, no marks", #b.items == 2 and b.marks == 0)
check("event-only text", count_matching(b.msgs, "no Hold the Line run last week") == 1)

-- ------------------------------------------------------------------ 6. no run, no events = no chest; HtL-only unchanged
check("nothing = no chest", ls.chest_for(303) == nil)
eq.set_data(ls.key_my_week(4, 404), "30")       -- tier 30: below rolls_per still 1 roll, as before
local c = client(404)
check("HtL-only rolls unchanged", ls.chest_rolls(30, 0) == 1 and ls.chest_rolls(500, 0) == 10)
check("HtL-only claim", ls.claim_chest(c) == true and #c.items == 1 and c.marks == 30)
check("HtL-only: no event line", count_matching(c.msgs, "Events finished") == 0)

-- ------------------------------------------------------------------ 7. switch off (event_rolls = 0)
cfg.chest.event_rolls = 0
local d = client(505)
T = 1764504000 + 5 * 604800 + 100
W.mark_finish(d, "seb")
T = 1764504000 + 6 * 604800 + 100
check("off: events alone give no chest", ls.chest_for(505) == nil)
cfg.chest.event_rolls = 1
check("on again: chest back", ls.chest_for(505) ~= nil)

-- ------------------------------------------------------------------ 8. buckets expire after 21 days
T = 1764504000 + 5 * 604800 + 100 + 21 * 86400
check("expired after 21 days", #W.finishes(505, 5) == 0)

-- ------------------------------------------------------------------ 9. names
check("unknown key shows as key", W.names({ "seb", "newthing" }) == "Siege of Sebilis, newthing")

print(string.format("%d passed, %d failed", pass, fail))
os.exit(fail == 0 and 0 or 1)
