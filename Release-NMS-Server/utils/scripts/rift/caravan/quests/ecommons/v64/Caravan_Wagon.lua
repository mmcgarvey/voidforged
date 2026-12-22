local run=require("caravan_run")
function event_spawn(e) eq.set_timer("caravan",require("caravan_config").tick_ms) end
event_timer=run.timer
event_damage_taken=run.hit
event_say=run.say
