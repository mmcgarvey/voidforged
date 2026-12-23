-- Hold the Line raid scaling: offline test. Runs the REAL laststand_core / laststand_config / rift_core /
-- champion_affixes and the real Raider, Champion and Controller scripts on a mock zone with a fake clock,
-- once with the old files and once with the new ones, and compares every mob that spawns.
-- Run: python run_sim.py <repo rift folder with the OLD hold_the_line files> (it sets the SIM_ values)
local OLD, NEW, RIFT = SIM_OLD, SIM_NEW, SIM_RIFT
local LO, HI, MISC = SIM_LO, SIM_HI, SIM_MISC   -- run_sim.py splits the party sizes over processes; one also runs the rest
local real_time, real_print = os.time, print
local checks, fails = 0, 0
local function check(ok, what)
    checks = checks + 1
    if not ok then fails = fails + 1; real_print("FAIL  " .. what) end
end
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-6) * math.max(1, math.abs(b)) end

-- One zone process with its own modules. htl = folder of the hold_the_line files to test.
local function new_zone(htl, tweak)
    local Z = { clock = 2000000000, data = {}, ents = {}, next_id = 1, spawned = {}, msgs = {}, errors = {}, seed = 1 }
    local G = setmetatable({}, { __index = _G }); G._G = G
    G.os = setmetatable({ time = function() return Z.clock end }, { __index = os })
    G.print = function() end
    local noop = function() end
    local none = setmetatable({ valid = false }, { __index = function() return noop end })

    local function mob(id, type_id, is_client)
        local m = { valid = true, id = id, type_id = type_id, vars = {}, hp = 100000, base = 100000, min = 100, max = 250,
                    ac = 500, x = 0, y = 0, z = 0, marks = 0, client = is_client or false }
        local M = {}
        function M:GetID() return id end
        function M:GetNPCTypeID() return type_id end
        function M:CharacterID() return id end
        function M:GetCleanName() return "Mob" .. id end
        function M:GetHP() return m.hp end
        function M:GetMaxHP() return m.base end
        function M:GetHPRatio() return m.hp / m.base * 100 end
        function M:IsDead() return m.hp <= 0 end
        function M:IsCorpse() return m.hp <= 0 end
        function M:IsClient() return is_client or false end
        function M:IsNPC() return not is_client end
        function M:IsPet() return false end
        function M:IsEngaged() return true end
        function M:IsCasting() return false end
        function M:CastToNPC() return m end
        function M:CastToClient() return m end
        function M:Heal() m.hp = m.base end
        function M:GetMinDMG() return m.min end
        function M:GetMaxDMG() return m.max end
        function M:GetAC() return m.ac end
        for _, r in ipairs({ "MR", "FR", "CR", "PR", "DR" }) do M["Get" .. r] = function() return 50 end end
        function M:GetX() return m.x end
        function M:GetY() return m.y end
        function M:GetZ() return m.z end
        function M:GetHeading() return 0 end
        function M:CalculateDistance() return 0 end
        function M:GetHateTop() return none end
        function M:GetLevel() return 70 end
        function M:CheckTitle() return true end
        function M:EntityVariableExists(k) return m.vars[k] ~= nil end
        function M:GetEntityVariable(k) return m.vars[k] or "" end
        function M:SetEntityVariable(k, v) m.vars[k] = v end
        function M:DeleteEntityVariable(k) m.vars[k] = nil end
        function M:Message(_, s) Z.msgs[#Z.msgs + 1] = s end
        function M:AddAlternateCurrencyValue(_, n) m.marks = m.marks + n end
        function M:Depop() m.hp = 0; m.valid = false end
        function M:ModifyNPCStat(k, v)
            assert(type(v) == "string" and tonumber(v), "ModifyNPCStat needs a numeric string: " .. k .. "=" .. tostring(v))
            if k == "max_hp" then
                assert(v:match("^%d+$"), "max_hp must be a whole number: " .. v)   -- the server parses it as an integer
                m.base = tonumber(v); if m.hp > m.base then m.hp = m.base end
            elseif k == "min_hit" then m.min = tonumber(v)
            elseif k == "max_hit" then m.max = tonumber(v)
            elseif k == "ac" then m.ac = tonumber(v) end
        end
        return setmetatable(m, { __index = function(_, k) return M[k] or noop end })
    end

    local function entries(want_client)
        local out = {}
        for _, m in pairs(Z.ents) do if m.valid and (m.client or false) == want_client then out[#out + 1] = m end end
        table.sort(out, function(a, b) return a.id < b.id end)
        local i = 0
        return { entries = function() i = i + 1; return out[i] end }
    end
    local list = setmetatable({
        GetClientList = function() return entries(true) end,
        GetNPCList = function() return entries(false) end,
        GetMobID = function(_, id) return Z.ents[id] or none end,
        GetMob = function(_, id) return Z.ents[id] or none end,
        GetNPCByID = function(_, id) return Z.ents[id] or none end,
    }, { __index = function() return function() return none end end })

    local eq = {
        get_data = function(k) return Z.data[k] or "" end,
        set_data = function(k, v) Z.data[k] = v end,
        delete_data = function(k) Z.data[k] = nil end,
        get_zone_short_name = function() return "anguish" end,
        get_zone_instance_version = function() return 60 end,
        get_zone_instance_id = function() return 900 end,
        get_zone_id = function() return 317 end,
        get_entity_list = function() return list end,
    }
    G.eq = setmetatable(eq, { __index = function() return noop end })
    G.SpecialAbility = setmetatable({}, { __index = function() return 1 end })

    local loaded = {}
    local dirs = { htl .. "/lua_modules/", RIFT .. "/lua_modules/" }
    G.require = function(name)
        if loaded[name] ~= nil then return loaded[name] end
        for _, d in ipairs(dirs) do
            local f = loadfile(d .. name .. ".lua")
            if f then
                loaded[name] = setfenv(f, G)() or true
                if name == "laststand_config" and tweak then tweak(loaded[name]) end
                return loaded[name]
            end
        end
        error("module '" .. name .. "' not found")
    end
    local function script(file)
        local env = setmetatable({}, { __index = G })
        setfenv(assert(loadfile(OLD .. "/quests/global/" .. file)), env)()   -- the mob scripts are not changed
        return env
    end
    local raider, champion, controller
    eq.spawn2 = function(type_id, _, _, x, y, z)
        local m = mob(Z.next_id, type_id, false); Z.next_id = Z.next_id + 1
        m.x, m.y, m.z = x, y, z
        Z.ents[m.id] = m
        local s = type_id == 1210010 and champion or raider
        s.event_spawn({ self = m }); m.start_hp = m.hp
        Z.spawned[#Z.spawned + 1] = m
        return m
    end
    function Z.boot() loaded = {}; raider, champion, controller = script("Last_Stand_Raider.lua"), script("Last_Stand_Champion.lua"), script("Last_Stand_Controller.lua")
        Z.ls = G.require("laststand_core"); Z.cfg = G.require("laststand_config"); Z.champion = champion
        controller.event_spawn({ self = mob(0, 1210001, false) }) end
    function Z.tick() Z.clock = Z.clock + 1; return Z.ls.tick(nil) end
    function Z.join(n) for i = 1, n do local c = mob(100000 + i, 0, true); c.hp, c.base = 90000, 90000; Z.ents[c.id] = c end end
    function Z.begin(bracket, players, start) Z.data["ls_run_900"] = bracket .. "|" .. players .. "|" .. start; Z.boot(); Z.join(math.min(players, 3)) end
    -- Plays one wave: every mob spawns, then all die. Returns the mobs (in spawn order).
    function Z.wave()
        local first = #Z.spawned + 1
        for _ = 1, 40 do Z.tick(); if #Z.spawned >= first then break end end
        for _ = 1, 30 do Z.tick() end                       -- 4 spawns a second: everything is in
        local out = {}
        for i = first, #Z.spawned do out[#out + 1] = Z.spawned[i] end
        for _, m in ipairs(out) do m.hp = 0; Z.ents[m.id] = nil end
        Z.tick()                                            -- cleared
        return out
    end
    return Z
end

local BOSS = 1210010
local function run(htl, bracket, players, waves, start, tweak)
    math.randomseed(4242)
    local Z = new_zone(htl, tweak)
    Z.begin(bracket, players, start or 200)
    local out = {}
    for w = 1, waves do out[w] = Z.wave() end
    return out, Z
end
local function same(a, b)
    if #a ~= #b then return false, "wave count" end
    for w = 1, #a do
        if #a[w] ~= #b[w] then return false, string.format("wave %d: %d vs %d mobs", w, #a[w], #b[w]) end
        for i = 1, #a[w] do
            local x, y = a[w][i], b[w][i]
            if x.type_id ~= y.type_id or x.base ~= y.base or x.start_hp ~= y.start_hp or x.min ~= y.min or x.max ~= y.max or x.vars.champion_affix ~= y.vars.champion_affix then
                return false, string.format("wave %d mob %d differs", w, i)
            end
        end
    end
    return true
end

if MISC then
-- 1. Solo and group stands are identical to the old files, mob for mob, for 60 waves
for _, p in ipairs({ { "solo", 1 }, { "group", 2 }, { "group", 5 }, { "group", 6 } }) do
    local ok, why = same((run(OLD, p[1], p[2], 60)), (run(NEW, p[1], p[2], 60)))
    check(ok, p[1] .. " " .. p[2] .. " unchanged: " .. tostring(why))
end
-- 2. Switched off (enabled = false, or the table gone), raids are the old raids
for name, tweak in pairs({ off = function(c) c.raid_scaling.enabled = false end, gone = function(c) c.raid_scaling = nil end }) do
    for _, p in ipairs({ 7, 12, 40 }) do
        local ok, why = same((run(OLD, "raid", p, 60)), (run(NEW, "raid", p, 60, nil, tweak)))
        check(ok, "raid_scaling " .. name .. ", " .. p .. " players = old raid: " .. tostring(why))
    end
end
end
-- 3. Raids, every party size 7-72: expected size and HP, never more mobs than before, never easier with fewer people
local function trash(wave) local n = 0; for _, m in ipairs(wave) do if m.type_id ~= BOSS then n = n + 1 end end; return n end
local function champ(wave) for _, m in ipairs(wave) do if m.type_id == BOSS then return m end end end
local W = 80
local old = run(OLD, "raid", 12, W)
local last_worth, table_rows = {}, {}
for players = math.max(7, LO - 1), HI do   -- one below LO, so 'never easier than one player fewer' has no gaps
    local now = run(NEW, "raid", players, W)
    for w = 1, W do
        local boss = w % 10 == 0
        local group = math.min(10 + math.floor(w / 3), 25)
        local most = math.min(24 + math.floor(w / 3), 50)
        local want = group * (1 + (players - 6) / 6 * 1.2)
        local size = want <= most and math.floor(want + 0.5) or most
        local mult = want <= most and 1 or math.min(want / most, 4)
        local expect = boss and math.floor(size / 2) or size
        check(trash(now[w]) == expect, string.format("%d players wave %d: %d mobs, expected %d", players, w, trash(now[w]), expect))
        check(#now[w] <= #old[w], string.format("%d players wave %d: more mobs than before", players, w))
        check((champ(now[w]) ~= nil) == boss, "champion only on every 10th wave")
        if boss then
            local m, o = champ(now[w]), champ(old[w])
            -- Juggernaut (+HP) is a random roll, so compare only champions without it
            if not (m.vars.champion_affix or ""):find("Juggernaut") and not (o.vars.champion_affix or ""):find("Juggernaut") then
                check(near(m.base / o.base, math.min(1 + (players - 6) / 6, 4), 1e-4), string.format("%d players wave %d champion HP x%.3f", players, w, m.base / o.base))
            end
            check(m.start_hp == m.base, "champion starts at full HP")
        end
        -- trash HP: a plain mob (no affix) of the same type against the old files
        local ref = {}
        for _, m in ipairs(old[w]) do if m.type_id ~= BOSS and not m.vars.champion_affix then ref[m.type_id] = m end end
        for _, m in ipairs(now[w]) do
            local o = m.type_id ~= BOSS and not m.vars.champion_affix and ref[m.type_id]
            if o then
                check(near(m.base / o.base, mult, 1e-4), string.format("%d players wave %d HP x%.3f, expected x%.3f", players, w, m.base / o.base, mult))
                check(m.start_hp == m.base, "mob starts at full HP")
                check(m.min == o.min and m.max == o.max, "damage never changes with party size")
            end
        end
        local total = (boss and size or trash(now[w])) * mult
        check(total + 0.5 >= (last_worth[w] or 0), string.format("%d players wave %d easier than %d players", players, w, players - 1))
        last_worth[w] = total
        table_rows[players] = table_rows[players] or {}
        table_rows[players][w] = { n = trash(now[w]), hp = mult }
    end
end
if MISC then
-- 4. A champion's called raiders get the same HP as the rest of the wave
do
    math.randomseed(7)
    local Z = new_zone(NEW); Z.begin("raid", 24, 200)
    for _ = 1, 9 do Z.wave() end
    for _ = 1, 30 do Z.tick() end
    local boss; for _, m in pairs(Z.ents) do if m.type_id == BOSS then boss = m end end
    check(boss ~= nil, "champion is up on wave 10")
    boss.vars.boss_mechanic, boss.hp = "2", math.floor(boss.base * 0.4)
    local before, ref = #Z.spawned, nil
    for _, m in ipairs(Z.spawned) do if m.hp > 0 and m.type_id == 1210020 and not m.vars.champion_affix then ref = m end end
    Z.champion.event_timer({ self = boss, timer = "boss_pulse" })
    check(#Z.spawned == before + 2, "champion calls two raiders")
    for i = before + 1, #Z.spawned do
        local a = Z.spawned[i]
        if ref and not a.vars.champion_affix then check(a.base == ref.base, "called raider has the wave's HP") end
    end
end
-- 5. The count is locked at the start: deaths don't shrink waves, and a zone crash resumes with the same scaling
do
    local a = run(NEW, "raid", 9, 6)
    math.randomseed(4242)
    local Z = new_zone(NEW); Z.begin("raid", 9, 200)
    local got = {}
    for w = 1, 3 do got[w] = #Z.wave() end
    Z.ents[100003].hp = 0
    got[4] = #Z.wave()
    Z.boot()                                               -- module gone, state read back from the buckets
    got[5] = #Z.wave(); got[6] = #Z.wave()
    for w = 1, 6 do check(got[w] == #a[w], string.format("locked size, wave %d: %d vs %d", w, got[w], #a[w])) end
end
-- 6. Marks per player don't change
do
    local function marks(htl, players) local _, Z = run(htl, "raid", players, 10); return Z.ents[100001].marks end
    check(marks(OLD, 12) > 0 and marks(OLD, 12) == marks(NEW, 12), "marks banked at wave 10 are the same as before")
    check(marks(NEW, 7) == marks(NEW, 40), "marks don't depend on raid size")
end

end

for _, p in ipairs({ 7, 8, 9, 10, 12, 13, 15, 18, 24, 36, 54, 72 }) do
    if p >= LO and p <= HI then
        local row = { string.format("%-8d", p) }
        for _, w in ipairs({ 1, 10, 15, 30, 45, 60, 78 }) do
            local r = table_rows[p][w]; row[#row + 1] = string.format("%13s", string.format("%d x%.2f", r.n, r.hp))
        end
        real_print("ROW " .. table.concat(row))
    end
end
real_print(string.format("SUM %d %d", checks, fails))
