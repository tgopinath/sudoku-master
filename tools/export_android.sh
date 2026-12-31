#!/bin/bash
# Build signed Android release packages.
#   tools/export_android.sh        → build/SudokuMaster.apk
#   tools/export_android.sh aab    → build/SudokuMaster.aab (Gradle; needs android/ build template)
set -e
cd "$(dirname "$0")/.."
# KEYS_DIR = a clone of the private repo tgopinath/android-signing-keys. Never copy the key into this repo.
: "${KEYS_DIR:?Set KEYS_DIR to your android-signing-keys folder}"
prop() { sed -n "s/^$1=//p" "$KEYS_DIR/sudoku-master.properties"; }
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYS_DIR/$(prop keystore)"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="$(prop alias)"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(prop storePassword)"
G=~/Applications/Godot.app/Contents/MacOS/Godot
mkdir -p build
$G --headless --path . --import >/dev/null 2>&1 || true
if [ "$1" = "aab" ]; then
  if [ ! -d android/build ]; then mkdir -p android/build; unzip -q "$HOME/Library/Application Support/Godot/export_templates/4.7.2.stable/android_source.zip" -d android/build; printf "4.7.2.stable" > android/.build_version; touch android/build/.gdignore; fi
  $G --headless --path . --export-release "Android AAB" build/SudokuMaster.aab
  ls -la build/SudokuMaster.aab
else
  $G --headless --path . --export-release "Android APK" build/SudokuMaster.apk
  ls -la build/SudokuMaster.apk
fi
