local X=dofile("../contracts/tests/sim.lua")
-- HtL weekly chest hook: record mark_finish calls (the real helper lives in weekly_events/)
local WK={}
package.preload.vf_weekly_events=function() return {mark_finish=function(c,key) WK[#WK+1]=key end} end
local C=require("paradoxhunt_config")
local G=require("hunt_guide")
local H=require("paradoxhunt")
X.config(C)
assert(G.rank(14)==4 and G.rank(15)==5 and G.needed(4,1)==4)
assert(not G.cost({0,0,0,0},C.recipes.legs,1,false,true))
local left,gems=G.cost({1,0,1,1},C.recipes.legs,1,false,true)
assert(left[1]==0 and gems==0)
local c=X.client(1)
local members={c,X.client(2),X.client(3)}
c.IsGrouped=function() return true end
c.GetGroup=function() return {valid=true,IsLeader=function() return true end,GroupCount=function() return 3 end,
    GetMember=function(_,i)
        local m=members[i+1]
        if not m then return {valid=false} end
        m.IsClient=function() return true end
        m.CastToClient=function(self) return self end
        return m
    end} end
local function enter(name)
    for _,m in ipairs(members) do m:GMMove(0,0,0) end
    assert(H.host{self=c,other=c,message="hunt "..name})
    for _,m in ipairs(members) do H.enter{self=m} end
end
local function track()
    for i=1,X.run().need do
        local n=X.actor(101)
        assert(n.valid)
        c:GMMove(n[1],n[2],n[3])
        H.trace{self=n,other=c}
    end
end
local function flee(m)
    local damage=H.damage{self=m,damage=90000}
    assert(damage>0 and damage<m.hp)
    H.tick(X.actor(100))
end
enter("velkaroth")
track()
flee(X.actor(102))
assert(X.run().phase==2)
track()
flee(X.actor(102))
assert(X.run().phase==3)
track()
for i=108,110 do local part=X.actor(i) H.kill{self=part} part:Depop() end
H.kill{self=X.actor(102)}
assert(c.marks>=8 and members[2]:CountItem(2002)==2 and X.run().done=="slain")
assert(#WK==#members and WK[1]=="paradox","weekly finishes: "..#WK)
X.actor(100):Depop()
enter("ssyrix")
track()
H.kill{self=X.actor(110)}
flee(X.actor(103))
assert(X.run().need==1)
track()
local m=X.actor(103)
assert(not H.fleePoint(X.run()))
m.hp=1000
c.target=m
c:GMMove(m[1],m[2],m[3])
c:SummonItem(2025,1)
assert(H.snare{self=c,item_id=2025}==1 and X.run().done=="home" and c.ph_research2=="2")
X.actor(100):Depop()
enter("frostmaw")
local before=c.marks
for j=1,3 do
    for _,p in ipairs(members) do assert(H.death{self=p}==1) end
    H.tick(X.actor(100))
end
assert(X.run().done=="escaped" and before==c.marks)
-- VF 2026-12-22 additions ----------------------------------------------------------------------------------
X.actor(100):Depop()
-- GM-only: no hub link and no contract for a player under gm_min_status; "hunt return" still answers
local p=X.client(9)
p.Admin=function() return 0 end
local said={}
p.Message=function(_,_,text) table.insert(said,text) end
assert(H.menu_link(p)==nil and H.menu_link(c)=="[Paradox Hunt]")
assert(H.host{self=c,other=p,message="hunt velkaroth"} and said[#said]:find("not open yet"))
assert(H.host{self=c,other=p,message="  Hunt Return "} and said[#said]=="No active contract.")
assert(not H.host{self=c,other=p,message="hail"})
-- a group with a bot (or mercenary) is refused with a clear message
local b=X.client(11)
local bsaid
b.Message=function(_,_,text) bsaid=text end
b.IsGrouped=function() return true end
b.GetGroup=function() return {valid=true,IsLeader=function() return true end,GroupCount=function() return 3 end,
    GetMember=function(_,i)
        if i==0 then b.IsClient=function() return true end b.CastToClient=function(self) return self end return b end
        if i==1 then return {valid=true,IsClient=function() return false end} end
        return {valid=false}
    end} end
H.host{self=b,other=b,message="hunt velkaroth"}
assert(bsaid and bsaid:find("players only"),bsaid)
-- Nocgraveth's pack: the Scavenger count stops at max_adds
for _,m in ipairs(members) do m.Damage=function() end end
enter("nocgraveth")
track()
local beast=X.actor(106)
assert(beast.valid)
beast.IsEngaged=function() return true end
beast.target=c
for _=1,30 do X.now=X.now+C.ability_interval H.tick(X.actor(100)) end
local adds=0
for _,m in pairs(X.actors) do if m.valid and m.kind==111 then adds=adds+1 end end
assert(adds>3 and adds<=C.max_adds,"scavengers alive: "..adds)
-- a GM test hunt starts solo (no rewards); a real hunt still needs min_group
X.actor(100):Depop()
local solo=X.client(13)
local ssaid
solo.Message=function(_,_,text) ssaid=text end
H.host{self=solo,other=solo,message="hunt velkaroth"}
assert(ssaid:find("Requires 3",1,true),ssaid)
assert(H.host{self=solo,other=solo,message="hunt test velkaroth"} and X.run().test and X.run().players["13"])
-- weekly finish: only paid finishes (slain/home, points>0) mark; the three wipes ("escaped") add none.
-- finish() writes hunt_pay / claims only when not v.test, so test hunts never mark either.
for _,k in ipairs(WK) do assert(k=="paradox") end
assert(#WK==2*#members,"weekly finishes: "..#WK)   -- slain + home, 3 members each
-- the generated SQL: columns, reserved id blocks, commit and revert
package.loaded.paradoxhunt_config=nil
local R=require("paradoxhunt_config")
assert(dofile("../contracts/tests/sql_check.lua"){npc={R.first_npc,12},item={R.first_item,56},spell={R.first_spell,10},
    title={R.first_title,9},version=64,zones={"dreadlands","swampofnohope","burningwood","eastwastes","firiona","overthere"}})
assert(R.first_npc==1210800 and R.first_item==985000 and R.first_spell==44980 and R.first_title==300700)
print("PASS: research, gem substitution, group entry, tracking, both flees, breaks, payout, capture and three wipes")
print("PASS: GM-only gate, solo GM test, bot refusal, Scavenger cap, SQL columns + reserved ids + commit/revert")


