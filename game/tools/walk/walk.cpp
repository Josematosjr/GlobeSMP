// Can a player walk or swim to every chest of a place, and out of every hole, without breaking or placing a block?
// Reads what dump.gd wrote. Starts from the open land all around, on the real terrain.
#include "../../native/src/kept.h"
#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>

int main(int n_, char **arg) {
	int bad = 0;
	for (int f_ = 1; f_ < n_; f_++) {
		FILE *f = fopen(arg[f_], "rb");
		if (!f) return 2;
		std::vector<uint8_t> raw;
		uint8_t buf[65536];
		for (size_t k; (k = fread(buf, 1, sizeof buf, f)) > 0;) raw.insert(raw.end(), buf, buf + k);
		fclose(f);
		size_t at = 0;
		auto num = [&] { int32_t v; memcpy(&v, &raw[at], 4); at += 4; return int(v); };
		int kinds = num(), nx = num(), nz = num(), ox = num(), oz = num(), px = num(), pz = num(), nc = num(), layers = num(); // layers: there is land under the land, people come in on both
		std::vector<uint8_t> kind(raw.begin() + long(at), raw.begin() + long(at) + kinds);
		at += size_t(kinds);
		std::vector<int> chest(size_t(nc) * 3);
		for (int &c : chest) c = num();
		const int W = nx * 32, D = nz * 32, H = 256;
		std::vector<uint8_t> v(size_t(W) * D * H);
		auto id = [&](int x, int y, int z) { return (size_t(z) * W + x) * H + y; };
		for (int cz = 0; cz < nz; cz++) for (int cx = 0; cx < nx; cx++) {
			size_t n = size_t(num());
			kept::decode(&raw[at], n, [&](int i, uint16_t b) { v[id(cx * 32 + (i & 31), i >> 10, cz * 32 + (i >> 5 & 31))] = b < kinds ? kind[b] : 0; });
			at += n;
		}
		auto open = [&](int x, int y, int z) { uint8_t k = v[id(x, y, z)]; return k == 1 || k == 2; };
		auto room = [&](int x, int y, int z) { return y > 0 && y < H - 1 && open(x, y, z) && open(x, y + 1, z); };
		auto wet = [&](int x, int y, int z) { return v[id(x, y, z)] == 2; };
		auto stand = [&](int x, int y, int z) { return room(x, y, z) && (wet(x, y, z) || !open(x, y - 1, z)); };
		auto steps = [&](int x, int y, int z, int drop, auto go) {
			static const int DX[4] = { 1, -1, 0, 0 }, DZ[4] = { 0, 0, 1, -1 };
			for (int k = 0; k < 4; k++) {
				int a = x + DX[k], b = z + DZ[k];
				if (a < 0 || b < 0 || a >= W || b >= D) continue;
				if (room(a, y, b)) {
					int t = y;
					while (t > 1 && !stand(a, t, b)) t--;
					if (stand(a, t, b) && (y - t <= drop || wet(a, t, b))) go(a, t, b);
				}
				if (room(a, y + 1, b) && y + 2 < H && open(x, y + 2, z) && stand(a, y + 1, b)) go(a, y + 1, b);
			}
			if (wet(x, y, z)) for (int t : { y + 1, y - 1 }) if (room(x, t, z) && wet(x, t, z)) go(x, t, z);
		};
		auto flood = [&](int drop) {
			std::vector<uint8_t> seen(v.size());
			std::vector<uint32_t> todo;
			auto add = [&](int x, int y, int z) { size_t i = id(x, y, z); if (!seen[i]) { seen[i] = 1; todo.push_back(uint32_t(i)); } };
			for (int x = 0; x < W; x++) for (int z = 0; z < D; z++) if (!x || !z || x == W - 1 || z == D - 1) {
				int y = H - 2;
				while (y > 1 && !stand(x, y, z)) y--;
				if (stand(x, y, z)) add(x, y, z);
				if (layers) for (y = 97; y > 1; y--) if (stand(x, y, z)) { add(x, y, z); break; } // under the clouds
			}
			while (!todo.empty()) { uint32_t i = todo.back(); todo.pop_back(); int y = int(i % H), c = int(i / H); steps(c % W, y, c / W, drop, add); }
			return seen;
		};
		const int SAFE = 4;
		std::vector<uint8_t> safe = flood(SAFE), any = flood(H);
		// home: from where somebody can get back out. Repeated until nothing changes, going through the cells backwards and forwards.
		std::vector<uint32_t> cells;
		for (size_t i = 0; i < any.size(); i++) if (any[i]) cells.push_back(uint32_t(i));
		std::vector<uint8_t> home(v.size());
		std::vector<std::pair<uint32_t, uint32_t>> back; // to, from
		for (uint32_t i : cells) { int c = int(i / H); steps(c % W, int(i % H), c / W, H, [&](int a, int y, int b) { back.push_back({ uint32_t(id(a, y, b)), i }); }); }
		std::sort(back.begin(), back.end());
		std::vector<uint32_t> todo;
		for (uint32_t i : cells) { int c = int(i / H), x = c % W, z = c / W; if (!x || !z || x == W - 1 || z == D - 1) { home[i] = 1; todo.push_back(i); } }
		while (!todo.empty()) {
			uint32_t i = todo.back(); todo.pop_back();
			for (auto p = std::lower_bound(back.begin(), back.end(), std::make_pair(i, 0u)); p != back.end() && p->first == i; ++p) if (!home[p->second]) { home[p->second] = 1; todo.push_back(p->second); }
		}
		std::string name = arg[f_];
		name = name.substr(name.rfind('/') + 1);
		name = name.substr(0, name.rfind('.'));
		int lost = 0;
		for (int k = 0; k < nc; k++) {
			int x = chest[size_t(k) * 3] - ox, y = chest[size_t(k) * 3 + 1], z = chest[size_t(k) * 3 + 2] - oz, best = 0;
			for (int a = -2; a <= 2; a++) for (int b = -2; b <= 2; b++) for (int e = -2; e <= 1; e++) {
				if (x + a < 0 || z + b < 0 || x + a >= W || z + b >= D) continue;
				size_t i = id(x + a, y + e, z + b);
				best = std::max(best, any[i] ? (home[i] ? (safe[i] ? 4 : 2) : 1) : 0);
			}
			static const char *SAY[] = { "can't be reached", "can be reached but not left", "needs a long fall" };
			if (best < 4) { printf("  BAD %s chest %d at %d, %d, %d %s\n", name.c_str(), k, chest[size_t(k) * 3] - px, y, chest[size_t(k) * 3 + 2] - pz, SAY[best]);
				if (!best) { // spread out from the chest too, and name the gap between both
					std::vector<uint8_t> near(v.size());
					todo.clear();
					for (int a = -2; a <= 2; a++) for (int b = -2; b <= 2; b++) for (int e = -2; e <= 1; e++) if (x + a >= 0 && z + b >= 0 && x + a < W && z + b < D && stand(x + a, y + e, z + b)) { todo.push_back(uint32_t(id(x + a, y + e, z + b))); near[todo.back()] = 1; }
					std::vector<uint32_t> all;
					while (!todo.empty() && all.size() < 60000) { uint32_t i = todo.back(); todo.pop_back(); all.push_back(i); int c = int(i / H); steps(c % W, int(i % H), c / W, SAFE, [&](int a, int t, int b) { size_t j = id(a, t, b); if (!near[j]) { near[j] = 1; todo.push_back(uint32_t(j)); } }); }
					int gap = 1 << 30; uint32_t from = 0, to = 0;
					for (int far = 1; far < 40 && gap == 1 << 30; far += 3)
						for (uint32_t i : all) if (!safe[i]) { int c = int(i / H), X = c % W, Y = int(i % H), Z = c / W;
							for (int a = -far; a <= far; a++) for (int b = -far; b <= far; b++) for (int e = -far; e <= far; e++) {
								if (X + a < 0 || Z + b < 0 || X + a >= W || Z + b >= D || Y + e < 1 || Y + e >= H || a * a + b * b + e * e >= gap) continue;
								size_t j = id(X + a, Y + e, Z + b);
								if (safe[j]) { gap = a * a + b * b + e * e; from = uint32_t(j); to = i; }
							}
							if (all.size() * size_t(far * far * far) > 400000000 && gap < 1 << 30) break;
						}
					int cf = int(from / H), ct = int(to / H);
					if (!all.empty()) printf("      gap from %d, %d, %d to %d, %d, %d (%zu blocks around the chest)\n", cf % W + ox - px, int(from % H), cf / W + oz - pz, ct % W + ox - px, int(to % H), ct / W + oz - pz, all.size());
					else printf("      nobody can stand beside it\n");
				}
				lost++; }
		}
		// holes, joined into groups
		std::vector<std::pair<int, uint32_t>> holes;
		std::vector<uint8_t> done(v.size());
		for (uint32_t i : cells) if (!home[i] && !done[i]) {
			int n = 0;
			todo.assign(1, i); done[i] = 1;
			while (!todo.empty()) {
				uint32_t j = todo.back(); todo.pop_back(); n++;
				int c = int(j / H), x = c % W, y = int(j % H), z = c / W;
				for (int a = -1; a <= 1; a++) for (int b = -1; b <= 1; b++) for (int e = -2; e <= 2; e++) {
					if (x + a < 0 || z + b < 0 || x + a >= W || z + b >= D || y + e < 1 || y + e >= H) continue;
					size_t t = id(x + a, y + e, z + b);
					if (any[t] && !home[t] && !done[t]) { done[t] = 1; todo.push_back(uint32_t(t)); }
				}
			}
			holes.push_back({ n, i });
		}
		std::sort(holes.rbegin(), holes.rend());
		int R = std::min(W, D) / 2 - 24;
		holes.erase(std::remove_if(holes.begin(), holes.end(), [&](auto &h) { // caves far below are the land's own
			int c = int(h.second / H), x = c % W + ox - px, z = c / W + oz - pz;
			return h.first < 2 || x * x + z * z > R * R || int(h.second % H) < 60;
		}), holes.end());
		size_t left = 0;
		for (auto &h : holes) left += size_t(h.first);
		printf("%s %s: %d of %d chests can be reached, %zu holes nobody gets out of (%zu blocks)\n", lost ? "BAD" : "ok ", name.c_str(), nc - lost, nc, holes.size(), left);
		for (size_t k = 0; k < holes.size() && k < 5; k++) { int c = int(holes[k].second / H); printf("      %d blocks at %d, %d, %d\n", holes[k].first, c % W + ox - px, int(holes[k].second % H), c / W + oz - pz); }
		bad += lost;
	}
	return bad ? 1 : 0;
}
