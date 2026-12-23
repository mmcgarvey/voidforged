local json=require("json")
local C=require("angling_config")
local F=require("angling_fish")
local A=require("angling")
-- Weekly event finishes for the Hold the Line chest (2026-12-22, vf_weekly_events.lua); pcall: optional
local wk_ok, wkev = pcall(require, "vf_weekly_events")
if not wk_ok then wkev = nil end
local S={}
function S.get(key,default)
  local raw=eq.get_data("vf_angling_"..key)
  if not raw or raw=="" then return default end
  return json.decode(raw)
end
function S.put(key,value)
  if value==nil then eq.delete_data("vf_angling_"..key)
  else eq.set_data("vf_angling_"..key,json.encode(value)) end
end
-- Where the ship and the crew are at a site. A GM tuning (bucket shipfix_<site>) beats ship_at/deck_at, which beat
-- the defaults. Heading: 512 = a full turn; forward = (sin, cos). Returns ship {x,y,z,h} and crew spot {x,y,z,h}.
function S.spots(site)
  local l=C.locations[site]
  if (C.ship_npc or 0)<=0 then return nil,l end
  local fix=S.get("shipfix_"..site,{})
  local o=fix.ship or (C.ship_at or {})[site] or C.ship_offset
  local d=fix.deck or (C.deck_at or {})[site] or C.deck
  local a=l[4]*math.pi/256
  local fx,fy=math.sin(a),math.cos(a)
  local rx,ry=fy,-fx
  local sx,sy,sz=l[1]+fx*o.out+rx*o.side,l[2]+fy*o.out+ry*o.side,l[3]+o.z
  local ship={sx,sy,sz,(l[4]+128)%512}
  if C.ship_mode~="deck" then return ship,l end
  return ship,{sx+fx*d.fwd+rx*d.side,sy+fy*d.fwd+ry*d.side,sz+d.up,l[4]}
end
function S.spot(site) local _,crew=S.spots(site); return crew end
function S.tell(c,s) c:Message(15,"[Brinewright] "..s) end
function S.supply(c)
  local inv=c:GetInventory()
  if inv:HasItemByUse(36,1,35)<0 then c:SummonItem(C.rod) end
  if inv:HasItemByUse(37,1,35)<0 then c:SummonItem(C.bait,C.bait_count) end
end
function S.title(c,log,key,set,item)
  log.titles=log.titles or {}
  if log.titles[key] then return end
  c:EnableTitleSet(set)
  c:NotifyNewTitlesAvailable()
  if item then c:SummonItem(item) end
  log.titles[key]=true
end
function S.catch(c,r)
  if not r.index then return end
  local key="log_"..c:CharacterID()
  local log=S.get(key,{})
  A.record(log,r)
  if r.tier=="fabled" then
    c:SummonItem(C.pages[r.page].trophy)
    S.title(c,log,"tearcatcher",C.titles.tearcatcher)
  end
  if log[r.page].complete then
    local page=C.pages[r.page]
    S.title(c,log,r.page,page.title,page.reward)
  end
  if log.complete then S.title(c,log,"keeper",C.titles.keeper,C.final_rod) end
  S.put(key,log)
end
function S.log(c)
  local log=S.get("log_"..c:CharacterID(),{})
  S.tell(c,"Personal best: "..(log.best or 0))
  local function show(k)
    S.tell(c,F[k].name)
    for i,f in ipairs(F[k]) do
      S.tell(c,(log[k] or {})[tostring(i)] and f[1].." - "..f[2] or "???")
    end
  end
  for _,k in ipairs(C.stop_pool) do show(k) end
  show("junk")
end
-- One outstanding ticket per character. Reserve before side effects so a retry
-- never issues duplicate currency. Interrupted reservations require GM review.
function S.pay(c,v,p)
  local key="ticket_"..p.id
  local ticket=S.get(key)
  if not ticket or ticket.run~=v.run or ticket.reserved then return end
  ticket.reserved=true
  ticket.marks=ticket.claim and ticket.claim.marks or A.marks(v,p,p.finished)
  S.put(key,ticket)
  local log=S.get("log_"..p.id,{})
  log.best=math.max(log.best or 0,p.score)
  if p.score>=C.title_score then S.title(c,log,"angler",C.titles.angler) end
  if v.landed then
    S.title(c,log,"leviathan",C.titles.leviathan)
    c:SummonItem(C.leviathan_trophy)
  end
  S.put("log_"..p.id,log)
  if ticket.marks>0 then c:AddAlternateCurrencyValue(C.currency,ticket.marks) end
  -- finish: aboard until the voyage ended (p.finished), not a late joiner who left early
  if wkev and p.finished then wkev.mark_finish(c,"angling") end
  S.tell(c,p.score.." points. You earned "..ticket.marks.." marks.")
  S.put(key,nil)
  -- Herald of Leisure greets returning anglers for two hours (user 2026-12-20).
  eq.set_data("vf_angling_back_"..p.id,"1","7200")
end
return S
