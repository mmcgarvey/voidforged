local X=dofile("../contracts/tests/sim.lua")
-- HtL weekly chest hook: record mark_finish calls (the real helper lives in weekly_events/)
local WK={}
package.preload.vf_weekly_events=function() return {mark_finish=function(c,key) WK[#WK+1]=key end} end
local C=require("salvage_config")
local S=require("salvage")
local M=require("salvage_maps")
X.config(C)
assert(S.payout(500,0,3,false)==893 and S.payout(500,3,4,true)==1914)   -- VF 12-22: x55 reward rule
for z,map in pairs(M) do
    local v=S.new(z,math.random)
    for j=1,5 do for _,p in ipairs(map[j+1]) do assert(S.district(v,p)==j) end end
    assert(not S.window(v,479) and S.window(v,480)==1 and not S.window(v,570))
    local i,d=S.window(v,1680)
    assert(i==4 and d==v.order[5])
end
local c=X.client(1)
c:SummonItem(2000,3)
local function host(text) assert(S.host{self=c,other=c,message=text}) end
host("salvage stake 3")
host("salvage start")
assert(c:CountItem(2000)==0)
S.enter{self=c}
local controller=X.actor(100)
local function loot(kind)
    local n=X.actor(kind)
    assert(n.valid)
    c:GMMove(n[1],n[2],n[3])
    S.loot{self=n,other=c}
    S.loot{self=n,other=c}
end
loot(101)
assert(X.run().players["1"].carry==5)
assert(S.death{self=c}==1 and X.run().players["1"].carry==0)
loot(102)
local v=X.run()
local map=M[v.zone]
c:GMMove(unpack(map[v.order[1]+1][1]))
X.now=v.started+420
S.tick(controller)
assert(X.run().players["1"].carry==0)
loot(102)
local carry=X.run().players["1"].carry
X.now=v.started+480
c:GMMove(unpack(map[v.order[2]+1][1]))
S.tick(controller)
assert(c.marks==S.payout(carry,3,1,true) and tonumber(c.sr_ledger)==carry)
assert(carry>0 and #WK==1 and WK[1]=="salvage","weekly finishes: "..#WK)
S.tick(controller)
assert(X.run().done)
host("salvage start")
S.enter{self=c}
local base=X.now
controller=X.actor(100)
for _,age in ipairs({360,420,720,780,1080,1140,1440,1500}) do
    X.now=base+age
    S.tick(controller)
end
assert(X.actor(108).valid)
X.now=base+1800
S.tick(controller)
assert(X.run().done and tonumber(c.sr_ledger)==carry)
assert(#WK==1)   -- a timed-out run is no weekly finish
-- VF 2026-12-22 additions ----------------------------------------------------------------------------------
-- GM-only: no hub link and no run for a player under gm_min_status; "salvage return" still answers
local p=X.client(9)
p.Admin=function() return 0 end
local said={}
p.Message=function(_,_,text) table.insert(said,text) end
assert(S.menu_link(p)==nil and S.menu_link(c)=="[Salvage Run]")
assert(S.host{self=c,other=p,message="salvage start"} and said[#said]:find("not open yet"))
assert(S.host{self=c,other=p,message="salvage return"} and said[#said]=="No active contract.")
assert(not S.host{self=c,other=p,message="hunt"})
-- Tethers: bought for tether_cost_marks Chronal Marks, refused without them; an oversized stake is explained
local g=X.client(12)
local gsaid
g.Message=function(_,_,text) gsaid=text end
g.marks=C.tether_cost_marks+1
assert(S.host{self=g,other=g,message="salvage tether"} and g:CountItem(2000)==1 and g.marks==1)
assert(S.host{self=g,other=g,message="salvage tether"} and g:CountItem(2000)==1 and gsaid:find("You need"))
assert(S.host{self=g,other=g,message="salvage stake 2"} and gsaid:find("no more than you carry"))
assert(S.host{self=g,other=g,message="salvage stake 1"} and g.sr_stake=="1")
-- the generated SQL: columns, reserved id blocks, commit and revert
package.loaded.salvage_config=nil
local R=require("salvage_config")
assert(dofile("../contracts/tests/sql_check.lua"){npc={R.first_npc,10},item={R.first_item,3},spell={R.first_spell,2},
    title={R.first_title,4},version=65,zones={"qeynos","freportw"}})
assert(R.first_npc==1210900 and R.first_item==985100 and R.first_spell==44990 and R.first_title==300710)
print("PASS: both cities, district membership, windows, stakes, one-use caches, death, sweep, extraction, Archivist and timeout")
print("PASS: GM-only gate, Tether purchase and stake checks, SQL columns + reserved ids + commit/revert")
