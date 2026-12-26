#!/usr/bin/env python3
"""Turns Godot's web export into the page that gets hosted.
Usage: make.py <export folder> <site folder> <version>"""
import hashlib, json, re, shutil, sys
from pathlib import Path

here = Path(__file__).resolve().parent
src, out, version = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
parts = ["index.js", "index.wasm", "index.pck", "index.audio.worklet.js", "index.audio.position.worklet.js"]
digest = hashlib.sha256()
for name in parts:
    digest.update((src / name).read_bytes())
for name in ["shell.html", "sw.js", "manifest.webmanifest"]:
    digest.update((here / name).read_bytes())
tag = f"{version}-{digest.hexdigest()[:8]}"
folder = f"game-{tag}"

out.mkdir(parents=True, exist_ok=True)
for old in out.glob("game-*"):
    shutil.rmtree(old)
(out / folder).mkdir()
for name in parts:
    shutil.copy(src / name, out / folder / name)

config = json.loads(re.search(r"const GODOT_CONFIG = (\{.*?\});", (src / "index.html").read_text()).group(1))
config["executable"] = f"{folder}/index"
config["mainPack"] = f"{folder}/index.pck"
config["fileSizes"] = {f"{folder}/{n}": (src / n).stat().st_size for n in ["index.pck", "index.wasm"]}
for name, target in [("shell.html", "index.html"), ("sw.js", "sw.js"), ("manifest.webmanifest", "manifest.webmanifest")]:
    text = (here / name).read_text().replace("@V@", tag).replace("@DIR@", folder).replace("@CONFIG@", json.dumps(config))
    (out / target).write_text(text)
for name in ["icon-180.png", "icon-192.png", "icon-512.png", "icon-mask.png", "share.jpg"]:
    shutil.copy(here / name, out / name)
(out / ".nojekyll").touch()
print(tag)
