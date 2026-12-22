-- In-memory contract simulation, including real server JSON bucket serialization.
-- Run from an event folder (rift/paradox_hunt or rift/salvage_run): luajit tests/run.lua [server lua_modules dir]
-- VF 12-22: paths for the repo layout; the default lua_modules is the repo's Release-NMS-Quests copy (json.lua, items.lua).
package.path="quests/lua_modules/?.lua;../contracts/quests/lua_modules/?.lua;"..(arg[1] or "../../../../../Release-NMS-Quests/lua_modules").."/?.lua;"..package.path
package.loaded.laststand_config={reward={currency_id=4}}
local X={now=1000,db={},actors={},clients={},serial=500}
os.time=function() return X.now end
local function zero() return 0 end
local function noop() end
local function invalid() return {valid=false} end
local function yes() return true end
local function no() return false end
local function gm() return 255 end
local mt={valid=true,IsDead=no,IsLD=no,IsRaidGrouped=no,IsGrouped=no,Admin=gm,GetCleanName=function() return "Tester" end,CheckLoS=yes,IsEngaged=no,
    GetHeading=zero,Message=noop,MovePC=noop,MovePCInstance=noop,ModifyNPCStat=noop,TempName=noop,
    WipeHateList=noop,AddToHateList=noop,SetTargetable=noop,SetInvul=noop,NavigateTo=noop,
    BuffFadeDetrimental=noop,NotifyNewTitlesAvailable=noop,GetLevel=function() return 65 end}
function mt:GetID() return self.id end
function mt:CharacterID() return self.id end
function mt:GetNPCTypeID() return self.kind end
function mt:GetTarget() return self.target or invalid() end
function mt:GetX() return self[1] end
function mt:GetY() return self[2] end
function mt:GetZ() return self[3] end
function mt:GMMove(x,y,z) self[1],self[2],self[3]=x,y,z end
function mt:GetMaxHP() return 10000 end
function mt:GetHP() return self.hp end
function mt:GetHPRatio() return self.hp/100 end
function mt:SetHP(hp) self.hp=hp end
function mt:CastToNPC() return self end
function mt:Depop() self.valid=false end
function mt:GetBucket(k) return self[k] or "" end
function mt:SetBucket(k,v) self[k]=v end
function mt:AddAlternateCurrencyValue(id,n) assert(id==4) self.marks=(self.marks or 0)+n end
function mt:EnableTitleSet(id) self[id]=true end
function mt:FindBuff(id) return self.buff==id end
function mt:BuffFadeBySpellID() self.buff=nil end
function mt:ApplySpellBuff(id) self.buff=id end
function mt:SummonItem(id,n) self.bag[id]=(self.bag[id] or 0)+n end
function mt:CountItem(id) return self.bag[id] or 0 end
function mt:RemoveItem(id,n) self:SummonItem(id,-n) end
local function mob(id,x,y,z,kind) return setmetatable({x,y,z,id=id,hp=10000,bag={},kind=kind},{__index=mt}) end
function X.client(id)
    local c=mob(id,0,0,0)
    X.clients[id]=c
    return c
end
function X.actor(kind)
    for _,m in pairs(X.actors) do if m.valid and m.kind==kind then return m end end
    return invalid()
end
function mt:RemoveAlternateCurrencyValue(id,n)
    assert(id==4)
    if (self.marks or 0)<n then return false end
    self.marks=self.marks-n
    return true
end
local el={GetNPCByID=function(_,id) return X.actors[id] or invalid() end,
    GetClientByCharID=function(_,id) return X.clients[id] or invalid() end,RemoveFromHateLists=noop,
    GetNPCByNPCTypeID=function(_,kind) return X.actor(kind) end}
eq={get_data=function(k) return X.db[k] or "" end,set_data=function(k,v) X.db[k]=v end,
    delete_data=function(k) X.db[k]=nil end,get_entity_list=function() return el end,
    get_zone_instance_id=function() return X.instance end,get_zone_short_name=function() return X.zone end,
    say_link=function(text,silent,label) return label or text end,
    get_zone_id_by_name=function() return 99 end,get_zone_id=function() return 12 end,
    create_instance=function(z) X.zone=z X.instance=(X.instance or 0)+1 return X.instance end,
    assign_to_instance_by_char_id=noop,check_instance_by_char_id=yes,
    spawn2=function(kind,_,__,x,y,z)
        X.serial=X.serial+1
        local m=mob(X.serial,x,y,z,kind)
        X.actors[m.id]=m
        return m
    end}
function X.config(C)
    C.enabled,C.verified=true,true
    C.first_npc,C.first_item,C.first_spell,C.first_title=100,2000,3000,4000
end
function X.run() return require("vf_contract").read("run_"..X.instance) end
return X
