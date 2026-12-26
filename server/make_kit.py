#!/usr/bin/env python3
"""Builds the Globe Server kits for Windows and Linux.

  make_kit.py --version 0.2.0 --game ../game/builds/0.2.0 --key <release-signing.key> --notes "What is new" --out <folder>

--game holds the exported game in linux/ and windows/ (game/tools/export.sh). Both go into both kits, because players
on either system download from the server. --key is the key that players' launchers trust; it is never in the repository.
--launcher windows=0.2.0:"Globe Launcher.exe":<folder> publishes a new launcher as well.
"""
import argparse, hashlib, json, os, shutil, subprocess, tarfile, time, zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
SYSTEMS = {"linux": "", "windows": ".exe"}


def build(system, src, out):
    subprocess.run(["go", "build", "-trimpath", "-ldflags=-s -w", "-o", out, "."], cwd=src, check=True,
                   env={**os.environ, "GOOS": system, "GOARCH": "amd64", "CGO_ENABLED": "0"})


def sums(d):
    out = {}
    for base, _, files in os.walk(d):
        for f in files:
            p = os.path.join(base, f)
            if os.path.islink(p):
                raise SystemExit(f"{p} is a link")
            with open(p, "rb") as h:
                out[os.path.relpath(p, d).replace(os.sep, "/")] = hashlib.file_digest(h, "sha256").hexdigest()
    return dict(sorted(out.items()))


def make(system, a, made):
    top = os.path.join(a.out, "work-" + system, "Globe-Server-" + a.version)
    app = os.path.join(top, "app")
    shutil.rmtree(os.path.dirname(top), ignore_errors=True)
    os.makedirs(os.path.join(app, "news"))
    exe = SYSTEMS[system]
    build(system, HERE, os.path.join(app, "Globe-Server" + exe))
    build(system, os.path.join(HERE, "../launcher/backend"), os.path.join(app, "globe-backend" + exe))
    shutil.copy2(os.path.join(app, "Globe-Server" + exe), os.path.join(top, "Globe-Server" + exe))
    releases = []
    for s in SYSTEMS:
        d = os.path.join(a.game, s)
        if not os.path.isdir(d):
            if s == system:
                raise SystemExit(f"{d} is missing")
            print(f"WARNING: no game for {s} players, {d} is missing")
            continue
        shutil.copytree(d, os.path.join(app, "game-" + s), ignore=shutil.ignore_patterns("server_data", "server-data"))
        releases.append({"product": "game", "platform": s, "version": a.version, "exe": "Globe.exe" if s == "windows" else "Globe.x86_64", "dir": "game-" + s})
    for l in a.launcher:
        s, rest = l.split("=", 1)
        version, name, d = rest.split(":", 2)
        shutil.copytree(d, os.path.join(app, "launcher-" + s))
        releases.append({"product": "launcher", "platform": s, "version": version, "exe": name, "dir": "launcher-" + s})
    for n in a.news:
        shutil.copy(n, os.path.join(app, "news"))
    shutil.copy(a.key, os.path.join(app, "release-signing.key"))
    about = {"version": a.version, "made": made, "notes": a.notes, "releases": releases, "fewer": a.fewer, "files": sums(app)}
    with open(os.path.join(app, "app.json"), "w") as f:
        json.dump(about, f, indent=1)
    text = open(os.path.join(HERE, "kit/READ ME.txt")).read()
    with open(os.path.join(top, "READ ME.txt"), "w", newline="\r\n" if system == "windows" else "\n") as f:
        f.write(text)
    if system == "linux":
        shutil.copy(os.path.join(HERE, "kit/globe-server.service"), top)
    if a.unpacked:
        return print(top)
    name = os.path.join(a.out, f"Globe-Server-{a.version}-{system.capitalize()}")
    if system == "windows":
        name += ".zip"
        with zipfile.ZipFile(name, "w", zipfile.ZIP_DEFLATED, compresslevel=5) as z:
            for base, _, files in os.walk(top):
                for f in files:
                    p = os.path.join(base, f)
                    z.write(p, os.path.relpath(p, os.path.dirname(top)))
    else:
        name += ".tar.gz"
        with tarfile.open(name, "w:gz", compresslevel=5) as t:
            t.add(top, os.path.basename(top), filter=lambda i: (setattr(i, "uid", 0), setattr(i, "gid", 0), setattr(i, "uname", ""), setattr(i, "gname", ""), i)[-1])
    shutil.rmtree(os.path.dirname(top))
    print(f"{name}  {os.path.getsize(name) >> 20} MB")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--version", required=True)
    p.add_argument("--game", required=True)
    p.add_argument("--key", required=True)
    p.add_argument("--out", required=True)
    p.add_argument("--notes", default="")
    p.add_argument("--news", action="append", default=[], help="a news file such as 2026-12-26-update.md")
    p.add_argument("--launcher", action="append", default=[])
    p.add_argument("--fewer", action="append", default=[], help="a count that this version lowers on purpose, such as world.things.crop")
    p.add_argument("--only", choices=list(SYSTEMS))
    p.add_argument("--made", type=int, default=int(time.time()), help="for tests: when the kit was made")
    p.add_argument("--unpacked", action="store_true", help="for tests: only the folder, no zip")
    a = p.parse_args()
    a.game, a.out = os.path.abspath(a.game), os.path.abspath(a.out)
    os.makedirs(a.out, exist_ok=True)
    for s in SYSTEMS:
        if a.only in (None, s):
            make(s, a, a.made)
