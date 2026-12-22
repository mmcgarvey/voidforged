-- Deterministic rules. All timestamps are server seconds.
local C=require("heist_config")
local H={}
function H.dist(a,b)
  return math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2)
end
function H.ring(map,x)
  for i,b in ipairs(map.bounds) do
    if x[1]>=b[1] and x[1]<=b[2] and x[2]>=b[3] and x[2]<=b[4] and x[3]>=b[5] and x[3]<=b[6] then return i end
  end
end
function H.new(zone,crew,now)
  local v={zone=zone,crew=crew,start=now,deadline=now+C.run_minutes*60,guards={},events={},
    alarms=0,glimpses=0,saps=C.sap_charges,locks={},channels={},boxes={},stashes=0,players={}}
  for _,id in ipairs(crew) do v.players[tostring(id)]={ring=1,oob=0} end
  for i,s in ipairs(C.maps[zone].guards) do
    v.guards[i]={kind=s.kind,ring=s.ring,suspicion={},seen={},mezzes=0,noticed={},heading=1}
  end
  return v
end
local function emit(v,kind,index,id,count)
  table.insert(v.events,{kind=kind,index=index,id=id,count=count})
end
function H.alarm(v,i,now)
  if v.done or v.alarm or v.lockdown then return end
  v.alarms=v.alarms+1
  if v.alarms>=C.max_alarms then
    v.lockdown=true
    emit(v,"lockdown",i)
  else
    v.alarm={ring=v.guards[i].ring,ends=now+C.alarm_seconds,wave=now+C.wave_seconds,
      captain=now+(v.alarms==1 and C.captain_at or C.captain_at_repeat)}
    emit(v,"alarm",i)
  end
end
function H.quiet(v)
  if not v.alarm then return end
  v.alarm=nil
  for _,g in ipairs(v.guards) do g.suspicion={}; g.noticed={} end
  emit(v,"quiet")
end
function H.add(v,i,id,amount,now)
  local g,p=v.guards[i],v.players[id]
  if not p or v.alarm or v.lockdown or v.done then return end
  local old=g.suspicion[id] or 0
  local n=math.min(C.caught_at,math.max(0,old+amount))
  g.suspicion[id]=n
  if old<C.warn_at and n>=C.warn_at then
    if not g.seen[id] then g.seen[id]=true; v.glimpses=v.glimpses+1 end
    emit(v,"warn",i,id)
  end
  if old<C.investigate_at and n>=C.investigate_at then emit(v,"approach",i,id) end
  if n>=C.caught_at then H.alarm(v,i,now) end
end
function H.cone(heading,bearing,width)
  return math.abs((bearing-heading+256)%512-256)<=width*256/360
end
function H.sense(v,i,id,p,d,angle,los,now)
  local g=v.guards[i]
  local cfg=C.guards[g.kind]
  local scale=(g.lull or 0)>now and C.lull_mult or 1
  local fill
  if not g.asleep and p.ring==g.ring then
    if d<C.bump_range then fill=C.caught_at
    elseif g.kind=="hound" then
      if not p.sneak and d<=cfg.hear_radius*scale then fill=cfg.fill end
    elseif d<=cfg.range*scale and not p.cover and not (p.hidden and (not cfg.see_invis or C.hide_beats_watchers))
      and not (p.invis and not cfg.see_invis) and not (p.disguise and d>C.disguise_range)
      and H.cone(0,angle,cfg.cone*scale) and los() then
      fill=(d<=C.near_range and C.fill_near or C.fill_far)*(p.sneak and C.sneak_fill_mult or 1)
    end
  end
  H.add(v,i,id,fill and fill*(v.alarms>0 and C.alert_fill_mult or 1) or -C.drain_per_tick,now)
end
function H.observe(v,i,j,nearest,visible,dt,now)
  local g=v.guards[i]
  local key=tostring(j)
  if not visible then g.noticed[key]=nil; return end
  local t=g.noticed[key] or 0
  if t<C.watcher_mez_seconds and nearest then
    t=t+dt
    g.noticed[key]=t
    if t>=C.watcher_mez_seconds then H.add(v,i,nearest,C.watcher_mez_suspicion,now) end
  end
