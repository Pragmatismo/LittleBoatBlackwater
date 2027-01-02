#!/bin/sh
# From the repository root
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
godot --headless --path game --script "$PWD/lab/fleet/export.gd" -- "$tmp/mesh" tender
blender -b -t 6 --python-exit-code 1 -P lab/fleet/plate.py -- "$tmp/mesh" "$tmp" tender
for name in tender thwarts; do
    convert "$tmp/$name.png" -resize '900x>' -quality 92 "game/book/plates/$name.webp"
done
