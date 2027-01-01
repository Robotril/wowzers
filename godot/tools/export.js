// Takes the finished art out of the running web game (meshes, textures, roads, characters, sounds) and writes it to godot/.raw.
// tools/build.gd then turns that into Godot resources. Run: node godot/tools/export.js   (needs Playwright)
const { chromium } = require("playwright"), fs = require("fs"), path = require("path"), http = require("http");
const ROOT = path.resolve(__dirname, "../.."), OUT = path.resolve(__dirname, "../.raw"), only = process.argv[2];
const MIME = { html: "text/html", js: "text/javascript", glb: "model/gltf-binary", mp3: "audio/mpeg", webp: "image/webp", woff2: "font/woff2", bin: "application/octet-stream" };

// ---- runs inside the game's own scope ----
const INPAGE = function () {
  const TAGS = new Map([[lampM, "lamp"], [winM, "window"], [foamM, "foam"], [wetM, "wet"], [jellyM, "jelly"], [isleM, "isle"], [beamM, "beam"], [caustic.material, "caustic"], [blobM, "blob"]]);
  const b64 = u8 => { let s = ""; for (let i = 0; i < u8.length; i += 32768) s += String.fromCharCode.apply(null, u8.subarray(i, i + 32768)); return btoa(s); };
  const texOut = new Map();
  async function texName(t) {
    if (!t || !t.image) return null; if (texOut.has(t.uuid)) return texOut.get(t.uuid);
    const im = t.image, w = Math.min(1024, im.width), h = Math.min(1024, im.height), c = document.createElement("canvas"); c.width = w; c.height = h; c.getContext("2d").drawImage(im, 0, 0, w, h);
    const blob = await new Promise(ok => c.toBlob(ok, "image/webp", .93)), u8 = new Uint8Array(await blob.arrayBuffer()), dig = new Uint8Array(await crypto.subtle.digest("SHA-1", u8));
    const name = [...dig.slice(0, 6)].map(x => x.toString(16).padStart(2, "0")).join(""); texOut.set(t.uuid, name); await __save("tex/" + name + ".webp", b64(u8)); return name;
  }
  class Pack {
    constructor() { this.bin = []; this.len = 0; this.geos = []; this.gi = new Map(); this.mats = []; this.mi = new Map(); this.names = new Map(); }
    put(arr, T_) { const a = arr instanceof T_ ? arr : new T_(arr), off = this.len; this.bin.push(new Uint8Array(a.buffer, a.byteOffset, a.byteLength)); this.len += a.byteLength; const pad = (4 - this.len % 4) % 4; if (pad) { this.bin.push(new Uint8Array(pad)); this.len += pad; } return [off, a.length]; }
    attr(a, n) { const o = new Float32Array(a.count * n), g = ["getX", "getY", "getZ", "getW"], ar = a.isInterleavedBufferAttribute ? a.data.array : a.array, d = !a.normalized ? 1 : ar instanceof Int8Array ? 127 : ar instanceof Uint8Array ? 255 : ar instanceof Int16Array ? 32767 : 65535;
      for (let i = 0; i < a.count; i++) for (let j = 0; j < n; j++) o[i * n + j] = a[g[j]](i) / d; return o; }
    geo(g, map) {
      const flip = !!(map && map.flipY !== false), key = g.uuid + (map ? map.uuid : ""); if (this.gi.has(key)) return this.gi.get(key);
      const A = g.attributes, o = { p: this.put(this.attr(A.position, 3), Float32Array) }; if (A.normal) o.n = this.put(this.attr(A.normal, 3), Float32Array);
      if (A.uv) { const u = this.attr(A.uv, 2); if (map) for (let i = 0; i < u.length; i += 2) { u[i] = u[i] * map.repeat.x + map.offset.x; u[i + 1] = u[i + 1] * map.repeat.y + map.offset.y; if (flip) u[i + 1] = 1 - u[i + 1]; } o.uv = this.put(u, Float32Array); }
      if (A.color) o.c = this.put(this.attr(A.color, 3), Float32Array); if (g.index) o.i = this.put(Uint32Array.from(g.index.array), Uint32Array);
      if (A.skinIndex) { const J = new Uint32Array(A.skinIndex.count * 4); for (let i = 0; i < A.skinIndex.count; i++) ["getX", "getY", "getZ", "getW"].forEach((f, k) => { J[i * 4 + k] = A.skinIndex[f](i); }); o.j = this.put(J, Uint32Array); o.w = this.put(this.attr(A.skinWeight, 4), Float32Array); }
      this.geos.push(o); this.gi.set(key, this.geos.length - 1); return this.geos.length - 1;
    }
    async mat(m) {
      if (this.mi.has(m)) return this.mi.get(m); let kind = ""; try { kind = m.customProgramCacheKey(); } catch (e) {} if (/^function|=>/.test(kind) || kind.length > 20) kind = "";
      const hex = c => c ? [c.r, c.g, c.b] : null;
      this.mats.push({ type: m.type, kind, tag: TAGS.get(m) || "", color: hex(m.color), spec: hex(m.specular), shin: m.shininess, emis: hex(m.emissive), op: m.opacity, tr: m.transparent, side: m.side, add: m.blending === T.AdditiveBlending, vc: !!m.vertexColors, fog: m.fog, dw: m.depthWrite, dt: m.depthTest,
        map: await texName(m.map), nmap: await texName(m.normalMap), nscale: m.normalScale ? m.normalScale.x : 1, smap: await texName(m.specularMap), emap: !!m.emissiveMap });
      this.mi.set(m, this.mats.length - 1); return this.mats.length - 1;
    }
    propOf(g) { for (const k in props) if (props[k].g === g) return k; for (const k in beast) if (beast[k].g === g) return k; return null; }
    async node(o, skip) {
      if (skip && skip(o)) return null; const q = o.quaternion, r = { t: [o.position.x, o.position.y, o.position.z, q.x, q.y, q.z, q.w, o.scale.x, o.scale.y, o.scale.z] }; if (this.names.has(o)) r.n = this.names.get(o); if (o.rotation.order !== "XYZ") r.ro = o.rotation.order;
      const show = o.visible || this.hidden;
      if (o.isInstancedMesh) { if (!o.userData.kind) return null; const n = o.count, M = this.put(o.instanceMatrix.array.slice(0, n * 16), Float32Array); r.inst = { k: o.userData.kind, n, m: M, c: o.instanceColor ? this.put(o.instanceColor.array.slice(0, n * 3), Float32Array) : null, mid: o.userData.mid.toArray(), rad: o.userData.rad }; }
      else if (o.isSprite) { r.sprite = { size: [o.scale.x, o.scale.y], map: await texName(o.material.map) }; }
      else if (o.isMesh && show && !(o.material.visible === false)) { const pk = this.propOf(o.geometry); if (pk) { r.prop = pk; if (o.userData.tint) r.tint = new T.Color(o.userData.tint).toArray(); } else { r.g = this.geo(o.geometry, o.material.map); r.m = await this.mat(o.material); } if (o.castShadow) r.cs = 1; }
      const kids = []; for (const c of o.children) { if (!o.isMesh || !(!c.visible && c.isMesh)) { const k = await this.node(c, skip); if (k) kids.push(k); } } if (kids.length) r.kids = kids; return r;
    }
    async save(name, extra) { const all = new Uint8Array(this.len); let o = 0; for (const b of this.bin) { all.set(b, o); o += b.length; } await __save(name + ".bin", b64(all)); await __save(name + ".json", btoa(unescape(encodeURIComponent(JSON.stringify({ geos: this.geos, mats: this.mats, ...extra }))))); return [name, this.len, this.geos.length, this.mats.length].join(" "); }
  }
  const V = v => v.toArray(), job = {};
  job.props = async () => {
    const p = new Pack(), out = {}; for (const k in props) { const q = props[k], c = PROP[k]; out[k] = { h: c.h, leaf: c.leaf || 0, wall: c.wall || 0, lift: c.lift || 0, body: c.body || 0, g: p.geo(q.g, q.m.map), lo: q.lo ? p.geo(q.lo, q.m.map) : -1, far: q.far ? p.geo(q.far, q.m.map) : -1, map: await texName(q.m.map) }; }
    for (const k in beast) out[k] = { beast: 1, h: BEAST[k].h, g: p.geo(beast[k].g, beast[k].m.map), lo: -1, far: -1, map: await texName(beast[k].m.map) };
    out.owl = { beast: 2, h: OWLH, zc: owlU.zc.value, g: p.geo(owlSkin.geometry, owlSkin.material.map), lo: -1, far: -1, map: await texName(owlSkin.material.map), glow: owlRig.head.children.filter(o => o.isSprite).map(o => [...V(o.position), o.scale.x]), head: V(owlRig.head.position) };
    return p.save("props", { props: out });
  };
  job.chars = async () => {
    const res = []; for (const [k, own] of ORDER.flatMap(k => [[k], ...OUTFITS[k].filter(x => x[3]).map(x => [k, x])])) {
      const key = own ? k + "_" + own[0] : k; if (!await fetchSkin(k, key)) throw new Error("no model " + key);
      const p = new Pack(), o = skins[key], M = o.mesh; o.scene.updateMatrixWorld(true); const bones = M.skeleton.bones, short = b => b.name.replace(/^mixamorig:?/, "");
      const pw = o.hipInv.clone().invert(), list = bones.map((b, i) => ({ n: short(b), p: bones.indexOf(b.parent), t: [...V(b.position), b.userData.r0 ? 0 : 0], ib: M.skeleton.boneInverses[i].clone().multiply(M.bindMatrix).toArray(), s: V(b.scale), q0: V(b.userData.q0), p0: V(b.userData.p0), al: V(b.userData.al), pos: V(b.position) }));
      const tex = {}; for (const [of, , , x] of own ? [["classic"]] : OUTFITS[k]) if (!x) tex[of] = await texName(dyed(k, o, of));
      const hats = {}; for (const [of, , , x] of own ? [["classic"]] : OUTFITS[k]) if (!x) { dressSkin(k, o, of); if (o.hat) hats[of] = await p.node(o.hat); }
      dressSkin(k, o, "classic");
      const g = p.geo(M.geometry, M.material.map);
      res.push(await p.save("char_" + key, { g, glow: own && own[3].glow || 0, bones: list, hipParent: pw.toArray(), hipPQ: V(o.hipPQ), K: o.K, sc: GLB[k].h / o.K * HEADY[k] / o.headY, headY: o.headY, headPos: (o.headY - o.B.Hips.userData.p0.y) * o.K, starY: (1.12 - o.headY) * o.K, tex, nmap: await texName(o.mat.normalMap), hats,
        fing: o.fing.map(f => ({ b: bones.indexOf(f.b), pi: V(f.pi), ax: V(f.ax) })), fit: o.fit.map(f => f ? { b: bones.indexOf(f.b), a: V(f.a) } : null), touch: o.touch.map(([b, q]) => [bones.indexOf(b), ...V(q)]) }));
    }
    const H = MOVES; await __save("moves.bin", b64(new Uint8Array(H.d.buffer, H.d.byteOffset, H.d.byteLength))); await __save("moves.json", btoa(JSON.stringify({ bones: H.bones, clips: H.clips, st: H.st, mir: H.mir }))); return res.join("\n");
  };
  const legPack = async (name, len, back, theme, want) => { let L; for (let i = 0; i < 40; i++) { L = makeLeg(len, back, theme); if (!want || L.allowed.join() === want) break; killObj(L.g); }
    const p = new Pack(); for (const s in L.arms) p.names.set(L.arms[s], "arm" + s); const tree = await p.node(L.g); const r = await p.save("leg_" + name, { tree, theme, len, jl: L.jl, back, allowed: L.allowed }); killObj(L.g); return r; };
  job.legs = async th => { const r = []; r.push(await legPack(th + "_start", 130, 14, th)); if (th === "beach" || th === "street") r.push(await legPack(th + "_lesson", 250, 14, th)); let i = 0; for (const [len, w] of [[118, "-1"], [150, "1"], [135, "-1,1"]]) r.push(await legPack(th + "_" + i++, len, 0, th, w)); return r.join("\n"); };
  job.things = async () => {
    const p = new Pack(), obst = {}, q = {}; p.names.clear();
    for (const th in OBST) { obst[th] = {}; for (const ty in OBST[th]) { obst[th][ty] = []; for (let i = 0; i < OBST[th][ty].length; i++) { const t = TPL[obsTpl(th, ty, i)], bx = t.userData.box; obst[th][ty].push({ box: [bx.x, bx.z, bx.top], tree: await p.node(t) }); } } }
    for (const [k, f] of [["shark", mkShark], ["car", mkCar], ["crab", mkCrab], ["banner", mkBanner], ["mast", mkMast], ["vine", mkVineGap], ["pig", mkPig]]) { const o = f(); for (const [n, x] of Object.entries(o.userData)) if (x && x.isObject3D) p.names.set(x, n); q[k] = await p.node(o); }
    const ups = {}; for (const k in UPS) { const o = mkUp(k); p.names.set(o.userData.b, "b"); ups[k] = await p.node(o); }
    const coin = { g: p.geo(coinIM.geometry), m: await p.mat(coinIM.material) };
    return p.save("things", { obst, qte: q, ups, coin });
  };
  job.life = async () => {
    const p = new Pack(), nm = (o, n) => p.names.set(o, n); p.hidden = true; if (stageBuilt) { while (stage.children.length) stage.remove(stage.children[0]); stageBuilt = false; } buildStage();
    nm(birdG, "birds"); birds.forEach((b, i) => { nm(b, "bird" + i); b.userData.w.forEach((w, j) => nm(w, "w" + j)); });
    nm(uw, "reef"); bubbles.forEach((b, i) => nm(b, "bubble" + i)); fishes.forEach((f, i) => { nm(f, "fish" + i); nm(f.userData.tail, "tail"); }); schools.forEach((c, i) => { nm(c, "school" + i); }); turtles.forEach((t, i) => { nm(t, "turtle" + i); t.userData.fl.forEach((f, j) => nm(f, "fl" + j)); }); jellies.forEach((j, i) => nm(j, "jelly" + i));
    nm(isles, "isles"); nm(beams, "beams"); nm(dfly, "flies"); flies.forEach((d, i) => { nm(d, "fly" + i); d.userData.ws.forEach((w, j) => nm(w, "w" + j)); }); nm(moon, "moon");
    const vis = [birdG, uw, isles, beams, dfly]; const tree = { t: [0, 0, 0, 0, 0, 0, 1, 1, 1, 1], kids: [] }; for (const g of [...vis, moon, stage]) { if (g === stage) nm(g, "stage"); if (g === uw) for (const c of g.children) c.visible = true; tree.kids.push(await p.node(g)); }
    const fins = { n: "fins", t: tree.t, kids: [] }; sharks.forEach((s, i) => nm(s, "fin" + i)); for (const s of sharks) fins.kids.push(await p.node(s)); const jump = { n: "jumpers", t: tree.t, kids: [] }; for (const j of jumpers) { j.f.visible = true; jump.kids.push(await p.node(j.f)); } tree.kids.push(fins, jump);
    const extra = { cloud: await texName(cloudTex), glint: await texName(glintTex), foam: await texName(foamTex), blob: await texName(blobTex) };
    for (const [w, d] of [["Move", "both"], ["Jump", "up"], ["Slide", "down"], ["Go round", "both"]]) extra["paint_" + w.split(" ")[0].toLowerCase()] = await texName(paint(w, d).material.map);
    return p.save("life", { tree, extra });
  };
  job.sfx = async () => {
    const keep = [ac, master, muted], SR = 44100, st = setTimeout; const kinds = ["thud", "skid", "chomp", "whoosh", "ok", "snap", "honk", "hop", "land", "swish", "swoosh", "nm", "heart", "chime", "screech", "dive", "kick", "tom", "cow", "whistle", "drip", "frog", "cricket", "bubble", "horn", "growl", "squeal", "crack", "ooh", "pop", "coin", "ding", "fanfare", "hoot"], keepS = { ...sbuf }; for (const k in sbuf) delete sbuf[k]; let n = 0;
    for (const kind of kinds) { const O = new OfflineAudioContext(1, SR * 2, SR); let base = 0; const later = [];   // timers inside a sound become offsets on the offline clock
      const fake = new Proxy(O, { get(t, k) { if (k === "currentTime") return base; const v = t[k]; return typeof v === "function" ? v.bind(t) : v; } }); ac = fake; master = O.createGain(); master.connect(O.destination); muted = false;
      noiseBuf = O.createBuffer(1, SR, SR); const d = noiseBuf.getChannelData(0); for (let i = 0; i < SR; i++) d[i] = Math.random() * 2 - 1;
      window.setTimeout = (f, ms) => { later.push([f, base + ms / 1000]); return 0; }; if (kind === "hoot") hoot(); else sfx(kind); while (later.length) { const [f, at] = later.shift(); base = at; f(); } window.setTimeout = st;
      const b = (await O.startRendering()).getChannelData(0); let end = b.length; while (end > 200 && Math.abs(b[end - 1]) < .0006) end--; const pcm = new Int16Array(end); for (let i = 0; i < end; i++) pcm[i] = Math.max(-1, Math.min(1, b[i])) * 32767;
      const H = new DataView(new ArrayBuffer(44)), s4 = (o, s) => { for (let i = 0; i < 4; i++) H.setUint8(o + i, s.charCodeAt(i)); }; s4(0, "RIFF"); H.setUint32(4, 36 + end * 2, true); s4(8, "WAVE"); s4(12, "fmt "); H.setUint32(16, 16, true); H.setUint16(20, 1, true); H.setUint16(22, 1, true); H.setUint32(24, SR, true); H.setUint32(28, SR * 2, true); H.setUint16(32, 2, true); H.setUint16(34, 16, true); s4(36, "data"); H.setUint32(40, end * 2, true);
      const w = new Uint8Array(44 + end * 2); w.set(new Uint8Array(H.buffer)); w.set(new Uint8Array(pcm.buffer), 44); await __save("sfx/" + kind + ".wav", b64(w)); n++; }
    [ac, master, muted] = keep; Object.assign(sbuf, keepS); return "sfx " + n;
  };
  window.__job = job;
};

