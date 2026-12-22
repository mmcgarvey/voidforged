local C=require("caravan_config")
local A=require("caravan")
local json=require("json")
local E={}
function E.pos(m) return {m:GetX(),m:GetY(),m:GetZ(),m:GetHeading()} end
function E.tell(c,s) c:Message(15,"[Caravan Run] "..s) end
function E.read(k)
    local s=eq.get_data("vf_caravan_"..k)
    if s and s~="" then return json.decode(s) end
end
function E.write(k,data,ttl)
    local key="vf_caravan_"..k
    if data==nil then eq.delete_data(key)
    else eq.set_data(key,json.encode(data),tostring(ttl or C.instance_duration)) end
end
-- Static checks: the event is switched on and its config is sane. Who may start a run is E.open_to.
function E.ready()
    if not C.enabled or C.first_npc<=0 or C.allow_raid or C.allow_spell_heals
        or C.lockout_hours<0 or C.raider_loot or C.instance_duration<=C.run_time_limit+C.prep_time+C.fail_return_delay then return false end
    for _,z in ipairs(C.zones) do
        if z.instance_version<=0 or #z.ambush_waypoints~=12 or #z.waystations~=3 or z.route[#z.route][4]~="finish" then return false end
    end
    return true
end
-- GM test mode (VF 2026-12-22): gm_min_status+ may start a run while gm_only is on or the route is unverified.
function E.is_gm(c) return c:Admin()>=C.gm_min_status end
function E.open_to(c)
    return E.ready() and (E.is_gm(c) or (not C.gm_only and C.route_verified))
end
function E.party(c)
    if c:IsRaidGrouped() then return nil,"Raids cannot enter." end
    local members={c}
    if c:IsGrouped() then
        local group=c:GetGroup()
        if not group.valid or not group:IsLeader(c) then return nil,"Ask the group leader to start." end
        for i=0,5 do
            local m=group:GetMember(i)
            if m.valid and m:GetID()~=c:GetID() then
                if not m:IsClient() then return nil,"Only player groups can escort the wagon." end
                table.insert(members,m:CastToClient())
            end
        end
        if #members~=group:GroupCount() then return nil,"Bring every group member to The Void." end
    end
    local ids={}
    for _,m in ipairs(members) do
        if m:GetLevel()<C.min_level or m:IsLD() or m:IsDead() then return nil,"Every member must be present, alive and level "..C.min_level.." or higher." end
        if A.distance(E.pos(c),E.pos(m))<=C.party_range then
            local id=m:CharacterID()
            if E.read("ticket_"..id) or E.read("lock_"..id) then return nil,m:GetCleanName().." already has a run or lockout." end
            if E.read("pay_"..id) then return nil,m:GetCleanName().." must collect their previous payment first." end
            table.insert(ids,id)
        else E.tell(m,"You are too far from the leader to join.") end
    end
    if #ids<C.min_group_size or #ids>C.max_group_size then return nil,"Check your escort size." end
    return ids
