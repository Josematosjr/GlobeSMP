#!/usr/bin/env python3
"""The bad cases for the server program, with real exported games on Linux. Takes about two minutes.

  test_server.py --game <exported 0.2.x> --next <exported later version> --old <unzipped 0.1.x kit> [case ...]

--next should differ from --game (another data format, other terrain) to be a real update. The full disk case needs
permission to mount."""
import argparse, atexit, base64, http.server, json, os, random, re, shutil, signal, socket, sqlite3, struct, subprocess, sys, tempfile, threading, time, urllib.request
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
SAVE = os.path.join(HERE, "../game/tests/saves/0.1.0/world.db")
TMP = tempfile.mkdtemp(prefix="globe-server-test-")
KITS, results, lock, ports = {}, [], threading.Lock(), [26000 + random.randrange(300) * 2]
EMPTY = os.path.join(TMP, "nobody")  # a user folder without old kits
os.makedirs(EMPTY)


def ok(name, good, note=""):
    results.append(bool(good))
    print(("ok    " if good else "FAIL  ") + name + (f"  {note}" if note and not good else ""), flush=True)
    return good


def kit(name, version, made, game):
    out = os.path.join(TMP, "kit-" + name)
    subprocess.run([sys.executable, HERE + "/make_kit.py", "--version", version, "--made", str(made), "--game", game, "--key", KEY, "--out", out, "--only", "linux", "--unpacked"], check=True, capture_output=True)
    KITS[name] = f"{out}/work-linux/Globe-Server-{version}"
    KITS[name + " made"] = made


def signed_kit(name, version, made, game, key, before=()):
    """A kit as GitHub makes it: signed there, with the note that running servers look for."""
    out = os.path.join(TMP, "kit-" + name)
    subprocess.run([sys.executable, HERE + "/make_kit.py", "--version", version, "--made", str(made), "--game", game, "--key", key, "--out", out, "--only", "linux", "--signed",
                    *[x for b in before for x in ("--before", b + "/signed")]], check=True, capture_output=True)
    d = os.path.join(out, "unpacked")
    os.makedirs(d)
    subprocess.run(["tar", "-xzf", f"{out}/Globe-Server-{version}-Linux.tar.gz", "-C", d], check=True)
    KITS[name] = f"{d}/Globe-Server-{version}"
    return out


