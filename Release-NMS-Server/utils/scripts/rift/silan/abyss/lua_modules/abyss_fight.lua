-- One zone-local attempt. Never retain Lua entity handles between callbacks.
local C=require("abyss_config")
local Q=require("abyss_core")
local F={}
local active,serial=nil,0
local plans={mason={"mason","guard","carrier"},hand={"chain","carrier","mimic","hand","anchor"}}

local function where(kind,role) return C.spawns[kind.."_"..role] or C.spawns[role] end
local function configured(kind)
    for _,role in ipairs(plans[kind]) do
        if not Q.valid(C.npcs[role]) or not Q.point(where(kind,role),4) then return false end
    end
    if not (Q.valid(C.credit_range) and Q.valid(C.marker_range) and Q.valid(C.attempt_seconds)
        and Q.valid(C.check_ms)) then return false end
    if kind=="mason" then return true end
    for _,key in ipairs({"copy_hp","retreat_hp","goo_radius","goo_damage","pulse_ms","repair_heal"}) do
        if not Q.valid(C[key]) then return false end
    end
    return C.copy_hp>C.retreat_hp and Q.point(C.spawns.retreat,4)
        and type(C.damage_spell)=="number" and type(C.damage_skill)=="number"
end
local function near(c,n)
    return c and c.valid and not c:IsDead() and not c:IsLD() and Q.eligible(c)
        and c:CalculateDistance(n:GetX(),n:GetY(),n:GetZ())<=C.credit_range
end
local function member(f,c,n)
    return c and c.valid and f.roster[c:CharacterID()] and os.time()<f.expires
        and near(c,n) and Q.next(c)==f.kind
end
local function client(id) return eq.get_entity_list():GetClientByCharID(id) end
local function tell(f,line)
    for id in pairs(f.roster) do
        local c=client(id)
        if c.valid then c:Message(15,line) end
    end
end
local function get(f,role)
    local id=f.live[role]
    if not id then return end
    local m=eq.get_entity_list():GetNPCByID(id)
    if m.valid and m:GetEntityVariable("abyss_attempt")==f.token then return m end
end
local function identify(n)
    local f=active
    if not f or n:GetEntityVariable("abyss_attempt")~=f.token then return end
    local role=n:GetEntityVariable("abyss_role")
    -- The corpse can already own the entity ID when merit arrives.
    if f.live[role] and f.live[role]==tonumber(n:GetEntityVariable("abyss_spawn"))
        and C.npcs[role]==n:GetNPCTypeID() then return role end
end
local function drop(f,role)
    local m=get(f,role)
    f.live[role]=nil
    if m then m:Depop() end
end
local function clear(f,line)
    if active~=f then return end
    active=nil
    if line then tell(f,line) end
    for role in pairs(f.live) do drop(f,role) end
end
local function spawn(f,role,target)
    local m=eq.spawn2(C.npcs[role],0,0,unpack(where(f.kind,role)))
    if not m or not m.valid then
        clear(f,"The passage collapses. Regroup and try again.")
        return
    end
    m:SetEntityVariable("abyss_attempt",f.token)
    m:SetEntityVariable("abyss_spawn",tostring(m:GetID()))
    m:SetEntityVariable("abyss_role",role)
    f.live[role]=m:GetID()
    if target then m:AddToHateList(target,1) end
    return m
end
local function present(f,n)
    for id in pairs(f.roster) do
        local c=client(id)
        if member(f,c,n) then return c end
    end
end
function F.start(c,n,kind)
    if not configured(kind) then return "The watch has yet to mark the ground." end
    if not near(c,n) or Q.next(c)~=kind then return Q.hint(c) end
    if active and os.time()>=active.expires then clear(active) end
    if active then return "Another fight is under way. Wait for the hollow to fall quiet." end
    serial=serial+1
    local f={token=os.time().."_"..serial,kind=kind,expires=os.time()+C.attempt_seconds,
        live={},roster={[c:CharacterID()]=true},phase="prepare"}
    if c:IsGrouped() then
        local g=c:GetGroup()
        if not g.valid or (kind=="hand" and not g:IsLeader(c)) then return "Let the party leader give the order." end
        for i=0,5 do
            local m=g:GetMember(i)
            if m.valid and m:IsClient() then
                local p=m:CastToClient()
                if near(p,n) and Q.next(p)==kind then f.roster[p:CharacterID()]=true end
            end
        end
    end
    active=f
    f.controller=kind=="hand" and "chain" or "mason"
    local host=spawn(f,f.controller,kind=="mason" and c or nil)
    if not host or not spawn(f,"carrier",c) or not spawn(f,kind=="hand" and "mimic" or "guard",c) then
        return "The gallery has gone still. Try again."
    end
    eq.set_timer("abyss_check",C.check_ms,host)
    eq.set_timer("abyss_end",C.attempt_seconds*1000,host)
    if kind=="mason" then
        host:Emote("drives a guard toward the door. A carrier packs the gap with wet resin.")
        return "Break the Mason's hold before the door seals!"
    end
    tell(f,"Seli calls, 'Open the gate!' Her bell is silent. Kill the carrier and mimic, then hail the brace and return lens.")
    return "Watch the root and the glass. Trust nothing you hear."
