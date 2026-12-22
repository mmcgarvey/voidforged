-- lua_modules/library_hub.lua: The Hollow Library on the Herald of Leisure (npc 1210303, Bazaar), the shared host for
-- no-level events (user 2026-12-22: no Curator NPC of its own). The Herald loads this with pcall, like Duel of Echoes
-- on the Herald of Events: menu_line() adds the library to his "non-combat events" answer, on_say() takes every line
-- that starts with "library" (and "hollow library"). Everything else stays with the angling hub.
local C=require("hollow_library_config")
local L={}

local function open_to(c) return C.enabled and (not C.gm_only or c:Admin()>=C.gm_status_min) end

-- One line for the Herald's event list, or nil while the library is closed to this player
function L.menu_line(c)
    if not open_to(c) then return nil end
    return "The Hollow Library: put torn lore pages back on the right shelves. No level needed, no fighting, a new set "..
        "every week, paid in Chronal Marks. Ask about the ["..eq.say_link("hollow library",false,"hollow library").."]."
end

-- true when the line was the library's
function L.on_say(npc,c,message)
    local m=message:lower()
    local sub=m:match("^%s*library%s*(.-)%s*$")
    if not sub and m:match("^%s*hollow library%s*$") then sub="" end
    if not sub then return false end
    if not open_to(c) then
        c:Message(15,"[Hollow Library] The stacks are being catalogued. Come back soon.")
        return true
    end
    if sub=="" then sub="progress" end
    require("hollow_library.event").host{self=npc,other=c,message=sub}
    return true
end

return L
