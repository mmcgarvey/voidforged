-- Paradox Hunt SQL generator. Never connects to a database. Run from this folder:
--   luajit content.lua            -> install rehearsal (ends ROLLBACK)
--   luajit content.lua --commit   -> the same SQL ending COMMIT (sql/2026_12_22_01_paradox_hunt.sql)
--   luajit content.lua --revert   -> removes everything the install adds (sql/2026_12_22_01_paradox_hunt_undo.sql)
--   luajit content.lua --preview  -> example ids only, never install
-- VF 2026-12-22: ids from paradoxhunt_config.lua (CUSTOM_REGISTRY.md); 10 spells (+9 = the Chronal Snare's
-- no-op click spell: the client only sends an item click for an item with a click effect); armor is itemtype 10.
package.path="quests/lua_modules/?.lua;"..package.path
local S=dofile("../event_content.lua")
local C=require("paradoxhunt_config")
local M=require("paradoxhunt_maps")
local mode=arg[1]
if mode=="--preview" then
    print("-- Preview only")
    C.first_item,C.first_npc,C.first_spell,C.first_title=913000,913100,61200,32010
end
assert(C.instance_version==64)
local NPCS,ITEMS,SPELLS,TITLES=12,56,10,9
local short={"Velkaroth","Ssyrix","Siegebeetle","Frostmaw","Nocgraveth","Ashen Wyrm"}
local scourge={"Velkaroth","Ssyrix","the Siegebeetle","Frostmaw","Nocgraveth","the Ashen Wyrm"}
-- VF 12-22 user's look picks (Drive doc "Glamours ... Paradox Hunter armor list"): material 1 leather, 2 chain,
-- 3 plate; tint stored as 0xFF000000 | RGB (same as gen_class_sets.py). Where the doc gave two materials the first is used.
local looks={
    {3,0x9B875B},   -- Velkaroth: plate (or leather 1), deep bone / aged ochre
    {2,0x2E6F40},   -- Ssyrix: chain (or cloth 0), venom emerald / dark moss
    {3,0x8B4513},   -- Siegebeetle: plate, burnished bronze / charred ember
    {2,0x78B7D0},   -- Frostmaw: chain (or plate 3), glacial ice blue
    {3,0x6E1423},   -- Nocgraveth: plate, discordant crimson / obsidian
    {3,0x5A5A60},   -- Ashen Wyrm: plate, ashen slate
}

if mode=="--revert" then
    print("-- Paradox Hunt: remove everything 2026_12_22_01_paradox_hunt.sql adds. Character buckets ph_* and")
    print("-- vf_contract_hunt_pay_* stay (delete them only to remove the event for good); items already handed")
    print("-- out stay in inventories until deleted from the items table below.")
    print("START TRANSACTION;")
    S.sql("DELETE FROM npc_types WHERE id BETWEEN %d AND %d;",C.first_npc,C.first_npc+NPCS-1)
    S.sql("DELETE FROM items WHERE id BETWEEN %d AND %d;",C.first_item,C.first_item+ITEMS-1)
    S.sql("DELETE FROM spells_new WHERE id BETWEEN %d AND %d;",C.first_spell,C.first_spell+SPELLS-1)
    S.sql("DELETE FROM titles WHERE title_set BETWEEN %d AND %d;",C.first_title,C.first_title+TITLES-1)
    for _,key in ipairs(C.order) do S.sql("DELETE FROM zone WHERE short_name='%s' AND version=64;",C.beasts[key].zone) end
    print("COMMIT;")
    return
end

S.start("ph",C,NPCS,ITEMS,SPELLS,TITLES)
local n=C.first_npc
S.npc(n,"Hunt_Warden",127,nil,nil,1,true)
S.npc(n+1,"Chronal_Trace",12,nil,nil,3)
for j=1,3 do S.npc(n+7+j,"Beast_Part",75,C.part_hp,1,4,false,true) end
S.npc(n+11,"Paradox_Scavenger",42,38000,340,4)
for j,t in ipairs(C.titles) do S.title(C.first_title+j-1,t) end
for i,key in ipairs(C.order) do
    local z=C.beasts[key].zone
    local name=short[i]
    S.zone(z,64,M[z][1],"Paradox Hunt")
    S.npc(n+1+i,"Paradox_Beast",C.races[i],C.beast_hp,C.hit,15)
    local resist=({"fr","pr","mr","cr","dr","fr"})[i]
    S.sql("UPDATE npc_types SET %s=200,ac=%d WHERE id=%d;",resist,i==3 and 1500 or 700,n+1+i)
    for j,p in ipairs({"Hide","Horn","Tail","Wing"}) do S.item(C.first_item+4*(i-1)+j-1,name.." "..p) end
    for j,piece in ipairs(C.pieces) do
        local id=C.first_item+26+5*(i-1)+j-1
        if j==5 then
            S.spell(C.first_spell+i-1,"Visage of "..name,600,false,{58},C.races[i])
            S.item(id,"Visage of "..name,{clickeffect=C.first_spell+i-1,clicktype=1,clicklevel=65,maxcharges=-1})
        else
            -- VF 12-22 user: hunter armor is cosmetic (no AC, stats or resists); a look piece for glamour
            local fields={itemtype=10,slots=({4,131072,128,262144})[j],material=looks[i][1],
                color=0xFF000000+looks[i][2]}
            S.item(id,name.." Hunter "..({"Helm","Breastplate","Sleeves","Leggings"})[j],fields)
        end
    end
    S.title(C.first_title+2+i,"Scourge of "..scourge[i])
end
S.item(C.first_item+24,"Paradox Gem",{icon=2080})
S.item(C.first_item+25,"Chronal Snare",{icon=2081,clickeffect=C.first_spell+9,clicktype=1,clicklevel=1,maxcharges=-1})
S.spell(C.first_spell+6,"Coil Venom",3,true,{0},-550)
S.spell(C.first_spell+7,"Chronal Restraint",1,true,{99},1)
S.spell(C.first_spell+8,"Ash Cloud",1,true,{20},1)
S.spell(C.first_spell+9,"Chronal Snare",0,false,{},0)
S.finish(mode=="--commit")
