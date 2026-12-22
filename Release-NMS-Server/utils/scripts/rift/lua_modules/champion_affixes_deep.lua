-- ============================================================================
-- DEEP CHAMPION AFFIXES, TIERS 501-700 (champion_affixes_deep.lua)
-- Deploy to: quests/lua_modules/champion_affixes_deep.lua   (next to champion_affixes.lua, which loads it)
--
-- The eight affixes only champions in a real rift at rift_config.deep.from_tier and up can roll (user
-- 2026-12-22): Rewind, Twinned, Riftwake, Stasis, Quickening, Riftmark, Withering, Chronodrag. They ride the
-- champion pulse in champion_affixes.lua (every_pulses), like the old ones; the only extra timers are one-shot
-- ones for a warning or a cast check, the way Storm and Phasing already work. Every number is in
-- rift_config.lua (champion.deep_affixes). Hold the Line, raid portals and tiers 1-500 never roll these.
-- ============================================================================

local deep = {}

local top = require("rift_config")
local cfg = top.champion
local D   = cfg.deep_affixes or {}
local rift = require("rift_core")

local REWIND, TWINNED, WAKE   = D.rewind or {}, D.twinned or {}, D.riftwake or {}
local STASIS, QUICK, MARK     = D.stasis or {}, D.quickening or {}, D.riftmark or {}
local WITHER, DRAG            = D.withering or {}, D.chronodrag or {}

deep.NAMES = {
    Rewind = true, Twinned = true, Riftwake = true, Stasis = true,
    Quickening = true, Riftmark = true, Withering = true, Chronodrag = true,
}

-- Helpers shared with champion_affixes.lua (set by deep.init: queue_damage, hated_players, hated_clients,
-- spawn_summoned, has, get)
local H, affixes

function deep.init(module, helpers)
    affixes, H = module, helpers
end

local function every(pulses, n, offset)
    n = math.max(1, n or 1)
    return pulses % n == (offset or 0) % n
end

local function dist(a, b)
    return a:CalculateDistance(b:GetX(), b:GetY(), b:GetZ())
end

-- Clients in this zone within range of a mob (players, not pets)
local function clients_near(mob, range)
    local list = {}
    for c in eq.get_entity_list():GetClientList().entries do
        if c.valid and not c:IsDead() and dist(c, mob) <= range then table.insert(list, c) end
    end
    return list
end

-- Rift archetypes (trash, Executioners, Defenders): the only mobs a twin can be tied to
local function is_archetype(npc)
    local id, N = npc:GetNPCTypeID(), rift.NPC
    return id == N.MELEE or id == N.CASTER or id == N.DISRUPT or id == N.ELITE or id == N.DEFENDER
end

-- ----------------------------------------------------------------------------
-- Cast-bar affixes (Rewind, Stasis): the champion casts a harmless self buff with a real cast bar, so stuns,
-- silences and anything else that interrupts an NPC cast stops it. A check timer just after the cast time
-- looks for the buff: there = the cast finished.
-- ----------------------------------------------------------------------------
local function start_cast(npc, spell_id, cast_ms, check_timer)
    if not spell_id or spell_id <= 0 or npc:IsCasting() or npc:IsStunned() or npc:IsMezzed() then return false end
    npc:BuffFadeBySpellID(spell_id)
    if not npc:CastSpell(spell_id, npc:GetID(), 1, cast_ms, 0) then return false end
    eq.set_timer(check_timer, cast_ms + 400)
    return true
end

local function cast_landed(npc, spell_id)
    if npc:FindBuff(spell_id) then
        npc:BuffFadeBySpellID(spell_id)
        return true
    end
    return false
end

