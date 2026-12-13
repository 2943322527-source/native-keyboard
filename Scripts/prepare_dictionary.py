#!/usr/bin/env python3
# Transform Apache-2.0 Rime pinyin_simp dictionary into compact TSV for offline use.
from pathlib import Path
import sys, re
src, dst = map(Path, sys.argv[1:3])
entries = {}
for line in src.read_text(encoding='utf-8').splitlines():
    f = line.split('\t')
    if len(f) < 3 or not f[2].isdigit() or not f[0] or f[0].startswith('#'): continue
    key = f[1].replace(' ', '').replace('ü','v').lower()
    if not re.fullmatch('[a-z]{1,48}', key): continue
    item = (key, f[0]); entries[item] = max(entries.get(item, 0), int(f[2]))
if len(entries) < 10000: raise SystemExit('Upstream dictionary incomplete: '+str(len(entries)))
dst.parent.mkdir(parents=True, exist_ok=True)
with dst.open('w', encoding='utf-8') as out:
    for (key, word), weight in sorted(entries.items()): out.write(f'{key}\t{word}\t{weight}\n')
print('Dictionary entries:', len(entries))
