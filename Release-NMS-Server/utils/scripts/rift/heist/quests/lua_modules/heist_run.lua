local C=require("heist_config")
local H=require("heist")
local W=require("heist_watch")
local E=require("heist_entry")
local R=require("heist_rewards")
local Run={}
local current
local function state()
  if not current or current.instance~=eq.get_zone_instance_id() then current=E.load() end
  return current
end
local function spawn(kind,pos)
  local m=eq.spawn2(C.ids[kind],0,0,unpack(pos))
  assert(m.valid,"Heist spawn failed: "..kind)
  return m:CastToNPC()
end
local function patrol(v,i,m)
  local s=C.maps[v.zone].guards[i]
  m:SetSpecialAbility(24,1)
  m:WipeHateList()
  if #s.path>1 then m:AssignWaypoints(C.first_grid+i-1)
  else m:MoveTo(s.path[1][1],s.path[1][2],s.path[1][3],s.path[1][4],true) end
end
local function guards(v,night)
  for i,s in ipairs(C.maps[v.zone].guards) do
    local g=v.guards[i]
    if s.night==night and not g.dead and not W.guard(g) then
      local m=spawn(s.kind,s.path[1])
      g.entity=m:GetID()
      m:SetEntityVariable("vf_heist_guard","1")
      m:SetEntityVariable("post",tostring(i))
      if g.mezzes>=C.mez_per_guard then m:SetSpecialAbility(13,1) end
      patrol(v,i,m)
    end
  end
end
function Run.enter(e)
  local v=state()
  if not v then return end
  local c=e.self
  local p=v.players[tostring(c:CharacterID())]
  -- VF: a GM who is not on the crew may stay and watch (never detected, never paid)
  if not p and E.gm(c) then return E.tell(c,"Watching run "..v.instance.." ("..v.zone.."). You are not on the crew.") end
  if not p or v.done or os.time()>=v.deadline then return c:MovePC(unpack(v.home)) end
  p.pos=nil
  local map=C.maps[v.zone]
  if not eq.get_entity_list():GetNPCByNPCTypeID(C.ids.controller).valid then
    if v.started then
      -- Never reset guard positions or grant a fresh vault after an interrupted zone.
      v.done="interrupted"; v.closed=true; E.save(v)
      eq.delete_data("nozone_"..v.instance)
      for _,id in ipairs(v.crew) do eq.delete_data("vf_heist_active_"..id) end
      E.tell(c,"The job fell apart while you were away. No take this time.")
      return c:MovePC(unpack(v.home))
    end
    v.started=true
    E.save(v)
    spawn("controller",map.start)
    guards(v,false)
    for _,kind in ipairs({"vault","keyring","exit"}) do spawn(kind,map[kind]) end
    for i,spot in ipairs(map.boxes) do
      if i<=C.stash_count then spawn("strongbox",spot):SetEntityVariable("box",tostring(i)) end
    end
    for _,spot in ipairs(map.covers) do spawn("cover",spot) end
    E.save(v)
  end
  E.tell(c,"Four rings. Crack the vault, grab the take, then find the service exit. Target a fixture and hail it. Stand still by cover markers.")
end
local function fight(m,clients,live)
  m:SetSpecialAbility(24,0)
  if m:GetGrid()>0 then m:StopWandering() end
  if not m:IsEngaged() then
    for id in pairs(live) do m:AddToHateList(clients[id],1,0,false) end
  end
end
local function respond(v,clients,live)
  for i,g in ipairs(v.guards) do
    if v.lockdown or (v.alarm and v.alarm.ring==g.ring) then
      local m=W.guard(g)
      if m then fight(m,clients,live) end
    end
  end
end
local function process(v,clients,live)
  local map=C.maps[v.zone]
  local function say(msg) for _,c in pairs(clients) do E.tell(c,msg) end end
  for _,a in ipairs(v.events) do
    local k,i=a.kind,a.index
    local c=clients[a.id]
    if k=="warn" or k=="approach" then
      local m=W.guard(v.guards[i])
      if c and m then
        if k=="warn" then
          m:FaceTarget(c)
          E.tell(c,"A vault guard squints into the shadows. Break sight!")
        else
          m:MoveTo(c:GetX(),c:GetY(),c:GetZ(),m:GetHeading(),false)
          E.tell(c,"Footsteps close in on your last position.")
        end
      end
    elseif k=="alarm" then say("The bell rings! Ring "..v.guards[i].ring.." is awake. Survive "..C.alarm_seconds.." seconds or kill the captain.")
    elseif k=="lockdown" then say("Lockdown! Every post is hostile. The take is capped at Loud.")
    elseif k=="quiet" then
      eq.depop_all(C.ids.reserve); eq.depop_all(C.ids.captain)
      for j,g in ipairs(v.guards) do local m=W.guard(g); if m then patrol(v,j,m) end end
      say("The bell falls silent. The next watch is on high alert.")
    elseif k=="wave" or k=="captain" then
      local n=a.count or 1
      for j=1,n do
        local spot=map.barracks[(i-1)*2+1+(j-1)%2]
        fight(spawn(k=="wave" and "reserve" or k,spot),clients,live)
      end
      say(k=="wave" and "Barracks doors open. Reinforcements!" or "The captain has arrived!")
    elseif k=="channel" and c then E.tell(c,"Working tumbler "..i..". Hold still for "..math.ceil(a.count).." seconds.")
    elseif k=="interrupt" and c then E.tell(c,"The pick slips. Try again.")
    elseif k=="click" or k=="key" then
      say((k=="key" and "The captain's key turns." or "Click!").." "..H.progress(v).."/"..C.tumblers.." open. Hail the vault to continue.")
    elseif k=="stash" then say("Another strongbox secured. +"..C.stash_marks.." marks each at the exit.")
    elseif k=="loot" then
      if C.exfil_extra_patrols then guards(v,true) end
      say("The take is bagged! Night shift is on duty. Hail the service exit.")
    end
  end
  v.events={}
