"""We Still Keep the Gate (Abyss of Ichor, zone 915): writes abyss_quest.sql and custom_looks_abyss_quest.tsv.

npc_types 1270910-1270947, spawn groups named rzabyss_quest_*. No quest items (the lamp, recording and roll are
character buckets, abyss_*). GPT drafted the story and Lua (Ryzom folder, STORY_TASKS Task 6); Claude placed it.
Points sit on or beside live Abyss spawn points (abyss_points.tsv); the cave floor is flat (~62).
Fight NPCs (chain, anchor, Mason, adds, Hand) get npc_types only: lua_modules/abyss_fight.lua spawns them.
Removes Abyss fauna (groups 'abyss_*') inside CLEAR and clears rzabyss's zone_state_spawns: apply with the zone shut down.
gen_abyss_spawns.py keeps the same areas clear (KEEP_CLEAR) and only deletes npc_types 1270000-1270899.
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ZONE = 'rzabyss'

STATS = {   # same table as gen_abyss_spawns.py
    69: (55000, 190, 770, 330, 230, 46),
    70: (60000, 200, 810, 340, 240, 48),
    71: (195000, 230, 1000, 360, 280, 66),
}
COMBAT_TEMPLATE = 1230052
TALK_TEMPLATE = 1230998

NPCS = {   # id: name, race, level, hp override, size, template, lastname   (script stem in quests/rzabyss/<id>.lua)
    1270910: ('Keeper_Seli', 10402, 70, None, 0, TALK_TEMPLATE, ''),
    1270911: ('Ascent_Guide', 10406, 70, None, 0, TALK_TEMPLATE, ''),
    1270912: ('Watch_Soulbinder', 10401, 70, None, 0, TALK_TEMPLATE, ''),
    1270913: ('Ren', 10400, 70, None, 0, TALK_TEMPLATE, 'Spearholder'),          # at the Last Watch (watch_ren)
    1270914: ('Kami_Envoy', 10411, 70, None, 0, TALK_TEMPLATE, ''),              # Borrowed Road
    1270915: ('Karavan_Envoy', 10412, 70, None, 0, TALK_TEMPLATE, ''),           # Glass Walk
    1270916: ('Spearholder_Ren', 10400, 70, None, 0, TALK_TEMPLATE, ''),         # Muster Hollow
    1270917: ('Patrol_Survivor', 10401, 70, None, 0, TALK_TEMPLATE, ''),
    1270918: ('Kami_Envoy', 10411, 70, None, 0, TALK_TEMPLATE, 'Binding Gate'),
    1270919: ('Karavan_Envoy', 10412, 70, None, 0, TALK_TEMPLATE, 'Binding Gate'),
    # prop markers (hail = click). Only props shipped in step 47 (10308-10314).
    1270920: ('Muffled_Bell', 10308, 70, None, 0, TALK_TEMPLATE, ''),
    1270921: ('Floor_Crack', 10314, 70, None, 0, TALK_TEMPLATE, ''),
    1270922: ('Evacuation_Exit', 10308, 70, None, 0, TALK_TEMPLATE, ''),
    1270923: ('Watch_Relay_Lever', 10310, 70, None, 0, TALK_TEMPLATE, ''),
    1270924: ('Milestone_Underside', 10308, 70, None, 0, TALK_TEMPLATE, ''),
    1270925: ('Wet_Resin_Trail', 10308, 70, None, 0, TALK_TEMPLATE, ''),
    1270926: ('Blocked_Latch', 10310, 70, None, 0, TALK_TEMPLATE, ''),
    1270927: ('Rope_Scar', 10308, 70, None, 0, TALK_TEMPLATE, ''),
    1270928: ('Relay_Lens', 10311, 70, None, 0, TALK_TEMPLATE, ''),
    1270929: ('Resin_House', 10310, 70, None, 0, TALK_TEMPLATE, ''),
    1270930: ('Live_Root', 10308, 70, None, 0, TALK_TEMPLATE, ''),
    1270931: ('Sheltered_Bend', 10309, 70, None, 0, TALK_TEMPLATE, ''),
    1270932: ('Shelf_Bend', 10309, 70, None, 0, TALK_TEMPLATE, ''),
    1270933: ('Sealed_Gate', 10308, 70, None, 0, TALK_TEMPLATE, ''),
    1270934: ('Dispatch_Recording', 10312, 70, None, 0, TALK_TEMPLATE, ''),
    1270935: ('Root_Brace', 10308, 70, None, 0, TALK_TEMPLATE, ''),
    1270936: ('Return_Lens', 10311, 70, None, 0, TALK_TEMPLATE, ''),
    1270937: ('Empty_Signal_Point', 10309, 70, None, 0, TALK_TEMPLATE, ''),
    # spawned by abyss_fight.lua only
    1270940: ('Visible_Chain', 10314, 70, None, 0, TALK_TEMPLATE, ''),           # noncombat prop, fight controller
    1270941: ('Passage_Anchor', 10308, 70, None, 0, TALK_TEMPLATE, ''),          # noncombat prop at the retreat point
    1270942: ('The_Mason_Below', 10004, 71, 400000, 0, COMBAT_TEMPLATE, ''),     # Kitin Queen model
    1270943: ('a_Kipee_resin_carrier', 10246, 69, 15000, 0, COMBAT_TEMPLATE, ''),
    1270944: ('a_Goo_mimic', 10400, 70, 24000, 0, COMBAT_TEMPLATE, ''),        # a patrol coat; the name gives it away
    1270945: ('Zebuxoruks_Hand', 10032, 71, 600000, 6, COMBAT_TEMPLATE, ''),    # Goo Kitinocto, placeholder look
    1270946: ('a_Kirosta_gate_guard', 10206, 70, 30000, 0, COMBAT_TEMPLATE, ''),
    # static flavour: warns the nest when pulled (Kipesta stand-in, same as the desert)
    1270947: ('a_Kipesta_sentry', 10206, 70, None, 2, COMBAT_TEMPLATE, ''),
}

W = (-192.8, 1471.5, 63.3)   # Last Watch = zone-in safe point
SPAWNS = [  # group, npc, (x, y, z, heading), respawn, variance
    ('seli', 1270910, (-205.0, 1490.0, 63.3, 128), 60, 0),
    ('guide', 1270911, (-212.0, 1455.0, 63.3, 128), 60, 0),
    ('soulbinder', 1270912, (-232.0, 1478.0, 63.3, 128), 60, 0),
    ('watch_ren', 1270913, (-178.0, 1495.0, 63.3, 256), 60, 0),
    ('bell', 1270920, (-218.0, 1502.0, 63.3, 0), 60, 0),
    ('floor', 1270921, (-192.0, 1448.0, 63.3, 0), 60, 0),
    ('exit', 1270922, (-245.0, 1440.0, 63.3, 0), 60, 0),
    ('relay', 1270923, (-198.0, 1512.0, 63.3, 0), 60, 0),
    ('stone', 1270924, (-154.0, 976.0, 60.7, 0), 60, 0),                 # Resin Shelf
    ('sentry_1', 1270947, (-261.0, 1074.0, 63.8, 0), 600, 120),
    ('sentry_2', 1270947, (-83.0, 954.0, 62.0, 0), 600, 120),
    ('trail', 1270925, (-34.0, 876.0, 63.2, 0), 60, 0),
    ('latch', 1270926, (49.0, 695.0, 71.7, 0), 60, 0),                   # patrol door
    ('kami', 1270914, (-929.0, 241.0, 62.2, 128), 60, 0),               # Borrowed Road
    ('scar', 1270927, (-912.0, 255.0, 62.2, 0), 60, 0),
    ('karavan', 1270915, (860.0, 51.0, 61.9, 384), 60, 0),              # Glass Walk
    ('glass', 1270928, (875.0, 66.0, 61.9, 0), 60, 0),
    ('house', 1270929, (607.0, 400.0, 57.3, 0), 60, 0),
    ('ren', 1270916, (17.0, -188.0, 61.9, 256), 60, 0),                 # Muster Hollow
    ('survivor_1', 1270917, (-22.0, -307.0, 62.1, 0), 60, 0),
    ('survivor_2', 1270917, (151.0, -198.0, 61.9, 384), 60, 0),
    ('survivor_3', 1270917, (38.0, 6.0, 61.6, 256), 60, 0),
    ('root', 1270930, (-204.0, -221.0, 62.3, 0), 60, 0),
    ('bend', 1270931, (-253.0, -425.0, 65.6, 0), 60, 0),
    ('shelf', 1270932, (106.0, -546.0, 59.4, 0), 60, 0),
    ('gate_kami', 1270918, (176.0, -1757.0, 61.2, 128), 60, 0),         # Binding Gate
    ('gate_karavan', 1270919, (196.0, -1744.0, 61.2, 128), 60, 0),
    ('gate', 1270933, (253.0, -1626.0, 59.2, 0), 60, 0),
    ('dispatch', 1270934, (236.0, -1640.0, 59.2, 0), 60, 0),
    ('brace', 1270935, (364.0, -1817.0, 61.6, 0), 60, 0),
    ('lens', 1270936, (346.0, -1800.0, 61.6, 0), 60, 0),
    ('signal', 1270937, (150.0, -1785.0, 61.2, 0), 60, 0),
]

# Abyss fauna removed inside these circles (x, y, radius). Keep in step with gen_abyss_spawns.py KEEP_CLEAR.
CLEAR = [
    (-154.0, 976.0, 70),     # milestone (the two sentries stay as the warning)
    (-34.0, 876.0, 60),      # wet resin trail
    (0.0, 730.0, 200),       # patrol door / Mason fight
    (-920.0, 248.0, 70),     # Borrowed Road
    (867.0, 58.0, 70),       # Glass Walk
    (607.0, 400.0, 60),      # resin house
    (-60.0, -260.0, 230),    # Muster Hollow + root
    (-253.0, -425.0, 60),    # sheltered bend
    (106.0, -546.0, 60),     # shelf bend
    (210.0, -1790.0, 350),   # Binding Gate arena, retreat and anchor
]


def q(s):
    return "'" + s.replace("'", "''") + "'"


def main():
    out = ['-- We Still Keep the Gate (Abyss of Ichor 915). Generated by gen_abyss_quest.py. Rerunnable.', 'START TRANSACTION;']
    out.append('DELETE FROM npc_types WHERE id BETWEEN 1270910 AND 1270949;')
    for nid, (name, race, lvl, hp, size, tpl, last) in NPCS.items():
        h, mn, mx, ac, atk, mr = STATS[lvl]
        if hp:
            h = hp
        out.append(f'CREATE TEMPORARY TABLE nt AS SELECT * FROM npc_types WHERE id = {tpl};')
        sets = (f"id={nid}, name={q(name)}, lastname={q(last)}, race={race}, level={lvl}, gender=2, texture=0, "
                f"helmtexture=0, size={size}, loottable_id=0")
        if tpl == COMBAT_TEMPLATE:
            sets += f", hp={h}, mindmg={mn}, maxdmg={mx}, AC={ac}, ATK={atk}, MR={mr}"
        out.append(f'UPDATE nt SET {sets};')
        out.append('INSERT INTO npc_types SELECT * FROM nt; DROP TEMPORARY TABLE nt;')
    circles = ' OR '.join(f'(POW(s2.x - ({x}), 2) + POW(s2.y - ({y}), 2) < {r * r})' for x, y, r in CLEAR)
    out.append("DELETE s2 FROM spawn2 s2 JOIN spawngroup g ON g.id = s2.spawngroupID "
               f"WHERE s2.zone = '{ZONE}' AND g.name LIKE 'abyss\\_%' AND ({circles});")
    out.append("DELETE s2 FROM spawn2 s2 JOIN spawngroup g ON g.id = s2.spawngroupID WHERE g.name LIKE 'rzabyss\\_quest\\_%';")
    out.append("DELETE se FROM spawnentry se JOIN spawngroup g ON g.id = se.spawngroupID WHERE g.name LIKE 'rzabyss\\_quest\\_%';")
    out.append("DELETE FROM spawngroup WHERE name LIKE 'rzabyss\\_quest\\_%';")
    for grp, npc, (x, y, z, hd), respawn, var in SPAWNS:
        out.append(f"INSERT INTO spawngroup (name, spawn_limit) VALUES ('rzabyss_quest_{grp}', 0); SET @g = LAST_INSERT_ID();")
        out.append(f'INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (@g, {npc}, 100);')
        out.append(f"INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid) "
                   f"VALUES (@g, '{ZONE}', 0, {x:.1f}, {y:.1f}, {z:.1f}, {hd}, {respawn}, {var}, 0);")
    out.append('DELETE FROM zone_state_spawns WHERE zone_id = 915 AND instance_id = 0;')
    out.append('COMMIT;')
    open(os.path.join(HERE, 'abyss_quest.sql'), 'w', newline='\n').write('\n'.join(out) + '\n')

    looks = ['# Append to sunday/checks/custom_looks.tsv at install (We Still Keep the Gate, Abyss of Ichor)']
    for nid, (name, race, *_rest) in NPCS.items():
        if race >= 10000:
            looks.append(f'{nid}\t{race}\t{name}\tAbyss quest')
    open(os.path.join(HERE, 'custom_looks_abyss_quest.tsv'), 'w', newline='\n').write('\n'.join(looks) + '\n')
    print('wrote abyss_quest.sql and custom_looks_abyss_quest.tsv')


if __name__ == '__main__':
    main()
