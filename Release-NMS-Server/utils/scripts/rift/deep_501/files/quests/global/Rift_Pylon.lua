-- ============================================================================
-- PYLON INTERACTION SCRIPT (Rift_Pylon.lua)
-- Deploy to: quests/global/Rift_Pylon.lua   (npc_types.name Rift_Pylon, ID rift.NPC.PYLON)
--
-- rift_core spawns the pylon at 25/50/75% progress; the pylon picks its own
-- type. Players activate it by walking into it or hailing it. Types, spells and
-- pulse timing are set in rift_config.lua (pylons).
--
-- Pulsing pylons stay up, hidden, until their last pulse. Each pulse is cast
-- fresh: Conduit centres on wherever the activator stands, Cleansing reaches every
-- group member in the rift. Pulses stop if the activator dies or leaves.
--
-- 2026-12-22: at rift_config.pylons_deep.from_tier (501) and up only the deep pylons
-- spawn (Stopped Time, Fixed Point, Gravity Well, Mirror Shard, Anchor Ward); the four
-- above stay below it. Same activation. Pylons that last (Stopped Time, Fixed Point,
-- Gravity Well, Mirror Shard) stay up hidden until they are done, like pulsing ones.
-- ============================================================================

local rift = require("rift_core")
local top  = require("rift_config")
local cfg  = top.pylons
local DEEP = top.pylons_deep   -- nil = no deep pylons

local ACTIVATE_RANGE = 10

local function list_for(npc)
    if npc:GetEntityVariable("pylon_deep") == "1" and DEEP then return DEEP end
    return cfg
end

local function pylon_data(npc)
    return list_for(npc)[tonumber(npc:GetEntityVariable("pylon_type")) or 1]
end

-- The activator, if still alive in this zone
local function activator(npc)
    local client = eq.get_entity_list():GetClientByID(tonumber(npc:GetEntityVariable("activator")) or 0)
    if client.valid and not client:IsDead() then
        return client
    end
    return nil
end

-- The activator and their group members in this zone
local function group_of(client)
    local members = {}
    local group   = client:GetGroup()
    if client:IsGrouped() and group.valid then
        for i = 0, 5 do
            local member = group:GetMember(i)
            if member.valid and member:IsClient() and not member:CastToClient():IsDead() then
                table.insert(members, member:CastToClient())
            end
        end
    else
        table.insert(members, client)
    end
    return members
end

local function pulse(npc, data, client)
    if data.kind == "nuke" then
        -- Point-blank AoE from the activator: hits the mobs around them, never players
        client:SpellFinished(data.spell_id, client)
    elseif data.kind == "splash" then
        -- Ground-targeted in game, so applied to each member directly instead
        for _, member in ipairs(group_of(client)) do
            member:SpellEffect(member, data.spell_id, 100)
        end
    else
        -- Buffs are cast by each member on themselves, so self-only spells land
        for _, member in ipairs(group_of(client)) do
            member:SpellFinished(data.spell_id, member)
        end
    end
end

-- ----------------------------------------------------------------------------
-- Deep pylons (tier 501+)
-- ----------------------------------------------------------------------------

-- Rift trash: the archetypes (Executioners and summoned adds included). Bosses: the Guardian and a Nemesis.
local function is_trash(n)
    local id, N = n:GetNPCTypeID(), rift.NPC
    if n:EntityVariableExists("nemesis_id") then return false end
    return id == N.MELEE or id == N.CASTER or id == N.DISRUPT or id == N.ELITE or id == N.DEFENDER
end

local function is_boss(n)
    return n:GetNPCTypeID() == rift.NPC.GUARDIAN or n:EntityVariableExists("nemesis_id")
end

local function npcs_near(npc, radius, want)
    local list = {}
    for n in eq.get_entity_list():GetNPCList().entries do
        if n.valid and n:GetID() ~= npc:GetID() and n:GetHP() > 0 and want(n)
            and n:CalculateDistance(npc:GetX(), npc:GetY(), npc:GetZ()) <= radius then
            table.insert(list, n)
        end
    end
    return list
end

local function save_ids(npc, key, list)
    local ids = {}
    for _, n in ipairs(list) do table.insert(ids, tostring(n:GetID())) end
    npc:SetEntityVariable(key, table.concat(ids, ","))
end

local function each_saved(npc, key, fn)
    for id in string.gmatch(npc:GetEntityVariable(key) or "", "%d+") do
        local n = eq.get_entity_list():GetNPCByID(tonumber(id))
        if n.valid and n:GetHP() > 0 then fn(n) end
    end
