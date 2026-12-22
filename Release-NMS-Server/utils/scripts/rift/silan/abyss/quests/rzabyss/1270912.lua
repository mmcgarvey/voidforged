-- Watch_Soulbinder (npc_types 1270912) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Watch_Soulbinder.lua; logic in lua_modules/abyss_*.lua.
local N=require("abyss_npcs")
function event_say(e) N.say("binder",e) end
function event_trade(e) N.trade(e) end
