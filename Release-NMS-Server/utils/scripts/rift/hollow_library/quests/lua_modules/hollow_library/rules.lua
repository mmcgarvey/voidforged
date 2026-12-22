local C=require("hollow_library_config")
local validate=require("hollow_library.validate")
-- Hold the Line weekly chest: each different event finished in a week adds a roll (rift/weekly_events, 12-22)
local wk_ok,wkev=pcall(require,"vf_weekly_events")
if not wk_ok then wkev=nil end
local R={}
function R.load(id)
    for _,key in ipairs(C.rotation) do
        if id==key then
            local s=validate(require("hollow_library.sets.set_"..id))
            assert(s.id==id)
            return s
        end
    end
end
function R.week(now)
    local t=os.date("*t",now)
    local y,m,d=C.rotation_start:match("(%d+)%-(%d+)%-(%d+)")
    local start=os.time{year=tonumber(y),month=tonumber(m),day=tonumber(d),hour=12}
    assert(os.date("*t",start).wday==C.reset_weekday)
    local today=os.time{year=t.year,month=t.month,day=t.day,hour=12}
    return math.floor((math.floor((today-start)/86400+.5)-(t.hour<C.reset_hour and 1 or 0))/7)
end
function R.new(s,w)
    local v={set=s.id,week=w,people={},pages={},wrong=0,hints=0,points=0,restored=0,lost=0}
    local spots={}
    for i=1,#C.page_spots do spots[i]=i end
    for i=1,#s.pages do
        local slot=table.remove(spots,C.shuffle_pages and math.random(#spots) or 1)
        v.pages[i]={slot=slot,wrong=0,hint=0}
    end
    return v
end
function R.hint(v,i,now)
    local p=v.pages[i]
    local cost=p and C.hint_costs[p.hint+1]
    if not C.hints_enabled or not cost or p.done or v.done or (v.nextHint or 0)>now
        or (C.max_hints_per_run>0 and v.hints>=C.max_hints_per_run) then return end
    v.nextHint=now+C.hint_cooldown_sec
    v.points=v.points-cost
    p.hint=p.hint+1
    v.hints=v.hints+1
    return R.load(v.set).pages[i].hints[p.hint]
end
function R.trade(v,i,shelf)
    local p=v.pages[i]
    if not p or p.done or v.done then return false end
    if R.load(v.set).pages[i].answer==shelf then
        v.points=v.points+C.points_per_page
        v.restored=v.restored+1
        p.done="restored"
    else
        p.wrong=p.wrong+1
        v.wrong=v.wrong+1
        v.points=v.points-C.wrong_penalty
        if p.wrong>=C.wrong_limit_page and C.on_wrong_limit=="crumble" then
            p.done="crumbled"
            v.lost=v.lost+1
        end
        v.failed=C.run_mistake_limit>0 and v.wrong>=C.run_mistake_limit
    end
    v.done=v.failed or v.restored+v.lost==#v.pages
    v.perfect=v.done and not v.failed and v.wrong==0 and v.hints==0 and v.lost==0
    return p.done
end
-- Marks for a finished run (event reward rule: ~40/min at full success)
function R.pay(v)
    return C.currency_per_run+(C.currency_per_page or 0)*v.restored+(v.perfect and C.currency_perfect_bonus or 0)
end
function R.credit(v,c,currency)
    if not v.done or v.failed or v.preview then return end
    if wkev and not v.practice then wkev.mark_finish(c,"library") end
    local b=C.bucket
    local function get(k) return tonumber(c:GetBucket(k)) or 0 end
    local function put(k,n) c:SetBucket(k,tostring(n)) end
    local paid=b.week..v.week
    if not v.practice and get(paid)<C.paid_runs_week then
        put(paid,get(paid)+1)
        c:AddAlternateCurrencyValue(currency,R.pay(v))
    end
    local best=b.best..v.set
    if not tonumber(c:GetBucket(best)) or v.points>get(best) then put(best,v.points) end
    if not v.perfect then return end
    put(b.perfect,get(b.perfect)+1)
    if get(b.perfect_set..v.set)>0 then return end
    put(b.perfect_set..v.set,1)
    local n=get(b.perfect_sets)+1
    put(b.perfect_sets,n)
    local all=true
    for _,id in ipairs(C.rotation) do if get(b.perfect_set..id)==0 then all=false end end
    for i,t in ipairs(C.titles) do
        if (t.need.perfect_all and all) or n>=(t.need.perfect_sets or t.need.perfect or math.huge) then
            local key="hl_title_"..t.id
            if get(key)==0 then
                c:EnableTitleSet(C.first_title_set+i-1)
                c:NotifyNewTitlesAvailable()
                put(key,1)
            end
        end
    end
end
return R
