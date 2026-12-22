local C=require("hollow_library_config")
local R=require("hollow_library.rules")
local json=require("json")
local H={}
local function tell(c,s) c:Message(15,"[Hollow Library] "..s) end
local function link(s) return eq.say_link(s,true,s) end
-- Host lines go through the Herald of Leisure, who only routes lines starting "library" (library_hub.lua)
local function hlink(s) return eq.say_link("library "..s,true,s) end
-- Same rule as hailstone_gate.lua: the add-on hello sets nms_hailstone=1 after a zone-in; GMs (80+) pass
local function hailstone(c) return not C.hailstone_only or c:Admin()>=80 or c:GetBucket("nms_hailstone")=="1" end
local function key(c) return tostring(c:CharacterID()) end
local function ticket(c) return "hl_visit_"..key(c) end
local function save(v)
    eq.set_data(C.bucket.run_prefix..v.id,json.encode(v),tostring(math.max(1,v.expires-os.time())))
end
local function current(c,id)
    id=id or eq.get_zone_instance_id()
    if not C.enabled or not id or id<=0 then return end
    local s=eq.get_data(C.bucket.run_prefix..id)
    if not s or s=="" then return end
    local v=json.decode(s)
    if v.expires>os.time() and v.people[key(c)] and v.people[key(c)]==eq.get_data(ticket(c)) then return v end
end
local function visit(v,f)
    for k in pairs(v.people) do
        local c=eq.get_entity_list():GetClientByCharID(tonumber(k))
        if c.valid and not c:IsLD() and v.people[k]==eq.get_data(ticket(c)) then f(c) end
    end
