-- Salvage Run SQL generator. Never connects to a database. Run from this folder:
--   luajit content.lua            -> install rehearsal (ends ROLLBACK)
--   luajit content.lua --commit   -> the same SQL ending COMMIT (sql/2026_12_22_02_salvage_run.sql)
--   luajit content.lua --revert   -> removes everything the install adds (sql/2026_12_22_02_salvage_run_undo.sql)
--   luajit content.lua --preview  -> example ids only, never install
-- VF 2026-12-22: ids from salvage_config.lua (CUSTOM_REGISTRY.md).
package.path="quests/lua_modules/?.lua;"..package.path
local S=dofile("../event_content.lua")
local C=require("salvage_config")
local M=require("salvage_maps")
local mode=arg[1]
if mode=="--preview" then
    print("-- Preview only")
    C.first_item,C.first_npc,C.first_spell,C.first_title=912000,912010,61100,32000
end
assert(C.instance_version==65)
local NPCS,ITEMS,SPELLS,TITLES=10,3,2,4

if mode=="--revert" then
    print("-- Salvage Run: remove everything 2026_12_22_02_salvage_run.sql adds. Character buckets sr_* and")
    print("-- vf_contract_* run buckets stay (they expire or can be deleted to remove the event for good).")
    print("START TRANSACTION;")
    S.sql("DELETE FROM npc_types WHERE id BETWEEN %d AND %d;",C.first_npc,C.first_npc+NPCS-1)
    S.sql("DELETE FROM items WHERE id BETWEEN %d AND %d;",C.first_item,C.first_item+ITEMS-1)
    S.sql("DELETE FROM spells_new WHERE id BETWEEN %d AND %d;",C.first_spell,C.first_spell+SPELLS-1)
    S.sql("DELETE FROM titles WHERE title_set BETWEEN %d AND %d;",C.first_title,C.first_title+TITLES-1)
    for _,z in ipairs(C.city_pool) do S.sql("DELETE FROM zone WHERE short_name='%s' AND version=65;",z) end
    print("COMMIT;")
    return
end

S.start("sr",C,NPCS,ITEMS,SPELLS,TITLES)
for _,z in ipairs(C.city_pool) do S.zone(z,65,M[z][1],"Salvage Run") end
local n=C.first_npc
S.npc(n,"Salvage_Warden",127,nil,nil,1,true)
for i,name in ipairs({"Scrap_Pile","Salvage_Cache","Relic_Cache"}) do S.npc(n+i,name,12,nil,nil,3) end
for i,row in ipairs({{"Unmade_Guard",44,65000,400},{"Unmade_Citizen",1,40000,300},{"Unmade_Captain",44,145000,675},
    {"Unmaker",75,220000,850},{"Archivist_of_Endings",3,410000,1150}}) do S.npc(n+3+i,unpack(row)) end
S.npc(n+9,"Extraction_Portal",240,nil,nil,9)
S.item(C.first_item,"Chronal Tether",{icon=2080})
S.item(C.first_item+1,"Timeworn Backpack",{icon=530,slots=256,material=1})
S.item(C.first_item+2,"Visage of the Unmade Guard",{clickeffect=C.first_spell+1,clicktype=1,clicklevel=65,maxcharges=-1})
S.spell(C.first_spell,"Heavy Pockets",2,true,{3},-C.heavy_pockets_snare_pct)
S.spell(C.first_spell+1,"Unmade Guard",600,false,{58},44)
for i,t in ipairs(C.titles) do S.title(C.first_title+i-1,t) end
S.finish(mode=="--commit")
