-- Sheltered_Bend (npc_types 1270931) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Sheltered_Bend.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "bend") end
