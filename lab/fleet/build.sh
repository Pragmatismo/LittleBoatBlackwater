#!/bin/sh
# From the repository root. Render the actual C1 scenery mesh with no game window.
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
godot --headless --path game --script "$PWD/lab/fleet/export.gd" -- "$tmp/mesh"
blender -b --python-exit-code 1 -P lab/fleet/plate.py -- "$tmp/mesh" "$tmp"
for plate in cruiser feet rig; do
    name=$plate
    if [ "$name" = cruiser ]; then name=hull; fi
    convert "$tmp/$plate.png" -resize '1120x1200>' -quality 93 "game/book/plates/c1_$name.webp"
done
