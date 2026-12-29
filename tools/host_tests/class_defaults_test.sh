#!/usr/bin/env bash
# Host test of run-bionic.sh's per-class Auto defaults (bb-android 0416/0416b, issue #8). Runs the script's own code
# (setting(), the GPU class block, Dark Souls III's scene size and upscaler, the DS3 defaults section up to the
# "CTRL options:" line, and the Memory profile block) with a faked kgsl gpu_model, ro.soc.model, MemTotal, bbport.ini
# and environment, and checks the exported variables of each case against the expected ones below.
# With --base <run-bionic.sh before 0416> (e.g. the APK 0413b's), every case marked "same" must also export exactly
# what the base script exports: the claim that nothing changes outside the Adreno 6xx class.
# COPY_DEST: 0419 (DS3_COPY_DEST_IMAGE=1 on an Adreno 7xx only; 0547 adds the Adreno 8xx); a script without 0419 exports none, so its 7xx cases
# fail on that field alone.
# PRESET: 0422's performance preset in effect (ds3_preset: low, medium, high or other; unset before 0422). Its Auto keeps
# every class's values of before 0422 except an Adreno 8xx's (high: the frame-rate unlock on). COPY_DEST and PRESET are
# left out of the --base comparison (newer than any base).
# CUTS: 0546's five CPU cuts, on by Auto on an Adreno 7xx only (0548), in a line of its own (not in the --base
# comparison): every case checks the five values and the "CTRL options:" line's text about them.
# Usage: bash tools/host_tests/class_defaults_test.sh <run-bionic.sh> [--base <file>] [--sh <shell>] [-v]
#   --sh: the shell that runs the script's code (dash by default; the phone's is mksh). -v: print every case's lines.
# Exit 0 when every case matches; 1 on any mismatch, a shell error (unset variable, command not found) or a case
# whose script part failed; 2 on a usage or extraction error.
set -u
RB=; BASE=; SH=dash; VERBOSE=0
while [ $# -gt 0 ]; do
  case $1 in
    --base) BASE=$2; shift 2 ;;
    --sh) SH=$2; shift 2 ;;
    -v) VERBOSE=1; shift ;;
    *) RB=$1; shift ;;
  esac
