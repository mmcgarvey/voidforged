"""Rune Words phase 2 content generator.

    python gen_runewords.py

Reads runewords.json (+ spells_new_columns.txt, the live column order = client spells_us.txt field order) and
writes the Sunday step folder ../sunday/66_rune_words.d/:
    change.sql          rune items 983000-983159, effect spells 44930-44967, descriptions (db_str type 6),
                        Rune Wolves 1210501-1210502, nms_rune_words rows, A/B sockets on the 80 tier rings
    revert.sql          undoes all of it
    dbstr.txt           client description lines (build_client.py)
    client_spells.json  per spell: template id + name and the client field overrides (build_client.py)
Offline: no database access. Rerunnable; output is deterministic.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'sunday', '66_rune_words.d')
cfg = json.load(open(os.path.join(HERE, 'runewords.json'), encoding='utf8'))
COLS = open(os.path.join(HERE, 'spells_new_columns.txt'), encoding='utf8').read().strip().split(',')
NULLABLE = set(open(os.path.join(HERE, 'spells_new_nullable.txt'), encoding='utf8').read().strip().split(','))
IDX = {c: i for i, c in enumerate(COLS)}

FIRST_ITEM, FIRST_SPELL, DBSTR = cfg['first_item'], cfg['first_spell'], cfg['dbstr_base']
A, B = cfg['a_runes'], cfg['b_runes']
assert len(A) == 20 and len(B) == 20, 'need 20 A and 20 B runes'
QUAL = ('Lesser', 'Greater')
RING_IDS = [940000 + (t - 1) * 5000 + 1700 + c for t in range(1, 6) for c in range(1, 17)]
TARGET = {'self': 6, 'enemy': 5, 'lifetap': 13}
BLANK_SPA = 254


def q(text):
    return "'" + str(text).replace('\\', '\\\\').replace("'", "''") + "'"


def item_id(rune, quality, bound):  # rune 1-40, quality 1-2; must match zone/nms_runewords.cpp Decode()
    return FIRST_ITEM + (rune - 1) * 4 + (quality - 1) * 2 + (1 if bound else 0)


def spell_id(b, quality):  # b 1-20
    return FIRST_SPELL + (b - 1) * 2 + (quality - 1)


def fmt_value(v):
    return f'{abs(v):,}'


def describe(rune, quality):
    vals = [e['base'][quality - 1] for e in rune.get('effects', [])]
    pct = {f'pct{i}': fmt_value(v - 100) for i, v in enumerate(vals)}
    return rune['desc'].format(*[fmt_value(v) for v in vals], **pct)


# ---------------------------------------------------------------------------------------------------
# Spells: one per B rune and quality (Packcaller is a swarm pet, no spell)
# ---------------------------------------------------------------------------------------------------
spells = []  # (id, template, overrides {column: python value})
dbstr = []
for b, rune in enumerate(B, start=1):
    if rune.get('swarm'):
        continue
    for quality in (1, 2):
        sid = spell_id(b, quality)
        ticks = rune['ticks']
        target = rune['target']
        good = 1 if target == 'self' else 0
        o = {
            'name': f'{QUAL[quality - 1]} {rune["name"]} Rune',
            'player_1': 'RuneWords', 'teleport_zone': '', 'you_cast': '', 'other_casts': '',
            'cast_on_you': f'The {rune["name"]} rune flares.' if good else '',
            'cast_on_other': '', 'spell_fades': '',
            'range': 0 if good else 250, 'aoerange': 0, 'pushback': 0, 'pushup': 0,
            'cast_time': 0, 'recovery_time': 0, 'recast_time': 0,
            'buffdurationformula': 3 if ticks else 0, 'buffduration': ticks, 'AEDuration': 0, 'mana': 0,
            'goodEffect': good, 'resisttype': 0, 'ResistDiff': 0, 'targettype': TARGET[target],
            'zonetype': -1, 'EnvironmentType': 0, 'TimeOfDay': 0,
            'descnum': DBSTR + sid, 'not_extendable': 1,  # column 197 = not_focusable: no heal/damage focus
            'short_buff_box': 1 if (good and ticks) else 0,
            'IsDiscipline': 0, 'EndurCost': 0, 'EndurUpkeep': 0, 'HateAdded': 0, 'bonushate': 0,
            'RecourseLink': 0, 'can_mgb': 0, 'uninterruptable': 1, 'numhitstype': 0, 'numhits': 0,
            'CastRestriction': 0, 'InCombat': 0, 'OutofCombat': 0, 'pcnpc_only_flag': 0,
            'cast_not_standing': 1, 'disallow_sit': 0, 'spellgroup': 0, 'rank': 0, 'nimbuseffect': 0,
            'aemaxtargets': 0, 'maxtargets': 0, 'persistdeath': 0, 'suspendable': 0,
        }
        for n in range(1, 5):
            o[f'components{n}'] = -1
            o[f'component_counts{n}'] = 1
            o[f'NoexpendReagent{n}'] = -1
        for n in range(1, 17):
            o[f'classes{n}'] = 255
        effects = rune['effects']
        assert len(effects) <= 12
        for n in range(1, 13):
            e = effects[n - 1] if n <= len(effects) else None
            o[f'effectid{n}'] = e['spa'] if e else BLANK_SPA
            o[f'effect_base_value{n}'] = e['base'][quality - 1] if e else 0
            o[f'effect_limit_value{n}'] = (e.get('limit', [0, 0])[quality - 1]) if e else 0
            o[f'max{n}'] = 0
            o[f'formula{n}'] = 100
        for c in o:
            assert c in IDX, f'unknown spells_new column {c}'
        spells.append((sid, rune['template'], o))
        dbstr.append(f'{DBSTR + sid}^6^{describe(rune, quality)}^0')


def spell_sql(sid, template, o):
    vals = []
    for c in COLS:
        if c == 'id':
            vals.append(str(sid))
        elif c in o:
            v = o[c]
            vals.append(q(v) if isinstance(v, str) else str(v))
        elif c in NULLABLE:
            vals.append(f'COALESCE(`{c}`, 0)')  # NULL text columns crash shared_memory at boot (2026-12-20)
        else:
            vals.append(f'`{c}`')
    names = ', '.join(f'`{c}`' for c in COLS)
    return f'INSERT INTO spells_new ({names}) SELECT {", ".join(vals)} FROM spells_new WHERE id = {template};'


# ---------------------------------------------------------------------------------------------------
# SQL
# ---------------------------------------------------------------------------------------------------
last_item = item_id(40, 2, True)
last_spell = FIRST_SPELL + 39
sql = [
    '-- Rune Words phase 2. GENERATED by utils/scripts/rift/runewords/gen_runewords.py from runewords.json; do not edit.',
    '-- Items and spells load into shared memory at server start: they appear after the next restart.',
    '-- The engine stays off until rule RuneWords:RuneEnabled is set (GM test: also RuneMinStatus 80).',
    '',
    open(os.path.join(HERE, 'sql', '2026_12_21_01_nms_rune_words_table.sql'), encoding='utf8').read().strip(),
    open(os.path.join(HERE, 'sql', '2026_12_21_03_nms_rune_drops_table.sql'), encoding='utf8').read().strip(),
    '',
    'START TRANSACTION;',
    '',
    f'DELETE FROM items WHERE id BETWEEN {FIRST_ITEM} AND {last_item};',
    f'DELETE FROM spells_new WHERE id BETWEEN {FIRST_SPELL} AND {last_spell};',
    f'DELETE FROM db_str WHERE type = 6 AND id BETWEEN {DBSTR + FIRST_SPELL} AND {DBSTR + last_spell};',
    f'DELETE FROM npc_types WHERE id IN ({cfg["wolves"]["lesser"]["id"]}, {cfg["wolves"]["greater"]["id"]});',
    'DELETE FROM nms_rune_words;',
    '',
    '-- Rune items: per rune and quality a Loose copy (tradeable, aug type that fits no slot) and a Bound copy',
    '-- (no trade, fits the ring A or B socket). Level 65, any class/race, rings only.',
]
item_cols = ['id', 'Name', 'lore', 'idfile', 'icon', 'itemclass', 'itemtype', 'augtype', 'slots', 'classes', 'races',
             'nodrop', 'norent', 'reqlevel', 'weight', 'size', 'price', 'magic']
for r in range(1, 41):
    rune = A[r - 1] if r <= 20 else B[r - 21]
    for quality in (1, 2):
        for bound in (False, True):
            name = f'{"Bound " if bound else ""}{QUAL[quality - 1]} {rune["name"]} Rune'
            assert len(name) <= 64
            atype = (cfg['aug_type_a'] if r <= 20 else cfg['aug_type_b']) if bound else cfg['aug_type_loose']
            vals = [item_id(r, quality, bound), q(name), q(name), q('IT63'), cfg['icon_a'] if r <= 20 else cfg['icon_b'],
                    0, 54, 1 << (atype - 1), 98304, 65535, 65535, 0 if bound else 1, 1, cfg['req_level'], 0, 0, 0, 1]
            sql.append(f'INSERT INTO items ({", ".join(f"`{c}`" for c in item_cols)}) VALUES ({", ".join(map(str, vals))});')
sql.append('')

sql.append('-- Effect spells (copies of a stock spell for its look; effects, targets and durations replaced)')
for sid, template, o in spells:
    sql.append(spell_sql(sid, template, o))
sql.append('')
sql.append('-- Spell descriptions')
for line in dbstr:
    sid, typ, text, _ = line.split('^')
    sql.append(f'INSERT INTO db_str (id, type, value) VALUES ({sid}, {typ}, {q(text)});')
sql.append('')

w = cfg['wolves']
sql.append('-- Rune Wolves (Packcaller swarm pets), copies of SumDireWolf')
for key in ('lesser', 'greater'):
    v = w[key]
    # copy through a temporary table so the new row gets an explicit id
    sql.append(f'CREATE TEMPORARY TABLE rw_wolf AS SELECT * FROM npc_types WHERE id = {w["template"]};')
    sql.append(f"UPDATE rw_wolf SET id = {v['id']}, name = {q(v['name'])}, lastname = '', level = {v['level']}, "
               f"hp = {v['hp']}, mindmg = {v['mindmg']}, maxdmg = {v['maxdmg']}, loottable_id = 0, merchant_id = 0;")
    sql.append('INSERT INTO npc_types SELECT * FROM rw_wolf;')
    sql.append('DROP TEMPORARY TABLE rw_wolf;')
sql.append('')

sql.append('-- Tuning rows read by zone/nms_runewords.cpp (A: trigger + thresholds; B: spell or swarm npc + target)')
cols = '(rune_index, name, trigger_type, lesser, greater, lesser_extra, greater_extra, target, effect, cooldown_seconds, enabled)'
for a, rune in enumerate(A, start=1):
    lock = rune.get('lockout', [0, 0])
    sql.append(f'INSERT INTO nms_rune_words {cols} VALUES ({a}, {q(rune["name"])}, {a}, {rune["lesser"]}, {rune["greater"]}, '
               f'{lock[0]}, {lock[1]}, 0, 0, 0, 1);')
for b, rune in enumerate(B, start=1):
    tgt = 0 if rune['target'] == 'self' else 1
    if rune.get('swarm'):
        vals = (w['lesser']['id'], w['greater']['id'], rune['seconds'], rune['seconds'], tgt, 1)
    else:
        vals = (spell_id(b, 1), spell_id(b, 2), 0, 0, tgt, 0)
    sql.append(f'INSERT INTO nms_rune_words {cols} VALUES ({20 + b}, {q(rune["name"])}, 0, {vals[0]}, {vals[1]}, '
               f'{vals[2]}, {vals[3]}, {vals[4]}, {vals[5]}, 0, 1);')
sql.append('')

sa, sb = cfg['ring_sockets']['a'], cfg['ring_sockets']['b']
sql.append(f'-- Rune sockets on the 80 rift-tier rings: socket {sa} = Rune A, socket {sb} = Rune B (were empty)')
sql.append(f'UPDATE items SET augslot{sa}type = {cfg["aug_type_a"]}, augslot{sa}visible = 1, '
           f'augslot{sb}type = {cfg["aug_type_b"]}, augslot{sb}visible = 1 '
           f'WHERE id IN ({", ".join(map(str, RING_IDS))}) AND augslot{sa}type IN (0, {cfg["aug_type_a"]}) '
           f'AND augslot{sb}type IN (0, {cfg["aug_type_b"]});')
sql.append('')
# Phase 4: drop sources (zone rune sets, see runewords.json "zones" / "drops")
NAME_IDX = {r['name']: i + 1 for i, r in enumerate(A + B)}
ZONES = cfg['zones']
for z in ZONES.values():
    for n in z['a'] + z['b']:
        assert n in NAME_IDX, f'unknown rune {n} in zones'


def pool(zkey, quality):
    z = ZONES[zkey]
    return [item_id(NAME_IDX[n], quality, False) for n in z['a'] + z['b']]


sql.append('-- Rune drops (phase 4). GENERATED from runewords.json "drops"')
sql.append("DELETE FROM nms_rune_drops;")
drop_rows = 0
for d in cfg['drops']:
    qn = 1 if d['quality'] == 'lesser' else 2
    items = ','.join(map(str, pool(d['in'], qn)))
    for npc in d['npcs']:
        sql.append(f"INSERT INTO nms_rune_drops (zone, npc_name, chance, items, first_kill, note) VALUES "
                   f"({q(ZONES[d['in']]['zone'])}, {q(npc)}, {d.get('chance', 0)}, {q(items)}, "
                   f"{1 if d.get('first_kill') else 0}, {q(d['in'] + ' ' + d['quality'])});")
        drop_rows += 1
sql.append('')
sql.append('COMMIT;')
sql.append('')

revert = [
    '-- Rune Words phase 2 revert. GENERATED by gen_runewords.py. Leaves the empty nms_rune_words table (phase 1).',
    'START TRANSACTION;',
    f'DELETE FROM items WHERE id BETWEEN {FIRST_ITEM} AND {last_item};',
    f'DELETE FROM spells_new WHERE id BETWEEN {FIRST_SPELL} AND {last_spell};',
    f'DELETE FROM db_str WHERE type = 6 AND id BETWEEN {DBSTR + FIRST_SPELL} AND {DBSTR + last_spell};',
    f'DELETE FROM npc_types WHERE id IN ({w["lesser"]["id"]}, {w["greater"]["id"]});',
    'DELETE FROM nms_rune_words;',
    'DELETE FROM nms_rune_drops;',
    f'UPDATE items SET augslot{sa}type = 0, augslot{sa}visible = 0, augslot{sb}type = 0, augslot{sb}visible = 0 '
    f'WHERE id IN ({", ".join(map(str, RING_IDS))}) AND augslot{sa}type = {cfg["aug_type_a"]} AND augslot{sb}type = {cfg["aug_type_b"]};',
    'COMMIT;',
    '',
]

client = {
    'columns': len(COLS),
    'ids': [FIRST_SPELL, last_spell],
    'spells': [{'id': sid, 'template': t, 'fields': {str(IDX[c]): str(v) for c, v in o.items()}} for sid, t, o in spells],
}

os.makedirs(OUT, exist_ok=True)
for name, text in (('change.sql', '\n'.join(s for s in sql if s is not None)), ('revert.sql', '\n'.join(revert)),
                   ('dbstr.txt', '\n'.join(dbstr) + '\n')):
    open(os.path.join(OUT, name), 'w', encoding='latin-1' if name == 'dbstr.txt' else 'utf8', newline='\n').write(text)
json.dump(client, open(os.path.join(OUT, 'client_spells.json'), 'w', encoding='utf8'), indent=1)

# Runescribe text (phase 3): what each rune does, keyed by every one of its 4 item ids
def lua_str(t):
    return '"' + str(t).replace('\\', '\\\\').replace('"', '\\"') + '"'


lua = ['-- GENERATED by utils/scripts/rift/runewords/gen_runewords.py from runewords.json: do not edit.',
       '-- Rune Words text for the Runescribe. [item id] = {word = A/B, name, quality, bound, text}', 'return {']
for i, r in enumerate(A + B):
    for qn in (1, 2):
        if i < 20:
            lock = r.get('lockout', [0, 0])[qn - 1]
            text = 'Charges: ' + r['how'].format(n=fmt_value(r['lesser' if qn == 1 else 'greater']), lock=lock)
        else:
            text = 'When charged: ' + (describe(r, qn) if r.get('effects') else r['desc'])
        for bound in (0, 1):
            lua.append(f'  [{item_id(i + 1, qn, bound)}] = {{word = "{"A" if i < 20 else "B"}", name = {lua_str(r["name"])}, '
                       f'quality = "{QUAL[qn - 1]}", bound = {"true" if bound else "false"}, text = {lua_str(text)}}},')
lua.append('}')
lua_out = os.path.join(HERE, 'quests', 'lua_modules', 'runewords_text.lua')
os.makedirs(os.path.dirname(lua_out), exist_ok=True)
open(lua_out, 'w', encoding='utf8', newline='\n').write('\n'.join(lua) + '\n')

# Quest rewards claimed at the Runescribe (phase 4)
lua = ['-- GENERATED by utils/scripts/rift/runewords/gen_runewords.py from runewords.json "quest_rewards": do not edit.',
       '-- Each: key (bucket rw_quest_<key>), quest name, flag bucket that must be "1", fixed item ids or a choice list.',
       'return {']
for qr in cfg['quest_rewards']:
    if 'fixed' in qr:
        ids = [item_id(NAME_IDX[n], 1, False) for n in qr['fixed']]
        kind = 'fixed'
    else:
        ids = pool(qr['choice'], 1)
        kind = 'choice'
    lua.append(f'  {{key = "{qr["key"]}", quest = {lua_str(qr["quest"])}, flag = "{qr["flag"]}", {kind} = {{{", ".join(map(str, ids))}}}}},')
lua.append('}')
open(os.path.join(HERE, 'quests', 'lua_modules', 'runewords_rewards.lua'), 'w', encoding='utf8', newline='\n').write('\n'.join(lua) + '\n')
print(f'drop rows {drop_rows}, quest rewards {len(cfg["quest_rewards"])}')
print(f'items {FIRST_ITEM}-{last_item} (160), spells {len(spells)}, descriptions {len(dbstr)}, '
      f'rings {len(RING_IDS)}, rows 40 -> {os.path.normpath(OUT)}')