-- Rewind: HP is noted every pulse; under trigger_pct it casts, and a finished cast puts its HP back to what it
-- was lookback_pulses ago
local function rewind_pulse(npc, pulses)
    local hist = {}
    for v in string.gmatch(npc:GetEntityVariable("rw_hist") or "", "%d+") do table.insert(hist, tonumber(v)) end
    table.insert(hist, npc:GetHP())
    local keep = (REWIND.lookback_pulses or 2) + 1
    while #hist > keep do table.remove(hist, 1) end
    npc:SetEntityVariable("rw_hist", table.concat(hist, ","))

    if #hist < keep then return end
    local uses = tonumber(npc:GetEntityVariable("rw_uses")) or 0
    if uses >= (REWIND.max_uses or 2) then return end
    if npc:GetHP() * 100 > npc:GetMaxHP() * (REWIND.trigger_pct or 50) then return end
    local last = tonumber(npc:GetEntityVariable("rw_last")) or -1000
    if pulses - last < (REWIND.recast_pulses or 8) then return end
    if hist[1] <= npc:GetHP() then return end   -- nothing to win back

    if start_cast(npc, REWIND.spell, REWIND.cast_ms or 3000, "affix_rewind_check") then
        npc:SetEntityVariable("rw_last", tostring(pulses))
        npc:SetEntityVariable("rw_uses", tostring(uses + 1))
        npc:SetEntityVariable("rw_target", tostring(hist[1]))
        npc:Emote(" begins to pull time backward around itself! Interrupt it!")
    end
end

local function rewind_check(npc)
    local target = tonumber(npc:GetEntityVariable("rw_target")) or 0
    npc:DeleteEntityVariable("rw_target")
    if cast_landed(npc, REWIND.spell) then
        if target > npc:GetHP() then
            npc:SetHP(math.min(target, npc:GetMaxHP()))
            npc:Emote(" snaps back to a moment ago, its wounds undone!")
        end
    else
        npc:Emote("'s rewind unravels!")
    end
end

-- Stasis: a cast that, if it finishes, stuns every player within radius (each player's own stun immunity
-- timer still applies, rule Custom:StunImmunityTimerMultiplier)
local function stasis_pulse(npc)
    if start_cast(npc, STASIS.spell, STASIS.cast_ms or 2500, "affix_stasis_check") then
        npc:Emote(string.format(" gathers time into a still point! Step back %d paces or interrupt it!", STASIS.radius or 25))
    end
end

local function stasis_check(npc)
    if not cast_landed(npc, STASIS.spell) then
        npc:Emote("'s stasis collapses!")
        return
    end
    npc:Emote(" releases a pulse of frozen time!")
    for _, c in ipairs(clients_near(npc, STASIS.radius or 25)) do
        c:Stun(STASIS.stun_ms or 4000)
    end
end

-- ----------------------------------------------------------------------------
-- Twinned: on its first pulse in a fight it ties itself to the nearest other rift mob. If one of the pair dies
-- and the other is still up window_ms later, the dead one comes back at return_hp_pct (once; the one that comes
-- back is summoned, so it gives no second progress).
-- ----------------------------------------------------------------------------
local function twin_pair(npc)
    if npc:EntityVariableExists("twin_of") or npc:EntityVariableExists("twin_is_return") then return end
    local best, best_d = nil, TWINNED.pair_range or 60
    for n in eq.get_entity_list():GetNPCList().entries do
        if n.valid and n:GetID() ~= npc:GetID() and n:GetHP() > 0 and is_archetype(n)
            and not n:EntityVariableExists("twin_of") and not n:EntityVariableExists("nemesis_id")
            and not n:EntityVariableExists("rift_summoned") then
            local d = dist(n, npc)
            if d <= best_d then best, best_d = n, d end
        end
    end
    if not best then return end
    npc:SetEntityVariable("twin_of", tostring(best:GetID()))
    best:SetEntityVariable("twin_of", tostring(npc:GetID()))
    if not affixes.get(best) then best:ChangeLastName("Twin") end
    npc:Emote(string.format(" binds its fate to %s! Kill them together!", best:GetCleanName()))
end

