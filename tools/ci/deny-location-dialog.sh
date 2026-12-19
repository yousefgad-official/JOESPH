#!/bin/sh
# Taps "Don't allow" on the Android location permission dialog.
#
# The app has to see a refusal that came from the operating system, not one a
# test simulated, so the tap is done here while the integration test presses
# "use my location". The button is found by its resource id and tapped at its
# own centre, so a different screen size or Android version does not move the
# target. Runs in the background; exits when the dialog is gone or the time is
# up.
set -u

i=0
while [ "$i" -lt 200 ]; do
  i=$((i + 1))
  sleep 2
  adb shell uiautomator dump /sdcard/window.xml >/dev/null 2>&1 || continue
  xml=$(adb shell cat /sdcard/window.xml 2>/dev/null) || continue
  node=$(printf '%s' "$xml" | tr '>' '\n' | grep 'permission_deny_button' | head -1)
  [ -n "$node" ] || continue
  bounds=$(printf '%s' "$node" | sed -n 's/.*bounds="\[\([0-9]*\),\([0-9]*\)\]\[\([0-9]*\),\([0-9]*\)\]".*/\1 \2 \3 \4/p')
  [ -n "$bounds" ] || continue
  set -- $bounds
  x=$((($1 + $3) / 2))
  y=$((($2 + $4) / 2))
  adb shell input tap "$x" "$y"
  echo "tapped Don't allow at $x,$y"
  exit 0
done

echo "no permission dialog appeared within the time allowed"
exit 1
