-- lua_modules/heist_entry.lua: Heist roster, instance creation and run snapshots.
-- VF 2026-12-22: started from the Herald of Events (thevoida 1210100) through heist_hub.lua; no NPC of its own.
local C=require("heist_config")
local H=require("heist")
local json=require("json")
local E={}
function E.tell(c,msg) c:Message(15,"[Heist] "..msg) end
function E.pos(m) return {m:GetX(),m:GetY(),m:GetZ(),m:GetHeading()} end
function E.gm(c) return c:Admin()>=C.gm_min_status end
function E.save(v)
  local ttl=math.max(1,v.deadline+C.instance_padding-os.time())
  eq.set_data("vf_heist_run_"..v.instance,json.encode(v),tostring(ttl))
end
function E.load()
  local id=eq.get_zone_instance_id()
  if id<=0 then return end
  local raw=eq.get_data("vf_heist_run_"..id)
  if not raw or raw=="" then return end
  local ok,v=pcall(json.decode,raw)
  if not ok or type(v)~="table" then return end
  if v.instance==id and C.zone_ids[v.zone]==eq.get_zone_id() and C.instance_versions[v.zone]==eq.get_zone_instance_version() then return v end
end
-- The C++ bridge adds Client:IsHeistHidden(); without the build calling it raises a Lua error
function E.bridge(c)
  if C.bridge_installed~="auto" then return C.bridge_installed==true end
  local ok=pcall(function() return c:IsHeistHidden() end)
  return ok
end
-- Open to this client: switched on and (public, or GM while gm_only / maps not verified)
function E.open_to(c)
  if not C.enabled then return false end
  if (C.gm_only or not C.maps_verified) and not E.gm(c) then return false end
  return true
end
function E.ready(c)
  return E.open_to(c) and E.bridge(c) and C.first_npc>0 and C.first_grid>0
    and C.title_set>0 and C.max_move_per_tick and C.max_move_per_tick>0
    and (C.currency_id>0 or (C.mark_item_id or 0)>0)
    and C.instance_versions.highkeep==78 and C.instance_versions.mistmoore==79
end
-- The leader plus group members near the Herald. Returns the clients, or nil and a reason.
function E.party(c,host)
  if c:IsRaidGrouped() then return nil,"Bring a single group or come alone." end
  local g=c:GetGroup()
  if c:IsGrouped() and g.valid and not g:IsLeader(c) then return nil,"Your group leader needs to ask." end
  local crew={c}
  if c:IsGrouped() and g.valid then
    for i=0,5 do
      local m=g:GetMember(i)
      if m.valid and m:IsClient() and m:GetID()~=c:GetID() and H.dist(E.pos(host),E.pos(m))<=C.party_range then
        table.insert(crew,m:CastToClient())
      end
    end
  end
  if #crew<C.min_group or #crew>C.max_group then return nil,"Check the size of your crew." end
  for _,p in ipairs(crew) do
    if p:GetLevel()<C.min_level or p:IsDead() or p:IsLD() then
      return nil,"Everyone nearby must be alive, connected and level "..C.min_level.." or higher."
    end
    if (eq.get_data("vf_heist_active_"..p:CharacterID()) or "")~="" then
      return nil,p:GetCleanName().." is already on a job."
    end
  end
  return crew
end
-- host = the Herald (the crew's return point). Returns true when a line was handled.
function E.start(c,host)
  if not E.ready(c) or eq.get_zone_id()~=eq.get_zone_id_by_name(C.entry_zone) or eq.get_zone_instance_id()~=0 then
    E.tell(c,"No jobs available right now."); return true
  end
  local crew,why=E.party(c,host)
  if not crew then E.tell(c,why); return true end
  local zone=C.instance_zones[math.random(#C.instance_zones)]
  local seconds=C.run_minutes*60+C.instance_padding
  local id=eq.create_instance(zone,C.instance_versions[zone],seconds)
  if not id or id<=0 then E.tell(c,"The vault is unavailable."); return true end
  local ids={}
  for _,p in ipairs(crew) do
    local char=p:CharacterID()
    eq.assign_to_instance_by_char_id(id,char)
    if not eq.check_instance_by_char_id(id,char) then
      eq.destroy_instance(id); E.tell(c,"Crew assignment failed. Nobody was moved."); return true
    end
    table.insert(ids,char)
  end
  local v=H.new(zone,ids,os.time())
  v.instance=id
  v.home={eq.get_zone_id(),unpack(E.pos(host))}
  E.save(v)
  eq.set_data("nozone_"..id,"1",tostring(seconds))   -- no #zone out of a run (C++ #zone check, as Seb)
  local s=C.maps[zone].start
  for _,p in ipairs(crew) do
    eq.set_data("vf_heist_active_"..p:CharacterID(),tostring(id),tostring(seconds))
    p:MovePCInstance(C.zone_ids[zone],id,s[1],s[2],s[3],s[4])
  end
  return true
end
return E
