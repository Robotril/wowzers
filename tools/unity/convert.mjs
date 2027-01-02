import { NodeIO } from "@gltf-transform/core"; import { ALL_EXTENSIONS } from "@gltf-transform/extensions"; import { dequantize, textureCompress } from "@gltf-transform/functions"; import { MeshoptDecoder } from "meshoptimizer"; import sharp from "sharp"; import fs from "node:fs"; import path from "node:path";
const [src, out] = process.argv.slice(2); await MeshoptDecoder.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({ "meshopt.decoder": MeshoptDecoder });
for (const dir of ["", "props"]) for (const f of fs.readdirSync(path.join(src, dir)).filter(f => f.endsWith(".glb"))) {
  const d = await io.read(path.join(src, dir, f)); await d.transform(dequantize(), textureCompress({ encoder: sharp, targetFormat: "png" }));
  for (const e of d.getRoot().listExtensionsUsed()) if (/meshopt|quantization|webp/.test(e.extensionName)) e.dispose();
  fs.mkdirSync(path.join(out, dir), { recursive: true }); await io.write(path.join(out, dir, f), d);
}
