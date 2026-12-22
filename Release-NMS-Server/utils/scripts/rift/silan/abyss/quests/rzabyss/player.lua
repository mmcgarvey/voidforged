-- Abyss of Ichor player script.
--  * Hailstone-only gate (lua_modules/hailstone_gate.lua), as every Ryzom zone.
--  * Entry needs level 65, a Rift 500 clear AND the Ichor Passage Flag (the Witherings' "The Other Side of the Oath",
--    bucket wither_ichor_passage_flag); others go back to the Void hub. GMs (80+) pass.
--  * No walk-through gates: the Ichor guide at the Witherings descent is the way in (closed until the Abyss quest is wired).
local gate = require("hailstone_gate")
local rift = require("rift_core")

local MIN_LEVEL, MIN_RIFT = 65, 500

local function allowed(c)
    return c:Admin() >= 80 or (c:GetLevel() >= MIN_LEVEL and rift.get_deepest(c:CharacterID()) >= MIN_RIFT
        and c:GetBucket("wither_ichor_passage_flag") == "1")
end

function event_enter_zone(e)
    local c = e.self
    if not allowed(c) then
        c:Message(13, "The patrol rope goes slack. The Abyss of Ichor opens only to level " .. MIN_LEVEL ..
            " champions who have cleared Rift " .. MIN_RIFT .. " and carry the Ichor Passage Flag.")
        eq.set_timer("abyss_reject", 1000, c)
        return
    end
    gate.enter(e)
end

function event_timer(e)
    if e.timer == "abyss_reject" then
        eq.stop_timer("abyss_reject", e.self)
        e.self:MovePC(rift.HUB_ZONE_ID, rift.HUB_X, rift.HUB_Y, rift.HUB_Z, rift.HUB_H)
        return
    end
    gate.timer(e)
end
