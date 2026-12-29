"""python3 tools/outlines.py <folder of the game>: writes data/outlines.json, the small maps for the track cards of the menu. A track comes with its own download, but its map has to be there before that. packs.sh runs this."""
import glob, json, os, sys
g = sys.argv[1]; out = {}
for f in [f'{g}/data/track.json', *sorted(glob.glob(f'{g}/tracks/*/data/track.json'))]:
    it = json.load(open(f)); c = it['c']; n = int(it['n']); every = max(n // 110, 1); p = [(round(c[i * 2]), round(-c[i * 2 + 1])) for i in range(0, n, every)]; xs, ys = zip(*p)
    out['mooresville' if f == f'{g}/data/track.json' else f.split('/')[-3]] = dict(length=round(it['length']), box=[min(xs), min(ys), max(xs), max(ys)], points=[q for a in p for q in a])
json.dump(out, open(f'{g}/data/outlines.json', 'w'), separators=(',', ':'))