done
[ -n "$RB" ] && [ -f "$RB" ] || { echo "usage: $0 <run-bionic.sh> [--base <file>] [--sh <shell>] [-v]"; exit 2; }
command -v "$SH" >/dev/null || { echo "shell $SH not found"; exit 2; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

# Cuts the regions out of a run-bionic.sh into $2 (a script the shell runs). Markers are lines both the base and the
# patched script have; the class block (0416b) is taken when present.
extract() {
  local f=$1 out=$2 line a b c d g1 g2 s1 s2
  line=$(grep -n '^setting() {' "$f" | cut -d: -f1)
  a=$(grep -n '^    ds3_default DS3_UPSCALE_FRAG 1$' "$f" | cut -d: -f1)
  b=$(grep -n '^    echo "CTRL options: \$ds3_ctrl_line"' "$f" | cut -d: -f1)
  c=$(grep -n '^    # DS3 port (0250): Memory profile, the CTRL menu' "$f" | cut -d: -f1)
  d=$(grep -n '^    echo "Memory profile: ' "$f" | cut -d: -f1)
  s1=$(grep -n '^unset DS3_SCENE_RES DS3_VIEW_STRETCH$' "$f" | cut -d: -f1)
  s2=$(grep -n '^# DS3 port: render pass cuts for Dark Souls III' "$f" | cut -d: -f1)
  g1=$(grep -n '^# DS3 port (0416b): the GPU detection and class' "$f" | cut -d: -f1)
  for v in "$line" "$a" "$b" "$c" "$d" "$s1" "$s2"; do
    case $v in ''|*[!0-9]*) echo "markers not found in $f"; return 2 ;; esac
  done
  {
    echo 'set -eu'
    echo 'game_kind=ds3'
    echo 'BB_AOT=/nonexistent/libbbaot.so'
    # bb-android 0528 (Fill screen on by default) runs the fill block, which reads the output size the full script sets
    # first: a 16:9 output here, so nothing to fill (as before 0528, when the block was skipped).
    echo 'output=1920x1080 output_w=1920 output_h=1080'
    echo 'cat() { if [ "$1" = /sys/class/kgsl/kgsl-3d0/gpu_model ]; then [ -n "$FAKE_GPU" ] && printf "%s\n" "$FAKE_GPU"; return 0; fi; command cat "$@"; }'
    echo 'getprop() { printf "%s\n" "$FAKE_SOC"; }'
    echo 'meminfo_mb() { echo "$FAKE_MEM_MB"; }'
    sed -n "${line}p" "$f"
    echo 'ds3_defaults='
    if [ -n "$g1" ]; then g2=$((s1 - 1)); sed -n "${g1},${g2}p" "$f"; fi
    sed -n "${s1},$((s2 - 1))p" "$f"
    echo 'if [ "$game_kind" = ds3 ]; then'
    sed -n "$((a + 1)),${b}p" "$f"
    sed -n "${c},${d}p" "$f"
    echo 'fi'
    echo 'echo "ENV: SCENE=${DS3_SCENE_RES-unset} UPSCALER=${DS3_UPSCALER-unset} CULL_MORE=${DS3_CLUSTER_CULL_MORE-unset} LOD_GEN=${DS3_LOD_GEN-unset} PX=${DS3_LOD_GEN_PX-unset} CHARS=${DS3_LOD_GEN_CHARACTERS-unset} LOD_CULL=${DS3_LOD_CULL-unset} LOD_MB=${DS3_LOD_GEN_MB-unset} GSR2=${DS3_GSR2_SCALE-unset} FOLIAGE=${DS3_FOLIAGE-unset} ARENA=${BB_NONSPARSE_ARENA_MB-unset} UNLOCK=${DS3_FPS_UNLOCK-unset} COPY_DEST=${DS3_COPY_DEST_IMAGE-unset} PRESET=${ds3_preset-unset}"'
    echo 'echo "CUTS: ${BB_PREP_WAKE_ONE-unset} ${BB_COPYFILTER_EXACT_DROP-unset} ${BB_MUTEX_SPIN_US-unset} ${BB_PACER_RET_DIRECT-unset} ${BB_PUSH_HASH_WORDS-unset}"'
    echo 'echo "STATE: $(tr "\n" " " < "$base/ctrl-defaults.state" 2>/dev/null)"'
  } > "$out"
}
extract "$RB" "$T/new.sh" || exit 2
if [ -n "$BASE" ]; then extract "$BASE" "$T/base.sh" || exit 2; fi
# bb-android 0458 (medium/high render 1280x720) and 0463 (the SoC table, Mali/PowerVR, low on 700-722) are in the newer
# play line only: other lanes' builds (the 1206z set) test their own run-bionic.sh with this file too. The cases below
# expect those patches only when the script under test has them; the 0463-only cases are skipped without it.
HAS0458=0; grep -q 'ds3_p_scene=1280x720' "$RB" && HAS0458=1
HAS0463=0; grep -q 'ds3_gpu_kind' "$RB" && HAS0463=1
# bb-android 0480 (the owner, 2026-12-09): medium 960x540 + GSR 2 at 720 lines, high 1280x720 + GSR 2 full, neither
# unlocked. The cases below are written for 0458-0479; with 0480 in the script check() turns their medium/high Autos
# into 0480's (a scene, upscaler, GSR 2 scale or unlock given in the case's bbport.ini or environment stays).
HAS0480=0; grep -q 'medium) ds3_p_scene=960x540 ds3_p_upscaler=temporal' "$RB" && HAS0480=1
# bb-android 0527 (the owner, 2026-12-12): an Adreno 8xx's Auto is medium, not high (the 8 Elite's sustained GPU clock,
# s25pw_1211e). check() turns the 8xx cases' high Auto into medium before 0480's rewrite gives medium's values.
HAS0527=0; grep -q '8) ds3_preset_auto=medium' "$RB" && HAS0527=1
# bb-android 0547 (2026-12-28): the copy destinations and the cull on more shaders on by default on an Adreno 8xx too.
# check() turns the two fields of the 8xx cases on; the 0547-only cases are skipped without it.
HAS0547=0; grep -q 'DS3 port (0547)' "$RB" && HAS0547=1
# bb-android 0548 (2026-12-29): the five CPU cuts by Auto on an Adreno 7xx; the *_cuts_* cases are skipped without it.
HAS0548=0; grep -q 'DS3 port (0548)' "$RB" && HAS0548=1
CUTS_OFF='unset unset unset unset unset'
CUTS_7XX='1 1 2 1 1'
CUTS_7XX_LOG='; CPU cuts (Adreno 7xx; BB_PREP_WAKE_ONE=1 BB_COPYFILTER_EXACT_DROP=1 BB_MUTEX_SPIN_US=2 BB_PACER_RET_DIRECT=1 BB_PUSH_HASH_WORDS=1)'
OLD_OTHER="SCENE=unset UPSCALER=off CULL_MORE=unset LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=unset FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=other"

