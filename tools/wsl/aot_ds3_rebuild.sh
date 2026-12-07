#!/usr/bin/env bash
# Both DS3 AOT libraries again, after a recompiler change (patches/rebuild-tool) or a new data/ds3_extra_entries.txt, into the folders the
# device scripts push from:
#   1. lift_ds3_tso.sh mono -> ~/ds3w/aot/ds3_tso_mono (the Thor's library; its linked image is what aot_ds3_s10.sh compiles from), ~11 min;
#   2. that library into out/bb-android/aot_ds3_tso_mono, through temporary names and a rename (a device run never pushes half a file);
#   3. aot_ds3_s10.sh -> out/bb-android/aot_ds3_s10 (the S10's library, the same way), ~11 min;
#   4. every address of the extra entries file checked against both libraries' bbr_units tables (exit 1 when one is missing).
# Detached: Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','aot_ds3_rebuild.sh'
# Log ~/ds3w/run_aot_ds3_rebuild.log. Env: DS3_EXTRA_ENTRIES (default data/ds3_extra_entries.txt), JOBS.
set -euo pipefail
# The one-WSL-build rule (tools/wsl/build_lock.sh; BUILD_MIN is the deadline): ~/ds3w/.build.lock while this runs.
if [ -z "${BUILD_LOCK_HELD:-}" ]; then
  BUILD_LOCK_PID=$$ bash "$(dirname "$0")/build_lock.sh" take "$(basename "$0" .sh)" "${BUILD_MIN:-90}" || exit 3
  export BUILD_LOCK_HELD=1
  trap 'bash "$(dirname "$0")/build_lock.sh" release "$(basename "$0" .sh)"' EXIT
fi
W=$HOME/ds3w
OUT=/mnt/c/ds3/out/bb-android
EE=${DS3_EXTRA_ENTRIES:-/mnt/c/ds3/data/ds3_extra_entries.txt}
log() { printf '[%s] %s\n' "$(date +%H:%M:%S)" "$*"; }

log "1. Thor library: lift_ds3_tso.sh mono"
bash /mnt/c/ds3/tools/wsl/lift_ds3_tso.sh mono
M=$W/aot/ds3_tso_mono/aot
[ -f "$M/libbbaot.so" ] || { log "the mono lift made no library (see ~/ds3w/lift_ds3_tso_mono.log)"; exit 1; }
grep -E 'extra entries|lift failures|indirect jmps|granular entries|libbbaot.so:' "$W/lift_ds3_tso_mono.log" || true

log "2. into $OUT/aot_ds3_tso_mono"
D=$OUT/aot_ds3_tso_mono
mkdir -p "$D"
for f in libbbaot.so libbbaot.json; do cp "$M/$f" "$D/.$f.tmp" && mv -f "$D/.$f.tmp" "$D/$f"; done

log "3. S10 library: aot_ds3_s10.sh"
bash /mnt/c/ds3/tools/wsl/aot_ds3_s10.sh

log "4. extra entries in bbr_units"
status=0
for so in "$OUT/aot_ds3_tso_mono/libbbaot.so" "$OUT/aot_ds3_s10/libbbaot.so"; do
  python3 - "$so" "$EE" <<'PY' || status=1
import struct, sys
so, ee = sys.argv[1], sys.argv[2]
d = open(so, 'rb').read()
# ELF64 little endian: section headers, .dynsym + .dynstr, and the file offset of a virtual address through PT_LOAD.
shoff, = struct.unpack_from('<Q', d, 0x28); shentsize, shnum = struct.unpack_from('<HH', d, 0x3a)
phoff, = struct.unpack_from('<Q', d, 0x20); phentsize, phnum = struct.unpack_from('<HH', d, 0x36)
secs = [struct.unpack_from('<IIQQQQIIQQ', d, shoff + i * shentsize) for i in range(shnum)]
dynsym = next(s for s in secs if s[1] == 11)
strtab = secs[dynsym[6]]
def name(o):
    e = d.index(b'\0', strtab[4] + o); return d[strtab[4] + o:e].decode()
syms = {}
for i in range(dynsym[5] // 24):
    st_name, st_info, st_other, st_shndx, st_value, st_size = struct.unpack_from('<IBBHQQ', d, dynsym[4] + i * 24)
    syms[name(st_name)] = (st_value, st_size)
def off(va):
    for i in range(phnum):
        p_type, p_flags, p_offset, p_vaddr, p_paddr, p_filesz = struct.unpack_from('<IIQQQQ', d, phoff + i * phentsize)
        if p_type == 1 and p_vaddr <= va < p_vaddr + p_filesz: return p_offset + va - p_vaddr
    raise SystemExit('no PT_LOAD for %#x' % va)
va, size = syms['bbr_units']
o = off(va)
units = set(struct.unpack_from('<Q', d, o + 16 * i)[0] for i in range(size // 16))
want = []
for line in open(ee):
    s = line.strip()
    if not s or s.startswith('#'): continue
    if s.startswith('miss '): s = s[5:].strip()
    want.append(int(s.split()[0].lstrip('+'), 16))
missing = [a for a in want if a not in units]
print('%s: %d units; %d of %d extra entries are unit entries%s' % (so, len(units), len(want) - len(missing), len(want),
      '' if not missing else '; MISSING ' + ' '.join('+%#x' % a for a in missing)))
sys.exit(1 if missing else 0)
PY
  sha256sum "$so"
done
ls -la "$OUT/aot_ds3_tso_mono" "$OUT/aot_ds3_s10"
exit $status
