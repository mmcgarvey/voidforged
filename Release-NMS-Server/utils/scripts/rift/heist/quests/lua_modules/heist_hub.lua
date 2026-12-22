-- lua_modules/heist_hub.lua: Heist on the Herald of Events (thevoida 1210100), no NPC of its own (VF 2026-12-22).
-- The Herald loads this with pcall like exodus_hub and duel_hub: menu_link() adds [Heist] to his hail menu and
-- on_say() takes every line that starts with "heist".
--   heist            the rules and links
--   heist start      leader (or solo) starts a run for the group members near the Herald
--   heist return     back into your running job (dead or zoned out)
--   heist abandon    leave your job for good (forfeit) so you can start another
--   heist runs       GM: open run instances
local C=require("heist_config")
local E=require("heist_entry")
local M={}

local function link(say,text) return "["..eq.say_link(say,true,text).."]" end

function M.menu_link(c)
  if not E.open_to(c) then return nil end
  return link("heist","Heist")
end

local function active(c)
  local id=tonumber(eq.get_data("vf_heist_active_"..c:CharacterID()))
  if not id then return nil end
  local raw=eq.get_data("vf_heist_run_"..id)
  if not raw or raw=="" then return nil end
  return id,raw
end

function M.say(npc,c,sub)
  if not E.open_to(c) then return E.tell(c,"No jobs available right now.") end
  if sub=="start" then return E.start(c,npc) end
  if sub=="return" or sub=="abandon" then
    local id,raw=active(c)
    if not id then return E.tell(c,"You have no job running.") end
    if sub=="abandon" then
      eq.delete_data("vf_heist_active_"..c:CharacterID())
      return E.tell(c,"You walk away from the job. Its take is lost to you.")
    end
    local zone=raw:match('"zone":"(%a+)"')
    local s=zone and C.maps[zone] and C.maps[zone].start
    if not s then return E.tell(c,"That job is gone.") end
    return c:MovePCInstance(C.zone_ids[zone],id,s[1],s[2],s[3],s[4])
  end
  if sub=="runs" and E.gm(c) then
    local list={}
    for zone,_ in pairs(C.zone_ids) do
      for _,id in ipairs(eq.get_instance_ids(zone) or {}) do
        if (eq.get_data("vf_heist_run_"..id) or "")~="" then table.insert(list,zone.." "..id) end
      end
    end
    return E.tell(c,#list==0 and "No open Heist runs." or ("Open Heist runs: "..table.concat(list,", ")))
  end
  E.tell(c,"Slip past the guards, crack the vault and get out through the service exit. The quieter the job, the bigger the cut ("..
    "Chronal Marks). Solo or one group, level "..C.min_level.."+; the leader starts it for everyone within "..C.party_range..".")
  E.tell(c,link("heist start","Start a job").." "..link("heist return","Return").." "..link("heist abandon","Abandon"))
end

function M.on_say(npc,c,message)
  local sub=message:lower():match("^%s*heist%s*(.-)%s*$")
  if not sub then return false end
  M.say(npc,c,sub)
  return true
end

return M