# run SCRIPT NAME GPU SOC MEM INI ENVS: the case's output in $T/NAME.SCRIPT.out, the exit status returned.
# INI: lines separated by ';' (printf %b: \r for a carriage return); ENVS: NAME=value pairs separated by ';'.
run() {
  local script=$1 name=$2 gpu=$3 soc=$4 mem=$5 ini=$6 envs=$7 dir="$T/$2.$1"
  mkdir -p "$dir"; : > "$dir/bbport.ini"
  [ -n "$ini" ] && printf '%b\n' "$ini" | tr ';' '\n' > "$dir/bbport.ini"
  # shellcheck disable=SC2046
  env -i PATH="$PATH" FAKE_GPU="$gpu" FAKE_SOC="$soc" FAKE_MEM_MB="$mem" BB_CONFIG="$dir/bbport.ini" base="$dir" \
    $(printf '%s' "$envs" | tr ';' ' ') "$SH" "$T/$script.sh" > "$dir.out" 2>&1
}

fails=0; n=0
# check NAME GPU SOC MEM INI ENVS SAME EXPECTED_ENV [EXPECTED_STATE_SUBSTRING [EXPECTED_CUTS EXPECTED_CUTS_LOG]]
# EXPECTED_CUTS: by default 0548's Auto for the case's GPU: the five on an Adreno 7xx, none (and no log text) elsewhere.
check() {
  local name=$1 gpu=$2 soc=$3 mem=$4 ini=$5 envs=$6 same=$7 want=$8 state=${9:-} cuts=${10:-} cutslog=${11:-} got rc bad=
  if [ $HAS0548 = 0 ]; then
    case $name in *_cuts_*) echo "skip $name (needs 0548 in the script)"; return ;; esac
    cuts=$CUTS_OFF
  elif [ -z "$cuts" ]; then
    case $gpu:$soc in
      Adreno7*|:SM8550|:SM7550) cuts=$CUTS_7XX cutslog=$CUTS_7XX_LOG ;;
      *) cuts=$CUTS_OFF ;;
    esac
  fi
  if [ $HAS0463 = 0 ]; then
    case $name in
      soc_only_sm8750|adreno720_8gb|soc_only_sm7550|adreno650_8gb) echo "skip $name (needs 0463 in the script)"; return ;;
      adreno_tm_640) want=$OLD_OTHER ;;
      mali_8gb) want=$OLD_OTHER; state='ctrl_perf_preset_auto=other ctrl_perf_preset_active=other ' ;;
    esac
  fi
  if [ $HAS0458 = 0 ]; then
    case $ini in *ds3_scene_res=1280x720*) ;; *) # a scene size chosen in the case's bbport.ini does not come from 0458
      case $want in *PRESET=medium|*PRESET=high) want=$(printf '%s' "$want" | sed 's/^SCENE=1280x720 /SCENE=unset /') ;; esac ;;
    esac
    state=$(printf '%s' "$state" | sed 's/ctrl_preset_medium=scene:1280x720,/ctrl_preset_medium=scene:native,/; s/ctrl_preset_high=scene:1280x720,/ctrl_preset_high=scene:native,/')
  fi
  if [ $HAS0547 = 0 ]; then
    case $name in adreno830_by_hand_off|adreno840_12gb) echo "skip $name (needs 0547 in the script)"; return ;; esac
  else
    case $name in adreno830_12gb|soc_only_sm8750) want=$(printf '%s' "$want" | sed 's/ CULL_MORE=unset / CULL_MORE=1 /; s/ COPY_DEST=unset / COPY_DEST=1 /') ;; esac
  fi
  if [ $HAS0527 = 1 ]; then
    case $name in adreno830_12gb|soc_only_sm8750|adreno830_by_hand_off|adreno840_12gb)
      want=$(printf '%s' "$want" | sed 's/ PRESET=high$/ PRESET=medium/')
      state=$(printf '%s' "$state" | sed 's/ctrl_perf_preset_auto=high ctrl_perf_preset_active=high /ctrl_perf_preset_auto=medium ctrl_perf_preset_active=medium /') ;;
    esac
  fi
  if [ $HAS0480 = 1 ]; then
    case $want in
      *PRESET=medium|*PRESET=high)
        case "$ini;$envs" in *ds3_scene_res=1280x720*|*DS3_SCENE_RES=*) ;; *)
          case $want in *PRESET=medium) want=$(printf '%s' "$want" | sed 's/^SCENE=1280x720 /SCENE=960x540 /') ;; esac ;; esac
        case "$ini;$envs" in *ds3_upscaler=*[a-z]*|*DS3_UPSCALER=*) case "$ini" in *ds3_upscaler=auto*) want=$(printf '%s' "$want" | sed 's/ UPSCALER=off / UPSCALER=temporal /') ;; esac ;;
          *) want=$(printf '%s' "$want" | sed 's/ UPSCALER=off / UPSCALER=temporal /') ;; esac
        case "$ini;$envs" in *ctrl_gsr2_res=*|*DS3_GSR2_SCALE=*) ;; *)
          case $want in *PRESET=medium) want=$(printf '%s' "$want" | sed 's/ GSR2=unset / GSR2=720 /') ;; esac ;; esac
        case "$ini;$envs" in *ctrl_fps_unlock=*|*DS3_FPS_UNLOCK=*) ;; *) want=$(printf '%s' "$want" | sed 's/ UNLOCK=1 / UNLOCK=unset /') ;; esac ;;
    esac
    state=$(printf '%s' "$state" | sed 's/ctrl_preset_medium=scene:1280x720,upscaler:off,gsr2_res:full,unlock:1,/ctrl_preset_medium=scene:960x540,upscaler:temporal,gsr2_res:fast,unlock:0,/; s/ctrl_preset_high=scene:1280x720,upscaler:off,gsr2_res:full,unlock:1,/ctrl_preset_high=scene:1280x720,upscaler:temporal,gsr2_res:full,unlock:0,/')
    case $name in s10_preset_medium) state=$(printf '%s' "$state" | sed 's/ctrl_gsr2_res=full/ctrl_gsr2_res=fast/') ;; esac
  fi
  n=$((n + 1))
  run new "$name" "$gpu" "$soc" "$mem" "$ini" "$envs"; rc=$?
  got=$(grep '^ENV: ' "$T/$name.new.out" | sed 's/^ENV: //')
  [ $rc = 0 ] || bad="$bad script exit $rc;"
  grep -qE 'parameter not set|unbound variable|not found|syntax error|bad substitution' "$T/$name.new.out" && bad="$bad shell error;"
  [ "$got" = "$want" ] || bad="$bad ENV differs;"
  local c; c=$(grep '^CUTS: ' "$T/$name.new.out" | sed 's/^CUTS: //')
  [ "$c" = "$cuts" ] || bad="$bad CUTS '$c', not '$cuts';"
  if [ -n "$cutslog" ]; then grep '^CTRL options: ' "$T/$name.new.out" | grep -qF "$cutslog" || bad="$bad the log lacks '$cutslog';"
  elif grep -q 'CPU cuts' "$T/$name.new.out"; then bad="$bad the log names the CPU cuts;"; fi
  if [ -n "$state" ] && ! grep -q "^STATE: .*$state" "$T/$name.new.out"; then bad="$bad STATE lacks '$state';"; fi
  if [ "$same" = same ] && [ -n "$BASE" ]; then
    run base "$name" "$gpu" "$soc" "$mem" "$ini" "$envs"
    # COPY_DEST (0419, the Adreno 7xx's copy-destination default) and PRESET (0422) are newer than any base: left out
    # of the comparison (they are the line's last two fields).
    local b; b=$(grep '^ENV: ' "$T/$name.base.out" | sed 's/^ENV: //; s/ COPY_DEST=.*$//')
    [ "$b" = "$(printf '%s' "$got" | sed 's/ COPY_DEST=.*$//')" ] || bad="$bad differs from the base ($b);"
  fi
  if [ -n "$bad" ]; then
    fails=$((fails + 1)); echo "FAIL $name:$bad"; echo "  want: $want"; echo "  got:  $got"
    sed 's/^/  | /' "$T/$name.new.out"
  else
    echo "ok   $name${BASE:+$([ "$same" = same ] && echo ' (= base)')}"
    [ $VERBOSE = 1 ] && sed 's/^/  | /' "$T/$name.new.out"
  fi
}

