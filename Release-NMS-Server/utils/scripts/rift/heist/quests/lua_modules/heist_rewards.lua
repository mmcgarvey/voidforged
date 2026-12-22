-- lua_modules/heist_rewards.lua: the exit tally. Pays present, connected crew once each.
local C=require("heist_config")
local H=require("heist")
local E=require("heist_entry")
-- HtL weekly chest: each different Herald event finished in a week adds +1 roll (rift/weekly_events, user 12-22).
-- Optional: without the helper nothing changes.
local wk_ok, wkev = pcall(require, "vf_weekly_events")
if not wk_ok then wkev = nil end
local R={}
-- The vault chest: one weighted roll on Hold the Line's Best Line of the Week pool (laststand_config.chest.pool).
-- VF 2026-12-22: the weekly chest is a pool in laststand_config, not a loottable. Returns an item id or nil.
function R.pool()
  if C.chest_pool~="laststand" then return nil end
  local ok,ls=pcall(require,"laststand_config")
  if not ok or type(ls)~="table" or not ls.chest or not ls.chest.pool then return nil end
  local skip={}
  for _,id in ipairs(C.chest_exclude or {}) do skip[id]=true end
  local pool={}
  for _,e in ipairs(ls.chest.pool) do if not skip[e.item] then pool[#pool+1]=e end end
  return pool
end
function R.roll(pool)
  pool=pool or R.pool()
  if not pool or #pool==0 then return nil end
  local total=0
  for _,e in ipairs(pool) do total=total+(e.weight or 0) end
  if total<=0 then return nil end
  local r=math.random()*total
  for _,e in ipairs(pool) do
    r=r-(e.weight or 0)
    if r<0 then return e.item,e.name end
  end
  return pool[#pool].item,pool[#pool].name
end
function R.finish(v,npc,now)
  if v.closed then return end
  v.closed=true
  local score,tier,marks=H.result(v,now)
  v.result={score=score,tier=tier.name,marks=marks}
  E.save(v)
  eq.delete_data("nozone_"..v.instance)
  for _,id in ipairs(v.crew) do
    if eq.get_data("vf_heist_active_"..id)==tostring(v.instance) then eq.delete_data("vf_heist_active_"..id) end
    local c=eq.get_entity_list():GetClientByCharID(id)
    if c.valid and not c:IsLD() then
      local key="vf_heist_pay_"..v.instance.."_"..v.start.."_"..id
      if marks>0 and (eq.get_data(key) or "")=="" then
        -- reserve first (kept 30 days for GM reconciliation), then grant, then mark paid
        eq.set_data(key,"reserved:"..marks,tostring(30*86400))
        if C.currency_id>0 then c:AddAlternateCurrencyValue(C.currency_id,marks)
        else c:SummonItem(C.mark_item_id,marks) end
        if wkev then wkev.mark_finish(c, "heist") end   -- finish = a paying run (loot at exit or time limit)
        if tier.title and (eq.get_data("vf_heist_ghost_"..id) or "")=="" then
          c:EnableTitleSet(C.title_set); c:NotifyNewTitlesAvailable()
          eq.set_data("vf_heist_ghost_"..id,"1")
        end
        if math.random()<tier.chest_chance then
          local item,name=R.roll()
          if item then c:SummonItem(item,1); E.tell(c,"A little extra from the vault: "..(name or "an item")..".") end
        end
        eq.set_data(key,"paid:"..marks,tostring(30*86400))
      end
      E.tell(c,string.format("%s | %s, %d stealth | %d alarms, %d glimpses, %d stashes | %d Chronal Marks",
        v.done,tier.name,score,v.alarms,v.glimpses,v.stashes,marks))
      c:MovePC(unpack(v.home))
    end
  end
end
return R
