-- Rope_Scar (npc_types 1270927) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Rope_Scar.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "scar") end
