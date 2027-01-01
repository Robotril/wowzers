#!/usr/bin/env python3
"""Split build/index.pck in three: index.pck with what the first screen and the first two maps need, outfits.pck, later.pck and a skin_<name>.pck for every character or outfit with a model of its own, with what tools/later.gd listed."""
import os, re, struct, sys
B = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "build"); P = os.path.join(B, "index.pck")
d = open(P, "rb").read(); magic, ver, a, b, c, flags, base = struct.unpack_from("<4s5IQ", d, 0); assert magic == b"GDPC" and ver == 2, (magic, ver)
n, = struct.unpack_from("<I", d, 96); i = 100; files = []
for _ in range(n):
    l, = struct.unpack_from("<I", d, i); name = d[i + 4:i + 4 + l].rstrip(b"\0").decode(); i += 4 + l
    off, size = struct.unpack_from("<QQ", d, i); md5 = d[i + 16:i + 32]; fl, = struct.unpack_from("<I", d, i + 32); i += 36; files.append((name, d[base + off:base + off + size], md5, fl))
KINDS = ["outfits", "later"] + sorted(f[:-4] for f in os.listdir(B) if f.startswith("skin_") and f.endswith(".txt"))
lists = {k: {x[6:] for x in open(os.path.join(B, k + ".txt")).read().split("\n")} for k in KINDS}
def home(name):   # which pack a file goes in. Imported pictures live elsewhere under the same file name plus a checksum
    name = name.removeprefix("res://"); m = re.match(r"\.godot/imported/(.+)-[0-9a-f]{32}\.", name)
    for k, l in lists.items():
        if name.removesuffix(".import").removesuffix(".remap") in l or m and "assets/tex/" + m[1] in l: return k
    return "index"
def write(k):
    head = b""; body = []; at = 0; fs = [f for f in files if home(f[0]) == k]; path = os.path.join(B, k + ".pck")
    for name, x, md5, fl in fs:
        e = name.encode(); e += b"\0" * (-len(e) % 4); head += struct.pack("<I", len(e)) + e + struct.pack("<QQ", at, len(x)) + md5 + struct.pack("<I", fl); body.append(x + b"\0" * (-len(x) % 32)); at += len(body[-1])
    start = 100 + len(head); gap = -start % 32
    open(path, "wb").write(struct.pack("<4s5IQ", magic, ver, a, b, c, flags, start + gap) + b"\0" * 64 + struct.pack("<I", len(fs)) + head + b"\0" * gap + b"".join(body)); print(k, len(fs), "files", os.path.getsize(path))
for k in ["index"] + KINDS: write(k)
for k in lists: os.remove(os.path.join(B, k + ".txt"))
H = os.path.join(B, "index.html"); h = open(H).read(); h, k = re.subn(r'"index\.pck":\d+', f'"index.pck":{os.path.getsize(P)}', h); assert k == 1; open(H, "w").write(h)