S6='SCENE=640x360 UPSCALER=temporal'
# The Adreno 6xx class (an S10's Adreno 640 at 8 GB first).
check adreno640_8gb Adreno640v2 SM8150 7460 "" "" new \
  "$S6 CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low" \
  'ctrl_gsr2_res=fast .*ctrl_foliage=full ctrl_lod_gen_auto=on ctrl_lod_gen_auto_px=3.00 ctrl_lod_gen_auto_chars=1 $'
check adreno642L_8gb Adreno642Lv1 SM7325 7460 "" "" new \
  "$S6 CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
check adreno640_6gb_low Adreno640v2 SM8150 5600 "" "" new \
  "$S6 CULL_MORE=1 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low" \
  'ctrl_memory_profile=low .*ctrl_lod_gen_auto=off ctrl_lod_gen_auto_px= ctrl_lod_gen_auto_chars= $'
check adreno640_6gb_menu_standard Adreno640v2 SM8150 5600 "ctrl_memory_profile=standard" "" new \
  "$S6 CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
# 0423: levels set by hand on the memory profile low keep 128 MB.
check adreno640_6gb_low_hand_levels Adreno640v2 SM8150 5600 "" "DS3_LOD_GEN=1" new \
  "$S6 CULL_MORE=1 LOD_GEN=1 PX=unset CHARS=unset LOD_CULL=1 LOD_MB=128 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
