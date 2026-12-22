-- Patrol_Survivor (npc_types 1270917) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Patrol_Survivor.lua; logic in lua_modules/abyss_*.lua.
local N=require("abyss_npcs")
function event_say(e) N.say("survivor",e) end
function event_trade(e) N.trade(e) end
