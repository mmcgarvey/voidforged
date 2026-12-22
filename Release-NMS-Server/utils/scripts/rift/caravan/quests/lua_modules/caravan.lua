-- Run rules. Timestamps are server seconds. Creature handles stay in the zone adapter.
local C=require("caravan_config")
local A={}
local sides={"front","left","rear","right"}
local offsets={single={0},pincer={0,2},cross={0,1},three={0,1,2},all_captain={0,1,2,3}}
function A.distance(a,b)
    return math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2)
end
function A.offset(p,side,d)
    for i,name in ipairs(sides) do
        if side==name then
            local angle=(p[4]+(i-1)*128)*math.pi/256
            return p[1]+math.sin(angle)*d,p[2]+math.cos(angle)*d
        end
    end
end
function A.new(ids,zone,now)
    local v={zone=zone,phase="prep",ready=now+C.prep_time,leader=ids[1],players={},
        point=1,leg=1,waves={},batches={},cleared=0,events={},total=0}
    for _,id in ipairs(ids) do v.players[tostring(id)]={id=id,seen=0} end
    return v
end
local function event(v,kind,value)
    table.insert(v.events,{kind=kind,value=value})
end
function A.finish(v,reason,now)
    if v.phase=="done" then return end
    v.phase="done"; v.reason=reason; v.ended=now
    v.send_home=now+(reason=="arrived" and 0 or C.fail_return_delay)
end
function A.roll(v,now,present)
    if v.phase~="prep" then return end
    for id,p in pairs(v.players) do
        p.joined=present[id]~=nil
        if p.joined then v.total=v.total+1 end
    end
    if v.total<C.min_group_size then return A.finish(v,"empty",now) end
    v.started=now; v.phase="road"
    v.max=math.floor(C.wagon_base_hp*C.scaling[v.total].wagon_hp+0.5)
    v.hp=v.max
    event(v,"roll")
end
function A.damage(v,n,now)
    if not v.hp or v.phase=="done" or n<=0 then return end
    v.hp=math.max(0,v.hp-math.floor(n))
    if v.hp==0 then A.finish(v,"destroyed",now) end
end
function A.repair(v,id,now)
    if v.phase~="station" or v.repaired or v.repair or v.hp>=v.max
        or not v.players[id] or not v.players[id].joined or v.players[id].out
        or now+C.repair_cast_time>v.resume then return false end
    v.repair={id=id,ends=now+C.repair_cast_time}
    event(v,"repair")
    return true
end
function A.interrupt(v,id)
    if v.repair and v.repair.id==id then v.repair=nil; event(v,"broken") end
