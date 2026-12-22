-- Zebuxoruks_Hand (npc_types 1270945) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Zebuxoruks_Hand.lua; logic in lua_modules/abyss_*.lua.
local scaling = require("expansion_scaling")
local F=require("abyss_fight")
function event_death_complete(e) F.complete(e) end
function event_timer(e) F.timer(e) end
function event_killed_merit(e) F.merit(e) end
function event_spawn(e) scaling.apply(e.self) F.spawn(e) end
function event_hp(e) F.hp(e) end
