// Serves Island Dash from Cloudflare KV. MANIFEST (path -> [content hash, type, size, compression if any]) is filled in by deploy.py.
const MANIFEST = /*MANIFEST*/{};
export default {
  async fetch(req, env) {
    if (req.method !== "GET" && req.method !== "HEAD") return new Response("Method not allowed", { status: 405, headers: { Allow: "GET, HEAD" } });
    let path; try { path = decodeURIComponent(new URL(req.url).pathname).slice(1) || "index.html"; } catch { return new Response("Bad request", { status: 400 }); }
    const f = Object.hasOwn(MANIFEST, path) ? MANIFEST[path] : null; if (!f) return new Response("Not found", { status: 404 });
    const [hash, type, size, enc] = f, etag = `"${hash}"`, fresh = path.startsWith("index.");
    const h = new Headers({ "Content-Type": type, ETag: etag, "Accept-Ranges": enc ? "none" : "bytes", "X-Content-Type-Options": "nosniff",
      "Cache-Control": fresh ? "no-cache" : path.startsWith("fonts/") ? "public, max-age=31536000, immutable" : "public, max-age=86400" });
    if ((req.headers.get("If-None-Match") || "").includes(etag)) return new Response(null, { status: 304, headers: h });
    if (enc) h.set("Content-Encoding", enc);   // stored compressed already: pass it on as it is
    const m = enc ? null : /^bytes=(\d*)-(\d*)$/.exec(req.headers.get("Range") || "");   // iPhones ask for audio in pieces
    if (req.method === "HEAD") { if (!enc) h.set("Content-Length", size); return new Response(null, { headers: h }); }
    if (m && (m[1] || m[2])) {
      const a = m[1] ? +m[1] : Math.max(0, size - +m[2]), b = m[1] && m[2] ? Math.min(+m[2], size - 1) : size - 1;
      if (a > b) return new Response(null, { status: 416, headers: { "Content-Range": `bytes */${size}` } });
      const buf = await env.FILES.get(hash, { type: "arrayBuffer", cacheTtl: 86400 }); if (!buf) return new Response("Unavailable", { status: 503 });
      h.set("Content-Range", `bytes ${a}-${b}/${size}`); return new Response(buf.slice(a, b + 1), { status: 206, headers: h });
    }
    const body = await env.FILES.get(hash, { type: "stream", cacheTtl: 86400 });
    return body ? new Response(body, { headers: h, encodeBody: enc ? "manual" : "automatic" }) : new Response("Unavailable", { status: 503, headers: { "Retry-After": "30" } });
  }
};
