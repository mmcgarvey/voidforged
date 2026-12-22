-- ============================================================================
-- MOLTEN EMBER (Rift_Ember.lua)
-- Deploy to: quests/global/Rift_Ember.lua   (npc_types.name Rift_Ember, 1200025)
--
-- Left where a Molten champion dies (champion_affixes.on_death). Invisible and
-- untargetable; after its delay it casts the champion's death blast (Supernova)
-- around itself, then goes away.
-- ============================================================================

function event_spawn(e)
    -- on_death sets the spell and delay right after spawning; read them when the timer fires
    eq.set_timer("ember_wait", 100)
end

-- Tear mode (2026-12-22, Riftwake affix at tier 501+, champion_affixes_deep.lua): the spawner sets tear_life,
-- tear_tick, tear_radius, tear_damage, tear_cap_pct, tear_spell and tear_nimbus. Every tick each player within
-- the radius takes tear_damage (never more than tear_cap_pct of their max HP); the first tick waits one full
-- tick so players can step off. Gone after tear_life ms.
local function tear_tick(npc)
    local radius = tonumber(npc:GetEntityVariable("tear_radius")) or 8
    local damage = tonumber(npc:GetEntityVariable("tear_damage")) or 0
    local cap    = tonumber(npc:GetEntityVariable("tear_cap_pct")) or 8
    local spell  = tonumber(npc:GetEntityVariable("tear_spell")) or 0
    if damage <= 0 then return end
    for c in eq.get_entity_list():GetClientList().entries do
        if c.valid and not c:IsDead() and c:CalculateDistance(npc:GetX(), npc:GetY(), npc:GetZ()) <= radius then
            local hit = math.min(damage, math.floor(c:GetMaxHP() * cap / 100))
            if hit > 0 then c:Damage(npc, hit, spell, 0) end
        end
    end
end

function event_timer(e)
    local npc = e.self
    if e.timer == "ember_wait" and npc:EntityVariableExists("tear_life") then
        eq.stop_timer(e.timer)
        local nimbus = tonumber(npc:GetEntityVariable("tear_nimbus")) or 0
        if nimbus > 0 then npc:AddNimbusEffect(nimbus) end
        eq.set_timer("tear_tick", tonumber(npc:GetEntityVariable("tear_tick")) or 2000)
        eq.set_timer("ember_gone", tonumber(npc:GetEntityVariable("tear_life")) or 20000)
        return
    elseif e.timer == "tear_tick" then
        tear_tick(npc)
        return
    end

    if e.timer == "ember_wait" then
        eq.stop_timer(e.timer)
        local delay = tonumber(npc:GetEntityVariable("ember_delay")) or 3000
        eq.set_timer("ember_warn", math.max(100, delay - 1100))
        eq.set_timer("ember_burst", math.max(200, delay - 100))
    elseif e.timer == "ember_warn" then
        eq.stop_timer(e.timer)
        npc:Emote(" flares blindingly bright!")
    elseif e.timer == "ember_burst" then
        eq.stop_timer(e.timer)
        local spell = tonumber(npc:GetEntityVariable("ember_spell"))
        if spell then npc:SpellFinished(spell, npc) end
        eq.set_timer("ember_gone", 1000)
    elseif e.timer == "ember_gone" then
        eq.stop_timer(e.timer)
        eq.stop_timer("tear_tick")
        npc:Depop(false)
    end
end
