#!/usr/bin/env bash
# Probe: install the exact APK on a clean emulator, launch it, and record what
# the device shows and says. Everything lands in diag-out/.
API=${1:-unknown}
PKG=com.joesph.joesph
OUT=diag-out
mkdir -p "$OUT"
{
  echo "api=$API"
  echo "release=$(adb shell getprop ro.build.version.release)"
  echo "sdk=$(adb shell getprop ro.build.version.sdk)"
  echo "abilist=$(adb shell getprop ro.product.cpu.abilist)"
  echo "size=$(adb shell wm size)"
  echo "density=$(adb shell wm density)"
  echo "page_size=$(adb shell getconf PAGE_SIZE)"
} | tee "$OUT/device.txt"
adb logcat -c || true
adb logcat -v threadtime > /tmp/logcat-all.txt 2>&1 &
LOGPID=$!
adb install -r /tmp/app.apk
adb shell am start -W -n $PKG/.MainActivity
sleep 30
adb exec-out screencap -p > "$OUT/screen-api$API.png"
# The launcher, so the app's own icon is in the picture and not a description.
adb shell input keyevent KEYCODE_HOME || true
sleep 4
adb exec-out screencap -p > "$OUT/home-api$API.png"
adb shell am start -W -n $PKG/.MainActivity || true
sleep 6
adb exec-out screencap -p > "$OUT/screen2-api$API.png"
adb shell pidof $PKG > "$OUT/pid.txt" 2>&1 || true
adb shell dumpsys window windows > "$OUT/windows.txt" 2>&1 || true
adb shell dumpsys activity activities > "$OUT/activities.txt" 2>&1 || true
adb shell dumpsys gfxinfo $PKG > "$OUT/gfxinfo.txt" 2>&1 || true
sleep 2
kill $LOGPID 2>/dev/null || true
cp /tmp/logcat-all.txt "$OUT/logcat-api$API.txt"
grep -iE 'flutter|joesph|AndroidRuntime|FATAL|libsqlite|mpv|dlopen' /tmp/logcat-all.txt | tail -300 > "$OUT/logcat-grep.txt" || true
echo "=== focus ==="
grep -E 'mCurrentFocus|mFocusedApp' "$OUT/windows.txt" || true
echo "=== frames ==="
grep -iE 'Total frames rendered|Janky frames' "$OUT/gfxinfo.txt" || true
echo "=== flutter lines ==="
grep -iE 'E/flutter|Unhandled|Exception|Error' "$OUT/logcat-grep.txt" | head -40 || true
ls -l "$OUT"