end

-- Keep the pylon around, hidden, until `ms` from now (the "pylon_done" timer depops it)
local function stay_hidden(npc, ms)
    npc:SetTargetable(false)
    npc:SetInvisible(1)
    eq.clear_proximity()
    eq.set_timer("pylon_done", ms)
end

-- A spot near the pylon with floor under it that the pylon can see; else the pylon's own spot
local function spot_near(npc, spread)
    local x, y, z = npc:GetX(), npc:GetY(), npc:GetZ()
    local floor = npc:FindGroundZ(x, y, 5)
    if floor <= -99999 then floor = z end
    for _ = 1, 4 do
        local a, d = math.random() * 2 * math.pi, math.random() * spread
        local px, py = x + math.cos(a) * d, y + math.sin(a) * d
        local pz = npc:FindGroundZ(px, py, 5)
        if pz > -99999 and math.abs(pz - floor) <= 15 and npc:CheckLoSToLoc(px, py, pz) then return px, py, pz + 1 end
    end
    return x, y, floor + 1
end

-- Stopped Time: trash near the pylon is stunned (stun immunity ignored: Lua Stun), then takes payback_pct of
-- what it lost while frozen once more. The Guardian and a Nemesis are left alone.
local function stopped_time(npc, data)
    local list = npcs_near(npc, data.radius or 80, is_trash)
    for _, n in ipairs(list) do
        n:SetEntityVariable("st_hp", tostring(n:GetHP()))
        n:Stun(data.freeze_ms or 6000)
    end
    save_ids(npc, "frozen_ids", list)
    eq.set_timer("pylon_resume", (data.freeze_ms or 6000) + 100)
    stay_hidden(npc, (data.freeze_ms or 6000) + 1500)
end

local function stopped_time_resume(npc, data)
    local from = activator(npc) or npc
    each_saved(npc, "frozen_ids", function(n)
        local lost = (tonumber(n:GetEntityVariable("st_hp")) or 0) - n:GetHP()
        n:DeleteEntityVariable("st_hp")
        local extra = math.floor(lost * (data.payback_pct or 20) / 100)
        if extra > 0 then n:Damage(from, extra, data.spell_id or 0, 0) end
    end)
end

-- Fixed Point: each member's first killing blow in window_s is undone (encounters/rift_fixed_point.lua); the
-- pylon notes where each member stands every second so they go back to where they were lookback_s ago
local function fixed_point(npc, data, members)
    eq.load_encounter("rift_fixed_point")
    local untl = os.time() + (data.window_s or 60)
    for _, m in ipairs(members) do
        m:SetEntityVariable("fixed_point_until", tostring(untl))
        m:SetEntityVariable("fixed_point_hp", tostring(data.return_hp_pct or 50))
        m:SetEntityVariable("fixed_point_trail", "")
    end
    local ids = {}
    for _, m in ipairs(members) do table.insert(ids, tostring(m:GetID())) end
    npc:SetEntityVariable("fixed_ids", table.concat(ids, ","))
    eq.set_timer("pylon_trail", 1000)
    stay_hidden(npc, (data.window_s or 60) * 1000 + 1000)
end

local function fixed_point_trail(npc, data)
    local keep = (data.lookback_s or 5) + 1
    for id in string.gmatch(npc:GetEntityVariable("fixed_ids") or "", "%d+") do
        local c = eq.get_entity_list():GetClientByID(tonumber(id))
        if c.valid and not c:IsDead() then
            local trail = {}
            for p in string.gmatch(c:GetEntityVariable("fixed_point_trail") or "", "[^;]+") do table.insert(trail, p) end
            table.insert(trail, string.format("%.1f,%.1f,%.1f,%.1f", c:GetX(), c:GetY(), c:GetZ(), c:GetHeading()))
            while #trail > keep do table.remove(trail, 1) end
            c:SetEntityVariable("fixed_point_trail", table.concat(trail, ";"))
        end
    end
end