class Web:
    """A web folder like that of a release on GitHub. It can break off in the middle of a file."""
    def __init__(self):
        web = self
        self.dir, self.cut, self.asked = None, 0, []
        class H(http.server.BaseHTTPRequestHandler):
            def log_message(self, *a): pass
            def do_GET(self):
                f = os.path.join(web.dir or "/nowhere", os.path.basename(self.path))
                web.asked.append((os.path.basename(self.path), self.headers.get("Range")))
                if not os.path.exists(f):
                    return self.send_error(404)
                b = open(f, "rb").read()
                at = int((self.headers.get("Range") or "bytes=0-")[6:-1])
                self.send_response(206 if at else 200)
                self.send_header("Content-Length", str(len(b) - at))
                self.end_headers()
                b = b[at:]
                if web.cut and f.endswith(".gz"):
                    web.cut -= 1
                    self.wfile.write(b[:len(b) // 2])
                    self.close_connection = True
                    return self.connection.shutdown(socket.SHUT_RDWR)
                self.wfile.write(b)
        self.s = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H)
        threading.Thread(target=self.s.serve_forever, daemon=True).start()
        self.url = f"http://127.0.0.1:{self.s.server_port}/latest"


def wrapped(name, when):
    """The new version with a game program that fails when the shell condition holds."""
    d = os.path.join(TMP, "game-" + name)
    shutil.copytree(A.next, d, copy_function=os.link)
    g = d + "/linux/Globe.x86_64"
    os.rename(g, d + "/linux/Globe-real")
    os.link(d + "/linux/Globe.pck", d + "/linux/Globe-real.pck")
    with open(g, "w") as f:
        f.write(f'#!/bin/bash\nif {when}; then echo "Something is broken"; exit 7; fi\nexec "$(dirname "$0")/Globe-real" "$@"\n')
    os.chmod(g, 0o755)
    return d


def old_kit(where):
    """An old test kit that someone played with: a real 0.1.0 world and an account made by the kit's own backend."""
    d = os.path.join(where, "Globe-Test")
    shutil.copytree(A.old, d, copy_function=os.link, ignore=lambda p, n: ["globe-data", "server-data"] if p == A.old else [])
    shutil.copytree(A.old + "/globe-data", d + "/globe-data")
    os.makedirs(d + "/server-data")
    shutil.copy(SAVE, d + "/server-data/world.db")
    port = free()
    p = subprocess.Popen(["./globe-backend", "serve", "--addr", f"127.0.0.1:{port}"], cwd=d, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        for i in range(50):
            try:
                r = urllib.request.Request(f"http://127.0.0.1:{port}/v1/auth/register", json.dumps({"username": "Tester", "password": "correct horse battery"}).encode(), {"Content-Type": "application/json"})
                urllib.request.build_opener(urllib.request.ProxyHandler({})).open(r, timeout=5).read()
                break
            except OSError:
                time.sleep(0.1)
    finally:
        p.kill()  # as if the window was closed, so the newest data is still in globe.db-wal
        p.wait()
    return d


def free():
    with lock:
        ports[0] += 2
        return ports[0]


def tree(d):
    out = {}
    for b, _, fs in os.walk(d):
        for f in fs:
            p = os.path.join(b, f)
            out[p] = (os.path.getsize(p), os.stat(p).st_mtime_ns)
    return out


class Home:
    def __init__(self, name, root=TMP):
        self.dir, self.port = os.path.join(root, name), free()
        os.makedirs(self.dir)
        json.dump({"backend_address": f"127.0.0.1:{self.port}", "game_port": self.port + 1}, open(self.dir + "/settings.json", "w"))

    def start(self, k, *args, user=EMPTY, env={}):
        return Run(self, k, args, user, env)

    def do(self, k, *args, user=EMPTY, timeout=100):
        r = self.start(k, *args, user=user)
        try:
            r.p.wait(timeout)
        except subprocess.TimeoutExpired:
            r.kill()
        time.sleep(0.1)
        return r

    def state(self):
        try:
            return json.load(open(self.dir + "/state.json"))
        except FileNotFoundError:
            return {}

    def version(self): return self.state().get("app", "").split("-")[0]
    def db(self, which): return f"{self.dir}/data/{self.state()['data']}/" + {"world": "world/world.db", "accounts": "backend/globe.db"}[which]

    def fine(self):
        """Everything the test world had is in the data in use."""
        try:
            w, a = sqlite3.connect(self.db("world")), sqlite3.connect(self.db("accounts"))
            got = [w.execute("SELECT count(*) FROM players").fetchone()[0], w.execute("SELECT sum(length(data))/8 FROM chunks").fetchone()[0],
                   a.execute("SELECT username FROM players").fetchall(), w.execute("PRAGMA integrity_check").fetchone()[0], a.execute("PRAGMA integrity_check").fetchone()[0]]
            w.close(), a.close()
            return got == [1, 35, [("Tester",)], "ok", "ok"] or print("      ", got)
        except Exception as e:
            print("      ", repr(e))
            return False

    def release(self):
        m = json.load(open(f"{self.dir}/data/{self.state()['data']}/backend/releases/game-linux.json"))
        return json.loads(base64.b64decode(m["payload"]))

    def pids(self):
        out = []
        for p in os.listdir("/proc"):
            if p.isdigit():
                try:
                    if self.dir.encode() in open(f"/proc/{p}/cmdline", "rb").read():
                        out.append(int(p))
                except OSError:
                    pass
        return out

    def power_cut(self):
        for _ in range(3):
            for p in self.pids():
                try:
                    os.kill(p, signal.SIGKILL)
                except ProcessLookupError:
                    pass


class Run:
    def __init__(self, home, k, args, user, env={}):
        self.home, self.text = home, ""
        exe = KITS[k] + "/Globe-Server" if k in KITS else k
        self.p = subprocess.Popen([exe, *args, "--home", home.dir], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, env={**os.environ, "HOME": user, **env})
        threading.Thread(target=self._read, daemon=True).start()

    def _read(self):
        for l in self.p.stdout:
            self.text += l

    def saw(self, text, sec=60, times=1):
        end = time.time() + sec
        while time.time() < end:
            if self.text.count(text) >= times:
                return True
            if self.p.poll() is not None:
                time.sleep(0.3)
                return self.text.count(text) >= times
            time.sleep(0.05)
        return False

    def up(self, times=1): return self.saw(" is running. Players", times=times)

    def say(self, l):
        self.p.stdin.write(l + "\n")
        self.p.stdin.flush()

    def stop(self):
        self.say("stop")
        return self.p.wait(60)

    def kill(self):
        self.home.power_cut()
        self.p.wait()


def ready(name, root=TMP):
    """A home on version 1 with the old test data in it. Made once and copied."""
    h = Home(name, root)
    for n in ["data", "app", "backups", "state.json", "release-signing.key", "Globe-Server"]:
        s = f"{BASE.dir}/{n}"
        if n == "app":
            shutil.copytree(s, f"{h.dir}/{n}", copy_function=os.link if root == TMP else shutil.copy2)
        elif os.path.isdir(s):
            shutil.copytree(s, f"{h.dir}/{n}")
        else:
            shutil.copy2(s, h.dir)
    return h


def case_first_start():
    user = os.path.join(TMP, "jose")
    old = old_kit(os.path.join(user, "Downloads", "some folder"))
    os.makedirs(user + "/Desktop")
    shutil.copytree(old, user + "/Desktop/Globe-Test", copy_function=os.link)  # started once, never played
    for f in ["globe.db", "globe.db-wal", "globe.db-shm"]:
        if os.path.exists(user + "/Desktop/Globe-Test/globe-data/" + f):
            os.remove(user + "/Desktop/Globe-Test/globe-data/" + f)
    sqlite3.connect(user + "/Desktop/Globe-Test/globe-data/globe.db").execute("CREATE TABLE players (id)")
    olds = lambda: {**tree(user + "/Downloads"), **tree(user + "/Desktop")}
    before = olds()
    r = BASE.do("v1", "--no-run", user=user)
    ok("first start: finds the used 0.1.0 kit and takes it over", BASE.version() == "0.2.0" and BASE.fine() and "some folder" in r.text and "Desktop" in r.text, r.text)
    ok("first start: the old folders are untouched", olds() == before)
    ok("first start: launchers accept the new release", BASE.release()["build"] >= 3 and open(BASE.dir + "/release-signing.key").read() == open(KEY).read())


def case_update_and_return():
    h = ready("update")
    beside = lambda: open(f"{h.dir}/data/{h.state()['data']}/world/server.key").read()
    open(f"{h.dir}/data/{h.state()['data']}/world/server.key", "w").write("a file a later version keeps beside the world")
    b = h.release()["build"]
    r = h.start("v2")
    good = r.up()
    ok("update: one start updates and runs", good and h.version() == "0.2.1" and h.fine(), r.text)
    ok("update: files beside the world come along", beside().startswith("a file"))
    ok("update: launchers get a higher build", h.release()["build"] > b and h.release()["version"] == "0.2.1")
    s = [json.load(open(f"{h.dir}/backups/{n}/backup.json")) for n in os.listdir(h.dir + "/backups") if n.endswith("-update")]
    ok("update: a tested backup from before exists", len(s) == 1 and s[0]["tested"] and s[0]["app"].startswith("0.2.0") and s[0]["counts"]["world.blocks"] == 35)
    b = h.release()["build"]
    q = h.do("v2", "status")
    ok("a command from another window gets its answer", "Globe 0.2.1 since" in q.text, q.text)
    q = h.do("v1")
    ok("starting an old kit changes nothing", "already running with the newer version" in q.text and h.version() == "0.2.1", q.text)
    r.say("return")
    ok("return: the earlier version and data run again", r.up(2) and h.version() == "0.2.0" and h.fine(), r.text)
    ok("return: launchers go back too", h.release()["version"] == "0.2.0" and h.release()["build"] > b)
    ok("return: the newer data is in a backup", any(n.endswith("-return") for n in os.listdir(h.dir + "/backups")))
    r.stop()
    r = h.do("v2", "--no-run")
    ok("return: the same kit isn't installed again by itself", h.version() == "0.2.0" and "is set aside since" in r.text, r.text)


def case_power_cuts():
    def one(i):
        first = i % 4 == 3
        h = Home(f"cut{i}") if first else ready(f"cut{i}")
        user = CUTUSER if first else EMPTY
        r = h.start("v1" if first else "v2", "--no-run", user=user)
        time.sleep(0.1 + (i // 4 * 4 + i % 4) * (11.0 / CUTS))
        r.kill()
        v = h.version()
        intact = (v == "" and first) or (v in ("0.2.0", "0.2.1") and h.fine())
        r = h.do("v1" if first else "v2", "--no-run", user=user)
        good = h.version() == ("0.2.0" if first else "0.2.1") and h.fine()
        if not (intact and good):
            print("      cut", i, v, r.text)
        left = [n for n in os.listdir(h.dir + "/data")]
        shutil.rmtree(h.dir)
        return intact, good, v, len(left) <= 2
    with ThreadPoolExecutor(3) as ex:
        out = list(ex.map(one, range(CUTS)))
    ok(f"{CUTS} power cuts during updates and first starts: the data is always the whole old or the whole new", all(o[0] for o in out))
    ok("after every power cut the next start finishes the job", all(o[1] for o in out))
    ok("nothing half made is left", all(o[3] for o in out))
    print("       versions right after the cuts:", {v or "not set up": [o[2] for o in out].count(v) for v in {o[2] for o in out}})


def case_full_disk():
    m = os.path.join(TMP, "disk")
    os.makedirs(m)
    # room for both versions, the data and its copy, and the 100 MB an update leaves free, but not much more
    size = 650 + sum(os.path.getsize(os.path.join(d, f)) for g in (A.game, A.next) for d, _, fs in os.walk(g) for f in fs) // (1 << 20)
    if subprocess.run(["mount", "-t", "tmpfs", "-o", f"size={size}m", "tmpfs", m], capture_output=True).returncode:
        return print("skip  full disk: not allowed to mount")
    atexit.register(subprocess.run, ["umount", "-l", m], capture_output=True)
    h = ready("home", m)
    fill = m + "/fill"
    room = lambda: os.statvfs(m).f_bavail * 4096
    def eat(leave):
        with open(fill, "ab") as f:
            f.write(b"x" * max(0, room() - leave))
    eat(150 << 20)
    r = h.do("v2", "--no-run")
    ok("full disk: the update says so and does not begin", "not enough free space" in r.text and h.version() == "0.2.0" and h.fine(), r.text)
    for n, text in enumerate(["Updating from", "Making a backup", "Copying the player data", "Trying it out"]):
        if n == 0:
            os.remove(fill)
        r = h.start("v2", "--no-run")
        r.saw(text)
        while r.p.poll() is None:  # something else keeps filling the disk
            try:
                eat(0)
            except OSError:
                pass
            time.sleep(0.02)
        time.sleep(0.2)
        os.remove(fill)
        if not ok(f"full disk after \"{text}\": the old version and data stay", h.version() == "0.2.0" and h.fine(), r.text):
            break
    ok("full disk: that is not blamed on the new version", not h.state().get("refused"), str(h.state().get("refused")))
    eat(0)
    r = h.start("v1")
    ok("full disk: at a normal start the world is not taken for damaged", (r.saw("Starting again", 8) or r.up()) and "Restoring" not in r.text, r.text)
    os.remove(fill)
    ok("full disk: with space again it runs", r.up() and h.fine(), r.text)
    r.stop()
    r = h.do("v2", "--no-run")
    ok("full disk: with space again the update works", h.version() == "0.2.1" and h.fine(), r.text)


def case_player():
    h = ready("player")
    r = h.start("v2")
    r.up()
    before = h.state()["played"]
    def post(path, body, token=""):
        q = urllib.request.Request(f"http://127.0.0.1:{h.port}/v1/{path}", json.dumps(body).encode(), {"Content-Type": "application/json", "Authorization": "Bearer " + token})
        return json.load(urllib.request.build_opener(urllib.request.ProxyHandler({})).open(q, timeout=5))
    t = post("play", {}, post("auth/login", {"username": "tester", "password": "correct horse battery"})["access_token"])
    game = KITS["v2"] + "/app/game-linux/Globe.x86_64"
    cert = {}
    if t.get("cert"):  # what the launcher does with it
        cert["GLOBE_SERVER_CERT"] = f"{TMP}/player.crt"
        open(cert["GLOBE_SERVER_CERT"], "w").write(t["cert"])
    o = subprocess.run([game, "--headless", "--", "--savetest", "look", "--port", str(h.port + 1)], env={**os.environ, "HOME": EMPTY, "GLOBE_TEST_TOKEN": t["play_token"], **cert}, capture_output=True, text=True, timeout=60).stdout
    ok("the account from the old kit signs in and plays", "PICTURE" in o and r.saw("Tester joined", 5), o + r.text)
    time.sleep(0.5)
    ok("from then on the program doesn't go back by itself", before is False and h.state()["played"] is True)
    r.stop()


def case_broken_version():
    h = ready("broken")
    r = h.start("broken")
    ok("a version that can't start is not used", r.up() and h.version() == "0.2.0" and "THE UPDATE DID NOT WORK" in r.text and h.fine(), r.text)
    ok("launchers never see it", h.release()["version"] == "0.2.0")
    r.stop()
    r = h.start("broken")
    ok("it isn't tried again", r.up() and "is set aside since" in r.text and "Updating from" not in r.text, r.text)
    r.stop()


def case_land_moves_on():
    """Time goes on in the trial start too: an asteroid belt that was mined drifts on. That is no loss, anything else is."""
    if b"scripts/server/part_rocks" not in open(A.next + "/linux/Globe.pck", "rb").read():
        return print("skip  land that moves on: --next has no asteroid belts")
    def rocks(h):
        w = sqlite3.connect(h.db("world"))
        n = w.execute("SELECT count(*) FROM chunks WHERE body='quarry'").fetchone()[0]
        w.close()
        return n
    def mined(name):
        h = ready(name)
        h.do("v2", "--no-run") # the versions before don't know belts
        w = sqlite3.connect(h.db("world"))
        w.execute("INSERT OR REPLACE INTO things VALUES('belt','quarry',?)", ('{"at": %d, "mined": 60, "n": 0}' % (time.time() - 9 * 3600),))
        w.executemany("INSERT INTO chunks VALUES('quarry',?,100,?)", [(100 + i, struct.pack("<2i", 5, 0)) for i in range(3)])
        w.commit(), w.close()
        return h
    kit("later", "0.2.4", 1766760000, A.next)
    h = mined("belt")
    r = h.do("later", "--no-run")
    ok("a mined belt that drifts on doesn't stop the update", h.version() == "0.2.4" and rocks(h) == 0 and h.fine(), r.text)
    steal = "import sqlite3, sys; w = sqlite3.connect(sys.argv[sys.argv.index('--data') + 1] + '/world.db'); w.execute('DELETE FROM chunks WHERE body=?', ('quarry',)); w.commit()"
    kit("thief", "0.2.5", 1766770000, wrapped("thief", f'[[ "$*" == *--server* ]] && {{ {sys.executable} -c "{steal}" "$@"; false; }}'))
    h = mined("thief")
    r = h.do("thief", "--no-run")
    ok("land that disappears in the trial start does", h.version() == "0.2.1" and "world.chunks went from" in r.text and rocks(h) == 3, r.text)


def case_crash_loop():
    h = ready("loop")
    r = h.start("loop")
    ok("a version that keeps crashing after the update is taken back by itself", r.saw("Returning from 0.2.3 to 0.2.0", 90) and r.up() and h.version() == "0.2.0" and h.fine(), r.text)
    r.stop()
    h = ready("loop2")
    h.do("v2", "--no-run")
    s = h.state()
    s["played"] = True
    json.dump(s, open(h.dir + "/state.json", "w"))
    os.remove(f"{h.dir}/app/{s['app']}/game-linux/Globe.x86_64")
    shutil.copy(KITS["loop"] + "/app/game-linux/Globe.x86_64", f"{h.dir}/app/{s['app']}/game-linux/Globe.x86_64")
    r = h.start("v2")
    ok("but not once players have used it", r.saw("Type return to go back", 60) and h.version() == "0.2.1", r.text)
    r.say("return")
    ok("then Jose can type return", r.up() and h.version() == "0.2.0" and h.fine(), r.text)
    r.stop()


def damage(p):
    for end in ["-wal", "-shm"]:
        if os.path.exists(p + end):
            os.remove(p + end)
    with open(p, "r+b") as f:
        for at in range(4096, os.path.getsize(p), 4096):
            f.seek(at)
            f.write(os.urandom(300))


def case_damaged():
    for which in ["world", "accounts"]:
        h = ready("damaged-" + which)
        h.do("v1", "backup")
        damage(h.db(which))
        r = h.start("v1")
        ok(f"damaged {which}: the newest backup comes back by itself", r.up() and "Restored." in r.text and h.fine(), r.text)
        ok(f"damaged {which}: the damaged files are kept", os.listdir(h.dir + "/set-aside"))
        r.stop()
    h = ready("bad-backup")
    h.do("v1", "backup")
    time.sleep(1.1)
    h.do("v1", "backup")
    n = sorted(os.listdir(h.dir + "/backups"))[-1]
    damage(f"{h.dir}/backups/{n}/world/world.db.gz")
    damage(h.db("world"))
    r = h.start("v1")
    ok("a damaged backup is skipped for the one before it", r.up() and "could not be used" in r.text and h.fine(), r.text)
    r.stop()
    os.remove(h.dir + "/state.json")
    r = h.do("v1", "--no-run")
    ok("a lost state.json is not mistaken for a first start", r.p.returncode == 1 and "Nothing was changed" in r.text and os.listdir(h.dir + "/data"), r.text)
    r = h.do("v1", "restore")
    ok("restore works even then", h.version() == "0.2.0" and h.fine(), r.text)


def case_take_over():
    h = ready("window")
    a = h.start("v1")
    a.up()
    b = h.start("v2")
    ok("starting the new kit closes the running one and updates", b.up() and a.p.wait(20) == 0 and h.version() == "0.2.1" and h.fine(), a.text + b.text)
    b.p.kill()  # only our program, as when the task manager ends it
    b.p.wait()
    end = time.time() + 20
    while h.pids() and time.time() < end:
        time.sleep(0.1)
    ok("without it both servers save and close by themselves", not h.pids(), str(h.pids()))
    r = h.start("v2")
    ok("and the next start is normal", r.up() and h.fine())
    r.stop()
    h = ready("service")
    s = h.start("v1", "--service")
    s.up()
    pid = s.p.pid
    t = os.path.join(TMP, "new.tar.gz")
    subprocess.run(["tar", "-czf", t, "--owner=0", "-C", os.path.dirname(KITS["v2"]), os.path.basename(KITS["v2"])], check=True)
    with open(t, "rb") as f, open(t + "-cut.tar.gz", "wb") as g:
        g.write(f.read(os.path.getsize(t) // 2))
    r = h.do("v1", "update", t + "-cut.tar.gz")
    ok("half a download is refused", r.p.returncode == 1 and "can't be unpacked" in r.text, r.text)
    r = h.do("v1", "update", t)
    ok("a service updates itself from a downloaded kit", r.p.returncode == 0 and h.version() == "0.2.1" and s.p.poll() is None and s.p.pid == pid, r.text)
    r = h.do("v1", "stop")
    ok("and can be stopped from a terminal", s.p.wait(30) == 0 and h.fine() and not os.listdir(h.dir + "/incoming"), s.text)
    h = ready("changed")
    k = os.path.join(TMP, "changed-kit")
    shutil.copytree(KITS["v2"], k)
    with open(k + "/app/game-linux/Globe.pck", "r+b") as f:
        f.seek(5000)
        f.write(b"oops")
    r = h.do(k + "/Globe-Server", "--no-run")
    ok("a kit with a damaged file is refused", "is damaged or was changed" in r.text and h.version() == "0.2.0" and h.fine(), r.text)


def case_online():
    """A server on the internet: it holds no key, finds new versions by itself and trusts only signed ones."""
    keys = []
    for n in ["ours", "theirs"]:
        os.makedirs(f"{TMP}/key-{n}")
        keys.append(f"{TMP}/key-{n}/release-signing.key")
        open(keys[-1], "w").write(base64.b64encode(os.urandom(32)).decode())
    now = int(time.time())
    a = signed_kit("on1", "0.3.0", now - 9000, A.game, keys[0])
    b = signed_kit("on2", "0.3.1", now - 6000, A.next, keys[0], [a])
    bad = signed_kit("bad", "0.3.9", now - 3000, A.next, keys[1])
    trust = json.load(open(KITS["on1"] + "/app/app.json"))["key"]
    web, h = Web(), Home("online")
    s = json.load(open(h.dir + "/settings.json"))
    json.dump({**s, "update_from": web.url, "update_key": trust, "public_address": "play.example.com:24565", "max_players": 123}, open(h.dir + "/settings.json", "w"))
    env = {"GLOBE_TEST_MINUTE": "3s", "NO_PROXY": "127.0.0.1", "no_proxy": "127.0.0.1"}
    r = h.start("on1", "--service", "--empty", env=env)
    ok("online: a signed kit starts", r.up() and h.version() == "0.3.0", r.text)
    ok("online: there is no key on the server", not [f for f in tree(h.dir) if f.endswith("release-signing.key")])
    row = lambda: sqlite3.connect(h.db("accounts")).execute("SELECT address, max_players FROM servers").fetchone()
    time.sleep(2)
    ok("online: players are sent to the public address, and there is room for more", row() == ("play.example.com:24565", 123), str(row()))
    ok("online: without a release it stays quiet", web.asked and "Looking for" not in r.text, r.text)
    web.dir = bad
    ok("online: a version signed by somebody else is left alone", r.saw("not signed with Globe's key", 40), r.text)
    mixed = f"{TMP}/web-mixed"
    os.makedirs(mixed)
    shutil.copy(b + "/globe-release.json", mixed)
    f = "Globe-Server-0.3.1-Linux.tar.gz"
    shutil.copy(bad + "/Globe-Server-0.3.9-Linux.tar.gz", f"{mixed}/{f}")
    size = os.path.getsize(f"{b}/{f}")
    with open(f"{mixed}/{f}", "ab") as g:
        g.truncate(size)
    web.dir = mixed
    ok("online: a changed file is thrown away", r.saw("damaged or was changed", 60) and h.version() == "0.3.0", r.text)
    web.cut, web.dir, pid = 1, b, r.p.pid
    done = r.saw("Updated to 0.3.1", 90) and r.up(2)
    ok("online: the right one goes in by itself, also after a broken download", done and h.version() == "0.3.1" and r.p.poll() is None and r.p.pid == pid and any(x[1] for x in web.asked), r.text)
    n = h.release()["build"]
    q = h.do("on1", "return")
    ok("online: return works without the key", r.up(3) and h.version() == "0.3.0" and h.release()["version"] == "0.3.0" and h.release()["build"] == n + 1, q.text + r.text)
    time.sleep(20)
    ok("online: the version that was sent back doesn't come again", h.version() == "0.3.0" and r.text.count("is out. Downloading") <= 3, r.text)
    game = [p for p in h.pids() if b"--server" in open(f"/proc/{p}/cmdline", "rb").read()]
    os.kill(game[0], signal.SIGSTOP)
    ok("online: a game server that hangs is started again", len(game) == 1 and r.saw("does not answer any more", 200) and r.saw(" is running. Players", 100, 4), r.text)
    h.do("on1", "stop")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--game", required=True)
    p.add_argument("--next", required=True)
    p.add_argument("--old", required=True)
    p.add_argument("--cuts", type=int, default=24)
    p.add_argument("cases", nargs="*")
    A = p.parse_args()
    A.game, A.next, A.old, CUTS = os.path.abspath(A.game), os.path.abspath(A.next), os.path.abspath(A.old), A.cuts
    KEY = A.old + "/globe-data/release-signing.key"
    try:
        kit("v1", "0.2.0", 1766720000, A.game)
        kit("v2", "0.2.1", 1766730000, A.next)
        kit("broken", "0.2.2", 1766740000, wrapped("broken", '[[ "$*" == *--server* ]]'))
        BASE = Home("base")
        kit("loop", "0.2.3", 1766750000, wrapped("loop", '[[ "$*" == *"--port 26"* || "$*" == *"--port 27"* ]]'))
        case_first_start()
        CUTUSER = os.path.join(TMP, "cutuser")
        old_kit(CUTUSER + "/Downloads")
        todo = [v for k, v in list(globals().items()) if k.startswith("case_") and k != "case_first_start" and (not A.cases or any(c in k for c in A.cases))]
        def one(c):
            try:
                c()
            except Exception as e:
                ok(c.__name__, False, repr(e))
        with ThreadPoolExecutor(3) as ex:
            list(ex.map(one, todo))
    finally:
        subprocess.run(["umount", "-l", TMP + "/disk"], capture_output=True)
        shutil.rmtree(TMP, ignore_errors=True)
    print("RESULT", "PASSED" if all(results) else "FAILED", f"({len(results) - sum(results)} of {len(results)} failed)")
    sys.exit(not all(results))
