-- Kami_Envoy (npc_types 1270914) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Kami_Envoy.lua; logic in lua_modules/abyss_*.lua.
local N=require("abyss_npcs")
function event_say(e) N.say("kami",e) end
function event_trade(e) N.trade(e) end
