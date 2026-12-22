local A=require("salvage")
function event_enter_zone(e) A.enter(e) end
function event_death(e) return A.death(e) end
function event_zone(e) A.leave(e) end
