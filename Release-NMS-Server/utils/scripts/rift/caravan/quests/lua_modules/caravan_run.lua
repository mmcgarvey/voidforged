local C=require("caravan_config")
local A=require("caravan")
local E=require("caravan_entry")
local R=require("caravan_raiders")
-- HtL weekly chest (rift/weekly_events, user 12-22): each different event finished in a week = +1 chest roll.
local wk_ok, wkev = pcall(require, "vf_weekly_events")
if not wk_ok then wkev = nil end
local Run={}
local active
local function state()
    local id=eq.get_zone_instance_id()
    if id<=0 then return end
    if not active or active.id~=id then active=E.read("instance_"..id) end
    if active and active.zone_id==eq.get_zone_id() and C.zones[active.zone].instance_version==eq.get_zone_instance_version() then return active end
end
local function save(v) E.write("instance_"..v.id,v) end
local function home(v,c) c:MovePC(unpack(v.home)) end
local function close_ticket(v,p)
    local key="ticket_"..p.id
    local t=E.read(key)
    if t and t.run==v.run then E.write(key,nil) end
end
local function say(v,s,color)
    for _,p in pairs(v.players) do
        local c=eq.get_entity_list():GetClientByCharID(p.id)
        if c.valid then c:Message(color or 15,"[Caravan] "..s) end
    end
end
local function nearby(v,wagon,now)
    local list={}
    local pos=E.pos(wagon)
    for id,p in pairs(v.players) do
        local c=eq.get_entity_list():GetClientByCharID(p.id)
        if not p.out and c.valid and not c:IsLD() then
            local alive=not c:IsDead() and c:GetHP()>0
            if alive then p.death=nil end
            list[id]={client=c,distance=A.distance(pos,E.pos(c)),alive=alive}
        elseif p.death and not p.out then
            local corpse=eq.get_entity_list():GetCorpseByID(p.death.id)
            if corpse.valid and corpse:GetCharID()==p.id then
                list[id]={distance=A.distance(pos,E.pos(corpse)),alive=false}
            end
        end
    end
    A.presence(v,now,list)
    for id,p in pairs(v.players) do
        if p.out or (v.started and not p.joined) then
            if list[id] and list[id].client then home(v,list[id].client) end
            list[id]=nil; close_ticket(v,p)
        end
    end
    return list
