local run=require("heist_run")
function event_spawn(e) eq.set_timer("watch",require("heist_config").tick_ms) end
event_timer=run.timer