end
local function warp(c,id) c:MovePCInstance(C.zone_id,id,-83,0,2,128) end
function H.host(e)
    local c,text=e.other,e.message:lower()
    if not C.enabled or C.first_npc<=0 or C.first_item<=0 or C.zone_id<=0 or C.first_title_set<=0
        or eq.get_zone_id_by_name(C.zone_short_name)~=C.zone_id then return tell(c,"The stacks are closed.") end
    local now=os.time()
    local w=R.week(now)
    local s=R.load(eq.get_data(C.override_bucket)) or R.load(C.rotation[1+w%#C.rotation])
    local gm=c:Admin()>=C.gm_status_min
    if C.gm_only and not gm then return tell(c,"The stacks are being catalogued. Come back soon.") end
    local force=text:match("^force set (%w+)$")
    if gm and force then
        if force=="clear" then eq.delete_data(C.override_bucket)
        elseif R.load(force) then eq.set_data(C.override_bucket,force)
        else return tell(c,"Use library force set 001 through 008 or library force set clear.") end
        return tell(c,"Rotation override updated.")
    end
    if gm and text=="reset me" then
        c:DeleteBucket(C.bucket.week..w)
        return tell(c,"Current payment flag cleared.")
    end
    local preview=gm and text=="preview"
    local practice=text=="practice" and C.allow_practice
    if text~="enter" and not practice and not preview then
        local paid=tonumber(c:GetBucket(C.bucket.week..w)) or 0
        tell(c,s.title.." | Paid "..paid.." | Perfect sets "..(tonumber(c:GetBucket(C.bucket.perfect_sets)) or 0)..
            " | Best "..(tonumber(c:GetBucket(C.bucket.best..s.id)) or 0))
        return tell(c,"Restore loose pages to their authors. "..hlink("enter").." / "..hlink("practice").." / "..hlink("progress")..
            (gm and (" / "..hlink("preview").." / "..hlink("reset me").." / library force set 001..008 or clear") or ""))
    end
    local members={c}
    local function active(m)
        local id=tonumber((eq.get_data(ticket(m)) or ""):match("^(%d+):"))
        local v=id and current(m,id)
        if v and not v.done and eq.check_instance_by_char_id(id,m:CharacterID()) then return id end
    end
    local existing=active(c)
    if existing then return warp(c,existing) end
    if c:IsRaidGrouped() then return tell(c,"Bring a single group.") end
    if c:IsGrouped() and not preview then
        local g=c:GetGroup()
        if not C.allow_group or not g.valid or not g:IsLeader(c) then return tell(c,"Ask your group leader to enter.") end
        for i=0,5 do
            local m=g:GetMember(i)
            if m.valid and m:IsClient() and m:GetID()~=c:GetID() then table.insert(members,m:CastToClient()) end
        end
        if #members~=g:GroupCount() or #members>C.max_players then return tell(c,"Gather your player group here.") end
    end
    for _,m in ipairs(members) do
        local n=e.self
        local d=(n:GetX()-m:GetX())^2+(n:GetY()-m:GetY())^2+(n:GetZ()-m:GetZ())^2
        if active(m) or d>C.party_range^2 or m:IsLD() or m:IsDead() or m:GetLevel()<C.min_level then
            return tell(c,m:GetCleanName().." cannot join. Check range and existing visits.")
        end
        local paid=(tonumber(m:GetBucket(C.bucket.week..w)) or 0)>=C.paid_runs_week
        if practice and not paid then return tell(c,"Everyone must finish this week before practice.") end
        if m==c and paid and not preview and not practice then return tell(c,"You may "..hlink("practice").." this week.") end
        if not hailstone(m) then return tell(c,m:GetCleanName().." needs the Hailstone client to enter the library.") end
    end
    local ttl=C.instance_minutes*60
    local v=R.new(s,w)
    v.id=eq.create_instance(C.zone_short_name,C.instance_version,ttl)
    if not v.id or v.id<=0 then return tell(c,"Instance unavailable.") end
    v.expires,v.practice,v.preview=now+ttl,practice,preview
    v.home={eq.get_zone_id(),c:GetX(),c:GetY(),c:GetZ(),c:GetHeading()}
    for _,m in ipairs(members) do
        eq.assign_to_instance_by_char_id(v.id,m:CharacterID())
        if not eq.check_instance_by_char_id(v.id,m:CharacterID()) then
            eq.destroy_instance(v.id)
            return tell(c,"Assignment failed.")
        end
        v.people[key(m)]=v.id..":"..now
    end
    save(v)
    for _,m in ipairs(members) do eq.set_data(ticket(m),v.people[key(m)],tostring(ttl)) end
    for _,m in ipairs(members) do warp(m,v.id) end
end
function H.clean(c)
    if C.first_item>0 then for _,id in ipairs(C.page_item_ids) do c:RemoveItem(id,1) end end
end
function H.leave(c)
    H.clean(c)
    local v=current(c)
    if not v or v.done then return end
    for _,p in ipairs(v.pages) do if p.owner==key(c) then p.owner=nil end end
    save(v)
end
function H.enter(c)
    H.leave(c)
    local v=current(c)
    if not v then return c:MoveZone(C.fallback_zone) end
    local function spawn(offset,x,y,z,h)
        local id=C.first_npc+offset
        if not eq.get_entity_list():GetNPCByNPCTypeID(id).valid then eq.spawn2(id,0,0,x,y,z,h) end
    end
    spawn(1,-78,10,2,128)
    spawn(2,-78,-10,2,128)
    for i=1,6 do spawn(i+2,((i-1)%3-1)*60,i<=3 and -79 or 79,2,i<=3 and 0 or 256) end
    for _,p in ipairs(v.pages) do if not p.done then spawn(8+p.slot,unpack(C.page_spots[p.slot])) end end
    tell(c,R.load(v.set).title..". Hail a desk, read the page, then give it to its author. Hail the Librarian for help.")
end
local function read(c,v,i)
    local p=R.load(v.set).pages[i]
    tell(c,"Page "..i.." | "..p.fragment:gsub("\n"," / ").." | "..p.clue)
end
function H.click(c,id)
    local v=current(c)
    local i=id-C.first_item+1
    if v and v.pages[i] and v.pages[i].owner==key(c) then read(c,v,i) return 1 end
end
local function summary(v)
    return string.format("%d/%d restored, %d lost, %d mistakes, %d hints, %d points%s",v.restored,#v.pages,v.lost,v.wrong,v.hints,v.points,
        v.failed and " | Failed" or v.perfect and " | Perfect!" or v.done and " | Complete" or "")
end
local function hint(c,v,i)
    local msg=R.hint(v,i,os.time())
    if not msg then return tell(c,"Hint unavailable. Wait 30 seconds or check the page number and tier.") end
    save(v)
    visit(v,function(m) tell(m,"Page "..i.." | "..msg.." | "..v.points.." points") end)
end
function H.say(e)
    local c=e.other
    local v=current(c)
    if not v then return end
    local s=R.load(v.set)
    local offset=e.self:GetNPCTypeID()-C.first_npc
    if offset==1 then
        local t=e.message:lower()
        if t=="exit" then H.leave(c) return c:MovePC(unpack(v.home)) end
        local i=tonumber(t:match("^hint (%d+)$") or t:match("^(%d+)$"))
        if i then return hint(c,v,i) end
        local page=tonumber(t:match("^read (%d+)$"))
        if page and v.pages[page] and v.pages[page].owner==key(c) then return read(c,v,page) end
        tell(c,summary(v).." | "..link("exit"))
        tell(c,"To reread a page you hold, say read followed by its number.")
        if not v.done then tell(c,"Give me a page or say hint 3 for page 3. Hints cost 1, 2, then 4 points. Three mistakes destroy a page.") end
    elseif offset<=8 then
        for i,k in ipairs(s.keepers) do
            if offset==2 or offset==i+2 then tell(c,i.." | "..k.name.." | "..k.bio) end
        end
        if offset==2 then tell(c,s.facts) end
    elseif not v.done then
        for i,p in ipairs(v.pages) do
            if p.slot==offset-8 and not p.done then
                if p.owner and p.owner~=key(c) and eq.get_entity_list():GetClientByCharID(tonumber(p.owner)).valid then
                    return tell(c,"A companion has this page.")
                end
                local id=C.page_item_ids[i]
                c:RemoveItem(id,1)
                p.owner=key(c)
                save(v)
                c:SummonItem(id,1)
                return read(c,v,i)
            end
        end
        tell(c,"This desk is empty.")
    end
end
function H.trade(e)
    local lib=require("items")
    local c=e.other
    local v=current(c)
    local id
    for n=1,4 do
        local item=e.trade["item"..n]
        if item and item.valid then
            if id then id=nil break end
            id=item:GetID()
        end
    end
    local i=id and id-C.first_item+1
    local p=v and v.pages[i]
    local offset=e.self:GetNPCTypeID()-C.first_npc
    if p and not v.done and not p.done and p.owner==key(c) then
        if offset==1 then hint(c,v,i)
        elseif offset>=3 and offset<=8 then
            local consumed=R.trade(v,i,offset-2)
            if consumed and not lib.check_turn_in(e.trade,{item1=id}) then return lib.return_items(e.self,c,e.trade) end
            save(v)
            visit(v,function(m)
                tell(m,"Page "..i.." "..(consumed or ("returned, mistakes "..p.wrong))..". "..summary(v))
                if v.done then
                    H.clean(m)
                    R.credit(v,m,require("laststand_config").reward.currency_id)
                end
            end)
        end
    else tell(c,"Offer one loose page you collected here.") end
    lib.return_items(e.self,c,e.trade)
end
return H

