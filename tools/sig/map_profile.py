#!/usr/bin/env python3
"""A PGO profile of the supported build moved to another build through its address map (tools/sig/addr_map.py).

The game-code library's profile (llvm-profdata, IR level) names each function after its guest address: bbr_<hex>, and a patch
variant bbrv<n>_<hex>. Another build with the same code at other addresses (01.03: tools/site_compare.py) lifts to the same
functions under other names, so renaming them through the map keeps the counters usable. LLVM checks each function's CFG hash
when it reads the profile and ignores a function whose CFG differs (a dispatch guard dropped there, say), so a wrong pairing
costs only that function's data, never correctness.

Usage: map_profile.py <in.proftext> <map.tsv> <entries.txt> <out.proftext>
  in.proftext   llvm-profdata merge --text of the supported build's profile (out/pgo/q233t.profdata)
  map.tsv       data/builds/<build>/map.tsv
  entries.txt   the other build's function symbols, one per line (llvm-nm of its lift's shard objects)
Functions whose address the map does not cover, or that land on no function entry there, are dropped and counted.
"""
import bisect
import re
import sys


def read_map(path):
    r = []
    for line in open(path):
        if line[0] == '#':
            continue
        lo, hi, sh = line.split()
        r.append((int(lo, 16), int(hi, 16), int(sh, 16)))
    return r


def mapper(ranges):
    los = [x[0] for x in ranges]

    def m(x):
        i = bisect.bisect_right(los, x) - 1
        if i < 0 or x >= ranges[i][1]:
            return None
        return (x + ranges[i][2]) & 0xffffffffffffffff
    return m


NAME = re.compile(r'^(bbr|bbrv\d+)_([0-9a-f]+)$')


def main():
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    src, mp, ent, out = sys.argv[1:]
    m = mapper(read_map(mp))
    entries = set(l.strip() for l in open(ent) if l.strip())
    # Records are separated by blank lines; the header (":ir" and comments) comes before the first name.
    text = open(src).read().split('\n\n')
    kept, gone_unmapped, gone_noentry, seen = [], 0, 0, set()
    head = None
    for rec in text:
        lines = rec.strip('\n').split('\n')
        if not lines or lines == ['']:
            continue
        # The first record carries the header lines before its name.
        k = next((i for i, l in enumerate(lines) if NAME.match(l)), None)
        if k is None:
            if head is None:
                head = lines
            continue
        if head is None and k > 0:
            head = lines[:k]
        nm = NAME.match(lines[k])
        prefix, addr = nm.group(1), int(nm.group(2), 16)
        to = m(addr)
        if to is None:
            gone_unmapped += 1
            continue
        new = '%s_%x' % (prefix, to)
        # Variants are not in the lift's objects (made by the play compile only): their entry is the base function's.
        if ('bbr_%x' % to) not in entries:
            gone_noentry += 1
            continue
        if new in seen:
            gone_noentry += 1
            continue
        seen.add(new)
        kept.append('\n'.join([new] + lines[k + 1:]))
    with open(out, 'w', newline='') as f:
        f.write('\n'.join(head or ['# IR level Instrumentation Flag', ':ir']) + '\n')
        f.write('\n\n'.join(kept) + '\n')
    total = len(kept) + gone_unmapped + gone_noentry
    print(f'profile functions {total}: mapped {len(kept)}, outside the map {gone_unmapped}, on no function entry {gone_noentry}')


if __name__ == '__main__':
    main()
