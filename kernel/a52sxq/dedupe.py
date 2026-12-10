#!/usr/bin/env python3
# Usage: dedupe.py <lib/modules/release> <MAP.txt>
import filecmp
import os
import sys

MODS, MAP = sys.argv[1:3]
RANK = {'vendor': 0, 'soc': 1, 'gki': 2}


def kind(path):
    top = os.path.relpath(path, MODS).split(os.sep)[0]
    return {'kernel': 'gki', 'updates': 'soc', 'extra': 'vendor'}.get(top, 'soc')


origin = {}
if os.path.exists(MAP):
    for line in open(MAP):
        w = line.split()
        if len(w) >= 3 and not line.startswith('#'):
            o = w[2]
            origin[w[1]] = ('gki' if o.startswith('bsp612/out/gki')
                            else 'soc' if o.startswith('bsp612/') else 'vendor')

byname = {}
for root, _, files in os.walk(MODS):
    for f in files:
        if f.endswith('.ko'):
            byname.setdefault(f, []).append(os.path.join(root, f))

removed = 0
for name, paths in sorted(byname.items()):
    if len(paths) < 2:
        continue
    paths.sort(key=lambda p: RANK[kind(p)])
    keep = paths[0]
    want = origin.get(name)
    if want:
        pick = [p for p in paths if kind(p) == want]
        if pick:
            keep = pick[0]
    same = all(filecmp.cmp(keep, p, shallow=False) for p in paths)
    for p in paths:
        if p != keep:
            os.remove(p)
            removed += 1
    if not same:
        print(f"a52sxq: {name}: kept {os.path.relpath(keep, MODS)}, dropped "
              f"{', '.join(os.path.relpath(p, MODS) for p in paths if p != keep)}")
print(f"a52sxq: {removed} duplicate module files removed")
