-- Ren_at_the_Watch (npc_types 1270913) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Ren_at_the_Watch.lua; logic in lua_modules/abyss_*.lua.
local N=require("abyss_npcs")
function event_say(e) N.say("watch_ren",e) end
function event_trade(e) N.trade(e) end
