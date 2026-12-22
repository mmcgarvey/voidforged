local C=require("heist_config")
local E=require("heist_entry")
local H=require("heist")
local W={}
function W.listed(list,n)
  for _,k in ipairs(list) do if k==n then return true end end
  return false
end
function W.guard(g)
  if not g.entity or g.dead then return end
  local m=eq.get_entity_list():GetNPCByID(g.entity)
  if m.valid and m:GetNPCTypeID()==C.ids[g.kind] then return m end
end
function W.players(v,now)
  local map=C.maps[v.zone]
  local live,clients={},{}
  local total_dead=0
  for _,id in ipairs(v.crew) do
    local k=tostring(id)
    local c=eq.get_entity_list():GetClientByCharID(id)
    local state=v.players[k]
    if c.valid and not c:IsLD() then
      clients[k]=c
      if c:IsDead() or c:GetHP()<=0 then state.dead=true
      else
        state.dead=false
        local pos=E.pos(c)
        local d=state.pos and H.dist(state.pos,pos) or 0
        -- VF: after a server move (bounds correction) the client may report its old spot for a check or two
        if (state.grace or 0)>0 then state.grace=state.grace-1; d=0 end
        if state.pos and d>C.max_move_per_tick then
          v.loud=true
          eq.debug("Heist "..v.instance.." movement violation: "..k.." moved "..d)
        end
        local ring=H.ring(map,pos)
        if ring then state.ring=ring; state.oob=0
        else
          state.oob=state.oob+1
          if state.oob>=C.out_of_bounds_checks then
            pos=map.doors[state.ring]
            c:MovePCInstance(C.zone_ids[v.zone],v.instance,unpack(pos))
            state.oob=0
            state.grace=C.move_grace_ticks
            local best,near
            for i,g in ipairs(v.guards) do
              local m=W.guard(g)
              if m then
                local dist=H.dist(pos,E.pos(m))
                if not best or dist<best then best,near=dist,i end
              end
            end
            if near then H.add(v,near,k,C.oob_suspicion,now) end
          end
        end
        state.pos=pos
        local moving=c:IsMoving() or d>C.move_tolerance
        local cover=false
        if not moving then
          for _,spot in ipairs(map.covers) do
            if H.dist(pos,spot)<=C.cover_radius then cover=true; break end
          end
        end
        local race=c:GetRace()
        if state.broken and race~=state.broken then state.broken=nil end
        local sneak=c:IsHeistSneaking()
        live[k]={pos=pos,ring=state.ring,moving=moving,cover=cover,casting=c:IsCasting(),
          sneak=sneak,hidden=c:IsHeistHidden() and (not moving or sneak),invis=c:GetInvisibleLevel()>0,
          disguise=not state.broken and race~=c:GetBaseRace() and W.listed(C.disguise_race_ids,race)}
      end
    else state.pos=nil end
    if state.dead then total_dead=total_dead+1 end
  end
  if total_dead==#v.crew then v.done="wipe" end
  return live,clients
end
function W.detect(v,live,clients,now)
  local posts=C.maps[v.zone].guards
  local guards={}
  for i,g in ipairs(v.guards) do
    local m=W.guard(g)
    if m then
      guards[i]=m
      g.asleep=m:IsMezzed() or (g.sap or 0)>now
      if g.kind=="sentry" and not g.asleep and now>=(g.turn or 0) then
        local turns=posts[i].headings
        m:GMMove(m:GetX(),m:GetY(),m:GetZ(),turns[g.heading])
        g.heading=g.heading%#turns+1
        g.turn=now+C.guards.sentry.turn_seconds
      end
    end
  end
  for i,m in pairs(guards) do
    local g=v.guards[i]
    local pos=E.pos(m)
    local closest,best
    for id,p in pairs(live) do
      local d=H.dist(pos,p.pos)
      if not best or d<best then best,closest=d,id end
      local angle=0
      if g.kind~="hound" and d<=C.guards[g.kind].range then
        angle=m:CalculateHeadingToTarget(p.pos[1],p.pos[2])-pos[4]
      end
      H.sense(v,i,id,p,d,angle,function() return m:CheckLoS(clients[id]) end,now)
      if v.alarm or v.lockdown then return end
    end
    if C.watcher_sees_mezzed and g.kind=="watcher" then
      local cfg=C.guards.watcher
      local mult=(g.lull or 0)>now and C.lull_mult or 1
      for j,other in pairs(guards) do
        if i~=j and g.ring==v.guards[j].ring then
          local visible=not g.asleep and other:IsMezzed() and H.dist(pos,E.pos(other))<=cfg.range*mult
            and H.cone(pos[4],m:CalculateHeadingToTarget(other:GetX(),other:GetY()),cfg.cone*mult) and m:CheckLoS(other)
          H.observe(v,i,j,closest,visible,C.tick_ms/1000,now)
        end
      end
    end
  end
end
return W
