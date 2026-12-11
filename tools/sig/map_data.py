"""Map data addresses (.data, .bss, relro) of the supported image into another build through the code that uses them.

Usage: python -I tools/sig/map_data.py <supported.elf> <other.elf> <map.tsv> <offset> [<offset> ...]

For each offset T: every RIP-relative operand in the supported image's code that points at T (disp32 followed by
0, 1, 2 or 4 bytes of immediate) is placed in the other build with the address map (tools/sig/addr_map.py); its
displacement there gives T's new place. Prints the votes: a clean result is one answer from many references.
Offsets and counts only (no game bytes).
"""
import bisect, struct, sys
from collections import Counter
sys.path.insert(0, __import__('os').path.dirname(__file__))
from addr_map import load

def read_map(path):
    r = []
    for l in open(path):
        if l[0] == '#': continue
        lo, hi, sh = l.split(); r.append((int(lo, 16), int(hi, 16), int(sh, 16)))
    return r

def mapper(ranges):
    los = [x[0] for x in ranges]
    def m(x):
        i = bisect.bisect_right(los, x) - 1
        if i < 0 or x >= ranges[i][1]: return None
        return x + ranges[i][2]
    return m

def main():
    a, segs = load(sys.argv[1]); b, _ = load(sys.argv[2]); m = mapper(read_map(sys.argv[3]))
    targets = [int(t, 16) for t in sys.argv[4:]]
    want = {}
    for t in targets:
        for j in (0, 1, 2, 4): want.setdefault(t - j, []).append((t, j))
    code_hi = segs[0][1]
    votes = {t: Counter() for t in targets}; refs = Counter()
    for k in range(4):
        p = k
        for (disp,) in struct.iter_unpack('<i', a[k:code_hi - (code_hi - k) % 4]):
            e = p + 4 + disp
            if e in want:
                for t, j in want[e]:
                    refs[t] += 1
                    q = m(p)
                    if q is not None:
                        d2, = struct.unpack_from('<i', b, q)
                        votes[t][q + 4 + d2 + j] += 1
            p += 4
    for t in targets:
        v = votes[t].most_common(3)
        best = f'{v[0][0]:#x} (shift {v[0][0] - t:+#x}) {v[0][1]} votes' if v else 'none'
        rest = ', '.join(f'{x:#x}:{n}' for x, n in v[1:])
        print(f'+{t:#x}: {refs[t]} references, mapped {sum(votes[t].values())}; new {best}{"; others " + rest if rest else ""}')

if __name__ == '__main__':
    main()
