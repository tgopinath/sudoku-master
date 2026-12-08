#!/bin/bash
# Usage: tools/shot.sh "screen[:k=v]" out.png ["expr|expr"]  — dev visual check
cd "$(dirname "$0")/.."
SM_SHOT="$1;$PWD/$2" SM_SCRIPT="$3" SM_SETTINGS="$4" ~/Applications/Godot.app/Contents/MacOS/Godot --path . --resolution 405x780 2>&1 | grep -E "ERROR|SCRIPT|WARNING|OVERFLOW" | head -20
