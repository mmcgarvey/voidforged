local C=require("paradoxhunt_config")
local M=require("paradoxhunt_maps")
local V=require("vf_contract")
local G=require("hunt_guide")
local H={trade=G.trade,claim=G.claim}
local v
local function index(name)
    for i,k in ipairs(C.order) do if k==name then return i end end
end
local function daily() return 1+(tonumber(os.date("%j"))-1)%#C.order end
-- VF 12-22: hosted by Herald_of_Events (thevoida 1210100), loaded there with pcall like duel_hub.
-- gm_only: the link and every command but "hunt return" are for status gm_min_status+ (their group comes along).
local function gm(c) return c:Admin()>=C.gm_min_status end
local function open_to(c) return V.valid(C) and (not C.gm_only or gm(c)) end
function H.menu_link(c)
    if not open_to(c) then return nil end
    return "["..eq.say_link("hunt",true,"Paradox Hunt").."]"
end
function H.host(e)
    local c,t=e.other,e.message:lower():gsub("^%s+",""):gsub("%s+$","")
    if t~="hunt" and not t:match("^hunt ") then return false end
    if not V.valid(C) then V.tell(c,"Hunt contracts are closed.") return true end
    if not open_to(c) and t~="hunt return" then V.tell(c,"Hunt contracts are not open yet.") return true end
    G.claim(c)
    local name,piece,gem=t:match("^hunt craft ([%w_]+) (%w+) *(%w*)$")
    local test=gm(c) and t:match("^hunt test ([%w_]+)$")
    local i=index(test or t:match("^hunt ([%w_]+)$"))
    if t=="hunt guide" then G.guide(c)
    elseif t=="hunt return" then V.resume(c,"hunt")
    elseif t=="hunt snare" then
        if c:RemoveAlternateCurrencyValue(V.currency(),C.snare_cost_marks) then c:SummonItem(C.first_item+25,1)
        else V.tell(c,"A snare costs "..C.snare_cost_marks.." marks.") end
    elseif name then G.craft(c,index(name),piece,gem=="gem")
    elseif i then
        local z=C.beasts[C.order[i]].zone
        local run={kind="hunt",index=i,zone=z,start=M[z][1],phase=1,rank=0,wipes=0,broken={},parts={},hp=100,
            daily=C.beast_of_the_day and i==daily(),test=not not test,adds={}}
        V.start(C,e,run,function(m)
            if V.read("hunt_pay_"..V.id(m)) then G.claim(m) end
            run.rank=math.max(run.rank,G.level(m,i))
            return {}
        end)
    else
        V.tell(c,"Today's beast: "..C.order[daily()]..". Say hunt followed by "..table.concat(C.order,", ")..".")
        V.tell(c,"Hunt guide | hunt snare | hunt return. Hand in up to four parts, then say hunt craft velkaroth head. Add gem to substitute.")
    end
    return true
end
local function live(c)
    local p=v and not v.done and v.players[V.id(c)]
    return p and not p.out and not p.down and os.time()<v.ends
end
local function lair() return M[v.zone][v.phase+1] end
local function depop(id) local n=V.actor(id) if n then n:Depop() end end
local function clear()
    depop(v.beast)
    v.beast=nil
    for _,p in pairs(v.parts) do depop(p.id) p.id=nil end
    for k in pairs(v.traces or {}) do depop(tonumber(k)) end
    for _,id in ipairs(v.adds) do depop(id) end
    v.traces,v.adds={},{}
end
local function finish(result)
    if v.done then return end
    v.done=result
    clear()
    V.save(v)
    for key in pairs(v.players) do
        if not v.test then V.write("hunt_pay_"..key,G.reward(v,result),2592000) end
    end
    V.each(v,function(c)
        V.tell(c,"Hunt ended: "..result)
        if not v.test then G.claim(c) end
        c:MovePC(unpack(v.home))
    end)
    for key in pairs(v.players) do V.out(v,key) end
    V.save(v)
end
local function trace()
    v.traces,v.found={},0
    local n=G.needed(v.rank,v.phase)
    if v.phase>1 and v.broken["3"] then n=1 end
    v.need=n
    local anchors=lair()
    for j=1,(v.phase==1 and 8 or n) do
        local p=anchors[j+1]
        local m=V.spawn(C,1,p)
        m:TempName(C.trace[v.index])
        v.traces[tostring(m:GetID())]=true
        if j==1 then v.first=p end
    end
    V.announce(v,"Follow "..C.trace[v.index].." near "..V.loc(v.first)..". Hail "..n.." of them.")
    if v.rank>=5 and v.phase>1 then V.announce(v,"Flee destination "..V.loc(anchors[1])) end