(async () => {
  const srv = http.createServer((q, r) => { const f = path.join(ROOT, decodeURIComponent(new URL(q.url, "http://x").pathname).replace(/\/$/, "/index.html")); if (!f.startsWith(ROOT) || !fs.existsSync(f)) { r.statusCode = 404; return r.end(); }
    let b = fs.readFileSync(f); if (f.endsWith("index.html")) b = b.toString().replace("window.__game = {", "window.__ev = c => eval(c); window.__game = {"); r.setHeader("Content-Type", MIME[f.split(".").pop()] || "application/octet-stream"); r.end(b); }).listen(0);
  const url = `http://localhost:${srv.address().port}/`, br = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"] });
  fs.mkdirSync(OUT + "/tex", { recursive: true }); fs.mkdirSync(OUT + "/sfx", { recursive: true });
  const work = [["props"], ["chars"], ["things"], ["life"], ["sfx"], ...["beach", "street", "forest", "ocean", "junk", "wreck", "pigs"].map(t => ["legs", t])].filter(w => !only || only.split(",").some(o => w.join(":").startsWith(o)));
  const lane = async id => { const p = await br.newPage({ viewport: { width: 200, height: 200 } }); p.on("pageerror", e => console.log("ERR", e.message));
    await p.exposeFunction("__save", (n, d) => fs.writeFileSync(path.join(OUT, n), Buffer.from(d, "base64")));
    await p.addInitScript(() => { let s = 20261231; Math.random = () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; localStorage.idSet = JSON.stringify({ gfx: "high", hap: true, mv: 1, sv: 1 }); localStorage.idTut = "1"; localStorage.idBest = "20000"; });
    await p.goto(url); await p.waitForFunction(() => { const g = window.__game; return g && g.models.shark.skin && g.models.pine.skin && g.models.fish.skin && Object.keys(g.props).length >= 16 && g.beast.reefshark && g.beast.crab && g.owlSkin && Object.keys(g.props).every(k => k === "crate" || g.props[k].lo) && ["man", "woman", "elder", "dancer"].every(k => g.props[k].far); }, null, { timeout: 90000 });
    await p.evaluate(s => { __ev("requestAnimationFrame = () => 0"); __ev("(" + s + ")()"); }, INPAGE.toString());
    while (work.length) { const w = work.shift(), t = Date.now(); try { console.log(await p.evaluate(([a, b]) => __job[a](b), w), ((Date.now() - t) / 1000).toFixed(1) + "s"); } catch (e) { console.log("FAILED", w.join(":"), e.message.slice(0, 600)); process.exitCode = 1; } } await p.close(); };
  await Promise.all([lane(0), lane(1), lane(2)]); await br.close(); srv.close();
})();
