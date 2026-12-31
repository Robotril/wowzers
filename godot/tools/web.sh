#!/bin/sh
# Browser build, into godot/build. Any static host can serve that folder; no special headers needed.
cd "$(dirname "$0")/.." && rm -rf build .godot/exported && mkdir build && touch build/.gdignore && godot --headless --path . --export-release Web build/index.html || exit 1
gzip -9 -n < build/index.wasm > build/index.wasm.bin && rm build/index.wasm && rm -f build/*.import && ls -l build