end
local function close(f)
    drop(f,"anchor")
    f.phase="exposed"
    f.goo=nil
    local hand=get(f,"hand")
    if hand then hand:SetInvul(false) hand:SetPseudoRoot(false) hand:GMMove(unpack(C.spawns.hand)) end
    tell(f,"The chain snaps straight. The copy folds shut and the Hand falls back into the hollow.")
end
function F.use(c,n,site)
    local f=active
    if not f or f.kind~="hand" or not member(f,c,n) then return Q.hint(c) end
    if site=="chain" then
        if f.phase=="retreat" then return "The links pull toward the passage anchor. Kill the carrier and hail the anchor." end
        if f.phase~="prepare" then return "The chain holds the prisoner. Strike the Hand on this side." end
        if not f.brace then return "The root lies flat. Clear the brace." end
        if not f.lens then return "The lens points outward. Turn the return lens." end
        return "Both signals agree. Hail the empty signal point."
    end
    if site=="anchor" then
        if identify(n)~="anchor" or f.phase~="retreat" then return "The chain hangs slack." end
        if get(f,"carrier") then return "A carrier is feeding the copy. Kill it, then hail the anchor again." end
        close(f)
        return "The last strand parts."
    end
    if f.phase~="prepare" then return "Follow the chain. When it pulls tight, hail the passage anchor." end
    if site=="brace" then
        if get(f,"carrier") then return "A carrier is packing the brace. Kill it and clear the resin here." end
        f.brace=true
        tell(f,"The brace comes clean. The root lifts under the Kami's palm.")
    elseif site=="lens" then
        if get(f,"mimic") then return "Kill the mimic tugging at the lens, then turn it inward here." end
        f.lens=true
        tell(f,"The lens turns inward. The empty hollow shines in the glass.")
    elseif site=="signal" and f.brace and f.lens then
        f.phase="drawn"
        if not spawn(f,"hand",c) then return "Regroup at the Kami envoy." end
        tell(f,"Your lamp flashes all clear. A hand reaches through and lands on your side. The gate stays shut.")
        return "Strike the Hand!"
    end
    if not f.brace then return "Clear the brace." end
    if not f.lens then return "Turn the return lens." end
    tell(f,"The signals agree. Hail the empty signal point with your patrol lamp.")
    return "Signal from the empty hollow."
end
function F.spawn()
    if C.enabled and Q.valid(C.copy_hp) then eq.set_next_hp_event(C.copy_hp) end
end
function F.hp(e)
    if identify(e.self)~="hand" then return end
    local f=active
    if f.phase=="drawn" and tonumber(e.hp_event)==C.copy_hp then
        local c=present(f,e.self)
        if not c then clear(f,"The crossing slips away. Regroup at the Kami envoy.") return end
        f.phase="copy"
        f.goo={c:GetX(),c:GetY(),c:GetZ()}
        tell(f,"'Relief! This way!' The Hand steals "..c:GetCleanName().."'s voice. Goo spreads from that shadow. Move away and kill the carrier feeding the copy!")
        if not spawn(f,"carrier",c) then return end
        eq.set_next_hp_event(C.retreat_hp)
        eq.set_timer("abyss_pulse",C.pulse_ms,e.self)
    elseif f.phase=="copy" and tonumber(e.hp_event)==C.retreat_hp then
        f.phase="retreat"
        if not spawn(f,"anchor") then return end
        e.self:GMMove(unpack(C.spawns.retreat))
        e.self:SetInvul(true) e.self:SetPseudoRoot(true) -- hard gate (Claude 12-21): it hides in the copy until the anchor closes
        tell(f,"The chain pulls toward a false passage. Nothing reaches the Hand in there. Kill any remaining carrier and hail the passage anchor to pull it back.")
    end
end
function F.timer(e)
    local role=identify(e.self)
    if not role then return end
    local f=active
    if os.time()>=f.expires or e.timer=="abyss_end" then
        clear(f,"Time ran out. Your earlier work stands. Regroup at the latch or the Kami envoy.")
    elseif role==f.controller and e.timer=="abyss_check" then
        if not present(f,e.self) then clear(f,"The nest falls quiet. Regroup and try again.") end
    elseif role=="hand" and e.timer=="abyss_pulse" and f.goo then
        if get(f,"carrier") or f.phase=="retreat" then
            e.self:HealDamage(C.repair_heal)
            tell(f,"The passage mends the Hand. Cut down the carrier and close any open anchor.")
        end
        for id in pairs(f.roster) do
            local c=client(id)
            if member(f,c,e.self) and c:CalculateDistance(unpack(f.goo))<=C.goo_radius then
                c:Message(15,"Goo burns under your feet. Move away from the borrowed shadow.")
                c:Damage(e.self,C.goo_damage,C.damage_spell,C.damage_skill)
            end
        end
    end
end
function F.merit(e)
    local role=identify(e.self)
    if not role or role~=active.kind or not member(active,e.other,e.self) then return end
    Q.mark(e.other,role)
    e.other:Message(15,role=="mason" and "The workers scatter. Hail the blocked latch."
        or "The borrowed voices fall silent. Pull the last thread from the return lens.")
    Q.sync(e.other)
end
function F.complete(e)
    local role=identify(e.self)
    if not role then return end
    local f=active
    f.live[role]=nil
    if role==f.kind or role==f.controller then clear(f)
    elseif role=="anchor" then close(f) end
end
return F
