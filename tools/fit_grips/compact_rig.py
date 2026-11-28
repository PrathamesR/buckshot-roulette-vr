#!/usr/bin/env python3
"""Makes assets/hands/rig.json (what the grip tuner skins at run time) from the full rig dump of tools/fit_grips/export_rig.gd.
Usage: python3 compact_rig.py <rig.json from export_rig.gd> <out: assets/hands/rig.json>
Keeps bones (parent, rest basis, rest origin), the skin joints' inverse bind poses, the 603 vertices, their bone indices and weights,
the triangles, the 35 library poses (per-bone rotations) and the frame (rot, anchor, scale) that bake_hands.gd puts the hand in the
grip frame with. Numbers are rounded (the result matches the baked meshes to 0.001 mm: tests/suites/iteration75_grip_tuner.gd R2).
"""
import json, sys

def R(x, n=7):
    return [round(float(v), n) for v in x]

def main(src, dst):
    r = json.load(open(src))
    B = r['bones']
    for i, b in enumerate(B):
        assert b['parent'] < i, (i, b['name'])           # parents first (the loader relies on it)
    out = {}
    out['bones'] = [{'n': b['name'], 'p': b['parent'], 'b': R(b['basis'], 8), 'o': R(b['origin'], 8)} for b in B]
    out['binds'] = [{'bone': b['bone'], 'b': R(b['basis'], 8), 'o': R(b['origin'], 8)} for b in r['binds']]
    flat = []
    for p in r['verts']:
        flat += list(p) if hasattr(p, '__len__') else [p]
    out['verts'] = R(flat, 6)
    out['bi'] = [int(x) for x in r['bones_idx']]
    out['w'] = R(r['weights'], 5)
    out['idx'] = [int(x) for x in r['index']]
    out['poses'] = {k: {b: R(q, 6) for b, q in d.items()} for k, d in r['anims'].items()}
    out['rot'] = R(r['rot'], 8)
    out['anchor'] = R(r['anchor'], 8)
    out['scale'] = float(r['scale'])
    s = json.dumps(out, separators=(',', ':'))
    open(dst, 'w').write(s)
    print(len(s), 'bytes')

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
