#!/usr/bin/env bash
# The performance presets' shadow level (patch 0552), on the PC: compiles the app's own CtrlSettings.java against a stub of
# android.os.Build and checks what a start exports for each preset, and that a level the player stored wins.
# Usage (WSL): bash tools/host_tests/preset_shadows_test.sh <tree with tools/android/frontend/src>
# Exit 0: all as expected.
set -euo pipefail
SRC=${1:?the patched source tree}/tools/android/frontend/src
[ -f "$SRC/com/lazaer/ds3/CtrlSettings.java" ] || { echo "no CtrlSettings.java under $SRC"; exit 2; }
T=$(mktemp -d); trap 'rm -rf "${T:?}"' EXIT
mkdir -p "$T/stub/android/os" "$T/t/com/lazaer/ds3" "$T/out"
cat > "$T/stub/android/os/Build.java" <<'J'
package android.os;
public class Build { public static String SOC_MODEL = "", HARDWARE = "", MODEL = "", MANUFACTURER = "", BOARD = "", DEVICE = "";
    public static class VERSION { public static int SDK_INT = 33; } }
J
cat > "$T/t/com/lazaer/ds3/PresetShadowsTest.java" <<'J'
package com.lazaer.ds3;
import java.util.*;
public class PresetShadowsTest {
    static int bad;
    static void check(String what, String preset, String stored, String auto, String want) throws Exception {
        java.lang.reflect.Field f = CtrlSettings.class.getDeclaredField("statePresetAuto");
        f.setAccessible(true); f.set(null, auto);
        Map<String, String> ini = new HashMap<>();
        if (preset != null) ini.put("ctrl_perf_preset", preset);
        if (stored != null) ini.put("ctrl_q_shadow", stored);
        String got = "none";
        for (String[] v : CtrlSettings.from(ini).detailVars()) if (v[0].equals("DS3_Q_SHADOW")) got = v[1];
        boolean ok = got.equals(want); if (!ok) ++bad;
        System.out.println((ok ? "ok   " : "FAIL ") + what + ": DS3_Q_SHADOW " + got + (ok ? "" : ", expected " + want));
    }
    static void local(String what, String preset, String stored, String want) throws Exception {
        java.lang.reflect.Field f = CtrlSettings.class.getDeclaredField("statePresetAuto");
        f.setAccessible(true); f.set(null, preset);
        Map<String, String> ini = new HashMap<>();
        if (stored != null) ini.put("ctrl_local_shadows", stored);
        String got = "none";
        for (String[] v : CtrlSettings.from(ini).detailVars()) if (v[0].equals("DS3_LOCAL_SHADOWS")) got = v[1];
        boolean ok = got.equals(want); if (!ok) ++bad;
        System.out.println((ok ? "ok   " : "FAIL ") + what + ": DS3_LOCAL_SHADOWS " + got + (ok ? "" : ", expected " + want));
    }
    public static void main(String[] a) throws Exception {
        check("Low", "low", null, null, "1");
        check("Medium", "medium", null, null, "2");
        check("High", "high", null, null, "2");
        check("Auto = Medium (7xx, 8xx)", "auto", null, "medium", "2");
        check("Auto = Low (6xx)", null, null, "low", "1");
        check("Auto = Safe: the PS4's High", "auto", null, "other", "none");
        check("Medium, High stored by the player", "medium", "3", null, "none");
        check("Medium, Low stored by the player", "medium", "1", null, "1");
        check("Low, Middle stored by the player", "low", "2", null, "2");
        boolean has = false; // patch 0555: torch and lamp shadows by the preset (an older tree has no such default)
        for (java.lang.reflect.Field f : CtrlSettings.Preset.class.getDeclaredFields()) has |= f.getName().equals("localShadowsOff");
        if (has) {
            local("Low", "low", null, "0"); local("Medium", "medium", null, "0"); local("High", "high", null, "1");
            local("Safe", "other", null, "1"); local("Medium, on stored", "medium", "1", "1"); local("High, off stored", "high", "0", "0");
        }
        System.out.println(bad == 0 ? "preset_shadows: ok" : "preset_shadows: " + bad + " failed");
        System.exit(bad == 0 ? 0 : 1);
    }
}
J
javac -nowarn -d "$T/out" -sourcepath "$T/stub:$SRC" "$T/t/com/lazaer/ds3/PresetShadowsTest.java" 2>&1 | head -20
java -cp "$T/out" com.lazaer.ds3.PresetShadowsTest
