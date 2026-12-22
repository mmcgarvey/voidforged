-- lua_modules/caravan_hub.lua: Caravan Run on the Herald of Events (thevoida 1210100), no NPC of its own
-- (same pattern as duel_hub / exodus_hub). The Herald loads this with pcall: menu_link() adds [Caravan Run] to his
-- hail menu for players allowed to start one, claim() pays owed marks on any hail, on_say() takes every line that
-- starts with "caravan" (it must run before Seb's handler, which matches "return" anywhere in a line).
local C=require("caravan_config")
local E=require("caravan_entry")
local H={}
function H.menu_link(c)
    if not E.open_to(c) then return nil end
    return "["..eq.say_link("caravan",true,"Caravan Run").."]"
end
function H.claim(c) if C.enabled then E.claim(c) end end
function H.on_say(npc,c,message)
    local msg=message:lower():match("^%s*(caravan.-)%s*$")
    if not msg then return false end
    if C.enabled then E.say({self=npc,other=c,message=msg}) end   -- off: swallow the line so Seb never sees it
    return true
end
return H
