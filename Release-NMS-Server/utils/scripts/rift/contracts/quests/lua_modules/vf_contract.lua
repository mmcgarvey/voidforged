-- Shared contract layer for Paradox Hunt and Salvage Run (rift/contracts, ported 2026-12-22). Install the same
-- file with either event (lua_modules/vf_contract.lua). Buckets: vf_contract_run_<instance>, vf_contract_active_<char>,
-- vf_contract_hunt_pay_<char>, character bucket vf_title_<set>.
local json=require("json")
local V={}
function V.id(c) return tostring(c:CharacterID()) end
function V.tell(c,text) c:Message(15,text) end
function V.pos(m) return {m:GetX(),m:GetY(),m:GetZ(),m:GetHeading()} end
function V.distance(p,q) return math.sqrt((p[1]-q[1])^2+(p[2]-q[2])^2+(p[3]-q[3])^2) end
function V.loc(p) return string.format("/loc %.0f, %.0f, %.0f",p[2],p[1],p[3]) end
function V.read(key)
    local s=eq.get_data("vf_contract_"..key)
    if s and s~="" then return json.decode(s) end
end
function V.write(key,v,ttl)
    key="vf_contract_"..key
    if v then eq.set_data(key,json.encode(v),tostring(ttl or 86400)) else eq.delete_data(key) end
end
function V.valid(C)
    return C.enabled and C.verified and C.first_npc>0 and C.first_item>0 and C.first_spell>0 and C.first_title>0
end
function V.currency() return require("laststand_config").reward.currency_id end
function V.title(c,id)
    local k="vf_title_"..id
    if c:GetBucket(k)~="1" then c:EnableTitleSet(id) c:NotifyNewTitlesAvailable() c:SetBucket(k,"1") end
end
function V.each(v,f)
    for id,p in pairs(v.players) do
        local c=eq.get_entity_list():GetClientByCharID(tonumber(id))
        if not p.out and c.valid and not c:IsLD() then f(c,p) end
    end
end
function V.announce(v,msg) V.each(v,function(c) V.tell(c,msg) end) end
function V.save(v) V.write("run_"..v.id,v,math.max(60,v.ends-os.time()+300)) end
function V.start(C,e,v,prepare,commit)
    local c=e.other
    local list={c}
    if c:IsRaidGrouped() then return V.tell(c,"Leave your raid first.") end
    if c:IsGrouped() then
        local g=c:GetGroup()
        if not g.valid or not g:IsLeader(c) then return V.tell(c,"Ask the group leader to start.") end
        local others=0
        for i=0,5 do
            local m=g:GetMember(i)
            if m.valid and m:IsClient() then
                if m:GetID()~=c:GetID() then table.insert(list,m:CastToClient()) end
            elseif m.valid then others=others+1 end
        end
        -- VF 12-22: GroupCount also counts bots, mercenaries and members in other zones
        if others>0 then return V.tell(c,"Contracts are for players only. Remove bots and mercenaries from the group.") end
        if #list~=g:GroupCount() then return V.tell(c,"Gather the entire player group here.") end
    end
    -- VF 12-22: a GM test run (no rewards) may start solo, so one GM can walk the whole event
    local min=v.test and 1 or C.min_group
    if #list<min or #list>C.max_group then return V.tell(c,"Requires "..min.." to "..C.max_group.." players.") end
    v.players={}
    v.started=os.time()
    local ttl=60*(C.run_length_min or C.time_limit_min)
    v.ends=v.started+ttl
    v.home={eq.get_zone_id(),unpack(V.pos(c))}
    for _,m in ipairs(list) do
        local k=V.id(m)
        if m:IsDead() or m:IsLD() or m:GetLevel()<C.min_level or V.distance(V.pos(e.self),V.pos(m))>C.party_range
          or V.read("active_"..k) then return V.tell(c,m:GetCleanName().." is not ready or has a contract.") end
        local p=prepare(m,v)
        if not p then return V.tell(c,m:GetCleanName().." must check their stake.") end
        v.players[k]=p
    end
    local zone=eq.get_zone_id_by_name(v.zone)
    if not zone or zone<=0 then return V.tell(c,"Unknown contract zone.") end
    v.id=eq.create_instance(v.zone,C.instance_version,ttl+300)
    if not v.id or v.id<=0 then return V.tell(c,"No instance available.") end
    v.uid=v.id.."_"..v.started
    for _,m in ipairs(list) do
        eq.assign_to_instance_by_char_id(v.id,m:CharacterID())
        if not eq.check_instance_by_char_id(v.id,m:CharacterID()) then
            eq.destroy_instance(v.id)
            return V.tell(c,"Could not assign everyone.")
        end
    end
    V.save(v)
    for _,m in ipairs(list) do
        if commit then commit(m,v.players[V.id(m)]) end
        V.write("active_"..V.id(m),{id=v.id,uid=v.uid},ttl)
    end
    for _,m in ipairs(list) do m:MovePCInstance(zone,v.id,unpack(v.start)) end
end
function V.resume(c,kind)
    local t=V.read("active_"..V.id(c))
    local v=t and V.read("run_"..t.id)
    local p=v and v.players[V.id(c)]
    if not p or p.out or v.done or v.kind~=kind or v.uid~=t.uid or v.ends<=os.time()
        or not eq.check_instance_by_char_id(v.id,c:CharacterID()) then return V.tell(c,"No active contract.") end
    c:MovePCInstance(eq.get_zone_id_by_name(v.zone),v.id,unpack(v.start))
end
function V.actor(id)
    if id then
        local m=eq.get_entity_list():GetNPCByID(id)
        if m.valid then return m end
    end
end
function V.spawn(C,offset,p)
    local m=eq.spawn2(C.first_npc+offset,0,0,unpack(p))
    assert(m.valid,"Event spawn failed for offset "..offset)
    return m:CastToNPC()
end
function V.enter(C,c,kind,init)
    local id=eq.get_zone_instance_id()
    local v=V.read("run_"..id)
    local t=V.read("active_"..V.id(c))
    if not V.valid(C) or not v or not t or t.uid~=v.uid or v.kind~=kind or v.zone~=eq.get_zone_short_name()
        or v.done or not v.players[V.id(c)] or v.players[V.id(c)].out then c:MoveZone("thevoida") return end
    if not eq.get_entity_list():GetNPCByNPCTypeID(C.first_npc).valid then
        -- Do not regenerate collected caches or broken parts on a zone restart.
        if v.initialized then
            V.tell(c,"The instance was interrupted. This contract has closed.")
            v.done="interrupted"
            for key in pairs(v.players) do V.out(v,key) end
            V.save(v)
            c:MovePC(unpack(v.home))
            return
        end
        V.spawn(C,0,v.start)
        init(v)
        v.initialized=true
        V.save(v)
    end
    return v
end
function V.out(v,key)
    v.players[key].out=true
    local t=V.read("active_"..key)
    if t and t.uid==v.uid then V.write("active_"..key,nil) end
end
function V.restore(c,p)
    c:BuffFadeDetrimental()
    c:SetHP(c:GetMaxHP())
    eq.get_entity_list():RemoveFromHateLists(c)
    c:GMMove(unpack(p))
end
return V
