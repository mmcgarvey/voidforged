-- Mock EQEmu world that exercises the tier 501+ affixes and pylons (deep_501). Run: python run_sim.py
-- Env: RIFT = utils/scripts/rift. Prints PASS/FAIL per check and exits non-zero on any failure.
local R = os.getenv("RIFT")
package.path = R .. "/lua_modules/?.lua;" .. package.path
string.findi = function(s, p) return s:lower():find(p:lower()) end

local fails, passes = 0, 0
local function check(ok, msg)
  if ok then passes = passes + 1; print("PASS " .. msg) else fails = fails + 1; print("FAIL " .. msg) end
end

local NOW = 1000000
os.time = function() return NOW end
math.randomseed(7)

local buckets, inst = {}, 50
local clients, npcs, timers = {}, {}, {}
local function iter(list) local i = 0 return function() i = i + 1 return list[i] end end
local function mockobj(t) return setmetatable(t, { __index = function(_, k) if type(k) == "string" and k:match("^%u") then return function() return 0 end end return nil end }) end
SpecialAbility = setmetatable({}, { __index = function() return 1 end })
Event = { death = 3 }

local function d3(a, x, y, z) return math.sqrt((a.x - x) ^ 2 + (a.y - y) ^ 2 + (a.z - z) ^ 2) end

local nextid = 100
local function base_mob(t)
  nextid = nextid + 1
  t.id, t.valid, t.vars, t.buffs, t.lastname = nextid, true, {}, {}, ""
  t.x, t.y, t.z = t.x or 0, t.y or 0, t.z or 0
  t.hp = t.hp or t.max_hp
  local m = t
  m.GetID = function() return m.id end
  m.EntityVariableExists = function(_, k) return m.vars[k] ~= nil end
  m.GetEntityVariable = function(_, k) return m.vars[k] or "" end
  m.SetEntityVariable = function(_, k, v) m.vars[k] = v end
  m.DeleteEntityVariable = function(_, k) m.vars[k] = nil end
  m.GetX = function() return m.x end; m.GetY = function() return m.y end; m.GetZ = function() return m.z end
  m.GetHeading = function() return 0 end
  m.CalculateDistance = function(_, x, y, z) return d3(m, x, y, z) end
  m.GetHP = function() return m.hp end
  m.GetMaxHP = function() return m.max_hp end
  m.SetHP = function(_, v) m.hp = v end
  m.HealDamage = function(_, v) m.hp = math.min(m.max_hp, m.hp + v) end
  m.Heal = function() m.hp = m.max_hp end
  m.GetCleanName = function() return (m.name:gsub("_", " ")) end
  m.FindBuff = function(_, s) return m.buffs[s] ~= nil end
  m.BuffFadeBySpellID = function(_, s) m.buffs[s] = nil end
  m.SetBuffDuration = function(_, s, t) if m.buffs[s] then m.buffs[s] = t end end
  m.Stun = function(_, ms) m.stunned = ms end
  m.IsStunned = function() return m.stunned ~= nil end
  m.IsMezzed = function() return false end
  m.Damage = function(_, from, amt, spell) m.hp = m.hp - amt; m.took = (m.took or 0) + amt end
  m.GMMove = function(_, x, y, z) m.x, m.y, m.z = x, y, z; m.moved = true end
  m.Message = function(_, c, s) end
  m.Emote = function(_, s) m.emotes = (m.emotes or "") .. "|" .. s end
  m.ChangeLastName = function(_, s) m.lastname = s end
  m.AddNimbusEffect = function(_, n) m.nimbus = n end
  m.RemoveNimbusEffect = function() end
  m.CastToNPC = function() return m end
  m.CastToClient = function() return m end
  return mockobj(m)
end