check adreno640_8gb_menu_low Adreno640v2 SM8150 7460 "ctrl_memory_profile=low" "" new \
  "$S6 CULL_MORE=1 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
check adreno640_ini_off Adreno640v2 SM8150 7460 "ctrl_lod_gen=0;ctrl_gsr2_res=fastest" "" new \
  "$S6 CULL_MORE=1 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=540 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
check adreno640_ini_off_crlf Adreno640v2 SM8150 7460 'ctrl_lod_gen=0\r;ctrl_foliage=off\r' "" new \
  "$S6 CULL_MORE=1 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=720 FOLIAGE=2 ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
check adreno640_auto_mb64 Adreno640v2 SM8150 7460 "ctrl_lod_gen=auto;ctrl_lod_gen_mb=64" "" new \
  "$S6 CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=64 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
check adreno640_by_hand Adreno640v2 SM8150 7460 "" \
  "DS3_LOD_GEN_PX=1.5;DS3_CLUSTER_CULL_MORE=0;BB_NONSPARSE_ARENA_MB=128;DS3_GSR2_SCALE=540;DS3_LOD_CULL=0;DS3_LOD_GEN_MB=96" new \
  "$S6 CULL_MORE=0 LOD_GEN=1 PX=1.5 CHARS=1 LOD_CULL=0 LOD_MB=96 GSR2=540 FOLIAGE=unset ARENA=128 UNLOCK=unset COPY_DEST=unset PRESET=low" \
  'ctrl_lod_gen_auto_px=1.5 '
check adreno640_lodgen_empty Adreno640v2 SM8150 7460 "" "DS3_LOD_GEN=" new \
  "$S6 CULL_MORE=1 LOD_GEN= PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
check adreno640_menu_level Adreno640v2 SM8150 7460 "ctrl_lod_gen=2" \
  "DS3_LOD_GEN=1;DS3_LOD_GEN_PX=1.00;DS3_LOD_GEN_CHARACTERS=0;DS3_CTRL_SET=DS3_LOD_GEN=1" new \
  "$S6 CULL_MORE=1 LOD_GEN=1 PX=1.00 CHARS=0 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
check adreno640_cull_off Adreno640v2 SM8150 7460 "ctrl_cluster_cull=0" "" new \
  "$S6 CULL_MORE=unset LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=unset LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
check adreno640_scene_saved Adreno640v2 SM8150 7460 "ds3_scene_res=native;ds3_upscaler=off" "" new \
  "SCENE=unset UPSCALER=off CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
check adreno640_scene_960_sharpen Adreno640v2 SM8150 7460 "ds3_scene_res=960x540;ds3_upscaler=sharpen" "" new \
  "SCENE=960x540 UPSCALER=sharpen CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
check adreno640_upscaler_env Adreno640v2 SM8150 7460 "" "DS3_UPSCALER=spatial" new \
  "SCENE=640x360 UPSCALER=spatial CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
# Not the 6xx class: an Adreno 5xx (0416b), and every class the base script must match exactly.
check adreno505_3gb Adreno505v1 SDM450 2900 "" "" new \
  "SCENE=unset UPSCALER=off CULL_MORE=unset LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=unset FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=other"
# 0458: medium (and high) render 1280x720 by default; the base (before 0416) left the scene unset: "new" on SCENE alone for these three.
check adreno740_12gb Adreno740v2 SM8550 11210 "" "" new \
  "SCENE=1280x720 UPSCALER=off CULL_MORE=1 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=64 GSR2=unset FOLIAGE=unset ARENA=unset UNLOCK=1 COPY_DEST=1 PRESET=medium" \
  'ctrl_perf_preset_auto=medium ctrl_perf_preset_active=medium ctrl_preset_low=scene:640x360,upscaler:temporal,gsr2_res:fast,unlock:0,lod_gen:on,lod_gen_px:3.00,lod_gen_chars:1,foliage:full ctrl_preset_medium=scene:1280x720,upscaler:off,gsr2_res:full,unlock:1,lod_gen:off,lod_gen_px:,lod_gen_chars:,foliage:full ctrl_preset_high=scene:1280x720,upscaler:off,gsr2_res:full,unlock:1,.* ctrl_preset_other=scene:native,upscaler:off,gsr2_res:full,unlock:0,.* ctrl_cluster_cull=1 '
# 0423: levels made on the memory profiles standard and high get 256 MB on any GPU (128 before 0423): "new".
check adreno740_hand_levels Adreno740v2 SM8550 11210 "ds3_scene_res=1280x720;ds3_upscaler=temporal" "DS3_LOD_GEN=1" new \
  "SCENE=1280x720 UPSCALER=temporal CULL_MORE=1 LOD_GEN=1 PX=unset CHARS=unset LOD_CULL=unset LOD_MB=256 GSR2=unset FOLIAGE=unset ARENA=unset UNLOCK=1 COPY_DEST=1 PRESET=medium"
