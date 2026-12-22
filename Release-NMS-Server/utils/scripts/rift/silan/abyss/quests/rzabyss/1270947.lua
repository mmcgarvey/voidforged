-- Kipesta_Sentry (npc_types 1270947) | We Still Keep the Gate, Abyss of Ichor. GPT script stem Kipesta_Sentry.lua; logic in lua_modules/abyss_*.lua.
local scaling = require("expansion_scaling")
function event_combat(e)
    if e.joined and require("abyss_config").enabled then e.self:Emote("scrapes its wings against the shelf. Claws answer inside the nest.") end
end
function event_spawn(e) scaling.apply(e.self) end
