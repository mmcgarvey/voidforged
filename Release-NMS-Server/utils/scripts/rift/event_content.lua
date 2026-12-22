-- Shared review-only SQL helpers. Never connect to the database.
-- VF 2026-12-22 (Paradox Hunt + Salvage Run port): npc_types column is hp_regen_rate (hp_regen does not exist);
-- spell text columns and npc lastname are written as '' (a NULL spell text crashed shared_memory at boot on 12-20);
-- spells get classes1-16 = 255 (no class can scribe them); S.finish(commit) ends the transaction.
local S={}
function S.sql(f,...) print(string.format(f,...)) end
function S.start(tag,C,n,i,s,t)
    assert(C.first_item>0 and C.first_npc>0 and C.first_spell>0 and (not t or C.first_title>0),"Reserve all IDs or pass --preview")
    S.guard=tag.."_guard"
    print("START TRANSACTION;")
    S.sql("CREATE TEMPORARY TABLE %s (id INT PRIMARY KEY); INSERT INTO %s VALUES (1);",S.guard,S.guard)
    -- fixed order (pairs order differs between runs; the install file must be reproducible for its md5)
    for _,r in ipairs({{"npc_types",C.first_npc,n},{"items",C.first_item,i},{"spells_new",C.first_spell,s},{"titles",C.first_title,t}}) do
        local table_name,range=r[1],{r[2],r[3]}
        if range[2] then S.check(string.format("EXISTS (SELECT 1 FROM %s WHERE %s BETWEEN %d AND %d)",table_name,table_name=="titles" and "title_set" or "id",range[1],range[1]+range[2]-1)) end
    end
end
function S.check(condition) S.sql("INSERT INTO %s SELECT 1 WHERE %s;",S.guard,condition) end
function S.zone(z,version,pos,name)
    S.check(string.format("(SELECT COUNT(*) FROM zone WHERE short_name='%s' AND version=0)<>1 OR EXISTS (SELECT 1 FROM zone WHERE short_name='%s' AND version=%d) OR EXISTS (SELECT 1 FROM spawn2 WHERE zone='%s' AND version IN (-1,%d))",z,z,version,z,version))
    S.sql([[CREATE TEMPORARY TABLE tmp_%s AS SELECT * FROM zone WHERE short_name='%s' AND version=0;
UPDATE tmp_%s SET id=0,version=%d,long_name='%s',cancombat=1,canbind=0,idle_when_empty=0,safe_x=%f,safe_y=%f,safe_z=%f,zone_exp_multiplier=0;
INSERT INTO zone SELECT * FROM tmp_%s;]],z,z,z,version,name,pos[1],pos[2],pos[3],z)
end
function S.npc(id,name,race,hp,dmg,size,hidden,passive)
    local special=hp and "14,1^17,1^21,1" or "19,1^20,1^24,1^35,1"
    S.sql([[INSERT INTO npc_types (id,name,lastname,level,`class`,race,bodytype,hp,hp_regen_rate,mindmg,maxdmg,runspeed,size,aggroradius,assistradius,npc_faction_id,special_abilities,loottable_id,skip_global_loot,exp_mod,untargetable,show_name)
VALUES (%d,'%s','',65,1,%d,1,%d,0,%d,%d,%.2f,%d,0,0,0,'%s',0,1,0,%d,%d);]],id,name,race,hp or 10000,math.max(1,math.floor((dmg or 1)/4)),dmg or 1,hp and not passive and 1.4 or 0,size or 6,special,hidden and 1 or 0,hidden and 0 or 1)
end
function S.item(id,name,fields)
    local vals={id=id,Name="'"..name:gsub("'","''").."'",icon=504,idfile="'IT63'",itemtype=11,nodrop=0,norent=255,classes=65535,races=65535,stacksize=1,stackable=0,price=0,slots=0,clickeffect=-1}
    for k,v in pairs(fields or {}) do vals[k]=v end
    local keys,vs={},{}
    for k in pairs(vals) do table.insert(keys,k) end
    table.sort(keys)
    for _,k in ipairs(keys) do table.insert(vs,tostring(vals[k])) end
    S.sql("INSERT INTO items (`%s`) VALUES (%s);",table.concat(keys,"`,`"),table.concat(vs,","))
end
function S.spell(id,name,ticks,enemy,spas,value)
    local columns,values={},{}
    for i=1,12 do
        local n=type(value)=="table" and value[i] or value
        table.insert(columns,"effectid"..i..",effect_base_value"..i..",formula"..i)
        table.insert(values,string.format("%d,%d,100",spas[i] or 254,spas[i] and n or 0))
    end
    local classes,never={},{}
    for i=1,16 do table.insert(classes,"classes"..i) table.insert(never,"255") end
    S.sql("INSERT INTO spells_new (id,name,player_1,teleport_zone,you_cast,other_casts,cast_on_you,cast_on_other,spell_fades,goodEffect,targettype,`range`,buffdurationformula,buffduration,resisttype,mana,cast_time,%s,%s) VALUES (%d,'%s','','','','','','','',%d,%d,200,%d,%d,0,0,0,%s,%s);",
        table.concat(columns,","),table.concat(classes,","),id,(name:gsub("'","''")),enemy and 0 or 1,enemy and 5 or 6,ticks>0 and 11 or 0,ticks,table.concat(values,","),table.concat(never,","))
end
function S.title(id,name)
    S.sql([[INSERT INTO titles (skill_id,min_skill_value,max_skill_value,min_aa_points,max_aa_points,`class`,gender,char_id,status,item_id,prefix,suffix,title_set)
VALUES (-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,'','%s',%d);]],name:gsub("'","''"),id)
end
function S.finish(commit) print(commit and "COMMIT;" or "ROLLBACK;") end
return S
