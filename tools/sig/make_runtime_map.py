"""The runtime's map for another build of the game (bb-probe's ds3_build.c reads it; DS3_BUILD_MAP).

Usage: python -I tools/sig/make_runtime_map.py <supported.elf> <other.elf> <map.tsv> <name> <out file>

Format (text, one record a line; offsets hex, 01.00 image offsets on the left):
  ds3-build 1
  name <name>                      e.g. 01.03
  image_size <size>                the other image's loaded size (bb-probe refuses the map on any other)
  fnv <what> <hex>                 FNV-1a 64 the runtime expects for a checked block in this build (pacer)
  point <old> <new>                an exact place: every data address the runtime uses (.data, .bss, relro), the
                                   relro bounds, the aspect slot (the image's 16-byte aligned end)
  range <lo> <hi> <shift>          code and data that moved as a block (tools/sig/addr_map.py); shift signed hex
Offsets, sizes and hashes only.
"""
import bisect, os, struct, sys
from collections import Counter
sys.path.insert(0, os.path.dirname(__file__))
from addr_map import load
from map_data import read_map, mapper
from make_build_data import data_mapper

# Data addresses of the port's runtime patches (bb-probe: probe.c, runtime_pacer.c, runtime_godmode.c, runtime_hud.c).
DATA = [0x4c97b40, 0x403c7a0, 0x4014a80, 0x4ae8060, 0x4828148, 0x4a16424, 0x4adf3b0, 0x4adf3b4, 0x4adf3c0, 0x4adf3c4,
        0x4adf3c8, 0x4adf3cc, 0x4c791a0, 0x492ddc0, 0x492e080, 0x492e0c0, 0x492e108, 0x4090ea0, 0x4071880, 0x4c796ca,
        0x4bee8e8, 0x4bee8f0, 0x4bee8f8, 0x4ac8b50, 0x4ac8c68, 0x4ac8c70, 0x4ac8c7e, 0x4ae5258, 0x4aacc38, 0x4ad8268,
        0x4a9fde8, 0x47f8180, 0x4087ea0, 0x4a16f80]
# Code places of the runtime patches, with the bytes checked there (the window verified in the other build, with
# address fields allowed to move as the map says; bb-probe's ds3_differs does the same). Single places (function
# entries, hook slots, return addresses, the aspect fields' ends, name strings): a 16-byte window around them.
CODE = [(0x210f237, 12), (0x210f4a0, 21), (0x15ad20d, 22), (0x15ad229, 2), (0x2371d89, 8), (0x22c9b36, 7), (0x2373bb1, 13),
        (0x231f140, 4), (0x226d3ec, 4), (0x226d424, 7), (0x23fe1af, 7), (0x23fe1ec, 8), (0x23fe577, 7), (0x23a2369, 7),
        (0x21331cd, 9), (0x2133200, 7), (0x51ef7c, 11), (0xa00301, 7), (0xa08812, 17), (0xc6f26d, 31), (0x125ec8c, 7),
        (0x125eca3, 7), (0x1226d1c, 32), (0xc4f4e9, 7), (0xeaa5af, 12), (0x17fea50, 16)]
SINGLE = [0x227ff00, 0x22687f0, 0xeaa5b4, 0x51ef82, 0x17fedf8, 0x17feec1, 0x15ad215, 0x15ad223,
          0x4156ac2, 0x4156af0, 0x4156afc, 0x4156b1e, 0x4156b38, 0x4156b42, 0x4156b4a, 0x4156b62, 0x4156b8e,
          0x4156bba, 0x4156bd2, 0x4156bec, 0x4156c0c, 0x4156c2a, 0x4156c4e, 0x4156c60, 0x4156c7e, 0x4156c9c]