end
local function start(e,choice)
    local c=e.other
    if not E.open_to(c) then return E.tell(c,"The road is closed for now.") end
    local ids,why=E.party(c)
    if not ids then return E.tell(c,why) end
    local i=C.zone_pick=="choose" and tonumber(choice) or nil
    if C.zone_pick=="choose" and not C.zones[i] then
        for j,z in ipairs(C.zones) do E.tell(c,"Say 'caravan start "..j.."' for "..z.short..".") end
        return
    end
    i=i or math.random(#C.zones)
    local z=C.zones[i]
    local id=eq.create_instance(z.short,z.instance_version,C.instance_duration)
    if not id or id<=0 then return E.tell(c,"No wagon is available.") end
    for _,char in ipairs(ids) do
        eq.assign_to_instance_by_char_id(id,char)
        if not eq.check_instance_by_char_id(id,char) then
            eq.destroy_instance(id); return E.tell(c,"Assignment failed. Nobody was moved.")
        end
    end
    local v=A.new(ids,i,os.time())
    v.id=id; v.run=id.."_"..os.time()
    v.home={eq.get_zone_id(),unpack(E.pos(e.self))}
    v.zone_id=eq.get_zone_id_by_name(z.short)
    E.write("instance_"..id,v)
    for _,char in ipairs(ids) do
        E.write("ticket_"..char,{id=id,run=v.run})
        local p=z.route[1]
        eq.cross_zone_move_instance_by_char_id(char,id,p[1],p[2],p[3],0)
    end
end
function E.claim(c)
    local key="pay_"..c:CharacterID()
    local pay=E.read(key)
    if not pay then return end
    if pay.reserved then return E.tell(c,"Your payment needs GM review.") end
    pay.reserved=true
    E.write(key,pay,C.retention)
    c:AddAlternateCurrencyValue(C.currency_id,pay.marks)
    E.write(key,nil)
    E.tell(c,pay.tier.." delivery. You earned "..pay.marks.." Chronal Marks.")
end
function E.rejoin(c)
    local id=c:CharacterID()
    local t=E.read("ticket_"..id)
    local v=t and E.read("instance_"..t.id)
    local p=v and v.players[tostring(id)]
    if not p or v.run~=t.run or v.phase=="done" or p.out or
        (v.phase~="prep" and not p.joined) or (p.absent and os.time()-p.absent>=C.rejoin_window)
        or not eq.check_instance_by_char_id(t.id,id) then
        return E.tell(c,"You have no open seat on that wagon.")
    end
    local x=v.pos or C.zones[v.zone].route[1]
    c:MovePCInstance(v.zone_id,v.id,x[1],x[2],x[3],v.pos and x[4] or 0)
end
-- GM: "caravan close <instance id>" ends a stuck run with no pay: frees every ticket and shuts the instance in 30 s.
function E.close(c,id)
    local v=E.read("instance_"..id)
    if not v then return E.tell(c,"No Caravan Run record for instance "..id..".") end
    for _,p in pairs(v.players) do
        local t=E.read("ticket_"..p.id)
        if t and t.run==v.run then E.write("ticket_"..p.id,nil) end
    end
    v.phase="done"; v.reason=v.reason or "closed"; v.logged=true
    E.write("instance_"..id,v)
    eq.update_instance_timer(id,30)
    E.tell(c,"Closed Caravan Run "..id..". Tickets freed; the instance shuts in 30 seconds.")
end
-- Every line here already starts with "caravan" (caravan_hub.on_say). Owed marks are paid on any of them.
function E.say(e)
    if eq.get_zone_id()~=eq.get_zone_id_by_name(C.npc_zone) or eq.get_zone_instance_id()~=0 then return false end
    local c,msg=e.other,e.message:lower()
    E.claim(c)
    local close=msg:match("^caravan close (%d+)$")
    if close and E.is_gm(c) then E.close(c,tonumber(close)); return true end
    if msg~="caravan return" and not E.open_to(c) then
        E.tell(c,"The road is closed for now."); return true
    end
    if msg=="caravan" or msg=="caravan run" then
        E.tell(c,"Guard the wagon through twelve ambushes. Stay within "..C.reward_range.." units for three quarters of the waves and at delivery.")
        local tiers={}
        for _,tier in ipairs(C.tiers) do table.insert(tiers,tier.name.." "..tier.min_pct.."%+ ("..tier.marks..")") end
        E.tell(c,"Chronal Marks by remaining health: "..table.concat(tiers,", ")..".")
        E.tell(c,"Level "..C.min_level.."+. "..eq.say_link("caravan start",true,"Start").." with your crew nearby, or "..
            eq.say_link("caravan return",true,"Return").." to rejoin.")
        E.tell(c,"Last run: "..(E.read("last_"..c:CharacterID()) or "none"))
    elseif msg=="caravan return" then E.rejoin(c)
    elseif msg=="caravan start" or msg:match("^caravan start %d+$") then start(e,msg:match("(%d+)$"))
    else return false end
    return true
end
return E
