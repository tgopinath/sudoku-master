#!/bin/bash
# Renders assets/art/*.webp from tools/render_art.gd.  render_art.sh [crown,flame,...]
cd "$(dirname "$0")/.."; T=$(mktemp -d)
ART=$1 ART_OUT=$T ~/Applications/Godot.app/Contents/MacOS/Godot --path . --rendering-method forward_plus --resolution 200x200 res://tools/render_art.tscn
mkdir -p assets/art && python3 tools/bake_art.py "$T" assets/art && rm -r "$T"
