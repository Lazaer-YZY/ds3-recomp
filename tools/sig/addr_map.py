"""Address map between two builds of the same game image (the supported 01.00 and another link of the same code).

Usage: python -I tools/sig/addr_map.py <supported.elf> <other.elf> [out.tsv]

Walks the supported image in steps, takes a short window at each step and looks for it in the other image near the
last shift found (the code moved, it was not reordered: the shift only grows or shrinks by small steps). Windows that
hold a moved address field (rel32, RIP displacement, absolute pointer) do not match and are skipped; their neighbours
place them. Runs of one shift become ranges: `<lo> <hi> <shift>` (hex, supported image offsets, hi exclusive).
Prints coverage per segment. Writes offsets and shifts only (no game bytes).
"""
import struct, sys

STEP, WIN, NEAR = 16, 16, 0x4000

def load(path):
    d = open(path, 'rb').read()
    phoff, = struct.unpack_from('<Q', d, 0x20); phn, = struct.unpack_from('<H', d, 0x38)
    segs = []
    for i in range(phn):
        t, fl, off, va, pa, fsz, msz, al = struct.unpack_from('<IIQQQQQQ', d, phoff + 56 * i)
        if t in (1, 0x61000010): segs.append((va, off, fsz, msz, fl))  # PT_LOAD and the PS4's SCE_RELRO
    base = min(s[0] for s in segs); top = max(s[0] + s[3] for s in segs)
    img = bytearray(top - base)
    for va, off, fsz, msz, fl in segs: img[va - base:va - base + fsz] = d[off:off + fsz]
    return bytes(img), [(va - base, va - base + fsz, va - base + msz, fl) for va, off, fsz, msz, fl in segs]

def build(a, segs, b):
    points = []  # (offset, shift)
    for lo, hi_file, hi_mem, fl in segs:
        shift = points[-1][1] if points else 0
        at = lo
        while at + WIN <= hi_file:
            w = a[at:at + WIN]
            if w.count(w[0]) == WIN:  # padding and zero runs place nothing
                at += STEP; continue
            s0 = max(0, at + shift - NEAR)
            i = b.find(w, s0, at + shift + NEAR + WIN)
            if i >= 0 and b.find(w, i + 1, at + shift + NEAR + WIN) < 0:
                shift = i - at
                points.append((at, shift))
            at += STEP
    ranges = []  # [lo, hi, shift]: from a point to the next point of another shift
    for at, sh in points:
        if ranges and ranges[-1][2] == sh: ranges[-1][1] = at + WIN
        else: ranges.append([at, at + WIN, sh])
    return points, ranges

def main():
    a, segs = load(sys.argv[1]); b, _ = load(sys.argv[2])
    points, ranges = build(a, segs, b)
    for lo, hi_file, hi_mem, fl in segs:
        n = sum(1 for p in points if lo <= p[0] < hi_file)
        cov = sum(min(r[1], hi_file) - max(r[0], lo) for r in ranges if r[1] > lo and r[0] < hi_file)
        print(f'segment +{lo:#x}..+{hi_file:#x} (flags {fl}): {n} anchors, ranges cover {cov / max(1, hi_file - lo):.1%}')
    big = [r for r in ranges if r[1] - r[0] >= 256]
    print(f'{len(ranges)} ranges, {len(big)} of 256+ bytes; distinct shifts {len(set(r[2] for r in ranges))}')
    if len(sys.argv) > 3:
        with open(sys.argv[3], 'w', newline='') as f:
            f.write('# lo\thi\tshift (supported image offsets, hex; tools/sig/addr_map.py)\n')
            for lo, hi, sh in ranges: f.write(f'{lo:x}\t{hi:x}\t{sh:x}\n' if sh >= 0 else f'{lo:x}\t{hi:x}\t-{-sh:x}\n')

if __name__ == '__main__':
    main()
