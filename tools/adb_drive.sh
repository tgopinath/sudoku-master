#!/bin/bash
# Drive the app on a device: tools/adb_drive.sh "tap X Y" "wait 1" "back" "shot name" ...
# Coordinates are device pixels. Screenshots → build/<name>.png (scaled to 405 px wide).
ADB="$HOME/Library/Android/sdk/platform-tools/adb -s ${DEVICE:-emulator-5554}"
cd "$(dirname "$0")/.."
for step in "$@"; do
  set -- $step
  case "$1" in
    tap)  $ADB shell input tap "$2" "$3" ;;
    back) $ADB shell input keyevent KEYCODE_BACK ;;
    home) $ADB shell input keyevent KEYCODE_HOME ;;
    wait) sleep "$2" ;;
    launch) $ADB shell monkey -p com.baniantreee.sudokumaster -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 ;;
    shot) $ADB exec-out screencap -p > "build/$2.png"
          python3 -c "from PIL import Image; im=Image.open('build/$2.png'); im.thumbnail((405,900)); im.save('build/$2.png')" ;;
  esac
done
$ADB logcat -d | grep -E "SCRIPT ERROR|E godot   : ERROR" | tail -5
