-- Blocked_Latch (npc_types 1270926) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Blocked_Latch.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "latch") end
