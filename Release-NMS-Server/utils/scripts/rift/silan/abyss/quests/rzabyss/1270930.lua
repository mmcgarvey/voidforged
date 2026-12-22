-- Live_Root (npc_types 1270930) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Live_Root.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "root") end