end
function H.tool(v,i,id,kind,now)
  if v.done or not v.players[id] then return false end
  if kind=="wipe" then
    for _,guard in ipairs(v.guards) do guard.suspicion[id]=0 end
    return true
  end
  local g=v.guards[i]
  if not g then return false end
  if kind=="resist" then H.add(v,i,id,C.resist_suspicion,now)
  elseif kind=="lull" then g.lull=now+C.lull_seconds
  elseif kind=="mez" then
    if g.mezzes>=C.mez_per_guard then return false end
    g.mezzes=g.mezzes+1
  elseif kind=="sap" then
    if not C.sap_enabled or not C.guards[g.kind].sappable or v.saps<=0 or v.alarm or v.lockdown or g.asleep then return false end
    v.saps=v.saps-1
    g.sap=now+C.sap_seconds
    g.asleep=true
  else return false end
  return true
end
function H.progress(v)
  local n=v.key and C.keyring_removes or 0
  for _ in pairs(v.locks) do n=n+1 end
  return math.min(n,C.tumblers)
end
function H.use(v,id,kind,index,pos,now,skill,cap)
  if not v.players[id] or v.done or now>=v.deadline then return end
  if kind=="keyring" and not v.key and H.progress(v)<C.tumblers then v.key=true; emit(v,"key")
  elseif kind=="box" and index and index>=1 and index<=C.stash_count and not v.boxes[tostring(index)] then
    v.boxes[tostring(index)]=true; v.stashes=v.stashes+1; emit(v,"stash")
  elseif kind=="vault" and not v.loot then
    if H.progress(v)>=C.tumblers then
      v.loot=true; v.channels={}; emit(v,"loot")
    else
      for _,ch in pairs(v.channels) do if ch.id==id then return end end
      for j=1,C.tumblers do
        local k=tostring(j)
        if not v.locks[k] and not v.channels[k] and j<=C.tumblers-(v.key and C.keyring_removes or 0) then
          local seconds=C.tumbler_seconds*(1-(1-C.picklock_min_mult)*math.min(1,skill/math.max(cap,1)))
          v.channels[k]={id=id,pos=pos,ends=now+seconds}
          emit(v,"channel",j,id,seconds)
          return
        end
      end
    end
  elseif kind=="exit" and v.loot then v.done="exit" end
end
function H.interrupt(v,id)
  for k,ch in pairs(v.channels) do
    if ch.id==id then v.channels[k]=nil; emit(v,"interrupt",k,id) end
  end
end
function H.tick(v,now,live)
  if v.done then return end
  if now>=v.deadline then v.done="timeout"; return end
  for k,ch in pairs(v.channels) do
    local p=live[ch.id]
    if not p or p.casting or p.moving or H.dist(ch.pos,p.pos)>C.move_tolerance then H.interrupt(v,ch.id)
    elseif H.progress(v)>=C.tumblers then v.channels[k]=nil
    elseif now>=ch.ends then v.locks[k]=true; v.channels[k]=nil; emit(v,"click",k) end
  end
  local a=v.alarm
  if a then
    if now>=a.ends then H.quiet(v); return end
    if now>=a.wave then
      a.wave=now+C.wave_seconds
      emit(v,"wave",a.ring,nil,C.wave_base+math.floor(#v.crew/C.wave_per_members)+(v.alarms>1 and C.repeat_wave_bonus or 0))
    end
    if a.captain and now>=a.captain then a.captain=nil; emit(v,"captain",a.ring) end
  end
end
function H.result(v,now)
  local overtime=math.floor(math.max(0,math.min(now,v.deadline)-v.start-C.par_minutes*60)/C.overtime_step_seconds)
  local cost=v.glimpses*C.glimpse_cost+overtime*C.overtime_cost
  if v.alarms>0 then cost=cost+C.first_alarm_cost+(v.alarms-1)*C.later_alarm_cost end
  local score=(v.lockdown or v.loud) and 0 or math.max(0,C.score_start-cost)
  for j,t in ipairs(C.tiers) do
    if score>=t.min and (j>2 or v.alarms==0) then
      local pay=v.loot and (v.done=="exit" or v.done=="timeout")
      return score,t,pay and math.floor(C.base_marks*t.mult)+v.stashes*C.stash_marks or 0
    end
  end
end
return H
