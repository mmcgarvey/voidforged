local A=require("paradoxhunt")
function event_enter_zone(e) A.enter(e) end
function event_death(e) return A.death(e) end
function event_item_click_client(e) return A.snare(e) end