# Struct offsets the build changed: name, the 01.00 value, the code sites holding it as a 32-bit displacement (site,
# offset of the field in the checked bytes, the checked length). The value that makes every site the same code is
# the build's ('value <name> <hex>'; bb-probe's ds3_build_value). PlayerIns's module bag: +0x18c0 in 01.00.
STRUCTS = [('player_modules', 0x18c0, [(0xa08812, 3, 17), (0xc6f26d, 3, 31)])]
SLOT = 0x4c97b40
PACER = (0x17fea50, 0x17fef1e)

def fnv1a(b):
    h = 0xcbf29ce484222325
    for x in b: h = ((h ^ x) * 0x100000001b3) & 0xffffffffffffffff
    return h

def data_ranges(a, segs, b, m):
    """Ranges for the data segment and .bss (no bytes to match there): every RIP operand of the code (no immediate
    after it) that points into them, placed through the code map; a target's shift is its references' majority, and
    runs of one shift between referenced targets become ranges."""
    lo, top = segs[2][0], segs[2][2]
    hi = segs[0][1]
    votes = {}
    for k in range(4):
        p = k
        for (disp,) in struct.iter_unpack('<i', a[k:hi - (hi - k) % 4]):
            e = p + 4 + disp
            if lo <= e < top:
                q = m(p)
                if q is not None:
                    d2, = struct.unpack_from('<i', b, q)
                    votes.setdefault(e, Counter())[q + 4 + d2 - e] += 1
            p += 4
    pts = []
    for t in sorted(votes):
        (sh, n), tot = votes[t].most_common(1)[0], sum(votes[t].values())
        if n >= 2 and n * 2 > tot: pts.append((t, sh))
    out = []
    for t, sh in pts:
        if out and out[-1][2] == sh: out[-1][1] = t + 1
        else: out.append([t, t + 1, sh])
    return out

def same(a, b, at, nat, n, place):
    """bb-probe's ds3_differs, inverted: the n bytes at 01.00 at and at nat in the other build are the same code, a
    4-byte field allowed to differ when it is a displacement whose target moved as place() says."""
    if nat is None or nat < 0 or nat + n > len(b): return False
    i = 0
    while i < n:
        if a[at + i] == b[nat + i]: i += 1; continue
        ok = False
        for k in range(max(0, i - 3), i + 1):
            if k + 4 > n or ok: continue
            ev = struct.unpack_from('<i', a, at + k)[0]; gv = struct.unpack_from('<i', b, nat + k)[0]
            for j in (0, 1, 2, 4):
                if j and k + 4 + j > n: continue
                t = place(at + k + 4 + j + ev)
                if t is not None and t - (nat + k + 4 + j) == gv: ok = True; i = k + 4; break
        if not ok: return False
    return True

