-- Ascent_Guide (npc_types 1270911) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Ascent_Guide.lua; logic in lua_modules/abyss_*.lua.
local N=require("abyss_npcs")
function event_say(e) N.say("guide",e) end
function event_trade(e) N.trade(e) end
