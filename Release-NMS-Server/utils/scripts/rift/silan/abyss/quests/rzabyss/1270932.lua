-- Shelf_Bend (npc_types 1270932) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Shelf_Bend.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "shelf") end