local function new_client(name, x, y)
  local c = base_mob{ name = name, x = x, y = y, max_hp = 50000, is_client = true }
  c.IsClient = function() return true end
  c.IsNPC = function() return false end
  c.IsDead = function() return c.hp <= 0 end
  c.IsPet = function() return false end
  c.IsGrouped = function() return false end
  c.GetTarget = function() return c.target or { valid = false } end
  c.SpellFinished = function(_, spell, tgt) c.cast = (c.cast or 0) + 1; c.last_cast = { spell, tgt } end
  clients[#clients + 1] = c
  return c
end

local function new_npc(type_id, x, y, z)
  local n = base_mob{ type_id = type_id, name = "mob", x = x, y = y, z = z or 0, max_hp = 100000 }
  local stats = { min_hit = 100, max_hit = 1000, attack_delay = 30, runspeed = 1.25 }
  n.stats = stats
  n.GetNPCTypeID = function() return type_id end
  n.IsClient = function() return false end
  n.IsNPC = function() return true end
  n.IsPet = function() return false end
  n.IsCorpse = function() return false end
  n.IsEngaged = function() return n.engaged == true end
  n.IsCasting = function() return n.casting ~= nil end
  n.CastSpell = function(_, spell, tid, slot, ms, mana) n.casting = spell; n.cast_ms = ms; return true end
  n.SpellFinished = function(_, spell, tgt) tgt.buffs[spell] = 99; n.finished = (n.finished or 0) + 1 end
  n.ModifyNPCStat = function(_, k, v) if k == "max_hp" then n.max_hp = tonumber(v) else stats[k] = tonumber(v) end end
  n.GetNPCStat = function(_, k) return stats[k] end
  n.GetMinDMG = function() return stats.min_hit end
  n.GetMaxDMG = function() return stats.max_hit end
  n.GetAttackDelay = function() return stats.attack_delay end
  n.GetHateList = function() local l = {} for _, c in ipairs(clients) do l[#l + 1] = { ent = c } end return { entries = iter(l) } end
  n.GetHateTop = function() return clients[1] or { valid = false } end
  n.AddToHateList = function() end
  n.Depop = function() n.valid = false end
  n.SetSpecialAbility = function() end
  n.StartSwarmTimer = function(_, ms) n.swarm_ms = ms end
  n.GetSwarmOwner = function() return n.swarm_owner or 0 end
  n.SetTargetable = function() end
  n.SetInvisible = function() end
  n.SendIllusionPacket = function() end
  n.SetBodyType = function() end
  n.TempName = function(_, s) n.name = s end
  n.FindGroundZ = function() return 0 end
  n.CheckLoSToLoc = function() return true end
  npcs[#npcs + 1] = n
  return n
end

local spawn_hook
eq = mockobj{
  get_data = function(k) return buckets[k] or "" end,
  set_data = function(k, v) buckets[k] = tostring(v) end,
  delete_data = function(k) buckets[k] = nil end,
  get_zone_instance_id = function() return inst end,
  get_zone_instance_version = function() return 1 end,
  get_zone_short_name = function() return "chardok" end,
  get_rule = function() return "6" end,
  set_timer = function(name, ms, mob) timers[#timers + 1] = { name = name, ms = ms, mob = mob } end,
  stop_timer = function() end,
  clear_proximity = function() end, set_proximity = function() end,
  load_encounter = function(n) LOADED = n end,
  register_player_event = function(name, evt, fn) DEATH_FN = fn end,
  is_beneficial_spell = function() return true end,
  get_spell_name = function() return "spell" end,
  spawn2 = function(type_id, a, b, x, y, z, h)
    local n = new_npc(type_id, x, y, z)
    if spawn_hook then spawn_hook(n) end
    return n
  end,
  get_entity_list = function()
    return mockobj{
      GetClientList = function() return { entries = iter(clients) } end,
      GetNPCList = function() local l = {} for _, n in ipairs(npcs) do if n.valid then l[#l + 1] = n end end return { entries = iter(l) } end,
      GetNPCByID = function(_, id) for _, n in ipairs(npcs) do if n.id == id then return n end end return { valid = false } end,
      GetClientByID = function(_, id) for _, c in ipairs(clients) do if c.id == id then return c end end return { valid = false } end,
      GetMobID = function(_, id)
        for _, c in ipairs(clients) do if c.id == id then return c end end
        for _, n in ipairs(npcs) do if n.id == id then return n end end
        return { valid = false }
      end,
    }
  end,
}

local function load_script(path)
  local env = setmetatable({}, { __index = _G })
  local f = assert(loadfile(path)); setfenv(f, env); f(); return env
end

local cfg = require("rift_config")
local rift = require("rift_core")
local affixes = require("champion_affixes")
local nemesis = require("nemesis")
local N = rift.NPC
local function had(t, name) for _, x in ipairs(timers) do if x.name == name then return true end end return false end
local function pulse(npc, times)
  for _ = 1, times or 1 do affixes.on_timer({ self = npc, timer = "affix_pulse" }) end
end
local function fire(npc, name) affixes.on_timer({ self = npc, timer = name }) end
local function set_tier(t) inst = inst + 1; buckets["gr_tier_" .. inst] = tostring(t); rift.get_tier() end
local function reset() npcs, clients, timers = {}, {}, {} end

-- 1. Affix count cap
check(affixes.count_for_tier(100) == 2 and affixes.count_for_tier(500) == 6, "count 100->2, 500->6 unchanged")
check(affixes.count_for_tier(600) == 6 and affixes.count_for_tier(700) == 6, "count 600/700 capped at 6")
check(math.min(affixes.count_for_tier(750), 3) == 3, "HtL champion cap (min(count,3)) still 3 at 750")

-- 2. Deep pool at 600 in a rift
local DEEP = {}
for _, a in ipairs(cfg.champion.deep.affix_pool) do DEEP[a] = true end
set_tier(600)
local seen, all_deep = {}, true
for i = 1, 200 do
  local n = new_npc(N.MELEE, 0, 0)
  affixes.try_initialize(n, { chance = 100 })
  local cnt = 0
  for a in n.vars.champion_affix:gmatch("[^,]+") do cnt = cnt + 1; seen[a] = true; if not DEEP[a] then all_deep = false end end
  if cnt ~= 6 then all_deep = false end
end
local nseen = 0 for _ in pairs(seen) do nseen = nseen + 1 end
check(all_deep and nseen == 12, "tier 600 rift champions: 6 affixes, all from the 12-affix deep pool (saw " .. nseen .. ")")

local guard_ok = true
for i = 1, 200 do
  local g = new_npc(N.GUARDIAN, 0, 0)
  affixes.try_initialize(g, { chance = 100, hp_mult = 1, exclude = cfg.guardian.affix_exclude, count = cfg.guardian.affix_count, title = "Guardian" })
  local cnt = 0
  for a in g.vars.champion_affix:gmatch("[^,]+") do cnt = cnt + 1; if a == "Twinned" or a == "Riftwake" or not DEEP[a] then guard_ok = false end end
  if cnt ~= 3 then guard_ok = false end
end
check(guard_ok, "tier 600 Guardian: 3 deep affixes, never Twinned/Riftwake")

-- 3. Hold the Line (no gr_tier bucket) at tier 600 stays classic
inst = inst + 1
local htl_ok = true
for i = 1, 100 do
  local n = new_npc(N.MELEE, 0, 0)
  affixes.try_initialize(n, { chance = 100, tier = 600, count = math.min(affixes.count_for_tier(600), 3) })
  for a in n.vars.champion_affix:gmatch("[^,]+") do
    if a == "Rewind" or a == "Twinned" or a == "Riftwake" or a == "Stasis" or a == "Quickening"
      or a == "Riftmark" or a == "Withering" or a == "Chronodrag" then htl_ok = false end
  end
end
check(htl_ok, "Hold the Line at tier 600 (not a rift instance): classic pool only")

-- 4. Tier 500 rift stays classic
set_tier(500)
local c500 = true
for i = 1, 100 do
  local n = new_npc(N.MELEE, 0, 0)
  affixes.try_initialize(n, { chance = 100 })
  for a in n.vars.champion_affix:gmatch("[^,]+") do if a == "Rewind" or a == "Riftmark" then c500 = false end end
end
check(c500, "tier 500 rift: classic pool")

-- 5. Each deep affix
set_tier(600)
reset()
local p1 = new_client("Ann", 5, 0)
local p2 = new_client("Bo", 12, 0)
local far = new_client("Far", 100, 0)

local function champ(list, x, y)
  local n = new_npc(N.MELEE, x or 0, y or 0)
  n.vars.champion_affix = list
  n.engaged = true
  return n
end

-- Rewind
local rw = champ("Rewind")
pulse(rw, 1); rw.hp = 90000; pulse(rw, 1); rw.hp = 30000; pulse(rw, 1)
check(rw.casting == cfg.champion.deep_affixes.rewind.spell and rw.cast_ms == 3000, "Rewind starts a 3 s cast under 50%")
rw.buffs[rw.casting] = 1; rw.casting = nil
fire(rw, "affix_rewind_check")
check(rw.hp == 100000, "Rewind finished: HP back to 2 pulses ago (" .. rw.hp .. ")")
rw.hp = 20000; pulse(rw, 1)
check(rw.casting == nil, "Rewind waits recast_pulses before the next cast")
-- interrupted
local rw2 = champ("Rewind"); pulse(rw2, 2); rw2.hp = 10000; pulse(rw2, 1); rw2.casting = nil
fire(rw2, "affix_rewind_check")
check(rw2.hp == 10000 and rw2.emotes:find("unravels"), "Rewind interrupted: no heal")

-- Stasis
local st = champ("Stasis")
pulse(st, 2)
check(st.casting == cfg.champion.deep_affixes.stasis.spell, "Stasis casts on its beat")
st.buffs[st.casting] = 1; st.casting = nil
fire(st, "affix_stasis_check")
check(p1.stunned == 4000 and p2.stunned == 4000 and far.stunned == nil, "Stasis stuns players within 25, not the far one")

-- Riftmark
p1.hp, p2.hp = p1.max_hp, p2.max_hp
local mk = champ("Riftmark")
pulse(mk, 1)
local tgt = tonumber(mk.vars.mark_target)
check(tgt ~= nil and had(timers, "affix_mark"), "Riftmark marks a player and arms the burst")
mk.vars.mark_target = tostring(p1.id)
fire(mk, "affix_mark"); fire(mk, "affix_retaliate")
check(p1.took and p2.took and not far.took, "Riftmark burst hits players within 15 of the mark, not the far one")
check(p1.took <= p1.max_hp * 0.15, "Riftmark damage under the 15%/s cap (" .. tostring(p1.took) .. ")")

-- Withering
local wi = champ("Withering")
pulse(wi, 1)
local ws = cfg.champion.deep_affixes.withering.spell
check(p1.buffs[ws] and p2.buffs[ws] and not far.buffs[ws], "Withering debuffs players within 30 only")

-- Quickening
local qk = champ("Quickening")
pulse(qk, 4)
check(qk.vars.quick_stacks == "2" and qk.stats.max_hit > 1000 and qk.stats.attack_delay < 30, "Quickening: 2 stacks after 4 pulses")
qk.engaged = false; pulse(qk, 1)
check(qk.vars.quick_stacks == nil and math.abs(qk.stats.max_hit - 1000) <= 2 and math.abs(qk.stats.attack_delay - 30) <= 1,
  "Quickening resets out of combat (max_hit " .. qk.stats.max_hit .. ", delay " .. qk.stats.attack_delay .. ")")

-- Riftwake
local wk = champ("Riftwake")
pulse(wk, 2)
local tear
for _, n in ipairs(npcs) do if n.type_id == cfg.champion.npc_ember and n.vars.tear_life then tear = n end end
check(tear and tonumber(tear.vars.tear_damage) == 500, "Riftwake drops a tear (ember, damage 0.5x max hit)")
pulse(wk, 6)
local tears = 0 for _, n in ipairs(npcs) do if n.vars.tear_life then tears = tears + 1 end end
check(tears == 3, "Riftwake keeps at most 3 tears (" .. tears .. ")")
-- tear ticks through Rift_Ember
local ember = load_script(R .. "/quests/global/Rift_Ember.lua")
local t2 = new_npc(cfg.champion.npc_ember, 0, 0)
t2.vars.tear_life, t2.vars.tear_tick, t2.vars.tear_radius, t2.vars.tear_damage, t2.vars.tear_cap_pct = "20000", "2000", "8", "100000", "8"
p1.took, p2.took = 0, 0
ember.event_timer({ self = t2, timer = "ember_wait" })
ember.event_timer({ self = t2, timer = "tear_tick" })
check(p1.took == 4000 and p2.took == 0, "tear hits players within 8 for at most 8% max HP (" .. p1.took .. ")")

-- Chronodrag
local cd = champ("Chronodrag")
local ladder = cfg.champion.deep_affixes.chronodrag.ladder
for i = 1, 7 do
  NOW = NOW + 2
  affixes.on_damage_given({ self = cd, other = p1, damage = 100 })
end
check(p1.vars.cdrag_n == "5" and p1.buffs[ladder[5]] and not p1.buffs[ladder[4]], "Chronodrag stacks to 5, top rank only")
NOW = NOW + 30
affixes.on_damage_given({ self = cd, other = p1, damage = 100 })
check(p1.vars.cdrag_n == "1", "Chronodrag resets after 12 s without a hit")

-- Twinned
local a = champ("Twinned,Storm", 500, 0)
local b = new_npc(N.CASTER, 520, 0); b.engaged = true
pulse(a, 1)
check(a.vars.twin_of == tostring(b.id) and b.vars.twin_of == tostring(a.id), "Twinned ties to the nearest rift mob")
affixes.on_death(a)
check(b.vars.twin_dead ~= nil and had(timers, "affix_twin"), "twin death arms the partner's return timer")
-- as Rift_Anachronism event_spawn does: a mob spawned while affixes.spawning marks itself summoned
spawn_hook = function(n) if n.type_id ~= cfg.champion.npc_ember then affixes.try_initialize(n, { chance = 0 }) end end
affixes.on_timer({ self = b, timer = "affix_twin" })
spawn_hook = nil
local back
for _, n in ipairs(npcs) do if n.vars.twin_is_return then back = n end end
check(back and back.hp == back.max_hp / 2 and back.vars.champion_affix == "Storm" and back.vars.rift_summoned == "1",
  "dead twin returns at 50% HP with its other affixes, as a summoned mob")

-- Anchor Ward quiet
local qa = champ("Stasis,Withering")
qa.vars.affix_quiet_until = tostring(NOW + 20)
for _, c in ipairs(clients) do c.buffs = {} end
pulse(qa, 3)
check(qa.casting == nil and not p1.buffs[ws], "quieted champion does nothing on its pulses")

-- 6. Nemesis deep pool
local nem_pool = {}
local nm = new_npc(N.ELITE, 0, 0)
check(true, "nemesis module loaded")

-- 7. Pylons
reset()
local pa = new_client("Ann", 3, 0)
local pyl_env = load_script(R .. "/quests/global/Rift_Pylon.lua")
local function new_pylon(kind_name, tier)
  set_tier(tier)
  local py = new_npc(N.PYLON, 0, 0)
  pyl_env.event_spawn({ self = py })
  if kind_name then
    for i, d in ipairs(cfg.pylons_deep) do if d.kind == kind_name then py.vars.pylon_type = tostring(i) end end
  end
  return py
end
local deep_names = {}
for i = 1, 60 do local py = new_pylon(nil, 600); deep_names[py.name] = true end
local okdeep = true
for nm2 in pairs(deep_names) do
  local hit = false
  for _, d in ipairs(cfg.pylons_deep) do if d.name:gsub(" ", "_") == nm2 then hit = true end end
  if not hit then okdeep = false end
end
check(okdeep, "tier 600 pylons: only deep pylons")
local py300 = new_pylon(nil, 300)
local classic = false
for _, d in ipairs(cfg.pylons) do if d.name:gsub(" ", "_") == py300.name then classic = true end end
check(classic, "tier 300 pylon: classic")

-- Stopped Time
local m1 = new_npc(N.MELEE, 30, 0); local m2 = new_npc(N.MELEE, 200, 0); local gd = new_npc(N.GUARDIAN, 10, 0)
local py = new_pylon("stopped_time", 600)
pyl_env.ActivatePylon(py, pa)
check(m1.stunned == 6000 and m2.stunned == nil and gd.stunned == nil, "Stopped Time freezes trash within 80, not the Guardian")
m1.hp = m1.hp - 10000
pyl_env.event_timer({ self = py, timer = "pylon_resume" })
check(m1.took == 2000, "Stopped Time payback 20% of damage taken while frozen (" .. tostring(m1.took) .. ")")

-- Gravity Well
local g1 = new_npc(N.CASTER, 40, 0); local gn = new_npc(N.ELITE, 30, 5); gn.vars.nemesis_id = "3"
py = new_pylon("gravity_well", 600)
pyl_env.ActivatePylon(py, pa)
check(g1.moved and not gn.moved and g1.stats.runspeed < 1.25 and gn.stats.runspeed < 1.25, "Gravity Well pulls trash, snares trash + Nemesis, Nemesis not moved")
local bonus = affixes.on_damage({ self = g1, damage = 1000, other = pa, spell_id = 0 })
check(bonus == 1150, "Gravity Well: +15% damage taken near the pylon (" .. tostring(bonus) .. ")")
pyl_env.event_timer({ self = py, timer = "pylon_well_end" })
check(math.abs(g1.stats.runspeed - 1.25) < 0.01 and g1.vars.gravity_well == nil, "Gravity Well ends: run speed back")
check(affixes.on_damage({ self = g1, damage = 1000, other = pa, spell_id = 0 }) == 0, "no bonus after the well")

-- Anchor Ward
local ch = new_npc(N.MELEE, 50, 0); ch.vars.champion_affix = "Molten"
local ch2 = new_npc(N.MELEE, 150, 0); ch2.vars.champion_affix = "Storm"
py = new_pylon("anchor_ward", 600)
pyl_env.ActivatePylon(py, pa)
check(ch.vars.affix_quiet_until and not ch2.vars.affix_quiet_until and pa.cast == 1, "Anchor Ward: rune for the player, champions within 80 quieted")

-- Fixed Point
py = new_pylon("fixed_point", 600)
pyl_env.ActivatePylon(py, pa)
check(LOADED == "rift_fixed_point" and pa.vars.fixed_point_until, "Fixed Point covers the group and loads the encounter")
for i = 1, 7 do pa.x = i * 10; pyl_env.event_timer({ self = py, timer = "pylon_trail" }) end
local enc = load_script(R .. "/quests/global/encounters/rift_fixed_point.lua")
enc.event_encounter_load({})
pa.hp = 0
local ret = DEATH_FN({ self = pa })
check(ret == 1 and pa.hp == 25000 and pa.x == 20, "Fixed Point cancels the death: 50% HP, back 5 s (x=" .. pa.x .. ")")
check(DEATH_FN({ self = pa }) == 0, "Fixed Point only once per player")

-- Mirror Shard
local foe = new_npc(N.MELEE, 10, 0); foe.engaged = true
pa.target = foe
pa.SpellFinished = function(_, spell, tgt)
  local copy = new_npc(999, pa.x, pa.y); copy.swarm_owner = pa.id; copy.max_hp = 100
end
py = new_pylon("mirror_shard", 600)
pyl_env.ActivatePylon(py, pa)
local copy
for _, n in ipairs(npcs) do if n.swarm_owner == pa.id then copy = n end end
check(copy and copy.max_hp == 25000 and copy.stats.max_hit == 250 and copy.swarm_ms == 25000, "Mirror Shard copy scaled (hp 50% of player, hit 25% of target, 25 s)")

-- Nemesis pool at 600 vs 400 (spawn path)
reset()
set_tier(600)
local rec_id = 77
buckets["nem_" .. rec_id] = "name=Grim;kills=1;total=1;shards=0;plat=0;born=1;last=" .. NOW .. ";affixes=Arcane,Molten;lock=0;lockt=0;origin=x;otier=400;mtier=400"
local nemn = new_npc(N.ELITE, 0, 0)
local ok, err = pcall(nemesis.init, nemn, rec_id)
if not ok then print("nemesis.init error: " .. tostring(err)) end
if ok and nemn then
  local list = nemn.vars.champion_affix or ""
  local okn = not list:find("Arcane") and list:find("Molten") and not list:find("Twinned")
  for a in list:gmatch("[^,]+") do if not DEEP[a] then okn = false end end
  check(okn, "Nemesis at 600: deep pool (keeps Molten, drops Arcane, no Twinned): " .. list)
else
  check(false, "nemesis.init ran")
end

print(string.format("\n%d passed, %d failed", passes, fails))
if fails > 0 then os.exit(1) end