def main():
    a, segs = load(sys.argv[1]); b, segs_b = load(sys.argv[2]); ranges = read_map(sys.argv[3])
    # A short range whose shift differs from both neighbours, which agree, is a chance match: dropped.
    keep = [r for i, r in enumerate(ranges) if not (0 < i < len(ranges) - 1 and r[1] - r[0] <= 32 and
            ranges[i - 1][2] == ranges[i + 1][2] != r[2])]
    print(f'{len(ranges) - len(keep)} chance ranges dropped'); ranges = keep; m = mapper(ranges)
    dr = data_ranges(a, segs, b, m)
    covered = [(r[0], r[1]) for r in ranges]
    def free(r):
        i = bisect.bisect_right([c[0] for c in covered], r[0]) - 1
        return not (i >= 0 and covered[i][1] > r[0]) and not (i + 1 < len(covered) and covered[i + 1][0] < r[1])
    add = [r for r in dr if free(r)]
    print(f'data and .bss: {len(dr)} ranges from code references, {len(add)} in gaps of the block map')
    ranges = sorted(ranges + [tuple(r) for r in add]); m = mapper(ranges)
    name, out = sys.argv[4], sys.argv[5]
    assert fnv1a(a[PACER[0]:PACER[1]]) == 0x0aa55fd7f641e611, 'not the supported image'
    pts = {SLOT: (max(s[2] for s in segs_b) + 15) & ~15}
    ro, ro_b = segs[1], segs_b[1]  # the SCE relro segment: bounds as the runtime uses them (page-rounded end)
    pts[ro[0]] = ro_b[0]; pts[(ro[2] + 0x3fff) & ~0x3fff] = (ro_b[2] + 0x3fff) & ~0x3fff
    dm = data_mapper(a, segs, b, m, [t for t in DATA if t != SLOT])
    for t in DATA:
        if t in pts: continue
        if t in dm: pts[t] = dm[t]; continue
        near = [x for x in dm if abs(x - t) <= 0x200]  # unreferenced field of a referenced object: the object's shift
        if near:
            x = min(near, key=lambda x: abs(x - t)); pts[t] = t + dm[x] - x
            print(f'point +{t:#x}: from +{x:#x} (shift {dm[x] - x:+#x})')
        else:
            r = m(t)
            if r is None: sys.exit(f'+{t:#x}: not placed')
            pts[t] = r; print(f'point +{t:#x}: by range')
    def place(t):  # points first, then the blocks
        return pts.get(t, m(t))
    los = [r[0] for r in ranges]
    def candidates(x):  # the map's place, then the shifts of the blocks around x (a gap: x sits between two)
        c = [m(x)]
        i = bisect.bisect_right(los, x) - 1
        for r in ranges[max(0, i - 2):i + 3]: c += [x + r[2] + d for d in range(-8, 9)]
        return [v for v in dict.fromkeys(c) if v is not None]
    failed = []
    for at, n in CODE + [(x, 16) for x in SINGLE]:
        ok = [v for v in candidates(at) if same(a, b, at, v, n, place)]
        if not ok: print(f'+{at:#x} ({n} bytes): NOT PLACED in the other build'); failed.append(at); continue
        if len(set(ok)) > 1 and m(at) not in ok: sys.exit(f'+{at:#x}: {len(ok)} places fit: {[hex(v) for v in ok]}')
        v = m(at) if m(at) in ok else ok[0]
        if v != m(at): print(f'+{at:#x}: placed at +{v:#x} (the blocks say {m(at) if m(at) is None else hex(m(at))})')
        pts[at] = v
    values = {}
    for sname, v0, sites in STRUCTS:
        fits = []
        for v in range(v0 - 0x100, v0 + 0x101, 4):
            a2 = bytearray(a)
            for at, k, n in sites: struct.pack_into('<I', a2, at + k, v)
            places = []
            for at, k, n in sites:
                ok = [c for c in candidates(at) if same(a2, b, at, c, n, place)]
                places.append(ok[0] if len(set(ok)) == 1 else None)
            if all(x is not None for x in places): fits.append((v, places))
        if len(fits) != 1:
            print(f'struct {sname}: {len(fits)} values fit: left as 01.00 (its sites stay refused)'); continue
        v, places = fits[0]; values[sname] = v
        for (at, k, n), x in zip(sites, places):
            pts[at] = x
            if at in failed: failed.remove(at)
        print(f'struct {sname}: {v0:#x} -> {v:#x} (sites {", ".join(hex(x) for x in places)})')
    if failed: print('NOT PLACED: ' + ', '.join(hex(x) for x in failed))
    lo, hi = place(PACER[0]), place(PACER[1] - 1)
    assert hi - lo == PACER[1] - 1 - PACER[0], 'the pacer did not move as one block'
    with open(out, 'w', newline='') as f:
        f.write(f'ds3-build 1\nname {name}\nimage_size {max(s[2] for s in segs_b):x}\n')
        f.write(f'fnv pacer {fnv1a(b[lo:hi + 1]):016x}\n')
        for vn in values: f.write(f'value {vn} {values[vn]:x}\n')
        for t in sorted(pts): f.write(f'point {t:x} {pts[t]:x}\n')
        for r in ranges: f.write(f'range {r[0]:x} {r[1]:x} {"-" if r[2] < 0 else ""}{abs(r[2]):x}\n')
    print(f'{out}: {len(pts)} points, {len(ranges)} ranges')

if __name__ == '__main__':
    main()
