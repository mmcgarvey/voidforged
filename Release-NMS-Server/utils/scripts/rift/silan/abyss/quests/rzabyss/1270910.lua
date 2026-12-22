-- Keeper_Seli (npc_types 1270910) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Keeper_Seli.lua; logic in lua_modules/abyss_*.lua.
local N=require("abyss_npcs")
function event_say(e) N.say("seli",e) end
function event_trade(e) N.trade(e) end
