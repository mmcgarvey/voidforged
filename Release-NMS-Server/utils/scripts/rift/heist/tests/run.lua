-- Offline harness. Arg 1: a lua_modules dir with the server's json.lua (default: the repo's Release-NMS-Quests copy).
-- Hold the Line's laststand_config.lua is loaded from ../hold_the_line/lua_modules for the chest pool.
package.path="quests/lua_modules/?.lua;../hold_the_line/lua_modules/?.lua;"..(arg[1] or "../../../../../Release-NMS-Quests/lua_modules").."/?.lua;"..package.path
local C=require("heist_config")
local REAL={first_npc=C.first_npc,first_grid=C.first_grid,title_set=C.title_set,currency_id=C.currency_id}
local H=require("heist")
local E=require("heist_entry")
local W=require("heist_watch")
local Run=require("heist_run")
local json=require("json")
local function fresh() return H.new("highkeep",{1,2,3,4,5,6},0) end
local function yes() return true end
local function no() return false end
local function fail() error("unnecessary LoS") end
local function noop() end
local v=fresh()
local function sense(i,p,d,a,line)
  p.ring=p.ring or v.guards[i].ring
  H.sense(v,i,"1",p,d,a,line or fail,0)
  return v.guards[i].suspicion["1"]
end
assert(H.cone(506,4,70) and not H.cone(0,128,110))
assert(sense(1,{invis=true},12,0)==0)
assert(sense(1,{cover=true},12,0)==0)
assert(sense(1,{ring=2},10,0)==0)
assert(sense(1,{},24,0,no)==0)
assert(sense(1,{},12,100)==0)
assert(sense(1,{sneak=true},12,0,yes)==17.5)
assert(sense(1,{},80,0)==7.5)
assert(sense(8,{hidden=true},10,0)==0)
assert(sense(8,{disguise=true},16,0)==0)
assert(sense(8,{invis=true},12,0,yes)==35)
assert(sense(9,{sneak=true},11,0)==0)
assert(sense(9,{invis=true},24,256)==30)
assert(H.tool(v,9,"1","lull",0))
assert(sense(9,{},18,0)==20)
H.tool(v,8,"1","resist",0)
assert(v.glimpses==1)
H.tool(v,8,"1","wipe",0)
assert(v.guards[8].suspicion["1"]==0)
H.add(v,8,"1",55,1)
assert(v.glimpses==1)
for i=1,6 do H.observe(v,8,7,"2",true,0.5,i) end
assert(v.guards[8].suspicion["2"]==50)
for i=1,3 do assert(H.tool(v,1,"1","mez",0) and H.tool(v,i,"1","sap",0)) end
assert(not H.tool(v,1,"1","mez",0) and not H.tool(v,4,"1","sap",0))
v=fresh()
assert(sense(1,{hidden=true,invis=true},5,0)==100)
assert(v.alarms==1 and v.glimpses==1)
H.tick(v,30,{})
assert(v.events[#v.events].count==4)
H.tick(v,60,{})
assert(v.events[#v.events].kind=="captain")
H.quiet(v)
assert(sense(1,{},10,0,yes)==43.75)
H.alarm(v,1,61); H.tick(v,91,{})
assert(v.events[#v.events].count==5 and v.alarm.captain==106)
H.tick(v,241,{})
assert(not v.alarm)
H.alarm(v,2,242)
assert(v.lockdown and H.result(v,242)==0)
print("PASS concealment, cones, hearing, LoS, alert, crowd control, glimpses, waves and lockdown")
v=fresh()
local live={["1"]={pos={0,0,0}},["2"]={pos={0,0,0}}}
local function use(id,kind,n,t) H.use(v,id,kind,n,{0,0,0},t or 0,id=="1" and 250 or 0,250) end
use("7","vault"); assert(not next(v.channels))
use("1","vault"); use("1","vault"); use("2","vault")
assert(v.channels["1"].ends==10 and v.channels["2"].ends==20 and not v.channels["3"])
live["2"].moving=true; H.tick(v,10,live)
assert(H.progress(v)==1 and not next(v.channels))
use("1","vault",nil,11); H.interrupt(v,"1")
assert(not next(v.channels))
use("1","keyring"); use("1","keyring"); use("1","vault",nil,12)
H.tick(v,22,live); assert(H.progress(v)==3)
use("1","vault",nil,23); use("1","box",1); use("1","box",1)
assert(v.loot and v.stashes==1)
use("1","exit",nil,24)
for _,row in ipairs({{0,0,1050},{2,0,800},{0,1,550},{10,1,300}}) do
  v.glimpses,v.alarms=row[1],row[2]
  local _,_,pay=H.result(v,24); assert(pay==row[3])
end
v=fresh(); H.tick(v,2700,{})
assert(v.done=="timeout" and H.result(v,2700)==60 and select(3,H.result(v,2700))==0)
v.loot=true; assert(select(3,H.result(v,2700))==500)
v.done="wipe"; assert(select(3,H.result(v,2700))==0)
print("PASS parallel picks, movement and damage interruptions, keyring, stashes, all tiers, timeout and wipe")

local function count(t) local n=0; for _ in pairs(t) do n=n+1 end; return n end
for zone,m in pairs(C.maps) do
  assert(#m.guards==15 and #m.covers==8 and #m.boxes==3 and #m.barracks==8)
  assert(H.ring(m,m.keyring)==2 and H.ring(m,m.vault)==4)
  for i,pos in ipairs(m.doors) do assert(H.ring(m,pos)==i,zone.." door "..i) end
  for i,g in ipairs(m.guards) do
    for _,p in ipairs(g.path) do assert(H.ring(m,p)==g.ring,zone.." guard "..i) end
  end
end
print("PASS both maps, rings, checkpoints, guard paths and fixtures")
-- EQEmu adapter harness, retaining real server JSON.
C.first_npc=10000; C.first_grid=100; C.max_move_per_tick=60; C.currency_id=5
C.title_set=8
for i,n in ipairs(C.npcs) do C.ids[n:lower()]=C.first_npc+i-1 end
local db,clients,npcs,bytype,now,instance,zone={},{},{},{},100,0,999
local function body(pos,id,kind)
  local vars={}
  return {valid=true,GetX=function() return pos[1] end,GetY=function() return pos[2] end,
    GetZ=function() return pos[3] end,GetHeading=function() return pos[4] end,GetID=function() return id end,
    GetNPCTypeID=function() return kind end,CastToNPC=function(self) return self end,
    GetEntityVariable=function(_,k) return vars[k] or "" end,SetEntityVariable=function(_,k,a) vars[k]=a end,
    AssignWaypoints=noop,MoveTo=noop,SetSpecialAbility=noop,WipeHateList=noop,IsMezzed=no,GMMove=noop,
    CalculateHeadingToTarget=function() return 0 end,CheckLoS=yes,FaceTarget=noop,IsEngaged=no,GetGrid=function() return 0 end,
    AddToHateList=noop,ClearItemList=noop,AddLootTable=noop,GetLootList=function() return {entries=function() end} end}
end
local missing={valid=false}
local entities={GetClientByCharID=function(_,id) return clients[id] or missing end,
  GetNPCByID=function(_,id) return npcs[id] or missing end,GetNPCByNPCTypeID=function(_,id) return bytype[id] or missing end}
eq={get_zone_instance_id=function() return instance end,get_zone_id=function() return zone end,get_zone_id_by_name=function() return 999 end,
 get_zone_instance_version=function() return 78 end,get_data=function(k) return db[k] or "" end,
 set_data=function(k,s) db[k]=s end,delete_data=function(k) db[k]=nil end,
 say_link=function(_,_,t) return t end,get_instance_ids=function() return {} end,get_entity_list=function() return entities end,
 create_instance=function() return 23 end,assign_to_instance_by_char_id=noop,check_instance_by_char_id=yes,
 cross_zone_move_instance_by_char_id=noop,stop_timer=noop,depop_all=noop,debug=noop,
 spawn2=function(kind,_,__,...)
   local n=#npcs+1; local m=body({...},n,kind); npcs[n]=m; bytype[kind]=m; return m
 end}
os.time=function() return now end
local pos={unpack(C.maps.highkeep.start)}
local selected
for id=1,6 do
  local c=body(pos,id)
  c.CharacterID=function() return id end; c.GetLevel=function() return 65 end
  c.IsLD=no; c.IsDead=no; c.GetHP=function() return 100 end; c.GetRace=function() return 1 end; c.GetBaseRace=c.GetRace
  c.IsMoving=no; c.IsCasting=no; c.IsHeistSneaking=yes; c.IsHeistHidden=yes; c.GetInvisibleLevel=function() return 0 end
  c.GetRaid=function() return missing end; c.GetGroup=function() return {valid=true,IsLeader=yes,GetMember=function(_,j) return clients[j+1] end} end
  c.IsClient=yes; c.CastToClient=function(self) return self end; c.Message=noop; c.MovePC=noop; c.GetTarget=function() return selected end
  c.GetSkill=function() return 250 end; c.MaxSkill=c.GetSkill; c.EnableTitleSet=noop; c.NotifyNewTitlesAvailable=noop
  c.AddAlternateCurrencyValue=function(self,_,marks) self.paid=(self.paid or 0)+marks end
  c.Admin=function() return 100 end; c.IsRaidGrouped=no; c.IsGrouped=yes; c.GetCleanName=function() return "P"..id end
  c.MovePCInstance=noop; c.SummonItem=function(self,item) self.items=(self.items or 0)+1 end
  clients[id]=c
end
C.enabled=true; C.bridge_installed=true; C.maps_verified=true; C.instance_zones={"highkeep"}
assert(E.ready(clients[1]) and #E.party(clients[1],clients[1])==6)
local hub=require("heist_hub")
assert(hub.on_say(clients[1],clients[1],"heist start"))
assert(db["vf_heist_active_1"]=="23" and db["nozone_23"]=="1")
zone,instance=6,23
Run.enter({self=clients[1]})
local controller=bytype[C.ids.controller]
local function tick() Run.timer({self=controller,timer="watch"}) end
tick()
assert(#E.load().crew==6)
local start=os.clock()
for i=1,2000 do tick() end
print(string.format("Mock six-player watch, 2000 ticks with JSON checkpoints: %.3f ms/tick",(os.clock()-start)*0.5))
local function interact(kind,id)
  selected=bytype[C.ids[kind]]
  for j,a in ipairs(E.pos(selected)) do pos[j]=a end
  Run.use({self=selected,other=clients[id],message="Hail, Heist "..kind})
end
C.max_move_per_tick=1000
for j,a in ipairs(E.pos(bytype[C.ids.vault])) do pos[j]=a end
tick()
for i=1,3 do interact("vault",i) end
-- Stand still for the full channel.
now=111; tick(); interact("vault",1); tick()
assert(E.load().loot)
interact("exit",1); tick(); tick()
for i=1,6 do assert(clients[i].paid==1000) end
assert(E.load().closed)
assert(not db["vf_heist_active_1"] and not db["nozone_23"],"tally clears the run keys")
print("PASS shared entry, NPC spawn, controller, loot, night shift, exit and single payment per player")

local R=require("heist_rewards")
local run=fresh()
run.instance=88; run.home={999,0,0,0,0}
run.loot=true; run.done="exit"
clients[6].IsLD=yes
R.finish(run,controller,100)
assert(clients[6].paid==1000 and clients[5].paid==2000)
clients[6].IsLD=no
local previous=pos[1]
run=fresh()
run.instance=92
C.max_move_per_tick=20
W.players(run,101)
pos[1]=previous+21
W.players(run,102)
assert(run.loud and H.result(run,102)==0)
local moved=0
for _,c in pairs(clients) do c.MovePCInstance=function() moved=moved+1 end end
pos[1]=9000
run=fresh()
W.players(run,103)
assert(moved==0)
W.players(run,104)
assert(moved==6)
-- the client still reports its old spot right after the server move: no speed violation (grace checks)
W.players(run,104.5)
assert(not run.loud,"server bounds move must not count as a warp")
for _,c in pairs(clients) do c.IsDead=yes end
W.players(run,105)
assert(run.done=="wipe")
print("PASS absent crew forfeits, speed cap, two-check bounds correction and group wipe")
-- VF 2026-12-22 additions: GM gate, bridge detection, chest pool, interrupted runs, hub routing.
do
  local gm,player={},{}
  for k,fn in pairs(clients[1]) do gm[k]=fn; player[k]=fn end
  player.Admin=function() return 0 end
  C.gm_only=true
  assert(E.open_to(gm) and not E.open_to(player),"gm_only hides Heist from players")
  assert(hub.menu_link(gm)=="[Heist]" and hub.menu_link(player)==nil)
  C.gm_only=false; C.maps_verified=false
  assert(not E.open_to(player),"unverified maps stay GM-only")
  C.maps_verified=true
  assert(E.open_to(player))
  C.enabled=false
  assert(not E.open_to(gm),"enabled=false closes it for everyone")
  C.enabled=true; C.gm_only=true
  -- bridge "auto": a client without the C++ method is not ready
  C.bridge_installed="auto"
  local old=setmetatable({},{__index=function(_,k)
    if k=="IsHeistHidden" then error("no such method") end return gm[k] end})
  assert(E.bridge(gm) and not E.bridge(old),"bridge auto-detects Client:IsHeistHidden")
  assert(not E.ready(old))
  -- hub ignores other words, takes every "heist" line
  assert(hub.on_say(gm,gm,"Hail, Herald")==false and hub.on_say(gm,gm,"  HEIST  ")==true)
end
print("PASS GM-only gate, map gate, bridge auto-detect and Herald routing")

do
  local R=require("heist_rewards")
  local pool=R.pool()
  assert(pool and #pool>=1,"Hold the Line chest pool loads")
  local full=require("laststand_config").chest.pool
  assert(#pool==#full-3,"three tokens left out")
  for _,e in ipairs(pool) do assert(e.item~=810015 and e.item~=810016 and e.item~=810017,"no rare tokens in Heist's roll") end
  local seen={}
  for _=1,2000 do local item=R.roll(pool); assert(item); seen[item]=(seen[item] or 0)+1 end
  local most,least
  for _,e in ipairs(pool) do
    if not most or e.weight>most.weight then most=e end
    if not least or e.weight<least.weight then least=e end
  end
  assert(seen[most.item]>seen[least.item],"weights are honoured")
  assert(R.roll({})==nil and R.roll({{item=5,weight=0}})==nil)
  C.chest_pool="none"; assert(R.pool()==nil); C.chest_pool="laststand"
end
print("PASS vault chest rolls Hold the Line's weekly pool by weight")
do
  -- HtL weekly chest hook: one mark_finish per paid crew member, none for an unpaid (wipe) run
  local calls={}
  package.preload["vf_weekly_events"]=function() return {mark_finish=function(c,k) calls[#calls+1]=k end} end
  package.loaded["heist_rewards"]=nil
  local R2=require("heist_rewards")
  local r=H.new("highkeep",{1,2,3},now); r.instance=77; r.home={999,0,0,0,0}; r.loot=true; r.done="exit"
  R2.finish(r,nil,now)
  assert(#calls==3 and calls[1]=="heist","finish marks each paid member once")
  local w=H.new("highkeep",{1,2,3},now); w.instance=78; w.home={999,0,0,0,0}; w.done="wipe"
  R2.finish(w,nil,now)
  assert(#calls==3,"a wipe is not a finish")
  package.preload["vf_weekly_events"]=nil; package.loaded["vf_weekly_events"]=nil; package.loaded["heist_rewards"]=nil
end
print("PASS HtL weekly-chest finish hook (paid runs only)")

do
  -- a run whose controller vanished (zone restart) ends with no pay and frees the crew
  instance,zone=31,6
  local v=H.new("highkeep",{1,2},now); v.instance=31; v.home={999,0,0,0,0}; v.started=true
  E.save(v); db["vf_heist_active_1"]="31"; db["vf_heist_active_2"]="31"; db["nozone_31"]="1"
  for k in pairs(bytype) do bytype[k]=nil end
  local moved_home=false
  clients[1].MovePC=function() moved_home=true end
  Run.enter({self=clients[1]})
  local saved=E.load()
  assert(saved.done=="interrupted" and saved.closed and moved_home)
  assert(not db["vf_heist_active_1"] and not db["vf_heist_active_2"] and not db["nozone_31"])
  -- a GM who is not on the crew may watch
  local watcher={}
  for k,fn in pairs(clients[1]) do watcher[k]=fn end
  watcher.CharacterID=function() return 999 end
  local kicked=false; watcher.MovePC=function() kicked=true end
  db["vf_heist_run_31"]=nil
  local w=H.new("highkeep",{1},now); w.instance=31; w.home={999,0,0,0,0}; E.save(w)
  package.loaded["heist_run"]=nil; Run=require("heist_run")
  Run.enter({self=watcher}); assert(not kicked,"GM observer stays")
  watcher.Admin=function() return 0 end
  package.loaded["heist_run"]=nil; Run=require("heist_run")
  Run.enter({self=watcher}); assert(kicked,"non-crew player is sent home")
end
print("PASS interrupted run frees crew keys; GM observers stay, strangers are sent home")

-- SQL generator with the real ids
for k,val in pairs(REAL) do C[k]=val end
for i,n in ipairs(C.npcs) do C.ids[n:lower()]=C.first_npc+i-1 end
C.instance_zones={"highkeep","mistmoore"}
local function generate(mode)
  local buf={}
  local w=io.write
  io.write=function(s) buf[#buf+1]=s end
  arg[1]=mode
  local ok,err=pcall(dofile,"content.lua")
  io.write=w
  assert(ok,err)
  local lines={}
  for line in table.concat(buf):gmatch("[^\n]*") do lines[#lines+1]=line end
  return lines
end
local function rows(lines)
  local r={}
  for _,line in ipairs(lines) do
    local ins=line:match("^INSERT INTO ([%w_]+)")
    if ins then r[ins]=(r[ins] or 0)+1 end
    local del=line:match("^DELETE FROM ([%w_]+)")
    if del then r["del_"..del]=(r["del_"..del] or 0)+1 end
    if line=="COMMIT;" then r.commit=true end
    if line=="ROLLBACK;" then r.rollback=true end
  end
  return r
end
local inst=rows(generate("install"))
assert(inst.npc_types==12 and inst.grid==26 and inst.grid_entries==69 and inst.titles==1 and inst.zone==2
  and inst.doors==2 and inst.zone_points==2 and inst.commit and not inst.rollback,"install SQL counts")
assert(inst.del_npc_types==1 and inst.del_zone==2 and inst.del_grid==2 and inst.del_titles==1,"install deletes its own rows first")
local reh=rows(generate("rehearse"))
assert(reh.rollback and not reh.commit and reh.npc_types==12,"rehearse ends in ROLLBACK")
local rev=generate("revert")
local rr=rows(rev)
assert(rr.commit and not rr.npc_types and rr.del_npc_types==1 and rr.del_zone==2 and rr.del_doors==2 and rr.del_zone_points==2
  and rr.del_grid==2 and rr.del_grid_entries==2 and rr.del_titles==1 and rr.del_zone_state_spawns==1,"revert mirrors install")
local text=table.concat(generate("install"),"\n")
assert(text:find("BETWEEN 1210600 AND 1210699",1,true) and text:find("title_set) VALUES ('Ghost of the Vault', 300600)",1,true))
for _,v in ipairs({"version = 78","version = 79"}) do assert(text:find(v,1,true),v) end
print("PASS install / rehearse / revert SQL: counts, COMMIT vs ROLLBACK, revert mirrors install, real ids")

for _,name in ipairs(C.npcs) do
  if name~="Cover" and name~="Reserve" then dofile("quests/global/Heist_"..name..".lua") end
end
dofile("quests/highkeep/v78/player.lua")
dofile("quests/mistmoore/v79/player.lua")
print("PASS quest handlers load")
