"""The table of test_speed.sh: what each part of the server costs, beside its limit."""
import json, sys
folder, players, limits = sys.argv[1], int(sys.argv[2]), json.load(open(sys.argv[3]))
log = open(folder + "/server.log").read().splitlines()
costs = [json.loads(l[5:]) for l in log if l.startswith("COST ")]
marks = [l.split() for l in open(folder + "/marks")]
bots = open(folder + "/bots.log").read()
bad = 0
if len(marks) < 2 or "\nBUSY" not in "\n" + bots: sys.exit("SPEED FAILED: the players never got busy (%s)" % folder)
use, sent, n, paces = {}, {}, 0, []
for c in costs[int(marks[0][1]) + 1:int(marks[1][1])]: # only windows in which everybody was busy from start to end
	n += 1
	paces += c.get("paces", [])
	for k, v in c["use"].items():
		e = use.setdefault(k, [0.0, 0.0, 0.0])
		e[0] += v[0]; e[1] += v[1]; e[2] = max(e[2], v[2])
	for k, v in c["sent"].items(): sent[k] = sent.get(k, 0) + v
if not n: sys.exit("SPEED FAILED: nothing was measured (%s)" % folder)
pace = sorted(paces)[len(paces) // 2] if paces else 1.0 # measured once a second, between the work
slack = max(1.0, pace) # a slower or busier computer than the one the limits were written on
share = players / 40.0
full = 900 # ms of a second that the main thread may work, however many play: beyond that the steps get longer
whole = "= the whole frame"
total = use[whole][0] / n + sum(v[0] / n for k, v in use.items() if k.startswith("> "))
ticks = sum(map(int, marks[1][2:4])) - sum(map(int, marks[0][2:4]))
seconds = (int(marks[1][4]) - int(marks[0][4])) / 1e9
print("%d players, this computer takes %.2f times as long as the one of the limits" % (players, pace))
print("%-30s %8s %8s %8s %8s" % ("milliseconds in each second", "ms", "limit", "calls", "longest"))
def row(name, ms, limit, calls="", longest=""):
	global bad
	over = limit is not None and ms > limit * slack
	bad += over
	print("%-30s %8.1f %8s %8s %8s%s" % (name, ms, "" if limit is None else "%.0f" % limit, calls, longest, "   OVER" if over else ""))
row("everything counted", total, min(full, limits["everything"] * share))
main = sum(map(int, marks[1][6:8])) - sum(map(int, marks[0][6:8]))
row("the one main thread", main * 10.0 / seconds, min(full, limits["main thread"] * share)) # the rest is land and the disk, on others
row("processor, network included", ticks * 10.0 / seconds, limits["processor"] * share)
known = limits["parts"]
row("work that no row weighs", (use[whole][0] - sum(v[0] for k, v in use.items() if k != whole and not k.startswith(("> ", "  ")))) / n, limits["not weighed"])
for k, v in sorted(use.items(), key=lambda e: -e[1][0]):
	if k == whole: continue
	limit = known.get(k, limits["any part"] if k.startswith("part ") else limits["any request"] if k.startswith("> ") else None)
	if v[0] / n >= 0.3 or v[2] >= 4 or k in known: row(k, v[0] / n, limit and limit * share, "%.0f" % (v[1] / n), "%.1f" % v[2])
print("longest frame %.1f ms" % use[whole][2])
if use[whole][2] > limits["longest frame"] * slack:
	bad += 1; print("   OVER: the limit is %d ms" % limits["longest frame"])
kb = limits["KB sent"] * (1.0 if players <= 120 else 1.4) # more people are around everybody
room = limits["memory"] + max(0, players - 40) * 1.6
nets = [json.loads(l[4:]) for l in bots.splitlines() if l.startswith("NET ")]
net = {"average": sum(q["average"] * q["players"] for q in nets) / players, "most": max(q["most"] for q in nets), "foes": sum(q["foes"] for q in nets)}
if min(q["fps"] for q in nets) < 25: print("The players themselves were slow (%s pictures a second): a real crowd would ask for more." % ", ".join(str(q["fps"]) for q in nets))
print("sent to a player each second: %.1f KB on average, %.1f KB at most (limit %d)%s" % (net["average"], net["most"], kb, "   OVER" if net["most"] > kb else ""))
bad += net["most"] > kb
print("enemies around the players at the end: %d" % net.get("foes", 0))
print("before packing: " + ", ".join("%s %.1f KB" % (k, v / n / 1024 / players) for k, v in sorted(sent.items(), key=lambda e: -e[1])[:8]))
mb = int(marks[1][5]) / 1024
print("memory of the server %.0f MB (limit %d)%s" % (mb, room, "   OVER" if mb > room else ""))
bad += mb > room
print("SPEED %s" % ("FAILED (%d over, logs in %s)" % (bad, folder) if bad else "PASSED"))
sys.exit(1 if bad else 0)
