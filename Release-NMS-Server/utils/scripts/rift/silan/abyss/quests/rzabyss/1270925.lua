-- Wet_Resin_Trail (npc_types 1270925) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Wet_Resin_Trail.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "trail") end
