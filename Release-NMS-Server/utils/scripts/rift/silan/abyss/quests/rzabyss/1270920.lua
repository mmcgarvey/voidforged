-- Muffled_Bell (npc_types 1270920) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Muffled_Bell.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "bell") end
