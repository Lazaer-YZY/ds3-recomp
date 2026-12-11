"""The port's address-keyed data for another build of the game (same code, other link), from the address map.

Usage: python -I tools/sig/make_build_data.py <supported.elf> <other.elf> <map.tsv> <out dir>

Writes into <out dir> (offsets and the bytes the port writes; no game bytes):
  variants/<file>.txt   data/ds3_patches + data/ds3_patches_pending catalogs with every address moved; rel32 / RIP fields of
                        the written bytes that point at a known target re-encoded for the new places (ds3-aspect.txt)
  extra_entries.txt     data/ds3_extra_entries.txt moved (entries the map cannot place are listed in the report)
  dispatch_guards.tsv   data/dispatch_guards_v1.tsv moved (site and target; rows the map cannot place are dropped)
  REPORT.txt            what was moved, what was not
Data addresses (.data/.bss/relro) go through their code references (map_data.py); the aspect slot is the image's 16-byte
aligned end, as for 01.00 (0x4c97b38 -> 0x4c97b40).
"""
import os, struct, sys
from collections import Counter
sys.path.insert(0, os.path.dirname(__file__))
from addr_map import load
from map_data import read_map, mapper

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CATALOGS = ['data/ds3_patches/ds3-scene.txt', 'data/ds3_patches/hooks-ds3-spin.txt',
            'data/ds3_patches_pending/ds3-aspect.txt', 'data/ds3_patches_pending/hooks-ds3-cloth.txt',
            'data/ds3_patches_pending/hooks-ds3-fe.txt']
SLOT = 0x4c97b40  # the aspect value's place in 01.00: the image's aligned end

def data_mapper(a, segs, b, m, targets):
    """{T: T'} for data addresses, by the votes of their RIP references (as map_data.py)."""
    want = {}
    for t in targets:
        for j in (0, 1, 2, 4): want.setdefault(t - j, []).append((t, j))
    votes = {t: Counter() for t in targets}
    hi = segs[0][1]
    for k in range(4):
        p = k
        for (disp,) in struct.iter_unpack('<i', a[k:hi - (hi - k) % 4]):
            e = p + 4 + disp
            if e in want:
                q = m(p)
                if q is not None:
                    d2, = struct.unpack_from('<i', b, q)
                    for t, j in want[e]: votes[t][q + 4 + d2 + j] += 1
            p += 4
    out = {}
    for t, v in votes.items():
        if v:
            (best, n), total = v.most_common(1)[0], sum(v.values())
            if n * 2 > total: out[t] = best
    return out

def main():
    a, segs = load(sys.argv[1]); b, segs_b = load(sys.argv[2]); m = mapper(read_map(sys.argv[3])); out = sys.argv[4]
    os.makedirs(os.path.join(out, 'variants'), exist_ok=True)
    rep = []
    slot_b = (max(s[2] for s in segs_b) + 15) & ~15
    dm = data_mapper(a, segs, b, m, [0x4087ea0])
    targets = {SLOT: slot_b, **dm}
    for t, n in targets.items(): rep.append(f'target +{t:#x} -> +{n:#x}')
    # catalogs
    for rel in CATALOGS:
        lines = open(os.path.join(ROOT, rel), encoding='utf-8').read().splitlines()
        res = []
        for l in lines:
            f = l.split()
            if l.startswith('#') or not f:
                res.append(l); continue
            if f[0] in ('w', 'hook'):
                at = int(f[1], 16); nat = m(at)
                if nat is None:
                    rep.append(f'{rel}: {l[:40]}: NOT PLACED'); res.append('# NOT PLACED ' + l); continue
                if f[0] == 'w':
                    by = bytearray.fromhex(f[2])
                    for k in range(len(by) - 3):  # fields that point at a known target
                        disp, = struct.unpack_from('<i', by, k)
                        t = at + k + 4 + disp
                        if t in targets:
                            struct.pack_into('<i', by, k, targets[t] - (nat + k + 4))
                            rep.append(f'{rel}: field at +{at:#x}+{k} -> +{t:#x} re-encoded')
                    f[2] = by.hex()
                f[1] = f'{nat:x}'
                res.append(' '.join(f))
            else:
                res.append(l)
        hdr = f'# Moved for another build by tools/sig/make_build_data.py from {rel} (01.00 offsets -> this build).'
        open(os.path.join(out, 'variants', os.path.basename(rel)), 'w', newline='').write('\n'.join([hdr] + res) + '\n')
    # extra entries
    ee_in = open(os.path.join(ROOT, 'data/ds3_extra_entries.txt'), encoding='utf-8').read().splitlines()
    ee, lost = ['# data/ds3_extra_entries.txt moved by tools/sig/make_build_data.py'], 0
    for l in ee_in:
        s = l.split('#')[0].strip()
        if not s: continue
        x = int(s.replace('+', ''), 16); n = m(x)
        if n is None: lost += 1; rep.append(f'extra entry +{x:#x}: NOT PLACED')
        else: ee.append(f'{n:x}')
    open(os.path.join(out, 'extra_entries.txt'), 'w', newline='').write('\n'.join(ee) + '\n')
    rep.append(f'extra entries: {len(ee) - 1} moved, {lost} not placed')
    # dispatch guards
    gd, kept, drop = [], 0, 0
    for l in open(os.path.join(ROOT, 'data/dispatch_guards_v1.tsv'), encoding='utf-8').read().splitlines():
        if l.startswith('#') or not l.strip():
            gd.append(l); continue
        f = l.split('\t') if '\t' in l else l.split()
        s, t = m(int(f[0], 16)), m(int(f[1], 16))
        if s is None or t is None: drop += 1; continue
        f[0], f[1] = f'{s:x}', f'{t:x}'
        gd.append('\t'.join(f)); kept += 1
    open(os.path.join(out, 'dispatch_guards.tsv'), 'w', newline='').write('\n'.join(gd) + '\n')
    rep.append(f'dispatch guards: {kept} moved, {drop} dropped (not placed)')
    open(os.path.join(out, 'REPORT.txt'), 'w', newline='').write('\n'.join(rep) + '\n')
    print('\n'.join(r for r in rep if 'NOT' in r or ':' in r and ('guards' in r or 'entries' in r) or r.startswith('target')))

if __name__ == '__main__':
    main()
