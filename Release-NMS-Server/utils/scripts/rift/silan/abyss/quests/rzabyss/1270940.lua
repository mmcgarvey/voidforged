-- Visible_Chain (npc_types 1270940) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Visible_Chain.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "chain") end
local F=require("abyss_fight")
function event_death_complete(e) F.complete(e) end
function event_timer(e) F.timer(e) end
