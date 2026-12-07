#!/usr/bin/env bash
# The one-WSL-build rule (docs/perf/lever_plan.md section 5): lock ~/ds3w/.build.lock (lane, script, pid, start,
# deadline). Every build script takes it at its start and releases it on exit (BUILD_LOCK_HELD=1 marks a build that
# another build started, which then runs under the outer one's lock), however it was started: run_detached.sh or inline.
#   DS3_LANE=<lane> bash build_lock.sh take <script> <minutes>   exit 0 taken, exit 3 another build holds it or runs
#   bash build_lock.sh release <script>                          removes it when <script> holds it
#   bash build_lock.sh status
# A lock whose process is gone (a crashed or killed build, a WSL restart) is stale and cleared by the next take, with a
# note; a live one past its deadline is only reported. A build running without the lock (an older copy of a script, for
# example C:\ds3's branch) also refuses the take.
# From Git Bash: MSYS_NO_PATHCONV=1 wsl.exe -d Ubuntu-24.04 -- bash /mnt/c/ds3/tools/wsl/build_lock.sh status
set -uo pipefail
L=$HOME/ds3w/.build.lock
mkdir -p "$HOME/ds3w"
now=$(date +%s)
field() { sed -n "s/^$1=//p" "$L" 2>/dev/null | head -1; }
alive() {  # the holder's pid still runs and is the same process (its start time matches)
  local p st
  p=$(field pid); st=$(field pid_start)
  [ -n "$p" ] && [ -r "/proc/$p/stat" ] && [ "$(awk '{print $22}' "/proc/$p/stat" 2>/dev/null)" = "$st" ]
}
describe() {
  local dl over=""
  dl=$(field deadline_epoch)
  [ -n "$dl" ] && [ "$now" -gt "$dl" ] && over=" -- PAST DEADLINE by $(( (now - dl) / 60 )) min: report it to the owner"
  alive || over="$over (holder gone: stale)"
  echo "build lock: lane $(field lane), script $(field script), pid $(field pid), since $(field start), deadline $(field deadline)$over"
}
# Build processes other than the taker and its ancestors (a build without the lock: an old copy of a script, inline).
others() {
  local me=${BUILD_LOCK_PID:-$PPID} anc=" " q=$$ pid rest
  while [ -n "$q" ] && [ "$q" -gt 1 ]; do anc="$anc$q "; q=$(awk '{print $4}' "/proc/$q/stat" 2>/dev/null); done
  q=$me; while [ -n "$q" ] && [ "$q" -gt 1 ]; do anc="$anc$q "; q=$(awk '{print $4}' "/proc/$q/stat" 2>/dev/null); done
  pgrep -af 'bb_apk_rebuild|aot_ds3_rebuild|aot_ds3_s10|aot_s10|build_bb_android|bb_gpu_rebuild|build_rebuild_tool' | grep -v -E "build_lock|pgrep" |
    while read -r pid rest; do case "$anc" in *" $pid "*) ;; *) echo "$pid $rest" ;; esac; done
}
case ${1:-status} in
  status) if [ -f "$L" ]; then describe; else echo "no build lock"; fi
          o=$(others); [ -n "$o" ] && echo "build processes: $o"; exit 0 ;;
  take)
    s=${2:?script}; min=${3:?minutes}
    if [ -f "$L" ]; then
      if alive; then echo "build busy: $(describe)" >&2; exit 3; fi
      echo "clearing a stale lock: $(describe)" >&2; rm -f "$L"
    fi
    o=$(others); [ -n "$o" ] && { echo "build busy (no lock): $o" >&2; exit 3; }
    p=${BUILD_LOCK_PID:-$PPID}
    tmp=$(mktemp "$HOME/ds3w/.build.lock.XXXXXX")
    printf 'lane=%s\nscript=%s\npid=%s\npid_start=%s\nstart=%s\ndeadline=%s\ndeadline_epoch=%s\n' "${DS3_LANE:-unset}" "$s" "$p" \
      "$(awk '{print $22}' "/proc/$p/stat")" "$(date '+%F %T')" "$(date -d "@$((now + min * 60))" '+%F %T')" "$((now + min * 60))" > "$tmp"
    if ln "$tmp" "$L" 2>/dev/null; then rm -f "$tmp"; describe; exit 0; fi
    rm -f "$tmp"; echo "build busy: $(describe)" >&2; exit 3 ;;
  release)
    [ -f "$L" ] || exit 0
    [ "$(field script)" = "${2:?script}" ] && { rm -f "$L"; exit 0; }
    echo "not released: $(describe)" >&2; exit 3 ;;
  *) echo "usage: build_lock.sh take <script> <min> | release <script> | status" >&2; exit 2 ;;
esac
