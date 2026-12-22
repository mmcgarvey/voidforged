-- Floor_Crack (npc_types 1270921) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Floor_Crack.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "floor") end
