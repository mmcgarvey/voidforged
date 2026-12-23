-- ============================================================================
-- vf_weekly_events: which events a character finished each week (2026-12-22)
-- Deploy to: lua_modules/vf_weekly_events.lua AND quests/lua_modules/vf_weekly_events.lua
--
-- Every event hosted by the Herald of Events (The Void) or the Herald of Leisure (Bazaar) calls
--     W.mark_finish(client_or_char_id, "event_key")
-- at its success point (a real finish, never just entering). Each event counts once per character per week.
-- Hold the Line's Warden reads last week's list when its weekly chest is claimed: +1 prize roll per event
-- (laststand_config chest.event_rolls), and a character with event finishes but no Hold the Line run still
-- gets a chest holding just those rolls.
--
-- Storage: one data bucket per character per week, "vfev_<week>_<char id>" = "key,key,..." (sorted), kept
-- 21 days. Weeks are Hold the Line's: Sunday 12:00 UTC to Sunday 12:00 UTC (same WEEK_ANCHOR as
-- laststand_core; the tests check they match).
--
-- New event: pick a short key ([a-z0-9_]), add its name to NAMES below (optional: unknown keys show as the key),
-- and call mark_finish where the run succeeds. Load it with pcall so a missing file never breaks the event:
--     local wk_ok, wkev = pcall(require, "vf_weekly_events")
--     if wk_ok then wkev.mark_finish(c, "my_event") end
-- ============================================================================

local W = {}

W.WEEK_ANCHOR = 1764504000              -- Sunday 2025-11-30 12:00 UTC (laststand_core uses the same)
W.WEEK_SECONDS = 604800
W.TTL = tostring(21 * 86400)            -- three weeks: this week, the claim week, and one spare

-- Player-facing names (the Warden lists these on the chest). Keys are stored; names can change any time.
W.NAMES = {
    seb       = "Siege of Sebilis",
    exodus    = "Exodus",
    duel      = "Duel of Echoes",
    angling   = "Timestream Angling",
    caravan   = "Caravan Run",
    heist     = "Heist",
    library   = "Hollow Library",
    paradox   = "Paradox Hunt",
    salvage   = "Salvage Run",
}

-- Per-event finish rules that live here so they can be tuned in one place
W.RULES = {
    duel_min_wins = 5,     -- Duel of Echoes is an endless streak: a finish is a ranked run with at least this many rounds won
}

function W.now() return os.time() end   -- tests replace this
function W.week_now() return math.floor((W.now() - W.WEEK_ANCHOR) / W.WEEK_SECONDS) end
function W.key(week, char_id) return "vfev_" .. week .. "_" .. char_id end

local function char_of(who)
    if type(who) == "number" then return who end
    if who and who.valid and who.CharacterID then return who:CharacterID() end
    return nil
end

local function parse(raw)
    local list, set = {}, {}
    for k in (raw or ""):gmatch("[^,]+") do
        if not set[k] then set[k] = true; list[#list + 1] = k end
    end
    return list, set
end

-- The event keys this character finished in that week (default: this week), sorted
function W.finishes(char_id, week)
    week = week or W.week_now()
    local list = parse(eq.get_data(W.key(week, char_id)))
    table.sort(list)
    return list
end

function W.name(key) return W.NAMES[key] or key end

-- "Siege of Sebilis, Exodus" for a list of keys
function W.names(list)
    local out = {}
    for i, k in ipairs(list or {}) do out[i] = W.name(k) end
    return table.concat(out, ", ")
end

-- True when the Hold the Line chest counts event finishes (laststand_config chest.event_rolls > 0). While it is
-- off, finishes are still recorded but the player is told nothing.
function W.enabled()
    local ok, cfg = pcall(require, "laststand_config")
    return ok and type(cfg) == "table" and type(cfg.chest) == "table" and (cfg.chest.event_rolls or 1) > 0
end

local function mark(who, key)
    local id = char_of(who)
    if not id or id <= 0 then return false end
    key = tostring(key or ""):lower()
    if not key:match("^[a-z0-9_]+$") then return false end
    local week = W.week_now()
    local bkey = W.key(week, id)
    local list, set = parse(eq.get_data(bkey))
    if set[key] then return false end            -- already counted this week
    list[#list + 1] = key
    table.sort(list)
    eq.set_data(bkey, table.concat(list, ","), W.TTL)
    if type(who) ~= "number" and who.valid and W.enabled() then
        who:Message(15, string.format("%s counts toward next week's Hold the Line chest: +1 prize roll (%d event%s this week). "
            .. "Claim it from the Warden of the Line in The Void after Sunday 12:00 UTC.",
            W.name(key), #list, #list == 1 and "" or "s"))
    end
    return true
end

-- Records a finish. who: a client or a character id (for members paid by claim while away). Returns true the
-- first time this week, false when already counted or on bad input. Never raises: an event must not break here.
function W.mark_finish(who, key)
    local ok, res = pcall(mark, who, key)
    if not ok then
        if eq.debug then pcall(eq.debug, "vf_weekly_events: " .. tostring(res)) end
        return false
    end
    return res
end

return W
