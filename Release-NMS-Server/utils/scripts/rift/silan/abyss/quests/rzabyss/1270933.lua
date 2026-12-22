-- Sealed_Gate (npc_types 1270933) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Sealed_Gate.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "gate") end
