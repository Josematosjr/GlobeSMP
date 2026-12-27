#!/usr/bin/env python3
"""Builds the Globe Server kits for Windows and Linux.

  make_kit.py --version 0.2.0 --game ../game/builds/0.2.0 --key <release-signing.key> --notes "What is new" --out <folder>

--game holds the exported game in linux/ and windows/ (game/tools/export.sh). Both go into both kits, because players
on either system download from the server. --key is the key that players' launchers trust; it is never in the repository.
--launcher windows=0.2.0:"Globe Launcher.exe":<folder> publishes a new launcher as well.

--signed is for servers on the internet, which must not have the key: everything is signed here. --before names folders
signed/ of earlier kits (with their about.json), so that a server can go back to them. It also writes
globe-release.json, which tells running servers about the Linux kit. .github/workflows/release.yml does all that.
"""
import argparse, hashlib, json, os, shutil, subprocess, tarfile, tempfile, time, zipfile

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


def backend(a, *args):
    r = subprocess.run([a.tool, "--data", os.path.dirname(a.key), *args, *(["--key", a.key] if args[0] != "public-key" else [])], capture_output=True, text=True)
    if r.returncode:
        raise SystemExit(f"{args[0]}: {r.stderr or r.stdout}")
    return r.stdout.strip()


def sign(a, app, about, made):
    """Signs the releases, and those of earlier versions again with a higher number. The number is the minute of the kit."""
    build = made // 60
    out = os.path.join(app, "signed")
    os.makedirs(os.path.join(out, "back"))
    for r in about["releases"]:
        backend(a, "sign", "--product", r["product"], "--platform", r["platform"], "--version", r["version"], "--exe", r["exe"], "--notes", a.notes,
                "--dir", os.path.join(app, r["dir"]), "--build", str(build), "--out", os.path.join(out, f"{r['product']}-{r['platform']}.json"))
    for b in a.before:
        old = json.load(open(os.path.join(b, "about.json")))
        if old["made"] // 60 >= build:
            raise SystemExit(f"{b} is not earlier than this version")
        to = os.path.join(out, "back", old["id"])
        os.makedirs(to)
        for n in sorted(os.listdir(b)):
            if n.endswith(".json") and n != "about.json":
                backend(a, "renumber", "--in", os.path.join(b, n), "--out", os.path.join(to, n), "--build", str(build + 1))
    with open(os.path.join(out, "about.json"), "w") as f:
        json.dump({"id": a.version + "-" + time.strftime("%Y%m%d-%H%M%S", time.gmtime(made)), "version": a.version, "made": made}, f)
    return backend(a, "public-key")


def note(a, kit, made):
    """The signed note about the newest kit, for servers that look for updates (online.go)."""
    with open(kit, "rb") as h:
        about = {"version": a.version, "made": made, "file": os.path.basename(kit), "size": os.path.getsize(kit), "sha256": hashlib.file_digest(h, "sha256").hexdigest()}
    plain, out = os.path.join(a.out, "note.tmp"), os.path.join(a.out, "globe-release.json")
    with open(plain, "w") as f:
        json.dump(about, f)
    backend(a, "sign-kit", "--in", plain, "--out", out)
    os.remove(plain)
    print(out)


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
    about = {"version": a.version, "made": made, "notes": a.notes, "releases": releases, "fewer": a.fewer}
    if a.signed:
        about["key"] = sign(a, app, about, made)
        shutil.copytree(os.path.join(app, "signed"), os.path.join(a.out, "signed"), ignore=shutil.ignore_patterns("back"), dirs_exist_ok=True)
    else:
        shutil.copy(a.key, os.path.join(app, "release-signing.key"))
    about["files"] = sums(app)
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
    if a.signed and system == "linux":
        note(a, name, made)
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
    p.add_argument("--signed", action="store_true", help="sign here, so that the kit holds no key")
    p.add_argument("--before", action="append", default=[], help="folder signed/ of an earlier kit")
    a = p.parse_args()
    a.game, a.out, a.key = os.path.abspath(a.game), os.path.abspath(a.out), os.path.abspath(a.key)
    os.makedirs(a.out, exist_ok=True)
    if a.signed: # the backend is the tool that signs. It looks for the key by this name.
        if os.path.basename(a.key) != "release-signing.key":
            raise SystemExit("the key file has to be called release-signing.key")
        tools = tempfile.TemporaryDirectory()
        a.tool = os.path.join(tools.name, "globe-backend")
        subprocess.run(["go", "build", "-o", a.tool, "."], cwd=os.path.join(HERE, "../launcher/backend"), check=True, env={**os.environ, "CGO_ENABLED": "0"})
    for s in SYSTEMS:
        if a.only in (None, s):
            make(s, a, a.made)