end
function A.wave(v,now,rng)
    rng=rng or math.random
    local index=#v.waves+1
    local pattern=C.patterns[v.leg][(index-1)%3+1]
    local scale=C.scaling[v.total]
    local first=rng(4)-1
    local when=now+rng(C.wave_jitter+1)-1
    local wave={pending=0,alive=0}
    v.waves[index]=wave
    local batch
    for i,delta in ipairs(offsets[pattern]) do
        if (i-1)%scale.max_sides==0 then
            batch={index=index,warn=when,spawn=when+C.telegraph_time,groups={}}
            table.insert(v.batches,batch)
            wave.pending=wave.pending+1
            when=when+C.late_side_delay
        end
        local specialist=C.specialists[rng(#C.specialists)]
        local kinds={specialist}
        for j=2,scale.per_side do kinds[j]="raider" end
        if pattern=="all_captain" and i==1 then table.insert(kinds,"captain") end
        table.insert(batch.groups,{side=sides[(first+delta)%4+1],kinds=kinds})
    end
end
function A.reached(v,now)
    if v.phase~="road" then return end
    local route=C.zones[v.zone].route
    local p=route[v.point+1]
    if not p then return end
    v.point=v.point+1
    if p[4]=="wave" then A.wave(v,now)
    elseif p[4]=="station" then
        v.phase="station"; v.resume=now+C.waystation_stop; v.repaired=false
        event(v,"station")
    elseif p[4]=="finish" then
        v.arrival=true
        if #v.batches==0 then A.finish(v,"arrived",now) end
    end
end
function A.captain(last,pct)
    local next_at=last or (100-C.raiders.captain.adds_every_pct)
    local adds=0
    while next_at>0 and pct<=next_at do
        adds=adds+C.captain_adds
        next_at=next_at-C.raiders.captain.adds_every_pct
    end
    return next_at,adds
end
function A.retire(v,index)
    local w=v.waves[index]
    w.alive=w.alive-1
    if w.alive==0 and w.pending==0 and not w.cleared then
        w.cleared=true; v.cleared=v.cleared+1
    end
end
function A.presence(v,now,players)
    for id,p in pairs(v.players) do
        if p.joined and not p.out then
            if p.absent and now-p.absent>=C.rejoin_window then p.out=true
            elseif players[id] then p.absent=nil
            else p.absent=p.absent or now end
        end
    end
end
function A.tick(v,now,players,blocked)
    if v.phase=="done" or v.phase=="prep" then return false end
    A.presence(v,now,players)
    if now>=v.started+C.run_time_limit then A.finish(v,"timeout",now); return false end
    local escorted=false
    for id,p in pairs(v.players) do
        local x=players[id]
        if p.joined and not p.out and x and x.alive and x.distance<=C.escort_range then escorted=true end
    end
    if escorted then v.alone=nil
    else
        if not v.alone then v.alone=now; event(v,"alone") end
        if now-v.alone>=C.no_escort_fail then A.finish(v,"abandoned",now); return false end
    end
    if blocked then v.blocked_until=now+C.block_resume_delay end
    if v.repair then
        local x=players[v.repair.id]
        if not x or not x.alive or x.distance>C.repair_range then A.interrupt(v,v.repair.id)
        elseif now>=v.repair.ends then
            v.hp=math.min(v.max,v.hp+math.floor(v.max*C.repair_pct/100))
            v.repaired=true; v.repair=nil; event(v,"fixed")
        end
    end
    if v.phase=="station" and now>=v.resume then
        v.phase="road"; v.leg=v.leg+1; event(v,"depart")
    end
    local warning=false
    for j=#v.batches,1,-1 do
        local b=v.batches[j]
        if not b.warned and now>=b.warn then
            b.warned=true; b.spawn=now+C.telegraph_time; event(v,"warn",b)
        end
        if now>=b.spawn then
            local w=v.waves[b.index]
            if not w.fired then
                w.fired=true
                for id,p in pairs(v.players) do
                    if p.joined and not p.out and players[id] and players[id].distance<=C.reward_range then
                        p.seen=p.seen+1
                    end
                end
            end
            w.pending=w.pending-1
            event(v,"spawn",b)
            table.remove(v.batches,j)
        elseif b.warned then warning=true end
    end
    -- Do not settle on the same tick as a delayed final spawn.
    if v.arrival and #v.batches==0 then
        for _,e in ipairs(v.events) do if e.kind=="spawn" then return false end end
        if escorted and not blocked and now>=(v.blocked_until or 0) then A.finish(v,"arrived",now) end
        return false
    end
    return v.phase=="road" and escorted and not warning and not blocked and not v.arrival
        and now>=(v.blocked_until or 0)
end
function A.result(v)
    local pct=v.max and 100*v.hp/v.max or 0
    if v.reason=="arrived" then
        for i,t in ipairs(C.tiers) do
            if pct>=t.min_pct or i==#C.tiers then return t.name,t.marks,pct end
        end
    end
    local marks=v.reason=="destroyed" and math.floor(C.tiers[#C.tiers].marks*C.fail_pay_pct) or 0
    return "Failed",marks,pct
end
function A.eligible(v,id,x)
    local p=v.players[id]
    local fired=0
    for _,w in ipairs(v.waves) do if w.fired then fired=fired+1 end end
    return p and p.joined and not p.out and x and x.distance<=C.reward_range and fired>0
        and p.seen>=math.ceil(fired*C.min_wave_presence)
end
return A
