#!/bin/sh
# After changing models or scenery in the web game: read it all out again and convert it. Needs node with playwright, godot 4.4, and a display (or xvfb-run).
cd "$(dirname "$0")/.." && node tools/export.js || exit 1
rm -rf assets/tex assets/mat shaders/gen && mkdir -p assets/mat && cp -r .raw/tex assets/tex && cp .raw/sfx/*.wav ../sfx/*.mp3 ../gulls.mp3 ../owl-creep.mp3 assets/sfx/ && cp ../music/*.mp3 assets/music/ && mkdir -p assets/art && cp ../art/*.webp assets/art/ && godot --headless --path . --import && godot --path . -s tools/build.gd && godot --headless --path . --import && godot --path . -s tools/build.gd   # the second round records the final file ids, so Godot opens the project without warnings
