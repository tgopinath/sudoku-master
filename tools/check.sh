#!/bin/bash
# Parse-check every GDScript file in the project.
cd "$(dirname "$0")/.."
~/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --import >/dev/null 2>&1
for f in $(find autoload engine ui screens tools tests -name "*.gd"); do
  out=$(~/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --check-only --script "res://$f" 2>&1 | grep -E "SCRIPT ERROR|Parse Error|error" | grep -v -E "Failed to compile depended|Identifier not found: (Store|Settings|Th|Sfx|Stats|Achievements|Monetization|Router)|Failed to load script" | head -5)
  [ -n "$out" ] && echo "== $f" && echo "$out"
done
echo check-done
