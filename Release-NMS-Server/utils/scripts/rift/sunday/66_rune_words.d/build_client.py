"""Rune Words, client files: effect spells 44930-44967 (copies of stock spells with fields replaced, from
client_spells.json written by utils/scripts/rift/runewords/gen_runewords.py) plus their description lines.

    python3 build_client.py <client_spells.json> <dbstr lines file> <spells_us.txt> <dbstr_us.txt> <Resources/dbstr_us.txt> <out dir>

Writes <out>/spells_us.txt, <out>/dbstr_us.txt and <out>/Resources/dbstr_us.txt, each keeping its own line endings.
A rerun replaces its own lines instead of adding them twice.
"""
import json
import os
import sys

spec_path, lines_path, spells_in, dbstr_in, dbstr_res_in, out = sys.argv[1:7]
spec = json.load(open(spec_path, encoding='utf8'))
lo, hi = spec['ids']
OWN = {str(i).encode() for i in range(lo, hi + 1)}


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
kept = [l for l in lines if l.split(b'^')[0] not in OWN]
by_id = {}
for l in kept:
    by_id.setdefault(l.split(b'^')[0], []).append(l)

made = []
for s in spec['spells']:
    found = by_id.get(str(s['template']).encode(), [])
    if len(found) != 1:
        sys.exit(f'template spell {s["template"]} found {len(found)} times in the client spells file')
    fields = found[0].split(b'^')
    if len(fields) != spec['columns']:
        sys.exit(f'template {s["template"]} has {len(fields)} fields, expected {spec["columns"]}')
    fields[0] = str(s['id']).encode()
    for idx, value in s['fields'].items():
        fields[int(idx)] = value.encode('latin-1')
    made.append(b'^'.join(fields))

tail = strip_tail(kept)
write('spells_us.txt', kept + made + tail, nl)
print(f'{len(made)} spells, {len(new)} description lines')
