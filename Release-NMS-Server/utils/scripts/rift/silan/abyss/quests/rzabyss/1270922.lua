-- Evacuation_Exit (npc_types 1270922) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Evacuation_Exit.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "exit") end
