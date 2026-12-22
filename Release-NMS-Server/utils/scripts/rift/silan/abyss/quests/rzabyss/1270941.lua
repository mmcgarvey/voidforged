-- Passage_Anchor (npc_types 1270941) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Passage_Anchor.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "anchor") end
local F=require("abyss_fight")
function event_death_complete(e) F.complete(e) end
