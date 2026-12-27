#!/usr/bin/env python3
"""The bad cases for saves: an old world in a new version, new terrain, a stop in the middle, a full disk, a damaged
file, blocks that vanished. About a minute. Needs the built core and, for the full disk, permission to mount."""
import json, os, random, re, shutil, signal, sqlite3, subprocess, sys, tempfile, threading, time
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.join(HERE, "../project")
GODOT = os.environ.get("GODOT", "/home/claude/godot48")
OLD = os.path.join(HERE, "../tests/saves/0.1.0/world.db")  # made by the real 0.1.0 server
HOUSE = "16650,25674"  # where the bot built in that world
PICTURE = "569b69ea8f1067b8"  # what the real 0.1.x game shows there
TMP = tempfile.mkdtemp(prefix="saves-")
results, port_lock, port = [], threading.Lock(), [24000 + random.randrange(600)]


def ok(name, good, note=""):
    results.append(bool(good))
    print(("ok    " if good else "FAIL  ") + name + (f"  {note}" if note else ""), flush=True)


def next_port():
    with port_lock:
        port[0] += 1
        return port[0]


def world(name, src=OLD, root=TMP):
    d = os.path.join(root, name)
    os.makedirs(d)
    if src:
        shutil.copy(src, os.path.join(d, "world.db"))
    return d


def project(name, change):
    """A copy of the game with something changed, as a later version would be."""
    d = os.path.join(TMP, "project-" + name)
    shutil.copytree(PROJECT, d, ignore=shutil.ignore_patterns("*.dll"))
    change(d)
    return d


def edit(path, a, b):
    s = open(path).read()
    assert a in s, (path, a)
    open(path, "w").write(s.replace(a, b))


def check(d, p=PROJECT):
    r = subprocess.run([GODOT, "--headless", "--path", p, "--", "--check", "--data", d], capture_output=True, text=True, timeout=120)
    m = re.search(r"^GLOBE-CHECK (.*)$", r.stdout, re.M)
    return json.loads(m[1]) if m else {"ok": False, "code": "crash", "message": (r.stdout + r.stderr)[-600:]}


