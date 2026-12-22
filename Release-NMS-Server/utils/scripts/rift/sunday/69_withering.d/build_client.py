"""Withering (44925), client files: a copy of Hand of Decay 11303 with healing received -30%, the hate slot cleared,
no resist, its own messages and description.

    python3 build_client.py <dbstr lines file> <spells_us.txt> <dbstr_us.txt> <Resources/dbstr_us.txt> <out dir>

Writes <out>/spells_us.txt, <out>/dbstr_us.txt and <out>/Resources/dbstr_us.txt, each keeping its own line endings.
A rerun replaces its own lines instead of adding them twice.
"""
import os
import sys

lines_path, spells_in, dbstr_in, dbstr_res_in, out = sys.argv[1:6]
SRC, NEW = 11303, 44925
# spells_us.txt fields: messages 4-8 (you_cast, other_casts, cast_on_you, cast_on_other, spell_fades), base n = 19+n,
# limit n = 31+n, max n = 43+n, resist type 85, effect id n = 85+n, descnum 155
F = {'you_cast': 4, 'other_casts': 5, 'cast_on_you': 6, 'cast_on_other': 7, 'fades': 8,
     'base1': 20, 'base2': 21, 'limit1': 32, 'limit2': 33, 'max1': 44, 'max2': 45, 'resist': 85,
     'eff1': 86, 'eff2': 87, 'desc': 155}


def split(path):
    raw = open(path, 'rb').read()
    nl = b'\r\n' if b'\r\n' in raw[:100000] else b'\n'
    return raw.split(nl), nl


def write(rel, lines, nl):
    path = os.path.join(out, rel)
    os.makedirs(os.path.dirname(path) or '.', exist_ok=True)
    open(path, 'wb').write(nl.join(lines))


def strip_tail(lines):
    tail = []
    while lines and lines[-1] == b'':
        tail.append(lines.pop())
    return tail


new = [l.encode('latin-1') for l in open(lines_path, encoding='latin-1').read().splitlines() if l]
keys = [b'^'.join(l.split(b'^')[:2]) + b'^' for l in new]
for src, rel in ((dbstr_in, 'dbstr_us.txt'), (dbstr_res_in, os.path.join('Resources', 'dbstr_us.txt'))):
    lines, nl = split(src)
    kept = [l for l in lines if not any(l.startswith(k) for k in keys)]
    tail = strip_tail(kept)
    write(rel, kept + new + tail, nl)

lines, nl = split(spells_in)
found = [l for l in lines if l.split(b'^')[0] == str(SRC).encode()]
if len(found) != 1:
    sys.exit(f'client line {SRC} not found once')
s = found[0].split(b'^')
if s[1] != b'Hand of Decay' or s[F['eff1']] != b'120' or s[F['base1']] != b'-25':
    sys.exit(f'client line {SRC} is not the expected Hand of Decay template')
s[0], s[1] = str(NEW).encode(), b'Withering'
for k, v in (('you_cast', b''), ('other_casts', b''), ('cast_on_you', b'The void withers you. Healing finds you weaker.'),
             ('cast_on_other', b' withers in the void.'), ('fades', b'The withering passes.'),
             ('base1', b'-30'), ('limit1', b'0'), ('max1', b'0'),
             ('eff2', b'254'), ('base2', b'0'), ('limit2', b'0'), ('max2', b'0'),
             ('resist', b'0'), ('desc', str(1100000 + NEW % 100000).encode())):
    s[F[k]] = v
lines = [l for l in lines if l.split(b'^')[0] != str(NEW).encode()]
tail = strip_tail(lines)
write('spells_us.txt', lines + [b'^'.join(s)] + tail, nl)
print(out, len(new), 'string, 1 spell added')
