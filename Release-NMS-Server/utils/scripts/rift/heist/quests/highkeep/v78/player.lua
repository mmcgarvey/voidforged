local run=require("heist_run")
event_enter_zone=run.enter
event_death_complete=run.died
event_cast_begin=run.cast
event_damage_given=run.hit
event_payload=run.payload
function event_damage_taken(e) if e.damage>0 then run.interrupt(e) end end
