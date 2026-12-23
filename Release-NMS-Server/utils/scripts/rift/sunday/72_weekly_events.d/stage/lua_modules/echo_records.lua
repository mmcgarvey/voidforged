local C=require("duel_echoes_config")
local R=require("echo_rules")
local json=require("json")
-- Weekly event finishes for the Hold the Line chest (2026-12-22, vf_weekly_events.lua); pcall: optional
local wk_ok, wkev = pcall(require, "vf_weekly_events")
if not wk_ok then wkev = nil end
local D={}
function D.read(k)
    local s=eq.get_data("de_"..k)
    if s and s~="" then return json.decode(s) end
end
function D.write(k,v,ttl)
    k="de_"..k
    if not v then eq.delete_data(k)
    elseif ttl then eq.set_data(k,json.encode(v),tostring(ttl))
    else eq.set_data(k,json.encode(v)) end
end
function D.register(r)
    local pending=D.read("pending") or {}
    pending[r.uid]=r.date+C.entry.duration+300
    D.write("pending",pending)
end
-- One Keeper in static The Void is the sole writer of board buckets.
function D.collect()
    local pending=D.read("pending") or {}
    local changed=false
    for uid,expires in pairs(pending) do
        local r=D.read("run_"..uid)
        if r and R.ranked(r) then
            for _,k in ipairs({"all",r.combo,r.week}) do
                D.write("top_"..k,R.insert(D.read("top_"..k) or {},r))
            end
        end
        if r or expires<os.time() then pending[uid]=nil changed=true end
    end
    if changed then D.write("pending",pending) end
end
function D.board(c)
    D.collect()
    local combo=R.combo(c:GetClassesBitmask(),c:GetClass())
    local out={"Best "..(tonumber(c:GetBucket("de_best")) or 0).." | "..combo.." best "..(tonumber(c:GetBucket("de_best_"..combo)) or 0)}
    for _,k in ipairs({"all",combo,R.week(os.time())}) do
        table.insert(out,"<br>"..k.." | Wins / time / starting HP / date")
        for i,r in ipairs(D.read("top_"..k) or {}) do
            table.insert(out,string.format("%d. %s %s L%d | %d / %ds / %d / %s",i,r.name,r.combo,r.level,r.wins,r.seconds,r.hp,os.date("%Y-%m-%d",r.date)))
        end
    end
    c:Popup("Duel of Echoes",table.concat(out,"<br>"))
end
function D.finish(r,result)
    if r.result then return end
    r.result=result
    r.finished=os.time()
    D.write("run_"..r.uid,r)
    D.write("claim_"..r.char,r.uid)
    local lock="account_"..r.account
    if D.read(lock)==r.uid then D.write(lock,{cool=true},C.entry.cooldown_s) end
    D.write("entry_"..r.id,nil)
end
function D.claim(c)
    local k="claim_"..c:CharacterID()
    local uid=D.read(k)
    local r=uid and D.read("run_"..uid)
    if not r or r.char~=c:CharacterID() then return end
    if c:GetBucket("de_last")==uid then return end
    local function get(key) return tonumber(c:GetBucket(key)) or 0 end
    local function set(key,n) c:SetBucket(key,tostring(n)) end
    local week="de_paid_"..r.week
    local n=R.pay(r,get("de_best"),get(week))
    set("de_last",uid)
    if R.ranked(r) then
        for _,key in ipairs({"de_best","de_best_"..r.combo}) do set(key,math.max(get(key),r.wins)) end
        set(week,get(week)+n)
        if n>0 then c:AddAlternateCurrencyValue(require("laststand_config").reward.currency_id,n) end
        -- finish: a ranked run that won at least duel_min_wins rounds (vf_weekly_events RULES)
        if wkev and (r.wins or 0)>=(wkev.RULES.duel_min_wins or 1) then wkev.mark_finish(c,"duel") end
    end
    c:Message(15,string.format("Duel ended (%s). %d wins in %ds. %d Chronal Marks.",r.result,r.wins,r.seconds,n))
    D.write(k,nil)
end
return D