# 0422: the menu's Auto saved as such (ds3_scene_res=auto, ds3_upscaler=auto) is the preset's: on the Thor the same as
# missing. (A script before 0422 reads "auto" as an unknown size and upscaler: the same 1920x1080 and off.)
check adreno740_auto_keys Adreno740v2 SM8550 11210 "ds3_scene_res=auto;ds3_upscaler=auto;ctrl_perf_preset=auto" "" new \
  "SCENE=1280x720 UPSCALER=off CULL_MORE=1 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=64 GSR2=unset FOLIAGE=unset ARENA=unset UNLOCK=1 COPY_DEST=1 PRESET=medium"
check soc_only_sm8550 "" SM8550 11210 "" "" new \
  "SCENE=1280x720 UPSCALER=off CULL_MORE=1 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=64 GSR2=unset FOLIAGE=unset ARENA=unset UNLOCK=1 COPY_DEST=1 PRESET=medium"
# 0422: the one class whose Auto changes: an Adreno 8xx's Auto is the high preset (unmeasured: medium's values), so the
# frame-rate unlock is on (before 0422 it had the "other" line: no unlock). "new": the base differs on UNLOCK alone.
check adreno830_12gb Adreno830v2 SM8750 11300 "" "" new \
  "SCENE=1280x720 UPSCALER=off CULL_MORE=unset LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=unset FOLIAGE=unset ARENA=unset UNLOCK=1 COPY_DEST=unset PRESET=high" \
  'ctrl_perf_preset_auto=high ctrl_perf_preset_active=high '
# 0463 (the DS2 port's lessons): an odd kgsl model ("Adreno (TM) 640") takes the Adreno number from the SoC table (SM8150:
# 640), so the Adreno 6xx class and low; a MediaTek SoC without KGSL (Mali or PowerVR) gets low's Auto too. "new" for both.
# 0463: the S25's SoC without a readable kgsl model is an Adreno 830 by the table (class 8, high), as with the model;
# an Adreno 720 (by model or by SoC SM7550) gets low's Auto (DS2: 700-722 at 540p/30), its class-7 defaults kept;
# an Adreno 650 keeps the 6xx class (its Turnip sysmem is in TU_DEBUG, not in these variables).
check soc_only_sm8750 "" SM8750 11300 "" "" new \
  "SCENE=1280x720 UPSCALER=off CULL_MORE=unset LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=unset FOLIAGE=unset ARENA=unset UNLOCK=1 COPY_DEST=unset PRESET=high"
# 0547: on an Adreno 8xx a value set by hand (0) wins over each of the two Autos; an Adreno 840 is the same class.
check adreno830_by_hand_off Adreno830v2 SM8750 11300 "" "DS3_COPY_DEST_IMAGE=0;DS3_CLUSTER_CULL_MORE=0" new \
  "SCENE=1280x720 UPSCALER=off CULL_MORE=0 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=unset FOLIAGE=unset ARENA=unset UNLOCK=1 COPY_DEST=0 PRESET=high"
check adreno840_12gb Adreno840v1 SM8850 11300 "" "" new \
  "SCENE=1280x720 UPSCALER=off CULL_MORE=1 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=unset FOLIAGE=unset ARENA=unset UNLOCK=1 COPY_DEST=1 PRESET=high"
check adreno720_8gb Adreno720v1 SM7550 7600 "" "" new \
  "SCENE=640x360 UPSCALER=temporal CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=1 PRESET=low"
check soc_only_sm7550 "" SM7550 7600 "" "" new \
  "SCENE=640x360 UPSCALER=temporal CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=1 PRESET=low"
check adreno650_8gb Adreno650v2 SM8250 7600 "" "" new \
  "SCENE=640x360 UPSCALER=temporal CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
check adreno_tm_640 "Adreno (TM) 640" SM8150 7460 "" "" new \
  "SCENE=640x360 UPSCALER=temporal CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
check mali_8gb "" MT6893 7600 "" "" new \
  "SCENE=640x360 UPSCALER=temporal CULL_MORE=unset LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low" \
  'ctrl_perf_preset_auto=low ctrl_perf_preset_active=low '
check unknown_6gb "" "" 5600 "" "" same \
  "SCENE=unset UPSCALER=off CULL_MORE=unset LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=unset FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=other"
check unreadable_mem "" "" 0 "" "" same \
  "SCENE=unset UPSCALER=off CULL_MORE=unset LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=unset FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=other"

