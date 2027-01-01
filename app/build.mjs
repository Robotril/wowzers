// Puts the web game from the folder above into app/www, ready to be packed into the iPhone app.
import { execFileSync } from "node:child_process"; import fs from "node:fs"; import path from "node:path";
const ROOT = path.resolve(import.meta.dirname, ".."), OUT = path.join(import.meta.dirname, "www");
const skip = /^(app|godot|cloudflare|\.)|\.(md|wav|py)$|^music-10min\.mp3$|^privacy\.html$/;
fs.rmSync(OUT, { recursive: true, force: true });
const files = execFileSync("git", ["ls-files"], { cwd: ROOT, encoding: "utf8" }).split("\n").filter(f => f && !skip.test(f));
for (const f of files) { fs.mkdirSync(path.dirname(path.join(OUT, f)), { recursive: true }); fs.copyFileSync(path.join(ROOT, f), path.join(OUT, f)); }
let h = fs.readFileSync(path.join(OUT, "index.html"), "utf8");
const swap = (a, b) => { if (h.split(a).length !== 2) throw new Error("index.html changed, can't find: " + a); h = h.replace(a, () => b); };
swap("if (window.THREE) window.__boot();", "nativeReady.then(() => window.__boot());");   // first bring the saved game back, then start
h = h.replace(/(<script src="three\.min\.js")\s+onerror="[^"]*"/, "$1"); if (h.includes("cdnjs")) throw new Error("an outside address is left in index.html");   // everything is inside the app
swap('<script src="three.min.js"', '<script src="native.js"></script>\n<script src="three.min.js"');
fs.writeFileSync(path.join(OUT, "index.html"), h); fs.copyFileSync(path.join(import.meta.dirname, "native.js"), path.join(OUT, "native.js"));
console.log(files.length, "files in app/www");