class Server:
    def __init__(self, d, p=PROJECT, *more):
        self.port, self.lines, self.d = next_port(), [], d
        self.p = subprocess.Popen([GODOT, "--headless", "--path", p, "--", "--server", "--stdin", "--port", str(self.port), "--data", d, *more],
                                  stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        threading.Thread(target=self._read, daemon=True).start()

    def _read(self):
        for l in self.p.stdout:
            self.lines.append(l.rstrip())

    def saw(self, text, sec=20):
        end = time.time() + sec
        while time.time() < end:
            if any(text in l for l in self.lines):
                return True
            if self.p.poll() is not None:
                time.sleep(0.2)
                return any(text in l for l in self.lines)
            time.sleep(0.05)
        return False

    def ready(self): return self.saw("ready on port", 40)
    def bot(self, *a, p=PROJECT):
        r = subprocess.run([GODOT, "--headless", "--path", p, "--", "--savetest", *a, "--port", str(self.port)], capture_output=True, text=True, timeout=90)
        return "\n".join(l for l in r.stdout.splitlines() if re.match("PICTURE|BAG|BUILT|AT|REFUSED|COURSE", l))
    def say(self, t):
        self.p.stdin.write(t + "\n")
        self.p.stdin.flush()
    def stop(self):
        self.say("stop")
        return self.p.wait(40)
    def kill(self):
        self.p.kill()
        self.p.wait()


def counts(d):
    db = sqlite3.connect(os.path.join(d, "world.db"))
    out = {t: db.execute(f"SELECT count(*) FROM {t}").fetchone()[0] for t in ["chunks", "players", "things", "ledger"]}
    out["v"] = db.execute("PRAGMA user_version").fetchone()[0]
    out["blocks"] = db.execute("SELECT sum(length(data))/8 FROM chunks").fetchone()[0]
    out["fine"] = db.execute("PRAGMA integrity_check").fetchone()[0] == "ok"
    db.close()
    return out


def content(d):
    db = sqlite3.connect(os.path.join(d, "world.db"))
    out = list(db.iterdump())
    db.close()
    return out


def case_old_world():
    d = world("old")
    before = counts(d)
    c = check(d)
    after = counts(d)
    ok("a 0.1.0 world opens in this version", c["ok"], c["message"])
    ok("nothing is missing", all(after[k] == before[k] for k in ["chunks", "players", "things", "ledger", "blocks"]), str(after))
    s = Server(d)
    s.ready()
    out = s.bot("look", "--at", HOUSE)
    ok("the house looks the same as in the real 0.1.0", PICTURE in out, out.split("PICTURE")[-1])
    ok("stops cleanly", s.stop() == 0)


def case_new_terrain():
    p = project("terrain", lambda d: edit(d + "/scripts/data.gd", '"seed": 7331', '"seed": 99'))
    d = world("terrain")
    c = check(d, p)
    n = c.get("counts", {})
    ok("new terrain: the old ground is kept", c["ok"] and n["kept"] > 0 and n["kept_differs"] == n["kept"], f"{n.get('kept_differs')} of {n.get('kept')} areas")
    s = Server(d, p)
    s.ready()
    out = s.bot("look", "--at", HOUSE, p=p)
    ok("new terrain: a player sees the house on its old ground", PICTURE in out, out.split("PICTURE")[-1])
    far = s.bot("look", "--at", "40000,40000", p=p)
    s.stop()
    s = Server(world("terrain-plain"))
    s.ready()
    ok("new terrain: other places are new", far.split("PICTURE")[-1].split()[0] != s.bot("look", "--at", "40000,40000").split("PICTURE")[-1].split()[0])
    s.kill()
    # and back to this version's terrain: only what 0.1.0 made differently still needs its stored ground
    c = check(d)
    # (its claim of 32 by 32 grew into a plot of 64 while the other terrain was there, so that much more ground was stored then)
    more, grown = c["counts"]["kept_differs"] - check(world("straight"))["counts"]["kept_differs"], c["counts"]["kept"] - n["kept"]
    ok("the terrain of this version again", c["ok"] and 0 <= more <= grown <= 16 and c["counts"]["land"] == 4, f"{more} of {grown} new areas, land {c['counts']['land']}")


def case_new_places():
    """An update adds a place beside a player's house and one far away: only the far one may appear."""
    def add(d):
        f = d + "/data/places.earth.json"
        j = json.load(open(f))
        one = next(p for p in j["places"] if p["id"] == "earth_stonehenge")
        x, z = map(int, HOUSE.split(","))
        j["places"] += [{**one, "id": "test_near", "x": x + one["r"] + 40, "z": z}, {**one, "id": "test_far", "x": x + 4000, "z": z}]
        json.dump(j, open(f, "w"))
    def off(d):
        db = sqlite3.connect(d + "/world.db")
        r = json.loads(db.execute("SELECT value FROM meta WHERE key='places_off'").fetchone()[0])
        db.close()
        return r
    p, d = project("places", add), world("places")
    ok("new places: the old world opens", check(d)["ok"] and off(d) == [], str(off(d)))
    s = Server(d, p)
    s.ready()
    out = s.bot("look", "--at", HOUSE, p=p)
    ok("new places: the one beside a house stays away, for the player too", off(d) == ["test_near"] and PICTURE in out, f"{off(d)} {out.split('PICTURE')[-1]}")
    s.stop()
    ok("new places: decided once", check(d, p)["ok"] and off(d) == ["test_near"], str(off(d)))


def case_new_courses():
    """An update adds a race course over a player's house, one over the claimed plot only, and one far away."""
    def add(d):
        f = d + "/data/races.json"
        j = json.load(open(f))
        x, z = map(int, HOUSE.split(","))
        def one(id, x, z): return {"id": id, "name": "Course " + id, "world": "earth", "kind": "air", "gates": [[x, z], [x + 400, z], [x + 400, z + 400], [x, z + 400]]}
        j["courses"] += [one("test_house", x, z), one("test_edge", x - 400, z), one("test_far", x + 4000, z)]
        json.dump(j, open(f, "w"))
    def off(d):
        db = sqlite3.connect(d + "/world.db")
        r = json.loads(db.execute("SELECT value FROM meta WHERE key='courses_off'").fetchone()[0])
        db.close()
        return r
    p, d = project("courses", add), world("courses")
    ok("new courses: none of the eight lies where the old world is lived in", check(d)["ok"] and off(d) == [], str(off(d)))
    c = check(d, p)
    ok("new courses: those over a house are left out, the far one stays", c["ok"] and off(d) == ["test_house", "test_edge"], str(off(d)))
    s = Server(d, p)
    s.ready()
    x, z = map(int, HOUSE.split(","))
    home, beside, far = [s.bot("course", "--at", f"{q},{z}", p=p).split("COURSE ")[-1] for q in (x, x - 300, x + 4000)]
    ok("new courses: the owner still builds at the house", home.startswith("built true, raced on ''"), home)
    ok("new courses: the free land beside it stays free to build on and to claim", beside == "built true, raced on '', to claim ''", beside)
    ok("new courses: where nobody lived nobody builds from now on", far.startswith("built false (") and "raced here" in far, far)
    s.stop()
    ok("new courses: decided once", check(d, p)["ok"] and off(d) == ["test_house", "test_edge"], str(off(d)))


def case_stop_in_the_middle():
    old = finished = broken = 0
    t = time.time() # how long a start takes here and now, so the kills land before, in and after the upgrade
    s = Server(world("kill-time"))
    s.ready()
    took = time.time() - t
    s.kill()
    def one(i):
        d = world(f"kill{i}")
        s = Server(d)
        time.sleep(took * (0.2 + i * 0.09))
        s.kill()
        c = counts(d)
        again = check(d)
        return c, again
    with ThreadPoolExecutor(3) as ex:
        for c, again in ex.map(one, range(24)):
            good = c["fine"] and again["ok"] and again["counts"]["blocks"] == 35 and again["counts"]["players"] == 1 and c["blocks"] == 35
            broken += not good
            old += c["v"] == 1
            finished += c["v"] > 1
    ok("killed 24 times while opening an old world: always the old or the finished save", broken == 0 and old and finished, f"{old} still old, {finished} finished, {broken} broken")


def case_full_disk():
    m = os.path.join(TMP, "small")
    os.makedirs(m)
    if subprocess.run(["mount", "-t", "tmpfs", "-o", "size=3m", "tmpfs", m], capture_output=True).returncode:
        print("skip  full disk: not allowed to mount")
        return
    try:
        d = world("w", root=m)
        fill = lambda leave: open(m + "/fill", "wb").write(b"x" * max(0, os.statvfs(m).f_bavail * 4096 - leave))
        fill(40000)
        before = content(d)
        s = Server(d)
        refused = s.saw("not updated, because no backup", 20)
        code = s.p.wait(20)
        ok("full disk: an old world is not touched", refused and code == 3 and counts(d)["v"] == 1 and content(d) == before)
        os.remove(m + "/fill")
        s = Server(d)
        ok("full disk: with space again it opens", s.ready())
        fill(0)
        out = s.bot("build", "--at", "16700,25674", "--count", "60", "--stay", "4")
        ok("full disk: the server notices that it can't save", "BUILT" in out and s.saw("can't save right now", 5))
        os.remove(m + "/fill")
        ok("full disk: it saves everything once there is space", s.saw("Saving works again", 15))
        s.kill()
        c = counts(d)
        ok("full disk: the 60 blocks are there after a sudden stop", c["blocks"] == 95 and c["fine"], str(c["blocks"]))
    finally:
        subprocess.run(["umount", "-l", m])


def damage(d):
    p = d + "/world.db"
    n = os.path.getsize(p)
    with open(p, "r+b") as f:
        for at in range(4096, n, 4096):
            f.seek(at)
            f.write(os.urandom(300))


def case_damaged():
    d = world("damaged")
    s = Server(d)
    s.ready()
    s.say("backup")
    ok("backup is written and checked", s.saw("Backup written and checked"))
    s.stop()
    damage(d)
    s = Server(d, PROJECT, "--managed")
    ok("damaged: the managed server refuses and says why", s.saw('"code":"damaged"', 15) and s.p.wait(20) == 3)
    s = Server(d)
    ok("damaged: a world on your own PC comes back from its backup", s.ready() and s.saw("was damaged, so the backup"))
    s.stop()
    c = counts(d)
    ok("damaged: everything is back, and the damaged file is kept", c["blocks"] == 35 and c["players"] == 1 and any(f.startswith("damaged-") for f in os.listdir(d)))


def case_vanished_block():
    def drop(d):
        edit(d + "/data/blocks.json", '"id":"furnace"', '"id":"stove"')
    d = world("vanished")
    before = content(d)
    c = check(d, project("vanished", drop))
    ok("a block that vanished stops the update and names it", not c["ok"] and c["code"] == "content" and "furnace" in c["message"], c["message"])
    ok("the old world is as it was", content(d) == before)
    def rename(d):
        drop(d)
        open(d + "/data/renamed.json", "w").write('{"blocks":{"furnace":"stove"},"items":{}}')
    c = check(d, project("renamed", rename))
    ok("a renamed block is accepted", c["ok"] and c["counts"]["blocks"] == 35, c["message"])
    def planets(d):
        p = json.load(open(d + "/data/planets.json"))
        p["planets"].insert(1, p["planets"].pop(2))
        json.dump(p, open(d + "/data/planets.json", "w"))
    c = check(world("shuffled"), project("shuffled", planets))
    ok("the order in planets.json does not matter", c["ok"], c["message"])
    def sizes(d): # this order does: it is the numbers of the worlds
        f = d + "/scripts/data.gd"
        t = open(f).read()
        assert '"luna": 78848, "ashka": 78848' in t
        open(f, "w").write(t.replace('"luna": 78848, "ashka": 78848', '"ashka": 78848, "luna": 78848'))
    c = check(world("planets"), project("planets", sizes))
    ok("a changed planet list stops the update", not c["ok"] and c["code"] == "content", c["message"])


def case_clothes():
    """Clothes are saved as ["back", 1, 15], which looks like an item and is none."""
    def give(d, old, new):
        db = sqlite3.connect(d + "/world.db")
        k, v = db.execute("SELECT id, data FROM players").fetchone()
        assert old in v, old
        db.execute("UPDATE players SET data=? WHERE id=?", (v.replace(old, new, 1), k))
        db.commit()
        db.close()
    d = world("clothes")
    give(d, "{", '{"more": {"wardrobe": {"own": [["outfit", 2, 3, 4, 17], ["back", 1, 15], ["head", 4, 14]], "base": PackedByteArray()}},')
    c = check(d)
    ok("clothes are not taken for items", c["ok"], c["message"])
    db = sqlite3.connect(d + "/world.db")
    ok("and are still there", '["back", 1, 15]' in db.execute("SELECT data FROM players").fetchone()[0])
    db.close()
    d = world("unknown")
    give(d, '"inv": [', '"inv": [["no_such_thing", 1, 0], ')
    c = check(d)
    ok("an item that vanished from a bag still stops the update", not c["ok"] and "no_such_thing" in c["message"], c["message"])


def case_managed():
    d = world("managed")
    s = Server(d, PROJECT, "--managed")
    s.ready()
    s.bot("build", "--at", "16700,25674", "--count", "10", "--stay", "0")
    s.p.stdin.close()
    ok("managed: closing the input saves and stops", s.p.wait(20) == 0 and counts(d)["blocks"] == 45, str(counts(d)["blocks"]))


if __name__ == "__main__":
    cases = [v for k, v in list(globals().items()) if k.startswith("case_") and (len(sys.argv) < 2 or any(a in k for a in sys.argv[1:]))]
    def run(c):
        try:
            c()
        except Exception as e:
            ok(c.__name__, False, repr(e))
    try:
        with ThreadPoolExecutor(2) as ex:
            list(ex.map(run, cases))
    finally:
        shutil.rmtree(TMP, ignore_errors=True)
    print("RESULT", "PASSED" if all(results) else "FAILED", f"({len(results) - sum(results)} of {len(results)} failed)")
    sys.exit(not all(results))
