#!/bin/sh
# Run from the repository root. Draw from the same meshes as the yard.
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for boat in laser dart; do
    for trim in sail yard; do
        godot --headless --path game --script "$PWD/lab/fleet/export.gd" -- "$tmp/mesh" "$boat" "$trim"
        blender -b -t 6 --python-exit-code 1 -P lab/fleet/plate.py -- "$tmp/mesh" "$tmp" "$boat" "$trim"
        name=$boat
        if [ "$trim" = yard ]; then name=${boat}_yard; fi
        convert "$tmp/$name.png" -resize '800x1024>' -quality 92 "game/book/plates/$name.webp"
    done
done