end
local function reveal()
    for key in pairs(v.traces) do depop(tonumber(key)) end
    v.traces={}
    local p=lair()[1]
    local m=V.spawn(C,1+v.index,p)
    m:TempName(C.names[v.index])
    v.beast=m:GetID()
    m:SetHP(math.ceil(m:GetMaxHP()*v.hp/100))
    if v.phase==3 then m:ModifyNPCStat("max_hit",tostring(math.floor(C.hit*1.5))) end
    for j=1,3 do
        local k=tostring(j)
        if not v.broken[k] then
            local n=V.spawn(C,7+j,p)
            n:TempName(({"Horn","Tail","Wings"})[j])
            local part=v.parts[k] or {}
            part.id=n:GetID()
            if part.hp then n:SetHP(part.hp) end
            v.parts[k]=part
        end
    end
    v.next=os.time()+C.ability_interval
    V.announce(v,"Beast revealed at "..V.loc(p)..". Target its horn, tail or wings.")
end
function H.enter(e)
    local current=V.enter(C,e.self,"hunt",function(state)
        v=state
        v.adds={}
        for j=2,4 do table.insert(v.adds,V.spawn(C,11,M[v.zone][j][9]):GetID()) end
        trace()
    end)
    if current then
        if not v or v.uid~=current.uid then v=current end
        V.tell(e.self,"Trail near "..V.loc(v.first)..". Three group wipes end the hunt.")
    end
end
function H.trace(e)
    local c=e.other
    local k=tostring(e.self:GetID())
    if not live(c) or not v.traces[k] or V.distance(V.pos(c),V.pos(e.self))>25 then return end
    v.traces[k]=nil
    e.self:Depop()
    v.found=v.found+1
    V.announce(v,"Tracks "..v.found.."/"..v.need)
    if v.found>=v.need then reveal()
    elseif v.found==C.traces_for_direction then
        local dest=lair()[1]
        -- EQ: +y is north, +x is west. VF 12-22: a compass word instead of raw degrees.
        local degrees=math.deg(math.atan2(c:GetX()-dest[1],dest[2]-c:GetY()))%360
        local word=({"north","north-east","east","south-east","south","south-west","west","north-west"})[math.floor((degrees+22.5)/45)%8+1]
        V.announce(v,"The beast lies to the "..word.." of "..c:GetCleanName()..".")
    end
    if v.found<v.need then
        for id in pairs(v.traces) do
            local n=V.actor(tonumber(id))
            if n then v.first=V.pos(n) V.announce(v,"Fresh signs near "..V.loc(v.first)) break end
        end
    end
    V.save(v)
end
function H.fleePoint(run)
    if run.phase==2 and run.broken["3"] then return end
    return C.flee_at_pct[run.phase]
end
function H.damage(e)
    if not v or v.done or e.damage<=0 then return end
    local n=e.self
    if n:GetID()==v.beast then
        local threshold=H.fleePoint(v)
        if threshold then
            local remaining=n:GetHP()-math.ceil(n:GetMaxHP()*threshold/100)
            if e.damage>=remaining then
                v.flee=true
                n:SetInvul(true)
                return remaining>0 and remaining or -1
            end
        end
    else
        for _,p in pairs(v.parts) do
            if p.id==n:GetID() then p.last=os.time() p.hp=math.max(1,n:GetHP()-e.damage) end
        end
    end
end
function H.kill(e)
    if not v or v.done or os.time()>=v.ends then return end
    local id=e.self:GetID()
    if id==v.beast then
        if H.fleePoint(v) then v.flee=true return 1 end
        v.beast=nil
        finish("slain")
    else
        for k,p in pairs(v.parts) do
            if p.id==id then
                p.id=nil
                v.broken[k]=true
                V.announce(v,({"Horn broken. Breath and charges disabled.","Tail severed. Two tail parts earned.","Wings broken. The second flee is disabled."})[tonumber(k)])
                V.save(v)
                return
            end
        end
    end
end
function H.snare(e)
    local c=e.self
    if e.item_id~=C.first_item+25 or not live(c) or c:CountItem(e.item_id)<1 then return end
    local m=V.actor(v.beast)
    if m and c:GetTarget().valid and c:GetTarget():GetID()==v.beast and m:GetHPRatio()<C.snare_below_pct
        and V.distance(V.pos(m),V.pos(c))<=40 and c:CheckLoS(m) then
        c:RemoveItem(e.item_id,1)
        finish("home")
    else V.tell(c,"Target the limping beast below "..C.snare_below_pct.."% within 40 units.") end
    return 1
end
function H.death(e)
    local c=e.self
    if not v or v.done or not v.players[V.id(c)] then return 0 end
    v.players[V.id(c)].down=os.time()+C.down_seconds
    V.restore(c,v.start)
    V.tell(c,"You fell. Regroup at camp for "..C.down_seconds.." seconds.")
    V.save(v)
    return 1
