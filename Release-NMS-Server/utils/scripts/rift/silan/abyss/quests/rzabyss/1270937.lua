-- Empty_Signal_Point (npc_types 1270937) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Empty_Signal_Point.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "signal") end