-- Gravity Well: trash near the pylon is pulled in and snared; it and any Nemesis caught take bonus_pct% more
-- damage within bonus_radius of the pylon (champion_affixes.on_damage reads "gravity_well"). Bosses aren't moved.
local function gravity_well(npc, data)
    local list = npcs_near(npc, data.radius or 60, function(n) return is_trash(n) or n:EntityVariableExists("nemesis_id") end)
    local secs = math.ceil((data.duration_ms or 15000) / 1000)
    local well = string.format("%.1f,%.1f,%.1f,%d,%d,%d", npc:GetX(), npc:GetY(), npc:GetZ(),
        data.bonus_radius or 20, data.bonus_pct or 15, os.time() + secs)
    for _, n in ipairs(list) do
        if not is_boss(n) then
            local x, y, z = spot_near(npc, 6)
            n:GMMove(x, y, z, n:GetHeading())
        end
        if not n:EntityVariableExists("gw_run") then
            local run = n:GetNPCStat("runspeed")
            n:SetEntityVariable("gw_run", tostring(run))
            n:ModifyNPCStat("runspeed", tostring(run * (100 - (data.snare_pct or 50)) / 100))
        end
        n:SetEntityVariable("gravity_well", well)
    end
    save_ids(npc, "well_ids", list)
    eq.set_timer("pylon_well_end", data.duration_ms or 15000)
    stay_hidden(npc, (data.duration_ms or 15000) + 1500)
end

local function gravity_well_end(npc)
    each_saved(npc, "well_ids", function(n)
        local run = tonumber(n:GetEntityVariable("gw_run") or "")
        if run then n:ModifyNPCStat("runspeed", tostring(run)) end
        n:DeleteEntityVariable("gw_run")
        n:DeleteEntityVariable("gravity_well")
    end)
end

-- Mirror Shard: each member casts the stock Doppelganger on their target (or the nearest foe), then the copy is
-- given HP from its player and hits from its target so it matters at any tier, and a duration_ms lifetime
local function mirror_target(m, data)
    local t = m:GetTarget()
    if t.valid and t:IsNPC() and t:GetHP() > 0 then
        local n = t:CastToNPC()
        if is_trash(n) or is_boss(n) then return n end
    end
    local best, best_d = nil, data.find_range or 100
    for n in eq.get_entity_list():GetNPCList().entries do
        if n.valid and n:GetHP() > 0 and (is_trash(n) or is_boss(n)) and n:IsEngaged() then
            local d = n:CalculateDistance(m:GetX(), m:GetY(), m:GetZ())
            if d <= best_d then best, best_d = n, d end
        end
    end
    return best
end

local function mirror_fix(npc, data)
    local owners = {}
    for id, hit in string.gmatch(npc:GetEntityVariable("mirror_owners") or "", "(%d+):(%d+)") do
        owners[tonumber(id)] = tonumber(hit)
    end
    for n in eq.get_entity_list():GetNPCList().entries do
        local hit = n.valid and owners[n:GetSwarmOwner()]
        if hit and not n:EntityVariableExists("mirror_fixed") then
            local owner = eq.get_entity_list():GetClientByID(n:GetSwarmOwner())
            n:SetEntityVariable("mirror_fixed", "1")
            if owner.valid then
                n:ModifyNPCStat("max_hp", tostring(math.max(1, math.floor(owner:GetMaxHP() * (data.hp_pct or 50) / 100))))
                n:Heal()
            end
            if hit > 0 then
                n:ModifyNPCStat("max_hit", tostring(hit))
                n:ModifyNPCStat("min_hit", tostring(math.max(1, math.floor(hit / 2))))
            end
            n:StartSwarmTimer(data.duration_ms or 25000)
        end
    end
end

local function mirror_shard(npc, data, members)
    local owners = {}
    for _, m in ipairs(members) do
        local t = mirror_target(m, data)
        if t then
            m:SpellFinished(data.spell_id or 4552, t)
            table.insert(owners, string.format("%d:%d", m:GetID(), math.floor(t:GetMaxDMG() * (data.hit_pct or 25) / 100)))
        else
            m:Message(15, "Your mirror image finds nothing to fight.")
        end
    end
    npc:SetEntityVariable("mirror_owners", table.concat(owners, ","))
    mirror_fix(npc, data)
    eq.set_timer("pylon_mirror", 500)   -- once more, for a copy that came in a moment late
    stay_hidden(npc, 2000)
end

-- Anchor Ward: each member gets the rune; every champion (anything with affixes, the Guardian included) within
-- radius of the pylon loses its affix effects for quiet_ms (champion_affixes.quiet)
local function anchor_ward(npc, data, members)
    for _, m in ipairs(members) do m:SpellFinished(data.spell_id or 38306, m) end
    local untl = tostring(os.time() + math.ceil((data.quiet_ms or 20000) / 1000))
    for _, n in ipairs(npcs_near(npc, data.radius or 80, function(n) return n:EntityVariableExists("champion_affix") end)) do
        n:SetEntityVariable("affix_quiet_until", untl)
        n:DeleteEntityVariable("phased")
    end
