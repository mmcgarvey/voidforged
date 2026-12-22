-- VF 12-22: HtL weekly chest (+1 roll per different Herald event finished); optional, never raises.
local wk_ok, wkev = pcall(require, "vf_weekly_events")
if not wk_ok then wkev = nil end
local C=require("paradoxhunt_config")
local V=require("vf_contract")
local G={}
local function get(c,k) return tonumber(c:GetBucket("ph_"..k)) or 0 end
local function set(c,k,n) c:SetBucket("ph_"..k,tostring(n)) end
function G.rank(points)
    local rank=0
    for i,n in ipairs(C.research_hunts) do if points>=n then rank=i end end
    return rank
end
function G.level(c,i) return G.rank(get(c,"research"..i)) end
function G.needed(rank,phase)
    if phase>1 then return C.traces_after_flee end
    return C.traces_for_reveal-(rank>=4 and 2 or rank>=2 and 1 or 0)
end
function G.reward(v,result)
    local a={0,0,0,0}
    local count=0
    for j=1,3 do if v.broken[tostring(j)] then a[1+j]=j==2 and 2 or 1 count=count+1 end end
    local success=result=="slain" or result=="home"
    if success then a[1]=math.random(unpack(C.common_parts))+(result=="home" and 1 or 0) end
    return {beast=v.index,items=a,gem=result=="slain" and math.random()*100<C.gem_chance_pct,
        points=success and (result=="home" and 2 or 1) or 0,breaker=count==3,
        marks=success and C.marks_complete+count*C.marks_per_break+(v.daily and C.marks_beast_of_day or 0) or 0}
end
function G.claim(c)
    local k="hunt_pay_"..V.id(c)
    local a=V.read(k)
    if not a then return end
    V.write(k,nil)
    for j,n in ipairs(a.items) do
        for _=1,n do c:SummonItem(C.first_item+(a.beast-1)*4+j-1,1) end
    end
    if a.gem then c:SummonItem(C.first_item+24,1) end
    if a.marks>0 then c:AddAlternateCurrencyValue(V.currency(),a.marks) end
    if wkev and a.points>0 then wkev.mark_finish(c, "paradox") end
    if a.breaker then V.title(c,C.first_title+1) end
    local key="research"..a.beast
    set(c,key,get(c,key)+a.points)
    local min=5
    for i=1,#C.order do min=math.min(min,G.level(c,i)) end
    if min>=1 then V.title(c,C.first_title) end
    if min==5 then V.title(c,C.first_title+2) end
    V.tell(c,"Hunt complete. "..a.marks.." marks and "..a.points.." research. Broken parts returned.")
end
function G.trade(e)
    if not V.valid(C) then return false end
    local items=require("items")
    local check,received={},{}
    local bad=false
    for j=1,4 do
        local it=e.trade["item"..j]
        if it.valid then
            local id=it:GetID()
            if id<C.first_item or id>C.first_item+24 then bad=true
            else
                received[id]=(received[id] or 0)+1
                check["item"..j]=id
            end
        end
    end
    if not next(received) then return false end
    if not bad and items.check_turn_in(e.trade,check) then
        for id,n in pairs(received) do set(e.other,"part"..id,get(e.other,"part"..id)+n) end
        V.tell(e.other,"Parts deposited. Say hunt guide to view your ledger or hunt craft velkaroth head.")
    end
    items.return_items(e.self,e.other,e.trade)
    return true
end
function G.cost(have,recipe,gems,illusion,use)
    local need=illusion and 1 or 0
    local left={}
    local short=0
    for j,n in ipairs(recipe) do
        short=short+math.max(0,n-have[j])
        left[j]=math.max(0,have[j]-n)
    end
    if short>0 then
        if not use then return end
        need=need+math.ceil(short/C.gem_counts_as_parts)
    end
    if need>gems then return end
    return left,gems-need
end
local function stock(c,i)
    local have={}
    for j=1,4 do have[j]=get(c,"part"..(C.first_item+(i-1)*4+j-1)) end
    return have
end
function G.craft(c,index,piece,use)
    local recipe=C.recipes[piece]
    if not recipe or not index then return V.tell(c,"Choose head, chest, arms, legs or illusion.") end
    local gem="part"..(C.first_item+24)
    local left,gems=G.cost(stock(c,index),recipe,get(c,gem),piece=="illusion",use)
    if not left then return V.tell(c,"Deposit more parts. Append gem to substitute a gem for up to five missing parts.") end
    for j,n in ipairs(left) do set(c,"part"..(C.first_item+(index-1)*4+j-1),n) end
    set(c,gem,gems)
    for j,k in ipairs(C.pieces) do if piece==k then
        c:SummonItem(C.first_item+26+(index-1)*5+j-1,1)
        set(c,"made"..index..k,1)
    end end
    for j=1,4 do if get(c,"made"..index..C.pieces[j])==0 then return end end
    V.title(c,C.first_title+2+index)
end
function G.guide(c)
    V.tell(c,"Deposited gems "..get(c,"part"..(C.first_item+24))..". Parts shown as hide / horn / tail / wing.")
    for i,name in ipairs(C.order) do
        local level=G.level(c,i)
        V.tell(c,name.." | "..get(c,"research"..i).." research, rank "..level.." | "..table.concat(stock(c,i),"/")..
            (level>=1 and " | "..C.trace[i] or "")..(level>=3 and " | Horn, tail, wings" or "")..
            (level>=4 and " | Resists "..C.resists[i] or ""))
    end
end
return G
