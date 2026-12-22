-- Watch_Relay_Lever (npc_types 1270923) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Watch_Relay_Lever.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "relay") end
