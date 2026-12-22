-- Milestone_Underside (npc_types 1270924) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Milestone_Underside.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "stone") end
