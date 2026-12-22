"""Rogue tier poisons, client files: spells 44913-44922 (copies of Bite of the Shissar Poison VII 22060 and its strike 22061)
plus their description lines.

    python3 build_client.py <dbstr lines file> <spells_us.txt> <dbstr_us.txt> <Resources/dbstr_us.txt> <out dir>

Writes <out>/spells_us.txt, <out>/dbstr_us.txt and <out>/Resources/dbstr_us.txt, each keeping its own line endings.
A rerun replaces its own lines instead of adding them twice.
"""
import os
import sys

lines_path, spells_in, dbstr_in, dbstr_res_in, out = sys.argv[1:6]
BUFF_SRC, STRIKE_SRC = 22060, 22061
# spells_us.txt fields: base n = 19+n, max n = 43+n, formula n = 69+n, effect id n = 85+n, descnum 155
BASE1, MAX1, FORMULA1, BASE11, EFFECT11, DESCNUM = 20, 44, 70, 30, 96, 155
TIERS = [  # name, buff id, low, high
    ('Chronal', 44913, 500, 1000), ('Tempered', 44915, 750, 1500), ('Exalted', 44917, 1000, 2000),
    ('Eternal', 44919, 1250, 2500), ('Timeless', 44921, 1500, 3000),
]
NEW_IDS = {str(i).encode() for i in range(44913, 44923)}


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
by_id = {}
for l in lines:
    by_id.setdefault(l.split(b'^')[0], []).append(l)
for sid, name in ((BUFF_SRC, b'Bite of the Shissar Poison VII'), (STRIKE_SRC, b'Bite of the Shissar Poison Strike VII')):
    found = by_id.get(str(sid).encode(), [])
    if len(found) != 1 or found[0].split(b'^')[1] != name:
        sys.exit(f'client line {sid} is not the expected {name.decode()} template')
buff_src = by_id[str(BUFF_SRC).encode()][0].split(b'^')
strike_src = by_id[str(STRIKE_SRC).encode()][0].split(b'^')
if buff_src[EFFECT11] != b'419' or buff_src[BASE11] != str(STRIKE_SRC).encode():
    sys.exit('template 22060 slot 11 is not SPA 419 -> 22061')

lines = [l for l in lines if l.split(b'^')[0] not in NEW_IDS]
tail = strip_tail(lines)
for name, buff, lo, hi in TIERS:
    s = list(strike_src)
    s[0], s[1] = str(buff + 1).encode(), f'{name} Venom Strike'.encode()
    s[BASE1], s[MAX1], s[FORMULA1] = str(-lo).encode(), str(hi).encode(), b'123'
    b = list(buff_src)
    b[0], b[1] = str(buff).encode(), f'{name} Venom'.encode()
    b[BASE11], b[DESCNUM] = str(buff + 1).encode(), str(1100000 + buff).encode()
    lines += [b'^'.join(b), b'^'.join(s)]
write('spells_us.txt', lines + tail, nl)
print(out, len(new), 'strings,', 2 * len(TIERS), 'spells added')
