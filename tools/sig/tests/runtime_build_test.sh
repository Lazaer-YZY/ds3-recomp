# PC check of bb-android 0521 (src/runtime_build.c) against the two executables and the 01.03 map. SRC: a tree with 0521 applied (src/).
set -e
S=$(dirname "$0")
gcc -O1 -std=gnu11 -D_GNU_SOURCE -I${SRC:-$HOME/ds3w/scratch_0521/src} -I$HOME/ds3w/bb-android -o /tmp/build_test $S/runtime_build_test.c ${SRC:-$HOME/ds3w/scratch_0521/src}/runtime_build.c
R="/mnt/c/Personal Project/DS3 Recomp"
/tmp/build_test "$R/out/ds3_eboot.elf" "$R/out/v103/eboot_103.elf" "$R/data/builds/cusa07439-0103/runtime.map"; echo "exit $?"
