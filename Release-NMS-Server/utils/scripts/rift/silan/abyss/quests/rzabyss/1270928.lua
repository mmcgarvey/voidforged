-- Relay_Lens (npc_types 1270928) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Relay_Lens.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "glass") end
