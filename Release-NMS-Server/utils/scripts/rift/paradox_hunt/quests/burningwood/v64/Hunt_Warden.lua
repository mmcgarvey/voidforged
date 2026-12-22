local A=require("paradoxhunt")
function event_spawn(e) eq.set_timer("contract",1000) end
function event_timer(e) if e.timer=="contract" then A.tick(e.self) end end
