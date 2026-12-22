-- Karavan_Envoy (npc_types 1270915) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Karavan_Envoy.lua; logic in lua_modules/abyss_*.lua.
local N=require("abyss_npcs")
function event_say(e) N.say("karavan",e) end
function event_trade(e) N.trade(e) end