-- From on_death of any mob: a twin whose partner still stands arms the partner's return timer
local function twin_died(npc)
    local partner_id = tonumber(npc:GetEntityVariable("twin_of") or "")
    if not partner_id or npc:EntityVariableExists("twin_is_return") then return end
    local partner = eq.get_entity_list():GetNPCByID(partner_id)
    if not partner.valid or partner:IsCorpse() or partner:GetHP() <= 0 then return end
    if partner:GetEntityVariable("twin_of") ~= tostring(npc:GetID()) then return end

    local list = {}
    for a in string.gmatch(affixes.get(npc) or "", "[^,]+") do
        if a ~= "Twinned" then table.insert(list, a) end
    end
    partner:SetEntityVariable("twin_dead", table.concat({
        npc:GetNPCTypeID(), math.floor(npc:GetX()), math.floor(npc:GetY()), math.floor(npc:GetZ()), math.floor(npc:GetHeading()),
        npc:GetRace(), npc:GetGender(), npc:GetTexture(), npc:GetHelmTexture(), npc:GetSize(), npc:GetBodyType(),
        npc:GetMaxHP(), (string.gsub(npc:GetCleanName(), " ", "_")), table.concat(list, ","),
    }, "|"))
    partner:DeleteEntityVariable("twin_of")
    eq.set_timer("affix_twin", TWINNED.window_ms or 10000, partner)
    npc:Emote(string.format(" falls, but its twin still stands. Kill %s in %d seconds or it returns!",
        partner:GetCleanName(), math.floor((TWINNED.window_ms or 10000) / 1000)))
end

local function twin_return(npc)
    local raw = npc:GetEntityVariable("twin_dead") or ""
    npc:DeleteEntityVariable("twin_dead")
    if raw == "" or npc:GetHP() <= 0 or affixes.quiet(npc) then return end
    local f = {}
    for v in string.gmatch(raw .. "|", "([^|]*)|") do table.insert(f, v) end
    local n = function(i) return tonumber(f[i]) or 0 end

    local copy = H.spawn_summoned(n(1), n(2), n(3), n(4), n(5))
    if not copy then return end
    copy = copy:CastToNPC()
    copy:SetEntityVariable("twin_is_return", "1")
    copy:SendIllusionPacket({ race = n(6), gender = n(7), texture = n(8), helmtexture = n(9), size = n(10) })
    copy:SetBodyType(n(11), true)
    if f[13] and f[13] ~= "" then copy:TempName(f[13]) end
    local max_hp = math.max(1, n(12))
    copy:ModifyNPCStat("max_hp", tostring(max_hp))
    copy:SetHP(math.max(1, math.floor(max_hp * (TWINNED.return_hp_pct or 50) / 100)))

    local list = f[14] or ""
    if list ~= "" then
        copy:SetEntityVariable("champion_affix", list)
        local surname = string.gsub(list, ",", " ") .. " Champion"
        copy:ChangeLastName(surname)
        copy:SetEntityVariable("affix_surname", surname)
        if affixes.has(copy, "Juggernaut") then
            for _, ability in ipairs({ SpecialAbility.unstunable, SpecialAbility.unsnareable, SpecialAbility.unslowable,
                                       SpecialAbility.unmezable, SpecialAbility.uncharmable, SpecialAbility.unfearable }) do
                copy:SetSpecialAbility(ability, 1)
            end
        end
        eq.set_timer("affix_pulse", cfg.pulse_ms, copy)
    else
        copy:ChangeLastName("Twin")
    end
    local target = npc:GetHateTop()
    if target.valid then copy:AddToHateList(target, 1) end
    npc:Emote(" calls its twin back from a moment ago!")
end

-- ----------------------------------------------------------------------------
-- Riftwake: drops a tear at its feet. The tear is a Rift_Ember (Rift_Ember.lua, tear mode) that hurts players
-- within radius every tick_ms for lifetime_ms. At most max_tears up at once per champion.
-- ----------------------------------------------------------------------------
local function riftwake(npc)
    local alive, kept = 0, {}
    for id in string.gmatch(npc:GetEntityVariable("wake_ids") or "", "%d+") do
        local t = eq.get_entity_list():GetNPCByID(tonumber(id))
        if t.valid then alive = alive + 1; table.insert(kept, id) end
    end
    if alive >= (WAKE.max_tears or 3) then return end

    local tear = eq.spawn2(cfg.npc_ember or 1200025, 0, 0, npc:GetX(), npc:GetY(), npc:GetZ(), npc:GetHeading())
    if not tear.valid then return end
    tear = tear:CastToNPC()
    tear:SetEntityVariable("tear_life", tostring(WAKE.lifetime_ms or 20000))
    tear:SetEntityVariable("tear_tick", tostring(WAKE.tick_ms or 2000))
    tear:SetEntityVariable("tear_radius", tostring(WAKE.radius or 8))
    tear:SetEntityVariable("tear_damage", tostring(math.floor(npc:GetMaxDMG() * (WAKE.damage_mult or 0.5))))
    tear:SetEntityVariable("tear_cap_pct", tostring(WAKE.max_hp_pct or 8))
    tear:SetEntityVariable("tear_spell", tostring(WAKE.spell or 0))
    tear:SetEntityVariable("tear_nimbus", tostring(WAKE.nimbus or 0))
    table.insert(kept, tostring(tear:GetID()))
    npc:SetEntityVariable("wake_ids", table.concat(kept, ","))
    npc:Emote(" tears the ground open at its feet!")
