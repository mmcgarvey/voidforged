START TRANSACTION;
CREATE TEMPORARY TABLE sr_guard (id INT PRIMARY KEY); INSERT INTO sr_guard VALUES (1);
INSERT INTO sr_guard SELECT 1 WHERE EXISTS (SELECT 1 FROM npc_types WHERE id BETWEEN 1210900 AND 1210909);
INSERT INTO sr_guard SELECT 1 WHERE EXISTS (SELECT 1 FROM items WHERE id BETWEEN 985100 AND 985102);
INSERT INTO sr_guard SELECT 1 WHERE EXISTS (SELECT 1 FROM spells_new WHERE id BETWEEN 44990 AND 44991);
INSERT INTO sr_guard SELECT 1 WHERE EXISTS (SELECT 1 FROM titles WHERE title_set BETWEEN 300710 AND 300713);
INSERT INTO sr_guard SELECT 1 WHERE (SELECT COUNT(*) FROM zone WHERE short_name='qeynos' AND version=0)<>1 OR EXISTS (SELECT 1 FROM zone WHERE short_name='qeynos' AND version=65) OR EXISTS (SELECT 1 FROM spawn2 WHERE zone='qeynos' AND version IN (-1,65));
CREATE TEMPORARY TABLE tmp_qeynos AS SELECT * FROM zone WHERE short_name='qeynos' AND version=0;
UPDATE tmp_qeynos SET id=0,version=65,long_name='Salvage Run',cancombat=1,canbind=0,idle_when_empty=0,safe_x=-100.000000,safe_y=-36.000000,safe_z=2.200000,zone_exp_multiplier=0;
INSERT INTO zone SELECT * FROM tmp_qeynos;
INSERT INTO sr_guard SELECT 1 WHERE (SELECT COUNT(*) FROM zone WHERE short_name='freportw' AND version=0)<>1 OR EXISTS (SELECT 1 FROM zone WHERE short_name='freportw' AND version=65) OR EXISTS (SELECT 1 FROM spawn2 WHERE zone='freportw' AND version IN (-1,65));
CREATE TEMPORARY TABLE tmp_freportw AS SELECT * FROM zone WHERE short_name='freportw' AND version=0;
UPDATE tmp_freportw SET id=0,version=65,long_name='Salvage Run',cancombat=1,canbind=0,idle_when_empty=0,safe_x=92.000000,safe_y=-420.000000,safe_z=2.000000,zone_exp_multiplier=0;
INSERT INTO zone SELECT * FROM tmp_freportw;
INSERT INTO npc_types (id,name,lastname,level,`class`,race,bodytype,hp,hp_regen_rate,mindmg,maxdmg,runspeed,size,aggroradius,assistradius,npc_faction_id,special_abilities,loottable_id,skip_global_loot,exp_mod,untargetable,show_name)
VALUES (1210900,'Salvage_Warden','',65,1,127,1,10000,0,1,1,0.00,1,0,0,0,'19,1^20,1^24,1^35,1',0,1,0,1,0);
INSERT INTO npc_types (id,name,lastname,level,`class`,race,bodytype,hp,hp_regen_rate,mindmg,maxdmg,runspeed,size,aggroradius,assistradius,npc_faction_id,special_abilities,loottable_id,skip_global_loot,exp_mod,untargetable,show_name)
VALUES (1210901,'Scrap_Pile','',65,1,12,1,10000,0,1,1,0.00,3,0,0,0,'19,1^20,1^24,1^35,1',0,1,0,0,1);
INSERT INTO npc_types (id,name,lastname,level,`class`,race,bodytype,hp,hp_regen_rate,mindmg,maxdmg,runspeed,size,aggroradius,assistradius,npc_faction_id,special_abilities,loottable_id,skip_global_loot,exp_mod,untargetable,show_name)
VALUES (1210902,'Salvage_Cache','',65,1,12,1,10000,0,1,1,0.00,3,0,0,0,'19,1^20,1^24,1^35,1',0,1,0,0,1);
INSERT INTO npc_types (id,name,lastname,level,`class`,race,bodytype,hp,hp_regen_rate,mindmg,maxdmg,runspeed,size,aggroradius,assistradius,npc_faction_id,special_abilities,loottable_id,skip_global_loot,exp_mod,untargetable,show_name)
VALUES (1210903,'Relic_Cache','',65,1,12,1,10000,0,1,1,0.00,3,0,0,0,'19,1^20,1^24,1^35,1',0,1,0,0,1);
INSERT INTO npc_types (id,name,lastname,level,`class`,race,bodytype,hp,hp_regen_rate,mindmg,maxdmg,runspeed,size,aggroradius,assistradius,npc_faction_id,special_abilities,loottable_id,skip_global_loot,exp_mod,untargetable,show_name)
VALUES (1210904,'Unmade_Guard','',65,1,44,1,65000,0,100,400,1.40,6,0,0,0,'14,1^17,1^21,1',0,1,0,0,1);
INSERT INTO npc_types (id,name,lastname,level,`class`,race,bodytype,hp,hp_regen_rate,mindmg,maxdmg,runspeed,size,aggroradius,assistradius,npc_faction_id,special_abilities,loottable_id,skip_global_loot,exp_mod,untargetable,show_name)
VALUES (1210905,'Unmade_Citizen','',65,1,1,1,40000,0,75,300,1.40,6,0,0,0,'14,1^17,1^21,1',0,1,0,0,1);
INSERT INTO npc_types (id,name,lastname,level,`class`,race,bodytype,hp,hp_regen_rate,mindmg,maxdmg,runspeed,size,aggroradius,assistradius,npc_faction_id,special_abilities,loottable_id,skip_global_loot,exp_mod,untargetable,show_name)
VALUES (1210906,'Unmade_Captain','',65,1,44,1,145000,0,168,675,1.40,6,0,0,0,'14,1^17,1^21,1',0,1,0,0,1);
INSERT INTO npc_types (id,name,lastname,level,`class`,race,bodytype,hp,hp_regen_rate,mindmg,maxdmg,runspeed,size,aggroradius,assistradius,npc_faction_id,special_abilities,loottable_id,skip_global_loot,exp_mod,untargetable,show_name)
VALUES (1210907,'Unmaker','',65,1,75,1,220000,0,212,850,1.40,6,0,0,0,'14,1^17,1^21,1',0,1,0,0,1);
INSERT INTO npc_types (id,name,lastname,level,`class`,race,bodytype,hp,hp_regen_rate,mindmg,maxdmg,runspeed,size,aggroradius,assistradius,npc_faction_id,special_abilities,loottable_id,skip_global_loot,exp_mod,untargetable,show_name)
VALUES (1210908,'Archivist_of_Endings','',65,1,3,1,410000,0,287,1150,1.40,6,0,0,0,'14,1^17,1^21,1',0,1,0,0,1);
INSERT INTO npc_types (id,name,lastname,level,`class`,race,bodytype,hp,hp_regen_rate,mindmg,maxdmg,runspeed,size,aggroradius,assistradius,npc_faction_id,special_abilities,loottable_id,skip_global_loot,exp_mod,untargetable,show_name)
VALUES (1210909,'Extraction_Portal','',65,1,240,1,10000,0,1,1,0.00,9,0,0,0,'19,1^20,1^24,1^35,1',0,1,0,0,1);
INSERT INTO items (`Name`,`classes`,`clickeffect`,`icon`,`id`,`idfile`,`itemtype`,`nodrop`,`norent`,`price`,`races`,`slots`,`stackable`,`stacksize`) VALUES ('Chronal Tether',65535,-1,2080,985100,'IT63',11,0,255,0,65535,0,0,1);
INSERT INTO items (`Name`,`classes`,`clickeffect`,`icon`,`id`,`idfile`,`itemtype`,`material`,`nodrop`,`norent`,`price`,`races`,`slots`,`stackable`,`stacksize`) VALUES ('Timeworn Backpack',65535,-1,530,985101,'IT63',11,1,0,255,0,65535,256,0,1);
INSERT INTO items (`Name`,`classes`,`clickeffect`,`clicklevel`,`clicktype`,`icon`,`id`,`idfile`,`itemtype`,`maxcharges`,`nodrop`,`norent`,`price`,`races`,`slots`,`stackable`,`stacksize`) VALUES ('Visage of the Unmade Guard',65535,44991,65,1,504,985102,'IT63',11,-1,0,255,0,65535,0,0,1);
INSERT INTO spells_new (id,name,player_1,teleport_zone,you_cast,other_casts,cast_on_you,cast_on_other,spell_fades,goodEffect,targettype,`range`,buffdurationformula,buffduration,resisttype,mana,cast_time,effectid1,effect_base_value1,formula1,effectid2,effect_base_value2,formula2,effectid3,effect_base_value3,formula3,effectid4,effect_base_value4,formula4,effectid5,effect_base_value5,formula5,effectid6,effect_base_value6,formula6,effectid7,effect_base_value7,formula7,effectid8,effect_base_value8,formula8,effectid9,effect_base_value9,formula9,effectid10,effect_base_value10,formula10,effectid11,effect_base_value11,formula11,effectid12,effect_base_value12,formula12,classes1,classes2,classes3,classes4,classes5,classes6,classes7,classes8,classes9,classes10,classes11,classes12,classes13,classes14,classes15,classes16) VALUES (44990,'Heavy Pockets','','','','','','','',0,5,200,11,2,0,0,0,3,-15,100,254,0,100,254,0,100,254,0,100,254,0,100,254,0,100,254,0,100,254,0,100,254,0,100,254,0,100,254,0,100,254,0,100,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255);
INSERT INTO spells_new (id,name,player_1,teleport_zone,you_cast,other_casts,cast_on_you,cast_on_other,spell_fades,goodEffect,targettype,`range`,buffdurationformula,buffduration,resisttype,mana,cast_time,effectid1,effect_base_value1,formula1,effectid2,effect_base_value2,formula2,effectid3,effect_base_value3,formula3,effectid4,effect_base_value4,formula4,effectid5,effect_base_value5,formula5,effectid6,effect_base_value6,formula6,effectid7,effect_base_value7,formula7,effectid8,effect_base_value8,formula8,effectid9,effect_base_value9,formula9,effectid10,effect_base_value10,formula10,effectid11,effect_base_value11,formula11,effectid12,effect_base_value12,formula12,classes1,classes2,classes3,classes4,classes5,classes6,classes7,classes8,classes9,classes10,classes11,classes12,classes13,classes14,classes15,classes16) VALUES (44991,'Unmade Guard','','','','','','','',1,6,200,11,600,0,0,0,58,44,100,254,0,100,254,0,100,254,0,100,254,0,100,254,0,100,254,0,100,254,0,100,254,0,100,254,0,100,254,0,100,254,0,100,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255);
INSERT INTO titles (skill_id,min_skill_value,max_skill_value,min_aa_points,max_aa_points,`class`,gender,char_id,status,item_id,prefix,suffix,title_set)
VALUES (-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,'','Salvager',300710);
INSERT INTO titles (skill_id,min_skill_value,max_skill_value,min_aa_points,max_aa_points,`class`,gender,char_id,status,item_id,prefix,suffix,title_set)
VALUES (-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,'','Last One Out',300711);
INSERT INTO titles (skill_id,min_skill_value,max_skill_value,min_aa_points,max_aa_points,`class`,gender,char_id,status,item_id,prefix,suffix,title_set)
VALUES (-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,'','Archivist''s End',300712);
INSERT INTO titles (skill_id,min_skill_value,max_skill_value,min_aa_points,max_aa_points,`class`,gender,char_id,status,item_id,prefix,suffix,title_set)
VALUES (-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,'','All In',300713);
ROLLBACK;
