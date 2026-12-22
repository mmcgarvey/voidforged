-- Root_Brace (npc_types 1270935) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Root_Brace.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "brace") end
