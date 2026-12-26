#!/usr/bin/env python3
"""Takes pictures of built places in the real game. No graphics card needed, but slow (about a minute).
photo_places.py <out folder> <shots file>. Each line of the shots file:
  <picture name> <place id> <hour 0-24> <eye dx,dy,dz> <target dx,dy,dz> [fov]
Offsets count from the centre of the place, y from its ground."""
import json, os, random, shutil, subprocess, sys, tempfile, time
here = os.path.dirname(os.path.abspath(__file__))
proj = os.path.join(here, "../project")
godot = os.environ.get("GODOT", "/home/claude/godot48")
out, shots = os.path.abspath(sys.argv[1]), [l.split() for l in open(sys.argv[2]) if l.strip() and l[0] != "#"]
os.makedirs(out, exist_ok=True)
places = {}
for f in ("places.json", "places.earth.json", "places.worlds.json"):
    path = os.path.join(proj, "data", f)
    if os.path.exists(path):
        for p in json.load(open(path))["places"]: places[p["id"]] = p
film = ["until c.state != 'connect' and c.state != 'menu' or c.menu != null", "wait 1", "gd c.cine.reset()", "gd c.show_menu(null)", "act start ['earth']", "until c.state == 'intro' or c.state == 'play'", "wait 1.2",
        "gd c.cine.input()", "until c.state == 'play'", "wait 1", "gd c.show_menu(null)", "cmd tutorial skip", "cmd gamemode creative", "wait 1", "gd c.set('hide_ui', true)",
        "gd v.set('radius', %s)" % os.environ.get("RADIUS", "12")]
film.insert(0, "fast 1")  # draws only the frames that end up in a picture
last = None
for s in shots:
    name, pid, hour = s[:3]
    p = places[pid]
    e, t = [[float(v) for v in q.split(",")] for q in s[3:5]]
    if last != p["planet"] + pid:
        film += [f"cmd tp {p['planet']} {p['x'] + 0.5} {p['z'] + 0.5}", "wait 1.5"]
        last = p["planet"] + pid
    g = f"v.core('{p['planet']}').height({p['x']}, {p['z']})"
    film += [f"cmd time {hour}", f"gd p.set('fly', true)", f"gd get_node('/root/Net').act('command', ['tp %f %f %f' % [{p['x'] + 0.5 + e[0]}, {g} + {1 + e[1] - 1.62}, {p['z'] + 0.5 + e[2]}]])", "wait 1",
             f"gd p.set('yaw', atan2({e[0] - t[0]}, {e[2] - t[2]}))", f"gd p.set('pitch', atan2({t[1] - e[1]}, {max(0.01, ((e[0] - t[0]) ** 2 + (e[2] - t[2]) ** 2) ** 0.5)}))"]
    if len(s) > 5: film += [f"gd p.set('fov_now', {s[5]})", f"gd v.cam.set('fov', {s[5]})"]
    film += ["gd c.show_menu(null)", "wait 2", "until v.near_r > %s" % os.environ.get("NEAR", "300"), "wait 1.5", "gd c.cine.titles.clear()", "until c.cine.title_t < 0", "shot " + name]
d = tempfile.mkdtemp()
open(d + "/film.txt", "w").write("\n".join(film) + "\n")
port = random.randint(25000, 29000)
env = dict(os.environ, XDG_DATA_HOME=d + "/x")
srv = subprocess.Popen([godot, "--headless", "--path", proj, "--", "--server", "--port", str(port), "--data", d + "/save"], stdout=open(out + "/server.log", "w"), stderr=subprocess.STDOUT, env=env)
try:
    for i in range(100):
        time.sleep(0.2)
        if "ready on port" in open(out + "/server.log").read(): break
    subprocess.run(["timeout", os.environ.get("T", "280"), "xvfb-run", "-a", "-s", "-screen 0 %sx24" % os.environ.get("R", "1280x720"), godot, "--path", proj, "--audio-driver", "Dummy", "--resolution", os.environ.get("R", "1280x720"),
                    "--", "--windowed", "--film", d + "/film.txt", "--shots", out, "--join", f"127.0.0.1:{port}", "--name", "Jose"], stdout=open(out + "/client.log", "w"), stderr=subprocess.STDOUT, env=env)
finally:
    srv.terminate()
    srv.wait()
    shutil.rmtree(d, ignore_errors=True)
seen = {}
for l in open(out + "/client.log"):
    if any(k in l for k in ("shot ", "film:", "ERROR", "at:")): seen[l.strip()[:200]] = seen.get(l.strip()[:200], 0) + 1
for l, n in list(seen.items())[:30]: print(n, l)
