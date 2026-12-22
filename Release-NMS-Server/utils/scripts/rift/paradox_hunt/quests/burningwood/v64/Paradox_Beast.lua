local A=require("paradoxhunt")
function event_damage_taken(e) return A.damage(e) end
function event_death(e) return A.kill(e) end
