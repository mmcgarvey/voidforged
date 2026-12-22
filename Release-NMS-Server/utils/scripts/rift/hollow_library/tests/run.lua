package.path="quests/lua_modules/?.lua;"..(arg[1] or "C:/EQEMU/build/bin/RelWithDebInfo/quests/lua_modules").."/?.lua;"..package.path
local json=require("json")
local db={}
eq={get_data=function(k) return db[k] or "" end,set_data=function(k,v) db[k]=v end,delete_data=function(k) db[k]=nil end}
package.loaded.laststand_config={reward={currency_id=4}}
local function noop() end
local function yes() return true end
local function no() return false end
local function zero() return 0 end
local c={valid=true,GetBucket=function(_,k) return db[k] or "" end,SetBucket=function(_,k,v) db[k]=v end,
    AddAlternateCurrencyValue=function(self,id,n) assert(id==4) self.paid=(self.paid or 0)+n end,
    Message=noop,GetCleanName=function() return "Tester" end,CharacterID=function() return 42 end,IsLD=no,IsRaidGrouped=no,IsGrouped=no,IsDead=no,GetGM=no,
    Admin=zero,GetX=zero,GetZ=zero,GetY=zero,GetHeading=zero,GetLevel=function() return 65 end}

local C=require("hollow_library_config")
assert(C.zone_id==940 and C.first_npc==1211000 and C.first_item==984000 and C.first_title_set==301000)
local R=require("hollow_library.rules")
local H=require("hollow_library.event")
local t=os.time{year=2027,month=1,day=5,hour=10}
assert(R.week(t-1)==-1 and R.week(t)==0 and R.week(t+7*86400)==1)
c.EnableTitleSet=function(self,id) db["title"..id]=true end
c.NotifyNewTitlesAvailable=noop
C.first_title_set=100
for j,id in ipairs(C.rotation) do
    local s=R.load(id)
    local v=R.new(s,0)
    local slots={}
    for i,p in ipairs(s.pages) do
        assert(not slots[v.pages[i].slot])
        slots[v.pages[i].slot]=true
        assert(R.trade(v,i,p.answer)=="restored")
        assert(not R.trade(v,i,p.answer))
    end
    assert(v.done and v.perfect and v.points==80)
    v.practice=j>1
    R.credit(v,c,4)
    R.credit(v,c,4)
end
local pay=800
assert(R.pay{restored=8,perfect=true}==800 and R.pay{restored=6,perfect=false}==450 and R.pay{restored=0}==0)
assert(c.paid==pay and db.hl_perfect_sets=="8" and db.hl_perfect_count=="16")
assert(db.title100 and db.title101 and db.title104 and not db.title102)
local s=R.load("001")
local v=R.new(s,1)
assert(R.hint(v,3,0) and not R.hint(v,3,29) and R.hint(v,3,30) and R.hint(v,3,60)=="Brother Tamsin Weller")
assert(not R.hint(v,3,90) and v.points==-7)
for i=1,3 do R.trade(v,3,1) end
assert(v.pages[3].done=="crumbled" and v.lost==1)
for i,p in ipairs(s.pages) do R.trade(v,i,p.answer) end
assert(v.done and not v.perfect and v.points==54)
v.preview=true
R.credit(v,c,4)
assert(c.paid==pay)
-- Exercise the real host, JSON ticket, desks, trade and exit callbacks.
C.enabled,C.zone_id,C.first_item,C.first_npc=true,900,2000,3000
for i=1,12 do C.page_item_ids[i]=1999+i end
eq.get_zone_id_by_name=function() return 900 end
eq.get_zone_id=function() return 10 end
eq.create_instance=function() return 87 end
eq.assign_to_instance_by_char_id=noop
eq.check_instance_by_char_id=yes
eq.get_zone_instance_id=eq.create_instance
eq.get_entity_list=function() return {GetClientByCharID=function() return c end,GetNPCByNPCTypeID=function() return {valid=false} end} end
eq.spawn2=noop
c.MovePCInstance=function(_,zone,id) assert(zone==900 and id==87) end
c.RemoveItem=noop
c.SummonItem=function(_,id) c.item=id end
db.hl_set_override="001"
db["hl_week_"..R.week(os.time())]=nil
-- VF port: GM-only switch, Hailstone gate, and the Herald of Leisure hub routing
local said={}
c.Message=function(_,_,s) said[#said+1]=s end
eq.say_link=function(s) return s end
c.MovePCInstance=function() error("must not enter") end
assert(C.gm_only and C.hailstone_only and C.host_npc_id==1210303)
H.host{other=c,self=c,message="enter"}
assert(said[#said]:find("catalogued"))
C.gm_only=false
H.host{other=c,self=c,message="enter"}
assert(said[#said]:find("Hailstone client"))
db.nms_hailstone="1"
local hub=require("library_hub")
assert(hub.menu_line(c) and not hub.on_say(c,c,"hail") and not hub.on_say(c,c,"angling"))
assert(hub.on_say(c,c,"hollow library") and said[#said]:find("library enter"))
C.gm_only=true
assert(not hub.menu_line(c) and hub.on_say(c,c,"library enter") and said[#said]:find("catalogued"))
c.Admin=function() return 100 end
assert(hub.menu_line(c))
db.nms_hailstone=nil -- GMs pass the Hailstone check
c.Message=noop
c.MovePCInstance=function(_,zone,id) assert(zone==900 and id==87) end
assert(hub.on_say(c,c,"library enter"))
H.enter(c)
package.loaded.items={check_turn_in=yes,return_items=noop}
for i,page in ipairs(s.pages) do
    local run=json.decode(db.hl_run_87)
    local n=3008+run.pages[i].slot
    local npc={GetNPCTypeID=function() return n end}
    H.say{other=c,self=npc,message="hail"}
    assert(c.item==1999+i and H.click(c,c.item)==1)
    n=3002+page.answer
    H.trade{other=c,self=npc,trade={item1={valid=true,GetID=function() return c.item end}}}
end
assert(json.decode(db.hl_run_87).perfect and c.paid==2*pay)
print("PASS: 8 sets, 64 pages, rotation, hints, crumble, titles, practice, host-to-finish hand-ins")
