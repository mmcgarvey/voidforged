-- vfhollow (zone 940) player events. Hailstone-only zone (rule 2026-12-03): hailstone_gate sends a RoF2 client
-- back to the Void hub a few seconds after zone-in; GMs (80+) pass.
local H=require("hollow_library.event")
local gate=require("hailstone_gate")
function event_enter_zone(e)
    gate.enter(e)
    H.enter(e.self)
end
function event_timer(e) gate.timer(e) end
function event_zone(e) H.leave(e.self) end
function event_item_click_client(e) return H.click(e.self,e.item_id) end