# 0422: a preset chosen in the menu (ctrl_perf_preset), a single setting over it, and a variable set by hand over both.
# The S10 on medium: the Thor's trade-offs (native scene, GSR 2 full, no levels, the unlock); what is not in the preset
# stays its class's (the cull on more shaders, the LOD budget and arena, no copy destinations).
check s10_preset_medium Adreno640v2 SM8150 7460 "ctrl_perf_preset=medium" "" new \
  "SCENE=1280x720 UPSCALER=off CULL_MORE=1 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=unset FOLIAGE=unset ARENA=8 UNLOCK=1 COPY_DEST=unset PRESET=medium" \
  'ctrl_perf_preset_auto=low ctrl_perf_preset_active=medium .*ctrl_gsr2_res=full .*ctrl_lod_gen_auto=off ctrl_lod_gen_auto_px= ctrl_lod_gen_auto_chars= $'
# The Thor on low: the S10's trade-offs (640x360 + GSR 2 at 720 lines, levels at 3 px with characters under the cull,
# the game's 30 FPS pacing); its copy destinations (not in the preset) stay on.
check thor_preset_low Adreno740v2 SM8550 11210 "ctrl_perf_preset=low" "" new \
  "SCENE=640x360 UPSCALER=temporal CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=unset UNLOCK=unset COPY_DEST=1 PRESET=low" \
  'ctrl_perf_preset_auto=medium ctrl_perf_preset_active=low .*ctrl_gsr2_res=fast .*ctrl_lod_gen_auto=on ctrl_lod_gen_auto_px=3.00 ctrl_lod_gen_auto_chars=1 $'
# A single setting chosen in the menu wins over the preset: Mesh simplification Off on the Thor's low; then the scene
# and upscaler saved, GSR 2 fastest and foliage reduced.
check thor_preset_low_lodgen_off Adreno740v2 SM8550 11210 "ctrl_perf_preset=low;ctrl_lod_gen=0" "" new \
  "SCENE=640x360 UPSCALER=temporal CULL_MORE=1 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=64 GSR2=720 FOLIAGE=unset ARENA=unset UNLOCK=unset COPY_DEST=1 PRESET=low"
check thor_preset_low_saved Adreno740v2 SM8550 11210 "ctrl_perf_preset=low;ds3_scene_res=native;ds3_upscaler=off;ctrl_gsr2_res=fastest;ctrl_foliage=reduced" "" new \
  "SCENE=unset UPSCALER=off CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=540 FOLIAGE=1 ARENA=unset UNLOCK=unset COPY_DEST=1 PRESET=low"
# The frame-rate unlock on the S10: the menu's key (read by run-bionic.sh itself), and as the app exports it.
check s10_unlock_key Adreno640v2 SM8150 7460 "ctrl_fps_unlock=1" "" new \
  "$S6 CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=1 COPY_DEST=unset PRESET=low"
check s10_unlock_app Adreno640v2 SM8150 7460 "ctrl_fps_unlock=1" "DS3_FPS_UNLOCK=1;DS3_CTRL_SET=DS3_FPS_UNLOCK=1" new \
  "$S6 CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=1 COPY_DEST=unset PRESET=low"
# DS3_FPS_UNLOCK set by hand but empty: off, over the menu's key (the S10) and over the preset (the Thor).
check s10_unlock_empty_by_hand Adreno640v2 SM8150 7460 "ctrl_fps_unlock=1" "DS3_FPS_UNLOCK=" new \
  "$S6 CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK= COPY_DEST=unset PRESET=low"
check thor_unlock_empty_by_hand Adreno740v2 SM8550 11210 "" "DS3_FPS_UNLOCK=" new \
  "SCENE=1280x720 UPSCALER=off CULL_MORE=1 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=64 GSR2=unset FOLIAGE=unset ARENA=unset UNLOCK= COPY_DEST=1 PRESET=medium"
# The Thor's unlock turned off in the menu (its preset's Auto is on).
check thor_unlock_off Adreno740v2 SM8550 11210 "ctrl_fps_unlock=0" "" new \
  "SCENE=1280x720 UPSCALER=off CULL_MORE=1 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=64 GSR2=unset FOLIAGE=unset ARENA=unset UNLOCK=unset COPY_DEST=1 PRESET=medium"
# Set by hand wins over the menu's key and the preset (each variable on its own): the Thor on low with GSR 2 at 540,
# levels at 1.5 px, the unlock and an upscaler set by hand.
check thor_preset_low_by_hand Adreno740v2 SM8550 11210 "ctrl_perf_preset=low;ctrl_gsr2_res=full;ctrl_fps_unlock=0" \
  "DS3_GSR2_SCALE=540;DS3_LOD_GEN_PX=1.5;DS3_FPS_UNLOCK=1;DS3_UPSCALER=spatial;DS3_LOD_CULL=0" new \
  "SCENE=640x360 UPSCALER=spatial CULL_MORE=1 LOD_GEN=1 PX=1.5 CHARS=1 LOD_CULL=0 LOD_MB=256 GSR2=540 FOLIAGE=unset ARENA=unset UNLOCK=1 COPY_DEST=1 PRESET=low"
