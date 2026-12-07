"""Fails when libbbgpu.so or libbbcpu.so needs a dynamic symbol that nothing provides.

A symbol left undefined in one of our shared libraries only shows on the phone, as "CANNOT LINK EXECUTABLE" when
bb-probe starts (0223: meshopt_computeMeshletBounds, whose source file was not in the build). lld does not catch it
when linking bb-probe, because not every DT_NEEDED library of ours is on that link line. This checks every strong
undefined symbol (nm type U; weak ones may stay missing) against the symbols defined by the NDK's system libraries
(the API level's stubs), our other libraries in the runtime's lib folder and bb-probe itself (linked -rdynamic).

Usage: python3 check_undefined.py <llvm-nm> <sysroot lib dir of the API level> <runtime lib dir> <bb-probe>
"""
import glob
import os
import subprocess
import sys


def symbols(nm, path, flag):
    out = subprocess.run([nm, '-D', flag, path], capture_output=True, text=True).stdout
    found = {}
    for line in out.splitlines():
        parts = line.split()
        if len(parts) >= 2:
            found[parts[-1].split('@')[0]] = parts[-2]
    return found


def main():
    nm, sysroot, libdir, probe = sys.argv[1:5]
    defined = set()
    for path in glob.glob(os.path.join(sysroot, '*.so')) + glob.glob(os.path.join(libdir, '*.so')) + [probe]:
        defined |= set(symbols(nm, path, '--defined-only'))
    failed = False
    for lib in ('libbbgpu.so', 'libbbcpu.so'):
        path = os.path.join(libdir, lib)
        if not os.path.exists(path):
            continue
        missing = sorted(s for s, kind in symbols(nm, path, '--undefined-only').items()
                         if kind == 'U' and s not in defined)
        if missing:
            failed = True
            print(f'undefined in {lib}, provided by nothing ({len(missing)}): ' + ', '.join(missing[:12]))
    if failed:
        sys.exit(1)
    print('symbols: every strong undefined symbol of libbbgpu.so and libbbcpu.so is provided')


if __name__ == '__main__':
    main()
