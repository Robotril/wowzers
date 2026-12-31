#!/bin/sh
# Browser build, into godot/build. Any static host can serve that folder; no special headers needed. The smaller engine in web/engine.zip comes from tools/engine.sh.
cd "$(dirname "$0")/.." && rm -rf build .godot/exported && mkdir build && touch build/.gdignore && godot --headless --path . --export-release Web build/index.html && godot --headless --path . -s tools/later.gd && python3 tools/split.py || exit 1
gzip -9 -n < build/index.wasm > build/index.wasm.bin && rm build/index.wasm && rm -f build/*.import && mkdir build/music build/art && cp ../music/*.mp3 build/music/ && cp ../art/*.webp build/art/ && ls -lR build