end
local function attach(m)
    local a=m:GetHeading()*math.pi/256
    for k,p in pairs(v.parts) do
        local n=V.actor(p.id)
        if n then
            local angle=a+({0,math.pi,math.pi/2})[tonumber(k)]
            local x,y=m:GetX()+9*math.sin(angle),m:GetY()+9*math.cos(angle)
            if (n:GetX()-x)^2+(n:GetY()-y)^2>4 then n:GMMove(x,y,m:GetZ(),m:GetHeading()) end
            if p.last and os.time()-p.last>=C.weakpoint_regen_sec then n:SetHP(n:GetMaxHP()) p.last,p.hp=nil,nil end
        end
    end
end
local function ability(m,t)
    local target=m:GetTarget()
    if not target.valid then return end
    local i=v.index
    local p=V.pos(m)
    if i==1 and not v.broken["1"] then
        local q=V.pos(target)
        m:GMMove(unpack(q))
        V.announce(v,"Velkaroth charges and breathes fire!")
    elseif i==2 and not v.broken["1"] then
        m:SpellFinished(C.first_spell+6,target)
        m:SpellFinished(C.first_spell+7,target)
    elseif i==3 then
        m:SetInvul(true) m:SetTargetable(false) v.hidden=t+4
        V.announce(v,"The Siegebeetle burrows beneath the hunt.")
    elseif i==4 then
        V.announce(v,"A ridge of ice divides the hunters!")
    elseif i==5 then
        if m:GetHPRatio()<35 then m:ModifyNPCStat("attack_delay","15") end
        -- VF 12-22: drop dead adds from the list and cap the pack (it grew by 2 every ability_interval)
        local alive={}
        for _,id in ipairs(v.adds) do if V.actor(id) then table.insert(alive,id) end end
        v.adds=alive
        for j=1,math.min(2,C.max_adds-#v.adds) do
            local n=V.spawn(C,11,p)
            n:AddToHateList(target,10)
            table.insert(v.adds,n:GetID())
        end
    elseif i==6 and not v.broken["3"] then m:GMMove(unpack(lair()[math.random(2,4)])) end
    V.each(v,function(c,player)
        if player.down then return end
        local d=V.distance(p,V.pos(c))
        if i==4 and c:GetX()<p[1] then m:SpellFinished(C.first_spell+7,c) end
        if i==6 and d<90 then m:SpellFinished(C.first_spell+8,c) end
        local angle=p[4]*math.pi/256
        local forward=((c:GetX()-p[1])*math.sin(angle)+(c:GetY()-p[2])*math.cos(angle))/math.max(1,d)
        if d<30 and not v.broken["2"] or i==1 and not v.broken["1"] and d<100 and forward>.6 or i==4 and d<65 then
            c:Damage(m,C.ability_damage,65535,0,false)
        end
    end)
end
function H.tick(controller)
    if not v then return end
    if v.done then controller:Depop() return end
    local t=os.time()
    if t>=v.ends then return finish("escaped") end
    local online,up=0,0
    V.each(v,function(c,p)
        online=online+1
        if p.down and t>=p.down then p.down=nil end
        if not p.down then up=up+1
        elseif V.distance(V.pos(c),v.start)>15 then c:GMMove(unpack(v.start)) end
    end)
    if online>0 and up==0 then
        v.wipes=v.wipes+1
        if v.wipes>=C.max_wipes then return finish("escaped") end
        V.each(v,function(c,p) p.down=nil V.restore(c,v.start) end)
        V.announce(v,"Group wipe "..v.wipes.."/"..C.max_wipes)
        V.save(v)
    end
    if v.flee then
        v.hp=H.fleePoint(v) or C.flee_at_pct[v.phase]
        v.flee=nil
        v.hidden=nil
        clear()
        v.phase=v.phase+1
        trace()
        return V.save(v)
    end
    local m=V.actor(v.beast)
    if m then
        if v.hidden and t>=v.hidden then
            v.hidden=nil
            m:SetInvul(false) m:SetTargetable(true)
            if m:GetTarget().valid then m:GMMove(unpack(V.pos(m:GetTarget()))) end
        end
        attach(m)
        if m:GetHPRatio()<C.snare_below_pct and not v.limp then
            v.limp=true m:ModifyNPCStat("runspeed","0.5") V.announce(v,"The beast limps. Use a Chronal Snare now.")
        end
        if m:IsEngaged() and t>=v.next then v.next=t+C.ability_interval ability(m,t) end
    end
    for _,id in ipairs(v.adds) do
        local n=V.actor(id)
        if n and n:GetNPCTypeID()==C.first_npc+11 and not n:IsEngaged() then V.each(v,function(c,p)
            if not p.down and V.distance(V.pos(c),V.pos(n))<65 then n:AddToHateList(c,1) end
        end) end
    end
end
return H
