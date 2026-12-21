#!/bin/bash
# Build data/killer.json with N parallel workers (default 10), then merge + validate.
cd "$(dirname "$0")/.."
G=~/Applications/Godot.app/Contents/MacOS/Godot
N=${1:-10}
mkdir -p build
for k in $(seq 0 $((N - 1))); do
  $G --headless --path . --script tools/generate_killer.gd -- worker $k $N > build/killer_$k.log 2>&1 &
done
wait
$G --headless --path . --script tools/generate_killer.gd -- merge $N