# A preset on a GPU outside the classes: a Mali on high (the unlock; the cull on more shaders stays off, unmeasured).
check mali_preset_high "" MT6893 7600 "ctrl_perf_preset=high" "" new \
  "SCENE=1280x720 UPSCALER=off CULL_MORE=unset LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=unset FOLIAGE=unset ARENA=8 UNLOCK=1 COPY_DEST=unset PRESET=high"
# An unknown preset name is Auto; the low preset's levels stay off on the memory profile low (an S10 class at 6 GB on
# low, and its row in ctrl-defaults.state says so).
check s10_preset_bogus Adreno640v2 SM8150 7460 "ctrl_perf_preset=ultra" "" new \
  "$S6 CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low"
check thor_preset_low_memlow Adreno740v2 SM8550 11210 "ctrl_perf_preset=low;ctrl_memory_profile=low" "" new \
  "SCENE=640x360 UPSCALER=temporal CULL_MORE=1 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=64 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=1 PRESET=low" \
  'ctrl_preset_low=scene:640x360,upscaler:temporal,gsr2_res:fast,unlock:0,lod_gen:off,lod_gen_px:,lod_gen_chars:,foliage:full '
# 0548: the five CPU cuts by class (every case above checks its class's Auto too). Class 7 with each switch set by hand
# to 0, then with some set by hand (one empty) and the rest by Auto; classes 6 and 8 and an unidentified GPU by Auto:
# none; a value set by hand on class 8 passes through as it is.
E7="SCENE=1280x720 UPSCALER=off CULL_MORE=1 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=64 GSR2=unset FOLIAGE=unset ARENA=unset UNLOCK=1 COPY_DEST=1 PRESET=medium"
E8="SCENE=960x540 UPSCALER=temporal CULL_MORE=1 LOD_GEN=unset PX=unset CHARS=unset LOD_CULL=unset LOD_MB=32 GSR2=720 FOLIAGE=unset ARENA=unset UNLOCK=unset COPY_DEST=1 PRESET=medium"
check adreno740_cuts_auto Adreno740v2 SM8550 11210 "" "" new "$E7" "" "$CUTS_7XX" "$CUTS_7XX_LOG"
check adreno740_cuts_hand_0 Adreno740v2 SM8550 11210 "" \
  "BB_PREP_WAKE_ONE=0;BB_COPYFILTER_EXACT_DROP=0;BB_MUTEX_SPIN_US=0;BB_PACER_RET_DIRECT=0;BB_PUSH_HASH_WORDS=0" new "$E7" "" "0 0 0 0 0" \
  '; CPU cuts (Adreno 7xx; BB_PREP_WAKE_ONE=0 (set by hand) BB_COPYFILTER_EXACT_DROP=0 (set by hand) BB_MUTEX_SPIN_US=0 (set by hand) BB_PACER_RET_DIRECT=0 (set by hand) BB_PUSH_HASH_WORDS=0 (set by hand))'
check adreno740_cuts_hand_some Adreno740v2 SM8550 11210 "" "BB_COPYFILTER_EXACT_DROP=0;BB_MUTEX_SPIN_US=5;BB_PACER_RET_DIRECT=" new "$E7" "" "1 0 5  1" \
  '; CPU cuts (Adreno 7xx; BB_PREP_WAKE_ONE=1 BB_COPYFILTER_EXACT_DROP=0 (set by hand) BB_MUTEX_SPIN_US=5 (set by hand) BB_PACER_RET_DIRECT= (set by hand) BB_PUSH_HASH_WORDS=1)'
check adreno640_cuts_none Adreno640v2 SM8150 7460 "" "" new \
  "$S6 CULL_MORE=1 LOD_GEN=1 PX=3.00 CHARS=1 LOD_CULL=1 LOD_MB=256 GSR2=720 FOLIAGE=unset ARENA=8 UNLOCK=unset COPY_DEST=unset PRESET=low" "" "$CUTS_OFF"
check adreno830_cuts_none Adreno830v2 SM8750 11300 "" "" new "$E8" "" "$CUTS_OFF"
check adreno830_cuts_hand_1 Adreno830v2 SM8750 11300 "" "BB_PREP_WAKE_ONE=1" new "$E8" "" "1 unset unset unset unset"
check unknown_cuts_none "" "" 5600 "" "" new "$OLD_OTHER" "" "$CUTS_OFF"
echo "class_defaults_test: $((n - fails)) of $n cases pass (shell $SH${BASE:+, base $BASE})"
[ $fails = 0 ]
