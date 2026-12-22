-- VF 12-22: HtL weekly chest (+1 roll per different Herald event finished); optional, never raises.
local wk_ok, wkev = pcall(require, "vf_weekly_events")
if not wk_ok then wkev = nil end
local C=require("salvage_config")
local M=require("salvage_maps")
local V=require("vf_contract")
local S={}
local run
local function get(c,k) return tonumber(c:GetBucket("sr_"..k)) or 0 end
local function put(c,k,n) c:SetBucket("sr_"..k,tostring(n)) end
function S.new(zone,rand)
    local v={kind="salvage",zone=zone,start=M[zone][1],order={},closed={},actors={},warned={},portals={}}
    for i=1,C.district_count do table.insert(v.order,rand(i),i) end
    return v
end
function S.district(v,pos)
    local index,best
    for i=1,C.district_count do
        local p=M[v.zone][1+i][1]
        local d=(pos[1]-p[1])^2+(pos[2]-p[2])^2
        if not best or d<best then index,best=i,d end
    end
    return index
end
function S.payout(n,stake,portal,first)
    return math.floor(n*(100+stake*C.tether_bonus_pct)*C.portal_multiplier[portal]*C.marks_per_salvage/100+1e-8)
        +(first and C.first_extract_bonus or 0)
end
function S.window(v,age)
    for i,start in ipairs(C.portals_at_min) do
        if age>=start*60 and age<start*60+C.portal_open_sec then return i,v.order[i+1] end
    end
end
-- VF 12-22: hosted by Herald_of_Events (thevoida 1210100), loaded there with pcall like duel_hub.
-- gm_only: the link and every command but "salvage return" are for status gm_min_status+ (their group comes along).
local function gm(c) return c:Admin()>=C.gm_min_status end
local function open_to(c) return V.valid(C) and (not C.gm_only or gm(c)) end
function S.menu_link(c)
    if not open_to(c) then return nil end
    return "["..eq.say_link("salvage",true,"Salvage Run").."]"