end
local function settle(v,wagon,list,now)
    wagon:StopNavigation()
    if not v.logged then
        local tier,marks,pct=A.result(v)
        local log={run=v.run,size=v.total,tier=tier,hp_pct=pct,waves_cleared=v.cleared,
            waves_reached=#v.waves,leg=v.leg,seconds=v.ended-(v.started or v.ended),reason=v.reason,eligible={}}
        for id,p in pairs(v.players) do
            if A.eligible(v,id,list[id]) and marks>0 then log.eligible[id]=marks end
        end
        E.write("log_"..v.run,log,C.retention)
        v.logged=true
        save(v)
        say(v,string.format("%s - %s. Leg %d, %d waves cleared, %.1f%% wagon health.",tier,v.reason,v.leg,v.cleared,pct))
        if v.reason~="arrived" then say(v,"Returning to The Void in "..C.fail_return_delay.." seconds.") end
        for id,p in pairs(v.players) do
            if p.joined then
                E.write("last_"..id,tier,C.retention)
                if log.eligible[id] then
                    E.write("pay_"..id,{marks=marks,tier=tier,run=v.run},C.retention)
                    -- finish = wagon arrived (any delivery tier) and this member is paid; a destroyed wagon does not count
                    if wkev and v.reason=="arrived" then wkev.mark_finish((list[id] and list[id].client) or p.id, "caravan") end
                    if list[id].alive then E.claim(list[id].client)
                    elseif list[id].client then E.tell(list[id].client,"Say 'caravan' in The Void to collect your marks.") end
                elseif list[id] and list[id].client and marks>0 then
                    E.tell(list[id].client,"No marks. Check final distance and wave attendance ("..p.seen.."/"..#v.waves..").")
                end
            end
            close_ticket(v,p)
        end
        for k,id in pairs(C.ids) do if k~="wagon" then eq.depop_all(id) end end
    end
    if now>=v.send_home then
        eq.stop_timer("caravan")
        for _,p in pairs(v.players) do
            local c=eq.get_entity_list():GetClientByCharID(p.id)
            if c.valid and not c:IsLD() then home(v,c) end
        end
        wagon:Depop()
    end
end
function Run.enter(e)
    local v,c=state(),e.self
    if not v then return end
    local p=v.players[tostring(c:CharacterID())]
    if not p or p.out or v.phase=="done" or (v.started and not p.joined)
        or (p.absent and os.time()-p.absent>=C.rejoin_window) then return home(v,c) end
    p.absent=nil
    if not eq.get_entity_list():GetNPCByNPCTypeID(C.ids.wagon).valid then
        if v.booted then return home(v,c) end
        local pos=C.zones[v.zone].route[1]
        local wagon=R.spawn("wagon",{pos[1],pos[2],pos[3],0})
        if not wagon then
            A.finish(v,"spawn",os.time()); save(v)
            for _,who in pairs(v.players) do close_ticket(v,who) end
            return home(v,c)
        end
        v.booted=true; v.enemies={}
        save(v)
    end
    if v.phase=="prep" then E.tell(c,"Buff up. The leader may target the wagon and say 'roll' to leave early.")
    else E.tell(c,"Back on the road. Stay with the wagon.") end
end
function Run.say(e)
    local v=state()
    if not v or v.phase~="prep" or e.message:lower()~="roll" then return end
    local c=e.other
    local p=v.players[tostring(c:CharacterID())]
    if p and ((c:IsGrouped() and c:GetGroup():IsLeader(c)) or (not c:IsGrouped() and p.id==v.leader)) then
        v.ready=os.time()
    end
end
function Run.repair(e)
    local v=state()
    if not v or not e.message:lower():match("^hail%f[%A]") then return end
    local c=e.other
    local wagon=eq.get_entity_list():GetNPCByNPCTypeID(C.ids.wagon)
    if wagon.valid and not c:IsDead() and A.distance(E.pos(c),E.pos(wagon))<=C.repair_range
        and A.repair(v,tostring(c:CharacterID()),os.time()) then return end
    E.tell(c,"No repair available. Stay close and allow time to finish before departure.")
end
function Run.hit(e)
    local v=state()
    if v and v.enemies and e.damage>0 then
        local source=R.valid_source(v,e.entity_id)
        if source and source.kind~="sapper" and source.kind~="archer" then A.damage(v,e.damage,os.time()) end
    end
    return -1 -- cancel native HP loss. The controller mirrors the authorized total.
end
function Run.player_hit(e)
    local v=state()
    if v and v.repair and e.damage>0 and R.valid_source(v,e.entity_id) then A.interrupt(v,tostring(e.self:CharacterID())) end
end
function Run.death(e)
    local v=state()
    if not v then return end
    local p=v.players[tostring(e.self:CharacterID())]
    if not p then return end
    local corpse=eq.get_entity_list():GetCorpseByOwner(e.self)
    if corpse.valid then p.death={id=corpse:GetID()} end
end
local function process(v,wagon,list,now)
    local function announce(s,color) say(v,s,color) end
    for _,event in ipairs(v.events) do
        local k,b=event.kind,event.value
        if k=="roll" then
            wagon:ModifyNPCStat("max_hp",tostring(v.max))
            wagon:SetHP(v.hp)
            for _,p in pairs(v.players) do
                if not p.joined then close_ticket(v,p)
                elseif C.lockout_hours>0 then E.write("lock_"..p.id,true,C.lockout_hours*3600) end
            end
            announce("Wheels turning! Protect the cargo.")
        elseif k=="station" then
            local p=E.pos(wagon)
            if not R.spawn("wainwright",{p[1]+4,p[2],p[3],p[4]}) then
                A.finish(v,"spawn",now); break
            end
            announce("Waystation "..v.leg..". Hail the Wainwright for repairs. Leaving in "..C.waystation_stop.." seconds.")
        elseif k=="depart" then eq.depop_all(C.ids.wainwright); announce("On to leg "..v.leg.."!")
        elseif k=="alone" then announce("No living escort in range! Return within "..C.no_escort_fail.." seconds.",13)
        elseif k=="repair" then announce("Repair started. Keep the crew clear of raiders.")
        elseif k=="broken" then announce("Repair interrupted!")
        elseif k=="fixed" then announce("Repairs finished.")
        elseif k=="warn" and not R.warn(v,wagon,b,announce) then A.finish(v,"terrain",now)
        elseif k=="spawn" and not R.release(v,wagon,list,b,now) then A.finish(v,"spawn",now) end
    end
    v.events={}
end
function Run.timer(e)
    if e.timer~="caravan" then return end
    local v,wagon,now=state(),e.self,os.time()
    if not v then return end
    v.pos=E.pos(wagon)
    local list=nearby(v,wagon,now)
    if v.phase=="prep" then
        if now<v.ready then return end
        A.roll(v,now,list)
    end
    if v.phase=="done" then return settle(v,wagon,list,now) end
    local blocked=R.tick(v,wagon,list,now)
    local moving=A.tick(v,now,list,blocked)
    if moving then
        local next_pos=C.zones[v.zone].route[v.point+1]
        if next_pos and A.distance(next_pos,v.pos)<=C.arrival_radius then
            A.reached(v,now)
            moving=v.phase=="road" and not v.arrival
        end
    end
    local changed=#v.events>0
    process(v,wagon,list,now)
    if v.phase=="done" then return settle(v,wagon,list,now) end
    if wagon:GetHP()~=v.hp then wagon:SetHP(v.hp) end
    if moving then
        local target=C.zones[v.zone].route[v.point+1]
        if v.walking~=v.point or not wagon:IsMoving() then
            wagon:WalkTo(target[1],target[2],target[3]); v.walking=v.point
        end
    elseif v.walking then wagon:StopNavigation(); v.walking=nil end
    if changed or now>=(v.save_at or 0) then v.save_at=now+C.save_seconds; save(v) end
end
return Run
