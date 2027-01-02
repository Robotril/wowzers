#!/usr/bin/env python3
"""Publish the game to Cloudflare. Uploads only files that changed, then switches the Worker over.
Needs CLOUDFLARE_ACCOUNT_ID and CLOUDFLARE_API_TOKEN (permissions: Workers Scripts edit, Workers KV Storage edit).
The Godot build also needs "pip install brotli": its engine and data are stored brotli-compressed, about a third smaller than gzip."""
import gzip, hashlib, json, os, subprocess, sys, urllib.parse, urllib.request, urllib.error, uuid
from concurrent.futures import ThreadPoolExecutor
GODOT = sys.argv[1:] == ["godot"]   # "deploy.py godot" publishes godot/build (made by godot/tools/web.sh) at its own address; without it, the web game
NAME = "island-dash-godot" if GODOT else "island-dash"; KV = NAME + "-static"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); SRC = os.path.join(ROOT, "godot", "build") if GODOT else ROOT
API = "https://api.cloudflare.com/client/v4/accounts/" + os.environ["CLOUDFLARE_ACCOUNT_ID"]
TYPES = {"html": "text/html; charset=utf-8", "js": "text/javascript; charset=utf-8", "glb": "model/gltf-binary", "mp3": "audio/mpeg", "bin": "application/octet-stream", "webp": "image/webp", "woff2": "font/woff2", "pck": "application/octet-stream", "png": "image/png"}

def call(method, path, body=None, ctype="application/json"):
    r = urllib.request.Request(API + path, method=method, data=json.dumps(body).encode() if isinstance(body, (dict, list)) else body,
                               headers={"Authorization": "Bearer " + os.environ["CLOUDFLARE_API_TOKEN"], "Content-Type": ctype})
    try:
        with urllib.request.urlopen(r, timeout=90) as f: return json.load(f)
    except urllib.error.HTTPError as e: sys.exit(f"{method} {path.split('?')[0]} -> {e.code} {e.read()[:400].decode(errors='replace')}")

files = sorted(os.path.relpath(os.path.join(d, f), SRC) for d, _, fs in os.walk(SRC) for f in fs) if GODOT else subprocess.check_output(["git", "ls-files"], cwd=ROOT, text=True).split("\n")
files = [f for f in files if f and f.rsplit(".", 1)[-1] in TYPES and not f.startswith(("cloudflare/", "godot/", "app/", "tools/", ".")) and f not in ("music-10min.mp3", "tropical-loop.wav", "HANDOFF.md", "UNITY-HANDOFF.md", "CREDITS.md")]   # the old music is kept in the repo but no longer used
manifest = {}
def squeeze(f): return GODOT and f.endswith((".bin", ".pck", ".js"))
for f in files:
    data = open(os.path.join(SRC, f), "rb").read()
    manifest[f] = [hashlib.sha256(data + (b"br" if squeeze(f) else b"")).hexdigest()[:32], TYPES[f.rsplit(".", 1)[-1]], len(data)] + (["br"] if squeeze(f) else [])

spaces = call("GET", "/storage/kv/namespaces?per_page=100")["result"]
ns = next((n["id"] for n in spaces if n["title"] == KV), None) or call("POST", "/storage/kv/namespaces", {"title": KV})["result"]["id"]
have = {k["name"] for k in call("GET", f"/storage/kv/namespaces/{ns}/keys?limit=1000")["result"]}
todo = [f for f in files if manifest[f][0] not in have]
def body(f):
    data = open(os.path.join(SRC, f), "rb").read()
    if not squeeze(f): return data
    import brotli
    return brotli.compress(gzip.decompress(data) if f.endswith(".bin") else data, quality=11, lgwin=24)
def put(f): call("PUT", f"/storage/kv/namespaces/{ns}/values/{manifest[f][0]}", body(f), "application/octet-stream")
with ThreadPoolExecutor(4) as ex: list(ex.map(put, todo))
print(f"{len(files)} files, {len(todo)} uploaded")

code = open(os.path.join(ROOT, "cloudflare", "worker.js")).read().replace("/*MANIFEST*/{}", json.dumps(manifest))
b = uuid.uuid4().hex
meta = {"main_module": "worker.js", "compatibility_date": "2026-12-01", "bindings": [{"type": "kv_namespace", "name": "FILES", "namespace_id": ns}]}
form = (f'--{b}\r\nContent-Disposition: form-data; name="metadata"\r\nContent-Type: application/json\r\n\r\n{json.dumps(meta)}\r\n'
        f'--{b}\r\nContent-Disposition: form-data; name="worker.js"; filename="worker.js"\r\nContent-Type: application/javascript+module\r\n\r\n{code}\r\n--{b}--\r\n').encode()
call("PUT", f"/workers/scripts/{NAME}", form, "multipart/form-data; boundary=" + b)
call("POST", f"/workers/scripts/{NAME}/subdomain", {"enabled": True, "previews_enabled": False})
print(f"live: https://{NAME}.{call('GET', '/workers/subdomain')['result']['subdomain']}.workers.dev")

# The web game also has a second address, for networks and apps that block workers.dev. Same code, same stored files.
if not GODOT:
    call("PATCH", f"/pages/projects/{NAME}", {"deployment_configs": {"production": {"kv_namespaces": {"FILES": {"namespace_id": ns}}, "compatibility_date": "2025-01-01"}}})
    b = uuid.uuid4().hex; code = open(os.path.join(ROOT, "cloudflare", "worker.js")).read().replace("/*MANIFEST*/{}", json.dumps(manifest))
    part = lambda n, v, f="", t="": f'--{b}\r\nContent-Disposition: form-data; name="{n}"{f}\r\n{t}\r\n{v}\r\n'
    form = part("manifest", "{}") + part("branch", "main") + part("_worker.js", code, '; filename="_worker.js"', "Content-Type: application/javascript+module\r\n") + f"--{b}--\r\n"
    call("POST", f"/pages/projects/{NAME}/deployments", form.encode(), f"multipart/form-data; boundary={b}")
    print("live: https://" + call("GET", f"/pages/projects/{NAME}")["result"]["subdomain"])
