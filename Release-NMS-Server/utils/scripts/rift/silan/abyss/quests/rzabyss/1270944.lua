-- Goo_Mimic (npc_types 1270944) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Goo_Mimic.lua; logic in lua_modules/abyss_*.lua.
local scaling = require("expansion_scaling")
local F=require("abyss_fight")
function event_death_complete(e) F.complete(e) end
function event_spawn(e) scaling.apply(e.self) end
