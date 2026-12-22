-- VF 2026-12-22: Herald_of_Events (herald/1210100.lua) routing for Paradox Hunt + Salvage Run.
-- Run from rift/contracts: luajit tests/herald_test.lua [server lua_modules dir]
-- Exodus and Duel are left out (their require fails, as on a box without them); Seb is a stub.
local X=dofile("tests/sim.lua")
package.path="../paradox_hunt/quests/lua_modules/?.lua;../salvage_run/quests/lua_modules/?.lua;"..package.path
require("string_ext")
eq.get_data=function(k) return X.db[k] or "" end

local function fresh(with)
    for _,m in ipairs({"paradoxhunt","paradoxhunt_config","paradoxhunt_maps","hunt_guide","salvage","salvage_config","salvage_maps"}) do
        package.loaded[m]=nil
        package.preload[m]=nil
    end
    for _,m in ipairs({"exodus_hub","duel_hub"}) do package.preload[m]=function() error("not installed") end end
    if not with.paradox then package.preload.paradoxhunt=function() error("not installed") end end
    if not with.salvage then package.preload.salvage=function() error("not installed") end end
    package.loaded.seb_core={cfg={party_range=100,min_status=80,gm_status=80,zone={},start={0,0,0,0},camps_to_win=3,
        time_limit=1800,waves_per_camp=3,leave_seconds=30,close_seconds=10},
        key_active=function(id) return "seb_active_"..id end,key_run=function(i) return "seb_run_"..i end,
        key_best=function(n) return "seb_best_"..n end,runs=function() return {} end}
    event_say,event_trade,event_spawn,event_timer,event_enter=nil,nil,nil,nil,nil
    dofile("herald/1210100.lua")
end

local npc_said,c_said={},{}
local npc=X.client(500)
npc.Say=function(_,text) table.insert(npc_said,text) end
local gm=X.client(1)
gm.Message=function(_,_,text) table.insert(c_said,text) end
local player=X.client(2)
player.Admin=function() return 0 end
player.Message=function(_,_,text) table.insert(c_said,text) end
local function say(c,msg)
    npc_said,c_said={},{}
    event_say{self=npc,other=c,message=msg}
    return table.concat(npc_said," | "),table.concat(c_said," | ")
end

-- both events installed
fresh{paradox=true,salvage=true}
local hail=say(gm,"Hail, Herald")
assert(hail:find("[Paradox Hunt]",1,true) and hail:find("[Salvage Run]",1,true) and hail:find("Siege of Sebilis",1,true),hail)
hail=say(player,"Hail")
assert(not hail:find("Paradox",1,true) and not hail:find("Salvage",1,true),hail)
local n,c=say(gm,"hunt return")
assert(n=="" and c=="No active contract.","hunt return must not reach Seb's return: "..n)
n,c=say(gm,"salvage return")
assert(n=="" and c=="No active contract.","salvage return must not reach Seb's return: "..n)
n=say(gm,"return")
assert(n:find("no siege going",1,true),"Seb keeps its own words: "..n)
n,c=say(player,"hunt velkaroth")
assert(n=="" and c:find("not open yet",1,true))

-- hand-ins: a hunt part is deposited, anything else goes back
local returned=0
npc.ReturnHandinItems=function() returned=returned+1 end
npc.CheckHandin=function() return true end
local function item(id) return {valid=true,GetID=function() return id end} end
local none={valid=false,GetID=function() return 0 end}   -- an empty slot: a null ItemInst (GetID 0)
event_trade{self=npc,other=gm,trade={self=npc,other=gm,item1=item(985000),item2=item(985000),item3=none,item4=none}}
assert(gm.ph_part985000=="2" and returned==1)
event_trade{self=npc,other=gm,trade={self=npc,other=gm,item1=item(1001),item2=none,item3=none,item4=none}}
assert(returned==2 and gm.ph_part1001==nil)

-- each event on its own, and neither (Seb alone)
fresh{paradox=true}
hail=say(gm,"hail")
assert(hail:find("[Paradox Hunt]",1,true) and not hail:find("Salvage",1,true),hail)
n,c=say(gm,"salvage return")
assert(not c:find("contract",1,true),"salvage absent: the line is not ours")
fresh{salvage=true}
hail=say(gm,"hail")
assert(hail:find("[Salvage Run]",1,true) and not hail:find("Paradox",1,true),hail)
returned=0
event_trade{self=npc,other=gm,trade={self=npc,other=gm,item1=item(985000),item2=none,item3=none,item4=none}}
assert(returned==1,"without Paradox every hand-in goes back")
fresh{}
hail=say(gm,"hail")
assert(hail:find("Siege of Sebilis",1,true) and not hail:find("Paradox",1,true) and not hail:find("Salvage",1,true),hail)
print("PASS: herald links (GM only), hunt/salvage routing ahead of Seb, part hand-ins, each event alone and neither")
