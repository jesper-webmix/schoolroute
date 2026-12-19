#!/usr/bin/env python3
"""Haalt CC0-assets op bij Poly Haven. Gebruik: polyhaven_fetch.py <type> <id> <res> <doelmap>
type: models | textures | hdris. Alle Poly Haven assets zijn CC0."""
import json, os, sys, urllib.request

def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"})
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read()

def save(url, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "wb").write(get(url))

def main():
    kind, aid, res, out = sys.argv[1:5]
    files = json.loads(get(f"https://api.polyhaven.com/files/{aid}"))
    base = os.path.join(out, aid)
    if kind == "models":
        g = files["gltf"][res]["gltf"]
        save(g["url"], os.path.join(base, os.path.basename(g["url"])))
        for rel, info in g.get("include", {}).items():
            save(info["url"], os.path.join(base, rel))
    elif kind == "textures":
        if "Diffuse" not in files and "col1" in files:
            files["Diffuse"] = files["col1"]
        for mp in ("Diffuse", "nor_gl", "Rough", "arm"):
            if mp in files and res in files[mp]:
                f = files[mp][res].get("jpg") or files[mp][res].get("png")
                if f:
                    save(f["url"], os.path.join(base, f"{mp}_{res}.jpg"))
    elif kind == "hdris":
        h = files["hdri"][res]["hdr"]
        save(h["url"], os.path.join(base, f"{aid}_{res}.hdr"))
    print("ok", kind, aid)

main()
