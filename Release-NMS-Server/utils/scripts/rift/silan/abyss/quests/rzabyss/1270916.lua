-- Spearholder_Ren (npc_types 1270916) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Spearholder_Ren.lua; logic in lua_modules/abyss_*.lua.
local N=require("abyss_npcs")
function event_say(e) N.say("ren",e) end
function event_trade(e) N.trade(e) end