end

local DEEP_KINDS = { stopped_time = true, fixed_point = true, gravity_well = true, mirror_shard = true, anchor_ward = true }

-- ----------------------------------------------------------------------------
-- Events
-- ----------------------------------------------------------------------------

function event_spawn(e)
    local npc  = e.self
    local deep = DEEP and #DEEP > 0 and rift.get_tier() >= (DEEP.from_tier or 501)
    if deep then npc:SetEntityVariable("pylon_deep", "1") end
    local list = list_for(npc)
    local pylon_type = math.random(1, #list)
    local data       = list[pylon_type]

    npc:SetEntityVariable("pylon_type", tostring(pylon_type))
    npc:TempName((string.gsub(data.name, " ", "_")))

    local x, y = npc:GetX(), npc:GetY()
    eq.set_proximity(x - ACTIVATE_RANGE, x + ACTIVATE_RANGE, y - ACTIVATE_RANGE, y + ACTIVATE_RANGE)

    rift.announce(15, string.format("A %s has appeared in the Rift!", data.name))
end

function event_enter(e)
    ActivatePylon(e.self, e.other)
end

function event_say(e)
    if e.message:findi("hail") then
        ActivatePylon(e.self, e.other)
    end
end

-- A pylon someone attacked is "engaged", and a hail then fires event_aggro_say instead of event_say
function event_aggro_say(e)
    event_say(e)
end

-- Pylons never fight back: drop any hate right away so they stay out of combat
function event_combat(e)
    if e.joined then
        e.self:WipeHateList()
    end
end

function ActivatePylon(npc, client)
    -- Two players can trigger it in the same tick; only the first counts
    if npc:EntityVariableExists("used") then return end
    npc:SetEntityVariable("used", "1")
    npc:SetEntityVariable("activator", tostring(client:GetID()))

    local data = pylon_data(npc)
    rift.announce(13, string.format("%s activated a %s! It %s", client:GetCleanName(), data.name, data.emote))

    if DEEP_KINDS[data.kind] then
        local members = group_of(client)
        if data.kind == "stopped_time" then
            stopped_time(npc, data)
        elseif data.kind == "fixed_point" then
            fixed_point(npc, data, members)
        elseif data.kind == "gravity_well" then
            gravity_well(npc, data)
        elseif data.kind == "mirror_shard" then
            mirror_shard(npc, data, members)
        else
            anchor_ward(npc, data, members)
            npc:Depop(false)
        end
        return
    end

    pulse(npc, data, client)

    local pulses = data.pulses or 1
    if pulses <= 1 then
        npc:Depop(false)
        return
    end

    -- Keep pulsing from a hidden pylon
    npc:SetEntityVariable("pulses_left", tostring(pulses - 1))
    npc:SetTargetable(false)
    npc:SetInvisible(1)
    eq.clear_proximity()
    eq.set_timer("pylon_pulse", data.interval_ms)
end

function event_timer(e)
    local npc = e.self
    if e.timer == "pylon_resume" then
        eq.stop_timer(e.timer)
        stopped_time_resume(npc, pylon_data(npc))
        return
    elseif e.timer == "pylon_trail" then
        fixed_point_trail(npc, pylon_data(npc))
        return
    elseif e.timer == "pylon_well_end" then
        eq.stop_timer(e.timer)
        gravity_well_end(npc)
        return
    elseif e.timer == "pylon_mirror" then
        eq.stop_timer(e.timer)
        mirror_fix(npc, pylon_data(npc))
        return
    elseif e.timer == "pylon_done" then
        eq.stop_timer(e.timer)
        eq.stop_timer("pylon_trail")
        if pylon_data(npc).kind == "gravity_well" then gravity_well_end(npc) end
        npc:Depop(false)
        return
    end

    if e.timer ~= "pylon_pulse" then return end

    local client = activator(npc)
    local left   = tonumber(npc:GetEntityVariable("pulses_left")) or 0
    if not client or left <= 0 then
        eq.stop_timer("pylon_pulse")
        npc:Depop(false)
        return
    end

    pulse(npc, pylon_data(npc), client)
    npc:SetEntityVariable("pulses_left", tostring(left - 1))
end
