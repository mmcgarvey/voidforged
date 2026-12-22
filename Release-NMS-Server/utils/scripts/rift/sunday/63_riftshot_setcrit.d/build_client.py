# Client side of Riftshot -> archery (spells 44430-44434): rewrites only the changed columns of those spells_us.txt
# lines from the live DB, plus the db_str descriptions in both dbstr_us.txt files.
#   python3 build_client.py <cols.txt> <spells.tsv> <old.tsv> <dbstr.tsv> <spells_us.txt> <dbstr_us.txt> <Resources/dbstr_us.txt> <out dir>
# cols.txt: spells_new column names in table order (spells_us.txt fields are the same columns in the same order).
# spells.tsv / old.tsv: id + CHANGED columns from spells_new now / from the backup table (old.tsv proves the mapping:
# every live client field must equal the backup value before it is replaced). dbstr.tsv: id, type, value.
import os, sys

cols_txt, spells_tsv, old_tsv, dbstr_tsv, spells_us, dbstr_a, dbstr_b, out = sys.argv[1:9]
CHANGED = ['effectid1', 'effect_base_value1', 'effect_limit_value1', 'max1', 'formula1', 'resisttype', 'skill']
cols = [c.strip() for c in open(cols_txt) if c.strip()]
idx = [cols.index(c) for c in CHANGED]

def tsv(path, n):
    rows = {}
    for line in open(path, encoding='latin-1'):
        f = line.rstrip('\n').split('\t')
        if len(f) == n:
            rows[f[0]] = f[1:]
    return rows

new, old = tsv(spells_tsv, 1 + len(CHANGED)), tsv(old_tsv, 1 + len(CHANGED))
if len(new) != 5 or set(new) != set(old):
    sys.exit('need 5 Riftshot rows in both spells.tsv and old.tsv')
strs = {}
for line in open(dbstr_tsv, encoding='latin-1'):
    f = line.rstrip('\n').split('\t')
    if len(f) == 3:
        strs[(f[0], f[1])] = f[2]

def write(path, lines):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='latin-1', newline='') as fh:
        fh.writelines(lines)

def num(v):
    try:
        return float(v)
    except ValueError:
        return v

done, lines = set(), []
for line in open(spells_us, encoding='latin-1', newline=''):
    end = '\r\n' if line.endswith('\r\n') else '\n'
    f = line.rstrip('\r\n').split('^')
    if f[0] in new:
        if len(f) != len(cols):
            sys.exit(f'spell {f[0]}: {len(f)} client fields, {len(cols)} columns')
        cur = [f[i] for i in idx]
        if [num(v) for v in cur] not in ([num(v) for v in old[f[0]]], [num(v) for v in new[f[0]]]):
            sys.exit(f'spell {f[0]}: client fields {cur} match neither the backup {old[f[0]]} nor the new {new[f[0]]}')
        for i, v in zip(idx, new[f[0]]):
            f[i] = v
        done.add(f[0])
        line = '^'.join(f) + end
    lines.append(line)
if set(new) - done:
    sys.exit('spells missing from client file: ' + ' '.join(sorted(set(new) - done)))
write(os.path.join(out, 'spells_us.txt'), lines)

for src, rel in ((dbstr_a, 'dbstr_us.txt'), (dbstr_b, 'Resources/dbstr_us.txt')):
    seen, lines = set(), []
    for line in open(src, encoding='latin-1', newline=''):
        end = '\r\n' if line.endswith('\r\n') else '\n'
        f = line.rstrip('\r\n').split('^')
        if len(f) >= 3 and (f[0], f[1]) in strs:
            f[2] = strs[(f[0], f[1])]
            seen.add((f[0], f[1]))
            line = '^'.join(f) + end
        lines.append(line)
    if set(strs) - seen:
        sys.exit(rel + ' missing ' + str(sorted(set(strs) - seen)))
    write(os.path.join(out, rel), lines)
print('spells', len(done), 'strings', len(strs))
