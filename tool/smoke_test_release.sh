#!/usr/bin/env bash
# Installs a release APK on the running emulator, opens the game, and fails if
# it crashes or reports an error in its first seconds. Tests and debug builds
# run code that has not been through the shrinker; this one has.
#
#     tool/smoke_test_release.sh build/app/outputs/flutter-apk/app-release.apk
set -euo pipefail
app=com.noatak.pachinko

adb install -r "$1"
adb logcat -c
adb shell am start -W -n "$app/.MainActivity"
sleep 30

log="$(adb logcat -d)"
if ! adb shell pidof "$app"; then
  echo "$log" | tail -200
  echo "::error::The release build is no longer running 30 seconds after it opened"
  exit 1
fi
if echo "$log" | grep -E "AndroidRuntime: Process: $app|E flutter|E/flutter"; then
  echo "$log" | tail -200
  echo "::error::The release build reported an error as it started"
  exit 1
fi
if ! adb shell dumpsys activity activities | grep -E "ResumedActivity.*$app"; then
  echo "::error::The game is not the app in front"
  exit 1
fi
echo "The release build opened and kept running"
