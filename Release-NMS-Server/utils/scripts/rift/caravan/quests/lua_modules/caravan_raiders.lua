local C=require("caravan_config")
local A=require("caravan")
local E=require("caravan_entry")
local R={}
function R.spawn(kind,pos)
    local m=eq.spawn2(C.ids[kind],0,0,pos[1],pos[2],pos[3],pos[4] or 0)
    if m and m.valid then return m:CastToNPC() end
end
local function ground(wagon,side)
    local p=E.pos(wagon)
    local start=math.random(C.spawn_dist_min,C.spawn_dist_max)
    for j=0,C.spawn_dist_max-C.spawn_dist_min do
        local d=C.spawn_dist_min+(start-C.spawn_dist_min+j)%(C.spawn_dist_max-C.spawn_dist_min+1)
        local x,y=A.offset(p,side,d)
        local z=wagon:FindGroundZ(x,y,C.max_ground_delta)
        if z and math.abs(z-p[3])<C.max_ground_delta then return {x,y,z+C.ground_offset,0} end
    end
end
function R.warn(v,wagon,b,announce)
    local text={}
    for _,g in ipairs(b.groups) do
        g.pos=ground(wagon,g.side)
        if not g.pos then return false end
        local flare=R.spawn("flare",g.pos)
        if not flare then return false end
        g.flare=flare:GetID()
        flare:SendSpellEffect(C.flare_effect,C.telegraph_time*1000,0,true,0)
        local types={}
        for _,k in ipairs(g.kinds) do
            if types[#types]~=k then table.insert(types,k) end
        end
        table.insert(text,g.side:upper().." - "..table.concat(types,", "))
    end
    announce("Wave "..b.index.." in "..C.telegraph_time.."s! "..table.concat(text," / "),13)
    return true
end
local function lowest(players)
    local low
    for _,p in pairs(players) do
        if p.alive and (not low or p.client:GetHP()<low:GetHP()) then low=p.client end
    end
    return low
end
local function spawn_one(v,wagon,players,index,kind,side,pos,now)
    local m=R.spawn(kind,pos)
    if not m then return false end
    local hp=math.floor(C.stats[kind][1]*C.scaling[v.total].raider_hp)
    m:ModifyNPCStat("max_hp",tostring(hp)); m:SetHP(hp)
    m:SetEntityVariable("caravan",v.run)
    m:AddToHateList(wagon,C.start_hate,0,false)
    if kind=="cutpurse" then
        local target=lowest(players)
        if target then m:AddToHateList(target,C.pursuit_hate,0,false) end
    end
    v.enemies[tostring(m:GetID())]={id=m:GetID(),kind=kind,side=side,wave=index,
        shot=now,bomb=now+C.firebomb_interval}
    v.waves[index].alive=v.waves[index].alive+1
    return true
end
function R.release(v,wagon,players,b,now)
    for _,g in ipairs(b.groups) do
        local flare=eq.get_entity_list():GetNPCByID(g.flare)
        if flare.valid and flare:GetNPCTypeID()==C.ids.flare then flare:Depop() end
        for _,kind in ipairs(g.kinds) do
            if not spawn_one(v,wagon,players,b.index,kind,g.side,g.pos,now) then return false end
        end
    end
    return true
end
function R.mob(v,r)
    if not r then return end
    local m=eq.get_entity_list():GetNPCByID(r.id)
    if m.valid and m:GetNPCTypeID()==C.ids[r.kind] and m:GetEntityVariable("caravan")==v.run then return m end
end
function R.valid_source(v,id)
    local r=v.enemies[tostring(id)]
    local m=R.mob(v,r)
    if m and not m:IsCharmed() then return r end
end
local function archer(v,r,m,wagon,players,d,now)
    local top=m:GetHateTop()
    local firing=top.valid and top:GetID()==wagon:GetID() and d<=C.raiders.archer.range and m:CheckLoS(wagon)
    if firing~=r.planted then m:SetPseudoRoot(firing); r.planted=firing end
    if not firing then return end
    m:StopNavigation()
    if now>=r.shot then
        A.damage(v,C.arrow_damage,now)
        r.shot=now+C.arrow_interval
    end
    if now>=r.bomb then
        for _,p in pairs(players) do
            if p.alive and p.distance<=C.raiders.archer.firebomb_radius then
                p.client:Damage(m,C.firebomb_damage,0,7,false)
            end
        end
        r.bomb=now+C.firebomb_interval
    end
end
function R.tick(v,wagon,players,now)
    local blocked,adds=false,{}
    for key,r in pairs(v.enemies) do
        local m=R.mob(v,r)
        local dead=not m or m:GetHP()<=0
        if m and m:IsCharmed() then
            m:Depop(); dead=true
        else
            if r.kind=="captain" then
                local n
                r.next_at,n=A.captain(r.next_at,dead and 0 or m:GetHPRatio())
                for j=1,n do table.insert(adds,r) end
            end
            if not dead then
                local d=A.distance(E.pos(wagon),E.pos(m))
                local awake=not m:IsMezzed() and not m:IsStunned() and not m:IsFeared()
                if d>C.leash_range then
                    local pos=ground(wagon,r.side)
                    if not pos then A.finish(v,"terrain",now); return true end
                    m:SetPseudoRoot(false); r.planted=false
                    m:WipeHateList(); m:GMMove(unpack(pos)); m:AddToHateList(wagon,C.start_hate,0,false)
                elseif awake then
                    if not m:IsEngaged() then m:AddToHateList(wagon,C.start_hate,0,false) end
                    if r.kind=="sapper" and d<=C.blast_range then
                        A.damage(v,v.max*C.raiders.sapper.blast_pct/100,now)
                        m:Depop(); dead=true
                    elseif r.kind=="archer" then archer(v,r,m,wagon,players,d,now)
                    elseif r.kind=="cutpurse" then
                        local target=lowest(players)
                        if target and m:GetHateAmount(target)<C.pursuit_hate then m:SetHate(target,C.pursuit_hate,0) end
                    end
                end
                if not dead and d<=C.block_range then blocked=true end
            end
        end
        if dead then
            v.enemies[key]=nil
            if r.kind=="captain" and #adds>0 then
                -- Keep the captain counted until all newly called reinforcements exist.
                v.retire_captain=r.wave
            else A.retire(v,r.wave) end
        end
        if v.phase=="done" then return true end
    end
    for _,r in ipairs(adds) do
        local pos=ground(wagon,r.side)
        if not pos or not spawn_one(v,wagon,players,r.wave,"raider",r.side,pos,now) then
            A.finish(v,"spawn",now); return true
        end
    end
    if v.retire_captain then A.retire(v,v.retire_captain); v.retire_captain=nil end
    return blocked
end
return R