end

-- ----------------------------------------------------------------------------
-- Quickening: every few pulses in combat, more damage and faster attacks, up to max_stacks; out of combat it
-- goes back. Changes are made relative to the current numbers so they sit cleanly on anything else that
-- changed them (a Guardian's burn stacks, for one).
-- ----------------------------------------------------------------------------
local function scale_hits(npc, mult_dmg, mult_delay)
    npc:ModifyNPCStat("min_hit", tostring(math.max(1, math.floor(npc:GetMinDMG() * mult_dmg + 0.5))))
    npc:ModifyNPCStat("max_hit", tostring(math.max(1, math.floor(npc:GetMaxDMG() * mult_dmg + 0.5))))
    npc:ModifyNPCStat("attack_delay", tostring(math.max(1, math.floor(npc:GetAttackDelay() * mult_delay + 0.5))))
end

local function quicken(npc)
    local n = tonumber(npc:GetEntityVariable("quick_stacks")) or 0
    if n >= (QUICK.max_stacks or 10) then return end
    local d, s = (QUICK.dmg_pct or 6) / 100, (QUICK.speed_pct or 4) / 100
    scale_hits(npc, (1 + d * (n + 1)) / (1 + d * n), (1 + s * n) / (1 + s * (n + 1)))
    npc:SetEntityVariable("quick_stacks", tostring(n + 1))
    if (n + 1) % 3 == 0 or n + 1 == (QUICK.max_stacks or 10) then
        npc:Emote(string.format(" moves faster and faster! (%d)", n + 1))
    end
end

local function quicken_reset(npc)
    local n = tonumber(npc:GetEntityVariable("quick_stacks")) or 0
    if n <= 0 then return end
    local d, s = (QUICK.dmg_pct or 6) / 100, (QUICK.speed_pct or 4) / 100
    scale_hits(npc, 1 / (1 + d * n), 1 + s * n)
    npc:DeleteEntityVariable("quick_stacks")
end

-- ----------------------------------------------------------------------------
-- Riftmark: marks a random player; warn_ms later a void burst hits every player within radius of them
-- (through the same capped retaliation queue as Storm)
-- ----------------------------------------------------------------------------
local function riftmark(npc)
    local list = H.hated_clients(npc)
    if #list == 0 then return end
    local target = list[math.random(1, #list)]
    npc:SetEntityVariable("mark_target", tostring(target:GetID()))
    npc:Emote(string.format(" marks %s with a rift sigil! Everyone near them, get clear!", target:GetCleanName()))
    target:Message(13, string.format("You are marked! In %d seconds the rift bursts around you: move away from your group!",
        math.floor((MARK.warn_ms or 5000) / 1000)))
    eq.set_timer("affix_mark", MARK.warn_ms or 5000)
end

local function riftmark_burst(npc)
    local id = tonumber(npc:GetEntityVariable("mark_target")) or 0
    npc:DeleteEntityVariable("mark_target")
    local target = eq.get_entity_list():GetClientByID(id)
    if not target.valid or target:IsDead() then return end
    local damage = math.floor(npc:GetMaxDMG() * (MARK.damage_mult or 1.5))
    local hit = {}
    for _, c in ipairs(clients_near(target, MARK.radius or 15)) do
        hit[c:GetID()] = true
        H.queue_damage(npc, c, damage, MARK.spell or 0)
    end
    for _, m in ipairs(H.hated_players(npc)) do   -- pets standing in it too
        if not hit[m:GetID()] and dist(m, target) <= (MARK.radius or 15) then
            H.queue_damage(npc, m, damage, MARK.spell or 0)
        end
    end
    npc:Emote(string.format("'s sigil on %s bursts!", target:GetCleanName()))
end

-- ----------------------------------------------------------------------------
-- Withering: players within radius carry a short heal-reduction debuff (SPA 120), refreshed each pulse they
-- stay in range; outside it the debuff runs out within `ticks` ticks
-- ----------------------------------------------------------------------------
local function wither(npc)
    local spell = WITHER.spell
    if not spell or spell <= 0 then return end
    for _, c in ipairs(clients_near(npc, WITHER.radius or 30)) do
        if not c:FindBuff(spell) then
            npc:SpellFinished(spell, c)
            c:SetBuffDuration(spell, WITHER.ticks or 2)
        end
    end
end

-- ----------------------------------------------------------------------------
-- Chronodrag: each hit it lands adds a stack of attack slow on that target (ranks in `ladder`, weakest first),
-- at most one stack per min_gap_s; stacks fall off reset_s after the last one
-- ----------------------------------------------------------------------------
local function chronodrag(npc, target)
    if not target or not target.valid or not target:IsClient() then return end
    local ladder = DRAG.ladder or {}
    if #ladder == 0 then return end
    local now = os.time()
    local last = tonumber(target:GetEntityVariable("cdrag_t")) or 0
    if now - last < (DRAG.min_gap_s or 1) then return end
    local n = tonumber(target:GetEntityVariable("cdrag_n")) or 0
    if now - last > (DRAG.reset_s or 12) then n = 0 end
    local was = ladder[n]
    n = math.min(n + 1, #ladder)
    target:SetEntityVariable("cdrag_n", tostring(n))
    target:SetEntityVariable("cdrag_t", tostring(now))
    if was and was ~= ladder[n] then target:BuffFadeBySpellID(was) end
    npc:SpellFinished(ladder[n], target)
    target:SetBuffDuration(ladder[n], DRAG.ticks or 2)
end

-- ----------------------------------------------------------------------------
-- Hooks called from champion_affixes.lua
-- ----------------------------------------------------------------------------

-- One affix's beat on the champion pulse (only while engaged and not quieted by an Anchor Ward)
function deep.on_pulse(npc, affix, pulses)
    if affix == "Rewind" then
        rewind_pulse(npc, pulses)
    elseif affix == "Twinned" then
        twin_pair(npc)
    elseif affix == "Riftwake" and every(pulses, WAKE.every_pulses or 2) then
        riftwake(npc)
    elseif affix == "Stasis" and every(pulses, STASIS.every_pulses or 5, 2) then
        stasis_pulse(npc)
    elseif affix == "Quickening" and every(pulses, QUICK.every_pulses or 2) then
        quicken(npc)
    elseif affix == "Riftmark" and every(pulses, MARK.every_pulses or 4, 1) then
        riftmark(npc)
    elseif affix == "Withering" and every(pulses, WITHER.every_pulses or 1) then
        wither(npc)
    end
end

-- Each pulse while the champion is out of combat
function deep.on_idle(npc)
    if affixes.has(npc, "Quickening") then quicken_reset(npc) end
end

-- One-shot timers; true when the timer was one of these
function deep.on_timer(e)
    local npc, t = e.self, e.timer
    if t == "affix_rewind_check" then
        eq.stop_timer(t); rewind_check(npc)
    elseif t == "affix_stasis_check" then
        eq.stop_timer(t); stasis_check(npc)
    elseif t == "affix_mark" then
        eq.stop_timer(t)
        if not affixes.quiet(npc) then riftmark_burst(npc) end
    elseif t == "affix_twin" then
        eq.stop_timer(t); twin_return(npc)
    else
        return false
    end
    return true
end

function deep.on_damage_given(e)
    if affixes.has(e.self, "Chronodrag") then chronodrag(e.self, e.other) end
end

-- Any rift mob's death (twins need not be champions)
function deep.on_death(npc)
    if npc:EntityVariableExists("twin_of") and not affixes.quiet(npc) then twin_died(npc) end
end

return deep
