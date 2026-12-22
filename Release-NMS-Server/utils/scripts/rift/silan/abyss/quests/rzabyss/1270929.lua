-- Resin_House (npc_types 1270929) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Resin_House.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "house") end
