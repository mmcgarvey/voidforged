package.path="quests/lua_modules/?.lua;../weekly_events/lua_modules/?.lua;"..(arg[1] or "../../../../../Release-NMS-Quests/lua_modules").."/?.lua;"..package.path
local A=require("caravan")
local C=require("caravan_config")
local E=require("caravan_entry")
local Run=require("caravan_run")
local R=require("caravan_raiders")
local function low() return 1 end
local function yes() return true end
local function no() return false end
local function noop() end
local map=C.zones[1]
assert(#map.ambush_waypoints==12 and #map.waystations==3)
local function new(n)
    local ids,list={},{}
    for i=1,n do ids[i]=i; list[tostring(i)]={alive=true,distance=0} end
    local v=A.new(ids,1,0); A.roll(v,0,list)
    return v,list
end
for size=1,6 do
    local v,list=new(size)
    local scale=C.scaling[size]
    assert(v.max==math.floor(250000*scale.wagon_hp+.5))
    local sides,captains=0,0
    for w=1,12 do
        v.leg=math.ceil(w/3)
        local t=w*60
        A.wave(v,t,low)
        for i,b in ipairs(v.batches) do
            assert(#b.groups<=scale.max_sides and b.warn==t+(i-1)*20)
            for _,g in ipairs(b.groups) do
                sides=sides+1
                if g.kinds[#g.kinds]=="captain" then captains=captains+1; assert(w==12) end
                assert(#g.kinds==scale.per_side+(g.kinds[#g.kinds]=="captain" and 1 or 0))
            end
        end
        for j=0,30 do A.tick(v,t+j,list,false) end
        assert(v.players["1"].seen==w and #v.batches==0)
    end
    assert(captains==1 and sides==25,"sides "..sides)
    local p=v.players["1"]
    p.seen=8; assert(not A.eligible(v,"1",list["1"]))
    p.seen=9; assert(A.eligible(v,"1",{alive=false,distance=150}))
    assert(not A.eligible(v,"1",{distance=151}))
end
local v,list=new(4)
for _,t in ipairs({{100,550},{90,550},{89,365},{65,365},{64,220},{35,220},{34,110},{0.1,110}}) do
    v.reason="arrived"; v.hp=t[1]*v.max/100; assert(select(2,A.result(v))==t[2])
end
A.damage(v,v.max,0); assert(select(2,A.result(v))==55 and v.send_home==30)
v,list=new(1)
assert(not A.tick(v,0,list,true) and not A.tick(v,2,list,false) and A.tick(v,3,list,false))
A.tick(v,4,{},false); A.tick(v,64,{},false)
assert(v.reason=="abandoned" and select(2,A.result(v))==0)
v,list=new(2)
A.presence(v,10,{}); A.presence(v,129,list); assert(not v.players["1"].out)
A.presence(v,150,{}); A.presence(v,270,list); assert(v.players["1"].out)
A.tick(v,1800,list,false); assert(v.reason=="timeout" and select(2,A.result(v))==0)
v,list=new(4)
v.point=map.waystations[1]-1
A.reached(v,0); A.damage(v,50000,0)
assert(A.repair(v,"1",0) and not A.repair(v,"2",0))
A.interrupt(v,"1"); assert(A.repair(v,"2",3))
A.tick(v,10,list,false); assert(v.hp==200000)
A.tick(v,11,list,false); assert(v.hp==225000 and not A.repair(v,"3",11))
A.tick(v,20,list,false); assert(v.phase=="road" and v.leg==2)
local threshold,n=A.captain(nil,35); assert(n==6 and threshold==20)
assert(select(2,A.captain(threshold,0))==2)
local x,y=A.offset({0,0,0,0},"front",100); assert(y==100 and x==0)
x,y=A.offset({0,0,0,128},"rear",100); assert(math.abs(x+100)<0.01)
print("PASS six scales, 12 patterns, staggered sides, attendance, tiers, failures, repairs, rejoin, captain and heading")

-- Simulate an East Commons instance. A fake escort follows each WalkTo, and clears each wave.
local db,entities,bytype,zone,id,now,serial={}, {}, {},1,0,1000,100
local pos={0,0,0,0}
local missing={valid=false}
local function mob(at,kind)
    serial=serial+1
    local num,vars=serial,{}
    local m={valid=true,at=at,hp=100,GetID=function() return num end,GetNPCTypeID=function() return kind end,
        GetX=function() return at[1] end,GetY=function() return at[2] end,GetZ=function() return at[3] end,GetHeading=function() return at[4] end,
        GetHP=function(s) return s.hp end,SetHP=function(s,h) s.hp=h end,GetHPRatio=function() return 100 end,
        SetEntityVariable=function(_,k,val) vars[k]=val end,GetEntityVariable=function(_,k) return vars[k] end,
        Depop=function(s) s.valid=false end,CastToNPC=function(s) return s end,ModifyNPCStat=noop,
        FindGroundZ=function() return at[3]-2 end,SendSpellEffect=noop,StopNavigation=noop,IsMoving=yes,
        IsMezzed=no,IsStunned=no,IsFeared=no,IsCharmed=no,SetPseudoRoot=noop,IsEngaged=yes,AddToHateList=noop,
        CheckLoS=yes,GetHateTop=function() return bytype[C.ids.wagon] end,SetHate=noop,GetHateAmount=low,
        WalkTo=function(s,x,y,z) s.target={x,y,z} end}
    entities[num]=m; bytype[kind]=m
    return m
end
local c=mob(pos,0)
c.CharacterID=low; c.IsRaidGrouped=no; c.IsGrouped=no; c.IsLD=no; c.IsDead=no
c.GetLevel=function() return 65 end; c.MovePC=noop
local said={}
c.Message=function(_,_,s) said[#said+1]=s end
local admin=0
c.Admin=function() return admin end
c.AddAlternateCurrencyValue=function(s,k,n) assert(k==4); s.marks=(s.marks or 0)+n end
local el={GetClientByCharID=function() return c end,GetNPCByID=function(_,n) return entities[n] or missing end,
    GetNPCByNPCTypeID=function(_,k) return bytype[k] or missing end}
eq={get_data=function(k) return db[k] or "" end,set_data=function(k,val) db[k]=val end,delete_data=function(k) db[k]=nil end,
    get_zone_id=function() return zone end,get_zone_instance_id=function() return id end,get_zone_instance_version=function() return 64 end,
    get_zone_id_by_name=function(name) return name=="ecommons" and 22 or 1 end,create_instance=function() return 42 end,
    assign_to_instance_by_char_id=noop,check_instance_by_char_id=yes,cross_zone_move_instance_by_char_id=function(_,_,x,y,z) pos[1],pos[2],pos[3]=x,y,z end,
    get_entity_list=function() return el end,stop_timer=noop,depop_all=noop,say_link=function(t,_,x) return x or t end,
    update_instance_timer=function(i,s) closed={i,s} end,
    spawn2=function(kind,_,__,...) return mob({...},kind) end}
os.time=function() return now end
-- Staged GM-only (VF 12-22): config ships enabled, gm_only, route unverified, npc block 1210700.
assert(C.enabled and C.gm_only and C.gm_min_status==80 and not C.route_verified and C.first_npc==1210700)
assert(C.ids.wagon==1210700 and C.ids.captain==1210708 and C.zones[1].instance_version==64)
assert(E.ready() and not E.open_to(c))
admin=79; assert(not E.open_to(c))
E.say({other=c,self=c,message="caravan start"}); assert(said[#said]:find("closed") and not db["vf_caravan_instance_42"])
C.gm_only=false; assert(not E.open_to(c),"public needs route_verified too")
C.route_verified=true; assert(E.open_to(c)); C.route_verified=false; C.gm_only=true
admin=80; assert(E.open_to(c))
C.enabled=false; assert(not E.open_to(c)); C.enabled=true
C.first_npc=10000
for i,k in ipairs(C.types) do C.ids[k]=C.first_npc+i-1 end
c.IsRaidGrouped=yes; assert(not E.party(c)); c.IsRaidGrouped=no
assert(E.ready()); E.say({other=c,self=c,message="caravan start"})
zone,id=22,42
Run.enter({self=c})
local wagon=bytype[C.ids.wagon]
wagon.StopNavigation=function(s) s.target=nil end
local function tick() Run.timer({self=wagon,timer="caravan"}) end
tick(); assert(E.read("instance_42").phase=="prep")
Run.say({other=c,message="roll"}); tick()
assert(Run.hit({damage=100000,entity_id=c:GetID()})==-1)
local tested=false
for j=1,3400 do
    now=now+0.5
    if wagon.target then
        local d=A.distance(wagon.at,wagon.target)
        for k=1,3 do
            wagon.at[k]=wagon.at[k]+(wagon.target[k]-wagon.at[k])*math.min(1,6.96/math.max(d,0.001))
            pos[k]=wagon.at[k]
        end
    end
    for _,m in pairs(entities) do
        if m.valid and m:GetEntityVariable("caravan") then
            if not tested and m:GetNPCTypeID()==C.ids.raider then
                Run.hit({damage=100,entity_id=m:GetID()}); tested=true
            end
            m:Depop()
        end
    end
    tick()
    if not wagon.valid then break end
end
local log=E.read("log_42_1000")
assert(tested and log and log.tier=="Gold" and log.waves_cleared==12 and log.hp_pct<100)
assert(c.marks==550 and E.read("last_1")=="Gold" and not E.read("ticket_1"))
local weekly=0
for k,val in pairs(db) do if k:match("^vfev_%-?%d+_1$") then assert(val=="caravan"); weekly=weekly+1 end end
assert(weekly==1,"an arrived, paid run counts once toward the HtL weekly chest")
E.claim(c); assert(c.marks==550)
print("PASS simulated solo departure, 101 waypoint traversal, validated damage, wave clears, logging and one payout")
C.first_npc=1210700
local function generate(flag)
    local lines,output={},print
    print=function(s) lines[#lines+1]=s end
    arg[1]=flag; dofile("content.lua"); print=output
    return table.concat(lines,"\n"),lines
end
for _,flag in ipairs({"--rehearse","install"}) do
    local sql,lines=generate(flag)
    assert(select(2,sql:gsub("INSERT INTO npc_types",""))==9)
    assert(lines[#lines]==(flag=="install" and "COMMIT;" or "ROLLBACK;"))
    assert(not sql:find("grid") and not sql:find("hp_regen,") and sql:find("hp_regen_rate"))
    assert(sql:find("VALUES %(1210700,'Caravan_Wagon'") and sql:find("VALUES %(1210708,'Caravan_Raid_Captain'"))
    assert(sql:find("version=64") and not sql:find("version=62") and sql:find("BETWEEN 1210700 AND 1210709"))
    if flag=="install" then
        local f=assert(io.open("sql/2026_12_22_01_caravan_run.sql","rb"))
        local disk=f:read("*a"):gsub("\r","") f:close()
        assert(disk==sql.."\n","sql/2026_12_22_01_caravan_run.sql is stale: regenerate with luajit content.lua")
    end
end
local revert=assert(io.open("sql/2026_12_22_01_caravan_run_revert.sql")):read("*a")
assert(revert:find("BETWEEN 1210700 AND 1210708") and revert:find("version=64") and revert:find("COMMIT;"))
dofile("quests/ecommons/v64/Caravan_Wagon.lua")
dofile("quests/ecommons/v64/Caravan_Wainwright.lua")
dofile("quests/ecommons/v64/player.lua")
print("PASS quest loading, GM gate, install + rehearsal SQL (9 npcs, v64, no grid, hp_regen_rate), revert")


-- Run real raider handlers against controlled positions and status effects.
local sim,crew=new(4)
sim.enemies={}; sim.run="raid_test"; sim.waves={{pending=0,alive=0}}
local cart=mob({0,0,0,0},C.ids.wagon)
local bombed=0
for i=1,4 do
    local player=mob({0,0,0,0},0)
    player.hp=i*1000
    player.Damage=function() bombed=bombed+1 end
    crew[tostring(i)].client=player
    crew[tostring(i)].distance=i*10
end
local function attacker(kind,d)
    assert(R.release(sim,cart,crew,{index=1,groups={{side="front",flare=-1,pos={0,d,0,0},kinds={kind}}}},0))
    return bytype[C.ids[kind]]
end
local sapper=attacker("sapper",8)
sapper.IsMezzed=yes
assert(R.tick(sim,cart,crew,0) and sim.hp==sim.max)
sapper.IsMezzed=no; R.tick(sim,cart,crew,1)
assert(not sapper.valid and sim.hp==235000)
local archer=attacker("archer",58)
R.tick(sim,cart,crew,8)
assert(bombed==2 and sim.hp==235000-C.arrow_damage)
archer.GetHateTop=function() return crew["1"].client end
R.tick(sim,cart,crew,16)
assert(bombed==2 and sim.hp==235000-C.arrow_damage)
archer.IsCharmed=yes
R.tick(sim,cart,crew,17); assert(not archer.valid)
local brute=attacker("brute",220)
brute.WipeHateList=noop
brute.GMMove=function(s,...) s.at={...} end
R.tick(sim,cart,crew,18)
assert(brute.at[2]>=90 and brute.at[2]<=120)
brute:Depop()
local captain=attacker("captain",80)
captain.GetHPRatio=function() return 35 end
R.tick(sim,cart,crew,19)
assert(sim.waves[1].alive==7)
R.tick(sim,cart,crew,20); assert(sim.waves[1].alive==7)
captain:Depop(); R.tick(sim,cart,crew,21)
assert(sim.waves[1].alive==8)
print("PASS sapper control and blast, archer radius and peel, charm, leash, captain threshold crossings")

-- Herald of Events with the Caravan hook (herald/1210100.lua), Seb/Exodus/Duel stubbed out.
string.findi=function(s,p) return s:lower():find(p:lower(),1,true) end
local seb_calls={}
package.loaded.seb_core={cfg={min_status=255,gm_status=250},key_active=function() return "seb_active" end,
    key_run=function() return "seb_run" end}
package.loaded.exodus_hub=nil; package.preload.exodus_hub=function() error("not installed") end
package.preload.duel_hub=function() error("not installed") end
package.loaded.caravan_hub=nil
dofile("herald/1210100.lua")
local npc_said={}
local herald={Say=function(_,s) npc_said[#npc_said+1]=s end}
zone,id=1,0
C.first_npc=10000
for i,k in ipairs(C.types) do C.ids[k]=C.first_npc+i-1 end
c.GetCleanName=function() return "Tester" end
admin=0
event_say({self=herald,other=c,message="Hail, Herald of Events"})
assert(npc_said[#npc_said]:find("No events are open"),"players see no Caravan link in GM test mode")
admin=80
event_say({self=herald,other=c,message="Hail, Herald of Events"})
assert(npc_said[#npc_said]:find("Caravan Run"),"GMs see the Caravan link")
-- owed marks are paid on hail, even for a non-GM
admin=0; c.marks=0
db["vf_caravan_pay_1"]='{"marks":12,"tier":"Bronze","run":"x"}'
event_say({self=herald,other=c,message="hail"})
assert(c.marks==12 and not db["vf_caravan_pay_1"])
-- "caravan return" goes to Caravan, never to Seb's "return" branch (which would index seb cfg.start)
local n=#said
event_say({self=herald,other=c,message="caravan return"})
assert(#said==n+1 and said[#said]:find("no open seat"))
-- non-GM "caravan start" is refused; GM "caravan close 42" frees tickets and shuts the instance
event_say({self=herald,other=c,message="caravan start"}); assert(said[#said]:find("closed"))
db["vf_caravan_ticket_1"]='{"id":42,"run":"42_1000"}'
event_say({self=herald,other=c,message="caravan close 42"}); assert(not closed and db["vf_caravan_ticket_1"],"players cannot close runs")
admin=80
event_say({self=herald,other=c,message="caravan close 42"})
assert(closed[1]==42 and closed[2]==30 and not db["vf_caravan_ticket_1"] and E.read("instance_42").phase=="done")
print("PASS Herald hook: GM-only menu link, claim on hail, caravan lines kept from Seb, GM close")
