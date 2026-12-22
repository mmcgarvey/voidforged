# VF 2026-12-22: run from utils/scripts/rift (the event folders are paradox_hunt and salvage_run).
$plans=@(
    @{dir="paradox_hunt";v=64;module="paradoxhunt";zones="dreadlands swampofnohope burningwood eastwastes firiona overthere";npc="Hunt_Warden Chronal_Trace Paradox_Beast Beast_Part";handlers=@("","function event_say(e) A.trace(e) end","function event_damage_taken(e) return A.damage(e) end`nfunction event_death(e) return A.kill(e) end","function event_damage_taken(e) return A.damage(e) end`nfunction event_death(e) return A.kill(e) end");player="function event_item_click_client(e) return A.snare(e) end"}
    @{dir="salvage_run";v=65;module="salvage";zones="qeynos freportw";npc="Salvage_Warden Scrap_Pile Salvage_Cache Relic_Cache Unmade_Guard Unmade_Citizen Unmade_Captain Unmaker Archivist_of_Endings";handlers=@("","function event_say(e) A.loot(e) end","function event_say(e) A.loot(e) end","function event_say(e) A.loot(e) end");player="function event_zone(e) A.leave(e) end"}
)
foreach($p in $plans){
    $header='local A=require("'+$p.module+'")'
    foreach($z in $p.zones.Split(" ")){
        $d="$($p.dir)/quests/$z/v$($p.v)"
        New-Item -ItemType Directory -Path $d -Force | Out-Null
        @($header,"function event_enter_zone(e) A.enter(e) end","function event_death(e) return A.death(e) end",$p.player) | Set-Content "$d/player.lua"
        $i=0
        foreach($n in $p.npc.Split(" ")){
            $handler=if($i -eq 0){'function event_spawn(e) eq.set_timer("contract",1000) end','function event_timer(e) if e.timer=="contract" then A.tick(e.self) end end'}elseif($i -ge $p.handlers.Count){'function event_death(e) A.kill(e) end'}else{$p.handlers[$i]}
            @($header,$handler) | Set-Content "$d/$n.lua"
            $i++
        }
    }
}