end
function Run.timer(e)
  if e.timer~="watch" then return end
  local v=state()
  if not v or v.closed then return end
  local now=os.time()
  local live,clients=W.players(v,now)
  H.tick(v,now,live)
  if v.done then
    eq.stop_timer("watch")
    R.finish(v,e.self,now)
    for _,id in pairs(C.ids) do if id~=C.ids.controller then eq.depop_all(id) end end
    return
  end
  if not v.alarm and not v.lockdown then W.detect(v,live,clients,now) end
  local changed=#v.events>0
  process(v,clients,live)
  if v.alarm or v.lockdown then respond(v,clients,live) end
  v.tick=(v.tick or 0)+1
  if changed or v.tick%C.checkpoint_ticks==0 then E.save(v) end
end
function Run.use(e)
  local v=state()
  if not v or v.done or not e.message:lower():match("^hail%f[%A]") then return end
  local m,c=e.self,e.other
  if c:IsDead() or c:IsCasting() or not c:GetTarget().valid or c:GetTarget():GetID()~=m:GetID() or H.dist(E.pos(m),E.pos(c))>C.interact_range or not m:CheckLoS(c) then return end
  local kind
  for _,k in ipairs({"vault","keyring","strongbox","exit"}) do if C.ids[k]==m:GetNPCTypeID() then kind=k end end
  if kind=="exit" and not v.loot then return E.tell(c,"Bring the vault take first.") end
  local id=tostring(c:CharacterID())
  H.use(v,id,kind=="strongbox" and "box" or kind,tonumber(m:GetEntityVariable("box")),E.pos(c),os.time(),
    c:GetSkill(C.picklock_skill),c:MaxSkill(C.picklock_skill))
end
function Run.attack(e)
  local v=state()
  if not v or v.done then return end
  local i=tonumber(e.self:GetEntityVariable("post"))
  if i and v.guards[i] then H.alarm(v,i,os.time()) end
end
function Run.death(e)
  local v=state()
  if not v or v.done then return end
  if e.self:GetNPCTypeID()==C.ids.captain then H.quiet(v)
  else
    local i=tonumber(e.self:GetEntityVariable("post"))
    if i then v.guards[i].dead=true end
  end
end
local function wipe(spell)
  return W.listed(C.wipe_spell_ids,spell) or eq.is_effect_in_spell(spell,63) or eq.is_effect_in_spell(spell,194)
end
function Run.payload(e)
  local v=state()
  if not v or v.done then return 0 end
  local now=os.time()
  if e.payload_id==7804 then
    if wipe(tonumber(e.payload_value)) then H.tool(v,nil,tostring(e.self:CharacterID()),"wipe",now) end
    return 0
  end
  local i=tonumber(e.self:GetEntityVariable("post"))
  if not i or not v.guards[i] then return 0 end
  local caster,spell=e.payload_value:match("^(%d+)%s*(%d*)")
  if not caster then return 0 end
  local c=eq.get_entity_list():GetClientByID(tonumber(caster))
  if not c.valid then return 0 end
  local id=tostring(c:CharacterID())
  if e.payload_id==7801 and H.tool(v,i,id,"sap",now) then
    e.self:StopNavigation(); e.self:Stun(C.sap_seconds*1000)
    E.tell(c,"Guard down. "..v.saps.." saps remain.")
    return 1
  elseif e.payload_id==7802 then H.tool(v,i,id,"resist",now)
  elseif e.payload_id==7803 then
    spell=tonumber(spell)
    if eq.is_damage_spell(spell) or eq.is_stackable_dot(spell) then H.alarm(v,i,now)
    elseif eq.is_mesmerize_spell(spell) then
      H.tool(v,i,id,"mez",now)
      if v.guards[i].mezzes>=C.mez_per_guard then e.self:SetSpecialAbility(13,1) end
    elseif eq.is_harmony_spell(spell) or W.listed(C.lull_spell_ids,spell) then H.tool(v,i,id,"lull",now)
    elseif wipe(spell) then H.tool(v,i,id,"wipe",now) end
  end
  return 0
end
function Run.interrupt(e)
  local v=state()
  if v and not v.done then H.interrupt(v,tostring(e.self:CharacterID())) end
end
function Run.cast(e)
  Run.interrupt(e)
  if e.spell.valid then
    local n=e.spell:ID()
    if W.listed(C.blocked_spell_ids,n) or eq.is_gate_spell(n) or eq.is_succor_spell(n)
      or eq.is_translocate_spell(n) or eq.is_teleport_spell(n) then
      E.tell(e.self,"Escape magic is sealed inside the vault."); return 1
    end
  end
  return 0
end
function Run.hit(e)
  local v=state()
  if v then
    local p=v.players[tostring(e.self:CharacterID())]
    if p and e.self:GetRace()~=e.self:GetBaseRace() then p.broken=e.self:GetRace() end
  end
end
function Run.died(e)
  local v=state()
  if not v then return end
  local p=v.players[tostring(e.self:CharacterID())]
  if p then p.dead=true; Run.interrupt(e) end
end
return Run

