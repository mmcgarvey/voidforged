-- Dispatch_Recording (npc_types 1270934) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Dispatch_Recording.lua; logic in lua_modules/abyss_*.lua.
local Q=require("abyss_core")
function event_say(e) Q.marker(e, "dispatch") end
