#!/bin/bash
# Builds web/engine.zip: Godot 4.4.1 for the browser with only the parts this game uses, so it downloads and starts faster (30 MB instead of 44 before compression).
# Takes about 15 minutes. Needs python3, about 5 GB of disk and an empty folder: tools/engine.sh /tmp/engine
# Left out: 2D and 3D physics, navigation, networking extras, GLTF, OGG, video, regex, WOFF2 fonts (use TTF) and more. If the game starts to need one, add module_NAME_enabled=yes.
set -e
OUT="$(cd "$(dirname "$0")/../web" && pwd)/engine.zip"; mkdir -p "$1"; cd "$1"
[ -d src ] || { curl -sSL https://github.com/godotengine/godot/releases/download/4.4.1-stable/godot-4.4.1-stable.tar.xz | tar xJ && mv godot-4.4.1-stable src; }
[ -d emsdk ] || { curl -sSL https://github.com/emscripten-core/emsdk/archive/refs/tags/4.0.3.tar.gz | tar xz && mv emsdk-4.0.3 emsdk; }
./emsdk/emsdk install 4.0.3 && ./emsdk/emsdk activate 4.0.3
cd emsdk && source ./emsdk_env.sh && cd ../src && pip install -q scons
scons -j"$(nproc)" platform=web target=template_release threads=no optimize=size lto=none debug_symbols=no javascript_eval=yes deprecated=no minizip=no brotli=no modules_enabled_by_default=no \
  module_gdscript_enabled=yes module_freetype_enabled=yes module_webp_enabled=yes module_minimp3_enabled=yes module_text_server_fb_enabled=yes module_svg_enabled=yes
cp bin/godot.web.template_release.wasm32.nothreads.zip "$OUT"