end
function S.host(e)
    local c,t=e.other,e.message:lower():gsub("^%s+",""):gsub("%s+$","")
    if t~="salvage" and not t:match("^salvage ") then return false end
    if not V.valid(C) then V.tell(c,"Salvage contracts are closed.") return true end
    if not open_to(c) and t~="salvage return" then V.tell(c,"Salvage contracts are not open yet.") return true end
    local n=tonumber(t:match("^salvage stake (%d+)$"))
    if n and n<=C.tether_max and n<=c:CountItem(C.first_item) then
        put(c,"stake",n)
        V.tell(c,"Tethers reserved for entry: "..n)
    elseif n then
        V.tell(c,"Stake 0 to "..C.tether_max.." Tethers, no more than you carry ("..c:CountItem(C.first_item)..").")
    elseif t=="salvage tether" then
        if c:RemoveAlternateCurrencyValue(V.currency(),C.tether_cost_marks) then c:SummonItem(C.first_item,1)
        else V.tell(c,"You need "..C.tether_cost_marks.." marks.") end
    elseif t=="salvage return" then V.resume(c,"salvage")
    elseif t=="salvage start" or gm(c) and M[t:match("^salvage test (%w+)$") or ""] then
        local test=t:match("^salvage test (%w+)$")
        local v=S.new(test or C.city_pool[math.random(#C.city_pool)],math.random)
        v.test=test~=nil
        V.start(C,e,v,function(m)
            local stake=v.test and 0 or get(m,"stake")
            if stake<=C.tether_max and m:CountItem(C.first_item)>=stake then return {stake=stake,carry=0} end
        end,function(m,p)
            if p.stake>0 then m:RemoveItem(C.first_item,p.stake) put(m,"stake",0) end
        end)
    else
        V.tell(c,"Lifetime salvage "..get(c,"ledger")..". Stake "..get(c,"stake")..". Say salvage tether to buy one for "..C.tether_cost_marks.." marks, salvage stake 0 to 3, salvage start, or salvage return.")
        V.tell(c,"Extract at 8, 15, 22 or 28 minutes. Death or collapse costs carried salvage. You have 30 minutes.")
    end
    return true
end
local offsets={pile=1,cache=2,relic=3,guard=4,citizen=5,named=6,unmaker=7,archivist=8,portal=9}
local function spawn(v,d,k,spot)
    local p=M[v.zone][d+1][spot]
    local n=V.spawn(C,offsets[k],p)
    local key=tostring(n:GetID())
    v.actors[key]={kind=k,d=d}
    return key
end
local function remove(v,k)
    local n=V.actor(tonumber(k))
    if n and v.actors[k] and n:GetNPCTypeID()==C.first_npc+offsets[v.actors[k].kind] then n:Depop() end
    v.actors[k]=nil
end
local function init(v)
    v.actors={}
    v.portal=nil
    for d=1,C.district_count do
        if not v.closed[tostring(d)] then
            for j,k in ipairs({"pile","cache","pile",(d==3 or d==5) and "relic" or "cache","guard","citizen",
                d==1 and "cache" or "named",d==4 and "named" or "guard"}) do spawn(v,d,k,j+1) end
        end
    end
end
local function heavy(c,p)
    if C.heavy_pockets_enabled and p.carry>C.heavy_pockets_over then
        if not c:FindBuff(C.first_spell) then c:ApplySpellBuff(C.first_spell,2) end
    elseif c:FindBuff(C.first_spell) then c:BuffFadeBySpellID(C.first_spell) end
end
local function gain(c,p,n)
    p.carry=p.carry+n
    heavy(c,p)
    V.tell(c,"+"..n.." salvage. Carrying "..p.carry..".")
end
local function safe(v)
    if not v.closed[tostring(S.district(v,v.start))] then return v.start end
    return M[v.zone][v.order[#v.order]+1][2]
end
local function loss(c,p,move)
    p.carry=0
    heavy(c,p)
    V.tell(c,"Your carried salvage is lost.")
    if move then V.restore(c,safe(run)) end
end
local function bank(c,p,i)
    local v=run
    local n=p.carry
    local day=os.date("%Y%m%d")
    local pay=S.payout(n,p.stake,i,n>0 and c:GetBucket("sr_day")~=day)
    p.carry=0
    V.out(v,V.id(c))
    V.save(v)
    heavy(c,p)
    if not v.test then
        local old=get(c,"ledger")
        local total=old+n
        put(c,"ledger",total)
        if n>0 then c:SetBucket("sr_day",day) end
        if pay>0 then c:AddAlternateCurrencyValue(V.currency(),pay) end
        if wkev and n>0 then wkev.mark_finish(c, "salvage") end
        for j,threshold in ipairs(C.ledger_milestones) do
            if old<threshold and total>=threshold then
                if j==1 or j==3 then V.title(c,C.first_title+(j-1)/2)
                else c:SummonItem(C.first_item+j/2,1) end
            end
        end
        if i==#C.portals_at_min and p.stake==C.tether_max then V.title(c,C.first_title+3) end
    end
    V.tell(c,"Extracted "..n.." salvage for "..(v.test and 0 or pay).." marks.")
    c:MovePC(unpack(v.home))
end
function S.enter(e)
    local c=e.self
    local v=V.enter(C,c,"salvage",init)
    if not v then return end
    if not run or run.uid~=v.uid then run=v end
    V.tell(c,"Loot caches and piles by hailing them. Watch for portal locations and district warnings.")
end
local function member(c)
    local p=run and not run.done and run.players[V.id(c)]
    if p and not p.out then return p end
end
function S.death(e)
    local p=member(e.self)
    if not p then return 0 end
    loss(e.self,p,true)
    V.save(run)
    return 1
end
function S.leave(e)
    local p=member(e.self)
    if p then loss(e.self,p,false) V.out(run,V.id(e.self)) V.save(run) end
end
function S.loot(e)
    local c=e.other
    local p=member(c)
    local k=tostring(e.self:GetID())
    local a=run and run.actors[k]
    if not p or not a or os.time()>=run.ends or V.distance(V.pos(c),V.pos(e.self))>C.loot_range or not c:CheckLoS(e.self) then return end
    if a.kind~="pile" and a.kind~="cache" and a.kind~="relic" then return end
    local n=C.salvage[a.kind]
    remove(run,k)
    gain(c,p,type(n)=="table" and math.random(n[1],n[2]) or n)
    V.save(run)
end
function S.kill(e)
    if not run or run.done or os.time()>=run.ends then return end
    local k=tostring(e.self:GetID())
    local a=run.actors[k]
    if not a then return end
    run.actors[k]=nil
    if C.salvage[a.kind] then
        V.each(run,function(c,p)
            if V.distance(V.pos(c),V.pos(e.self))<=C.kill_range then
                gain(c,p,C.salvage[a.kind])
                if a.kind=="archivist" and not run.test then V.title(c,C.first_title+2) end
            end
        end)
    end
    V.save(run)
end
function S.tick(controller)
    local v=run
    if not v or v.done then return end
    local age=os.time()-v.started
    if os.time()>=v.ends then
        v.done=true
        V.each(v,function(c,p) loss(c,p,false) c:MovePC(unpack(v.home)) end)
        for id in pairs(v.players) do V.out(v,id) end
    end
    local any=false
    for _,p in pairs(v.players) do if not p.out then any=true end end
    if not any then
        v.done=true
        for k in pairs(v.actors) do remove(v,k) end
        V.save(v)
        controller:Depop()
        return
    end
    local dirty=false
    for i,minute in ipairs(C.collapse_at_min) do
        local d=v.order[i]
        local key=tostring(d)
        if age>=minute*60 and not v.warned[key] then
            v.warned[key]=true
            dirty=true
            V.each(v,function(c)
                V.tell(c,C.district_names[d].." near "..V.loc(M[v.zone][d+1][1]).." collapses in "..C.collapse_warning_sec.."s."..
                    (S.district(v,V.pos(c))==d and " Leave now!" or ""))
            end)
        end
        if age>=minute*60+C.collapse_warning_sec and not v.closed[key] then
            dirty=true
            v.closed[key]=true
            for k,a in pairs(v.actors) do
                local m=V.actor(tonumber(k))
                if a.d==d or m and S.district(v,V.pos(m))==d then remove(v,k) end
            end
            for j=i+1,#v.order do spawn(v,v.order[j],"guard",2+i) end
        end
    end
    local last=v.order[#v.order]
    if not v.unmakers and age>=C.unmakers_from_min*60 then
        v.unmakers=true
        dirty=true
        for _,d in ipairs(v.order) do if not v.closed[tostring(d)] then spawn(v,d,"unmaker",9) end end
    end
    if not v.archivist and age>=(C.run_length_min-C.archivist_last_min)*60 then
        v.archivist=true
        dirty=true
        spawn(v,last,"archivist",8)
        V.announce(v,"The Archivist of Endings is hunting the richest salvager.")
    end
    local i,d=S.window(v,age)
    if v.portal and (not i or not v.actors[v.portal]) then remove(v,v.portal) v.portal=nil dirty=true end
    if i and not v.portal then
        v.portal=spawn(v,d,"portal",1)
        dirty=true
        V.announce(v,"Extraction open in "..C.district_names[d].." at "..V.loc(M[v.zone][d+1][1]).." for "..C.portal_open_sec.." seconds.")
    end
    local richest,high=nil,-1
    V.each(v,function(c,p)
        local district=S.district(v,V.pos(c))
        if v.closed[tostring(district)] then loss(c,p,true) dirty=true
        elseif i and V.distance(V.pos(c),M[v.zone][d+1][1])<=C.portal_range then bank(c,p,i)
        else
            heavy(c,p)
            if p.carry>high then richest,high=c,p.carry end
            if p.district~=district then p.district=district V.tell(c,"District: "..C.district_names[district]) end
        end
    end)
    for k,a in pairs(v.actors) do
        if offsets[a.kind]>=4 and offsets[a.kind]<=8 then
            local m=V.actor(tonumber(k))
            if m then
                if a.kind=="archivist" and richest then
                    local target=m:GetTarget()
                    if not target.valid or target:GetID()~=richest:GetID() then m:WipeHateList() m:AddToHateList(richest,100000) end
                elseif not m:IsEngaged() then
                    V.each(v,function(c)
                        if V.distance(V.pos(c),V.pos(m))<C.aggro_range and m:CheckLoS(c) then m:AddToHateList(c,1) end
                    end)
                    if age%15==0 and not m:IsEngaged() then
                        local dest=a.d
                        if a.kind=="unmaker" or v.unmakers then
                            repeat dest=math.random(C.district_count) until not v.closed[tostring(dest)]
                        end
                        local p=M[v.zone][dest+1][math.random(9)]
                        m:NavigateTo(p[1],p[2],p[3])
                    end
                end
            end
        end
    end
    if dirty then V.save(v) end
end
return S
