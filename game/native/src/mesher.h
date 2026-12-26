// Turns voxel data into render geometry on worker threads. Lighting is worked out locally for each
// section from a 15 block margin, so there is no shared light state to keep in sync after edits.
#pragma once
#include "station.h"
#include "voxel.h"

namespace globe {

struct Geo {
	std::vector<float> pos;
	std::vector<uint8_t> attr;
	std::vector<int32_t> idx;
	void quad(const float p[4][3], const uint8_t a[4][4], bool flip) {
		int b = int(pos.size() / 3);
		pos.insert(pos.end(), &p[0][0], &p[0][0] + 12);
		attr.insert(attr.end(), &a[0][0], &a[0][0] + 16);
		static const int A[6] = { 0, 2, 1, 0, 3, 2 }, B[6] = { 1, 3, 2, 1, 0, 3 }; // corners come in counter-clockwise, Godot wants clockwise
		for (int i = 0; i < 6; i++) idx.push_back(b + (flip ? B[i] : A[i]));
	}
};
struct MeshOut { Geo g[3]; }; // solid, cutout, liquid

constexpr int PAD = 15, RS = CS + 2 * PAD;
inline int ridx(int x, int y, int z) { return (x + PAD) + (z + PAD) * RS + (y + PAD) * RS * RS; }

// cols: 3x3 columns, index (dx+1)+(dz+1)*3
inline void mesh_section(const ColPtr cols[9], int sy, MeshOut &out) {
	{
		const Section &me = *cols[4]->sec[sy];
		if (me.is_uniform()) {
			const BlockDef &d = REG[me.uniform];
			if (d.shape == SHAPE_AIR) return;
			bool same = true;
			auto chk = [&](const SecPtr &s) { same = same && s->is_uniform() && (s->uniform == me.uniform || REG[s->uniform].opaque); };
			chk(cols[1]->sec[sy]); chk(cols[3]->sec[sy]); chk(cols[5]->sec[sy]); chk(cols[7]->sec[sy]);
			if (sy > 0) chk(cols[4]->sec[sy - 1]);
			if (sy < SECS - 1) chk(cols[4]->sec[sy + 1]); else same = false;
			if (same) return;
		}
	}
	thread_local std::vector<uint16_t> R;
	thread_local std::vector<uint8_t> sky, blk;
	thread_local std::vector<int> q;
	const int N = RS * RS * RS;
	R.assign(N, 0);
	sky.assign(N, 0);
	blk.assign(N, 0);
	const int y0 = sy * CS;
	const uint16_t FLOOR = 0xFFFF;
	for (int y = -PAD; y < CS + PAD; y++) {
		int wy = y0 + y;
		if (wy >= WH) continue;
		for (int z = -PAD; z < CS + PAD; z++) {
			int cz = z < 0 ? 0 : (z >= CS ? 2 : 1), lz = z & 31;
			uint16_t *row = &R[ridx(-PAD, y, z)];
			if (wy < 0) { std::fill(row, row + RS, FLOOR); continue; }
			for (int x = -PAD; x < CS + PAD;) {
				int cx = x < 0 ? 0 : (x >= CS ? 2 : 1), lx = x & 31;
				int n = std::min(CS - lx, CS + PAD - x);
				const Section &s = *cols[cx + cz * 3]->sec[wy >> 5];
				int base = sidx(lx, wy & 31, lz);
				if (!s.idx.empty()) for (int i = 0; i < n; i++) row[x + PAD + i] = s.pal[s.idx[base + i]];
				else if (!s.wide.empty()) memcpy(row + x + PAD, &s.wide[base], n * 2);
				else std::fill(row + x + PAD, row + x + PAD + n, s.uniform);
				x += n;
			}
		}
	}
	thread_local std::vector<uint8_t> flags; // per block id: 1 opaque
	flags.assign(REG.d.size(), 0);
	for (size_t i = 0; i < REG.d.size(); i++) flags[i] = REG.d[i].opaque;
	auto opaque = [&](int i) { uint16_t b = R[i]; return b == FLOOR || flags[b]; };
	// direct sky light
	q.clear();
	for (int z = -PAD; z < CS + PAD; z++)
		for (int x = -PAD; x < CS + PAD; x++) {
			const Column &c = *cols[(x < 0 ? 0 : (x >= CS ? 2 : 1)) + (z < 0 ? 0 : (z >= CS ? 2 : 1)) * 3];
			int ci = (x & 31) + (z & 31) * CS, top = c.sky_top[ci], lt = c.liq_top[ci];
			for (int y = std::max(-PAD, top + 1 - y0); y < CS + PAD; y++) {
				int dep = lt - (y0 + y) + 1;
				sky[ridx(x, y, z)] = uint8_t(dep > 0 ? std::max(3, 15 - dep / 2) : 15);
			}
		}
	static const int DX[6] = { 1, -1, 0, 0, 0, 0 }, DY[6] = { 0, 0, 1, -1, 0, 0 }, DZ[6] = { 0, 0, 0, 0, 1, -1 };
	const int DI[6] = { 1, -1, RS * RS, -RS * RS, RS, -RS };
	auto inside = [](int x, int y, int z) { return x >= -PAD && y >= -PAD && z >= -PAD && x < CS + PAD && y < CS + PAD && z < CS + PAD; };
	bool any_light = false;
	for (int y = -PAD; y < CS + PAD; y++)
		for (int z = -PAD; z < CS + PAD; z++)
			for (int x = -PAD; x < CS + PAD; x++) {
				int i = ridx(x, y, z);
				if (R[i] != FLOOR && REG.d[R[i]].light) { blk[i] = REG.d[R[i]].light; any_light = true; }
				if (sky[i] > 1)
					for (int k = 0; k < 6; k++) {
						if (k == 2 || !inside(x + DX[k], y + DY[k], z + DZ[k])) continue;
						int j = i + DI[k];
						if (sky[j] + 1 < sky[i] && !opaque(j)) { q.push_back(i); break; }
					}
			}
	auto flood = [&](std::vector<uint8_t> &L) {
		for (size_t h = 0; h < q.size(); h++) {
			int i = q[h], v = L[i] - 1;
			if (v <= 0) continue;
			int x = i % RS, z = (i / RS) % RS, y = i / (RS * RS);
			for (int k = 0; k < 6; k++) {
				int nx = x + DX[k], ny = y + DY[k], nz = z + DZ[k];
				if (nx < 0 || ny < 0 || nz < 0 || nx >= RS || ny >= RS || nz >= RS) continue;
				int j = i + DI[k];
				if (L[j] < v && !opaque(j)) { L[j] = uint8_t(v); q.push_back(j); }
			}
		}
	};
	flood(sky);
	if (any_light) {
		q.clear();
		for (int i = 0; i < N; i++) if (blk[i] > 1) q.push_back(i);
		std::stable_sort(q.begin(), q.end(), [&](int a, int b) { return blk[a] > blk[b]; });
		flood(blk);
	}
	// faces
	uint64_t mask[CS * CS];
	for (int f = 0; f < 6; f++) {
		int ax = f / 2, u = ax == 0 ? 2 : 0, v = ax == 1 ? 2 : 1; // axis: 0 x, 1 y, 2 z
		int stepv[3] = { 1, RS * RS, RS };
		int nI = (f & 1) ? -stepv[ax] : stepv[ax], uI = stepv[u], vI = stepv[v];
		for (int cut = 0; cut < 2; cut++)
			for (int s = 0; s < CS; s++) {
				bool any = false;
				for (int b = 0; b < CS; b++)
					for (int a = 0; a < CS; a++) {
						int p[3];
						p[ax] = s; p[u] = a; p[v] = b;
						int i = ridx(p[0], p[1], p[2]);
						uint64_t &m = mask[a + b * CS];
						m = 0;
						uint16_t id = R[i];
						if (!id) continue;
						const BlockDef &d = REG.d[id];
						if (d.shape != SHAPE_CUBE || d.opaque == bool(cut)) continue;
						int n = i + nI;
						if (opaque(n) || (cut && R[n] == id)) continue;
						uint64_t key = 0;
						for (int c = 0; c < 4; c++) {
							int su = (c == 1 || c == 2) ? uI : -uI, sv = c >= 2 ? vI : -vI;
							int i1 = n + su, i2 = n + sv, i3 = n + su + sv;
							bool o1 = opaque(i1), o2 = opaque(i2), o3 = opaque(i3);
							int ao = (o1 && o2) ? 0 : 3 - (o1 + o2 + o3);
							int sk = sky[n], bl = blk[n], cnt = 1;
							if (!o1) { sk += sky[i1]; bl += blk[i1]; cnt++; }
							if (!o2) { sk += sky[i2]; bl += blk[i2]; cnt++; }
							if (!o3 && !(o1 && o2)) { sk += sky[i3]; bl += blk[i3]; cnt++; }
							sk = (sk * 2 + cnt) / (cnt * 2);
							bl = (bl * 2 + cnt) / (cnt * 2);
							key |= uint64_t(ao) << (12 + c * 2) | uint64_t(sk) << (20 + c * 4) | uint64_t(std::max(bl, int(d.light))) << (36 + c * 4);
						}
						m = key | (f == 2 ? d.top : (f == 3 ? d.bottom : d.side)) | (1ULL << 63);
						any = true;
					}
				if (!any) continue;
				for (int b = 0; b < CS; b++)
					for (int a = 0; a < CS;) {
						uint64_t m = mask[a + b * CS];
						if (!m) { a++; continue; }
						int w = 1, h = 1;
						int ao = int(m >> 12) & 255, sk = int(m >> 20) & 65535, bl = int(m >> 36) & 65535;
						if (ao == (ao & 3) * 85 && sk == (sk & 15) * 4369 && bl == (bl & 15) * 4369) {
							while (a + w < CS && mask[a + w + b * CS] == m) w++;
							for (; b + h < CS; h++) {
								bool ok = true;
								for (int k = 0; k < w && ok; k++) ok = mask[a + k + (b + h) * CS] == m;
								if (!ok) break;
							}
						}
						for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) mask[a + x + (b + y) * CS] = 0;
						float P[4][3];
						uint8_t A[4][4];
						int layer = int(m & 4095);
						int aov[4];
						for (int c = 0; c < 4; c++) {
							P[c][ax] = float(s + ((f & 1) ? 0 : 1));
							P[c][u] = float(a + ((c == 1 || c == 2) ? w : 0));
							P[c][v] = float(b + (c >= 2 ? h : 0));
							aov[c] = (ao >> (c * 2)) & 3;
							A[c][0] = uint8_t(layer & 255);
							A[c][1] = uint8_t((layer >> 8) | f << 2 | aov[c] << 5);
							A[c][2] = uint8_t(((sk >> (c * 4)) & 15) * 17);
							A[c][3] = uint8_t(((bl >> (c * 4)) & 15) * 17);
						}
						bool flip = aov[0] + aov[2] < aov[1] + aov[3];
						// u x v points along the positive axis only for z
						if (((f & 1) != 0) != (ax == 2)) {
							out.g[cut].quad(P, A, flip);
						} else {
							float P2[4][3];
							uint8_t A2[4][4];
							for (int c = 0; c < 4; c++) { memcpy(P2[c], P[3 - c], 12); memcpy(A2[c], A[3 - c], 4); }
							out.g[cut].quad(P2, A2, !flip);
						}
						a += w;
					}
			}
	}
	// plants and liquids
	for (int y = 0; y < CS; y++)
		for (int z = 0; z < CS; z++)
			for (int x = 0; x < CS; x++) {
				int i = ridx(x, y, z);
				uint16_t id = R[i];
				if (!id) continue;
				const BlockDef &d = REG.d[id];
				auto wat = [&](uint16_t k) { return k && k != FLOOR && watery(REG.d[k]); };
				if (d.shape == SHAPE_CROSS) {
					uint32_t r = hash3(x, y0 + y, z, 5);
					float ox = d.light ? 0 : (h01(r) - 0.5f) * 0.3f, oz = d.light ? 0 : (h01(mix32(r)) - 0.5f) * 0.3f;
					for (int k = 0; k < 2; k++) {
						float x1 = x + 0.12f + ox, x2 = x + 0.88f + ox, z1 = z + (k ? 0.88f : 0.12f) + oz, z2 = z + (k ? 0.12f : 0.88f) + oz;
						float P[4][3] = { { x1, float(y), z1 }, { x2, float(y), z2 }, { x2, y + 1.0f, z2 }, { x1, y + 1.0f, z1 } };
						uint8_t A[4][4];
						for (int c = 0; c < 4; c++) {
							A[c][0] = uint8_t(d.side & 255);
							A[c][1] = uint8_t((d.side >> 8) | (6 + (c == 1 || c == 2)) << 2 | 3 << 5);
							A[c][2] = uint8_t(sky[i] * 17);
							A[c][3] = uint8_t(std::max(blk[i], d.light) * 17);
						}
						out.g[1].quad(P, A, false);
					}
				}
				if (d.shape == SHAPE_FLAT) { // turned a different way on every block
					uint32_t r = hash3(x, y0 + y, z, 6);
					float Y = y + 0.03f + 0.04f * h01(r);
					float P[4][3] = { { float(x), Y, float(z) }, { float(x), Y, z + 1.0f }, { x + 1.0f, Y, z + 1.0f }, { x + 1.0f, Y, float(z) } };
					uint8_t A[4][4];
					for (int c = 0; c < 4; c++) {
						A[c][0] = uint8_t(d.top & 255);
						A[c][1] = uint8_t((d.top >> 8) | 2 << 2 | 3 << 5);
						A[c][2] = uint8_t(sky[i] * 17);
						A[c][3] = uint8_t(std::max(blk[i], d.light) * 17);
					}
					out.g[1].quad(P, A, false);
				}
				if (watery(d)) {
					uint16_t face = REG.d[REG.water[0]].top;
					bool under = wat(R[ridx(x, y + 1, z)]);
					float top = under ? 1.0f : 0.875f - d.level * 0.11f;
					for (int f = 0; f < 6; f++) {
						int j = i + DI[f];
						if (R[j] == FLOOR) continue;
						const BlockDef &n = REG.d[R[j]];
						float lo = 0;
						if (watery(n)) {
							if (f == 2 || f == 3) continue;
							uint16_t nu = R[j + RS * RS];
							bool nunder = wat(nu);
							lo = nunder ? 1.0f : 0.875f - n.level * 0.11f;
							if (lo >= top) continue;
						} else if (n.opaque && f != 2) continue;
						else if (f == 2 && n.opaque && under) continue;
						float P[4][3];
						// merge flat open water along x
						int w = 1;
						if (f == 2 && !d.level)
							while (x + w < CS && R[i + w] == id && R[j + w] == R[j] && sky[j + w] == sky[j] && blk[j + w] == blk[j]) w++;
						bool lead = !(f == 2 && !d.level && x > 0 && R[i - 1] == id && R[j - 1] == R[j] && sky[j - 1] == sky[j] && blk[j - 1] == blk[j]);
						if (!lead) continue;
						float X0 = float(x), X1 = float(x + w), Y0 = y + lo, Y1 = y + top, Z0 = float(z), Z1 = float(z + 1);
						auto set = [&](int c, float a, float b, float e) { P[c][0] = a; P[c][1] = b; P[c][2] = e; };
						switch (f) {
							case 0: set(0, X1, Y0, Z0); set(1, X1, Y1, Z0); set(2, X1, Y1, Z1); set(3, X1, Y0, Z1); break;
							case 1: set(0, X0, Y0, Z1); set(1, X0, Y1, Z1); set(2, X0, Y1, Z0); set(3, X0, Y0, Z0); break;
							case 2: set(0, X0, Y1, Z0); set(1, X0, Y1, Z1); set(2, X1, Y1, Z1); set(3, X1, Y1, Z0); break;
							case 3: set(0, X0, float(y), Z0); set(1, X1, float(y), Z0); set(2, X1, float(y), Z1); set(3, X0, float(y), Z1); break;
							case 4: set(0, X0, Y0, Z1); set(1, X1, Y0, Z1); set(2, X1, Y1, Z1); set(3, X0, Y1, Z1); break;
							default: set(0, X1, Y0, Z0); set(1, X0, Y0, Z0); set(2, X0, Y1, Z0); set(3, X1, Y1, Z0);
						}
						uint8_t A[4][4];
						for (int c = 0; c < 4; c++) {
							A[c][0] = uint8_t(face & 255);
							A[c][1] = uint8_t((face >> 8) | f << 2 | 3 << 5);
							A[c][2] = uint8_t(std::max(sky[j], sky[i]) * 17);
							A[c][3] = uint8_t(std::max(blk[j], d.light) * 17);
						}
						out.g[2].quad(P, A, false);
					}
				}
			}
}

constexpr int LN = 32; // cells per distant tile side
inline void mesh_lod(const Generator &g, int tx, int tz, int step, Geo &out, float &ymin, float &ymax) {
	const int M = LN + 2;
	struct Slab { int16_t lo = 0, hi = -1; uint8_t biome = 0; bool arch = false; }; // floating islands and arches, one layer
	std::vector<float> h(M * M);
	std::vector<uint8_t> c(M * M * 3), cliff(M * M * 3);
	std::vector<Slab> slabs;
	std::vector<Over> overs;
	int bx = tx * LN * step, bz = tz * LN * step;
	if (step <= 16) g.gather(bx - step, bz - step, bx + (LN + 1) * step, bz + (LN + 1) * step, overs);
	for (const Over &o : overs) if (o.kind != O_DOME) { slabs.resize(M * M); break; }
	for (int z = 0; z < M; z++)
		for (int x = 0; x < M; x++) {
			int i = x + z * M, wx = bx + (x - 1) * step + step / 2, wz = bz + (z - 1) * step + step / 2;
			g.far_sample(wx, wz, step, h[i], &c[i * 3], &cliff[i * 3]);
			for (const Over &o : overs) {
				int bot, top;
				if (!g.over_at(o, wx, wz, int(h[i]), bot, top)) continue;
				if (o.kind == O_DOME) {
					if (top > h[i]) { h[i] = float(top); const BlockDef &d = REG[g.biomes[o.biome].dome]; Generator::tint(&c[i * 3], d, 1.0f); Generator::tint(&cliff[i * 3], d, 0.95f); }
				} else if (top - bot >= slabs[i].hi - slabs[i].lo) slabs[i] = { int16_t(bot), int16_t(top), uint8_t(o.biome), o.kind == O_ARCH };
			}
		}
	ymin = 1e9f; ymax = -1e9f;
	const float S = float(step), sink = 0.45f;
	float X0, X1, Z0, Z1, P[4][3];
	uint8_t A[4][4];
	auto col = [&](const uint8_t *rgb, int f) { for (int k = 0; k < 4; k++) { memcpy(A[k], rgb, 3); A[k][3] = uint8_t(f * 30); } };
	auto set = [&](int k, float a, float b, float e) { P[k][0] = a; P[k][1] = b; P[k][2] = e; };
	auto wall = [&](int f, float lo, float y) {
		switch (f) {
			case 0: set(0, X1, lo, Z0); set(1, X1, y, Z0); set(2, X1, y, Z1); set(3, X1, lo, Z1); break;
			case 1: set(0, X0, lo, Z1); set(1, X0, y, Z1); set(2, X0, y, Z0); set(3, X0, lo, Z0); break;
			case 4: set(0, X0, lo, Z1); set(1, X1, lo, Z1); set(2, X1, y, Z1); set(3, X0, y, Z1); break;
			default: set(0, X1, lo, Z0); set(1, X0, lo, Z0); set(2, X0, y, Z0); set(3, X1, y, Z0);
		}
		out.quad(P, A, false);
	};
	static const int F[4] = { 0, 1, 4, 5 };
	const int N4[4] = { 1, -1, M, -M };
	for (int z = 1; z <= LN; z++)
		for (int x = 1; x <= LN; x++) {
			int i = x + z * M;
			float y = h[i] + sink;
			X0 = (x - 1) * S; X1 = x * S; Z0 = (z - 1) * S; Z1 = z * S;
			if (!slabs.empty() && slabs[i].hi >= slabs[i].lo) {
				const Slab &s = slabs[i];
				const BiomeDef &bd = g.biomes[s.biome];
				float lo = float(s.lo), hi = s.hi + 1.0f;
				uint8_t rgb[3];
				Generator::tint(rgb, REG[s.arch ? bd.rock : bd.top], 1.0f); col(rgb, 2);
				set(0, X0, hi, Z0); set(1, X0, hi, Z1); set(2, X1, hi, Z1); set(3, X1, hi, Z0);
				out.quad(P, A, false);
				Generator::tint(rgb, REG[bd.rock], 0.92f); col(rgb, 3);
				set(0, X0, lo, Z0); set(1, X1, lo, Z0); set(2, X1, lo, Z1); set(3, X0, lo, Z1);
				out.quad(P, A, false);
				for (int k = 0; k < 4; k++) {
					const Slab &n = slabs[i + N4[k]];
					col(rgb, F[k]);
					if (n.hi < n.lo) { wall(F[k], lo, hi); continue; }
					if (n.lo > s.lo) wall(F[k], lo, std::min(hi, float(n.lo)));
					if (n.hi < s.hi) wall(F[k], std::max(lo, n.hi + 1.0f), hi);
				}
				ymax = std::max(ymax, hi);
			}
			// tiles overlap a little, so no gaps show between them when the planet curves
			const float lap = 0.05f * S;
			const bool edge[4] = { x == LN, x == 1, z == LN, z == 1 };
			if (edge[1]) X0 -= lap;
			if (edge[0]) X1 += lap;
			if (edge[3]) Z0 -= lap;
			if (edge[2]) Z1 += lap;
			ymin = std::min(ymin, y); ymax = std::max(ymax, y);
			col(&c[i * 3], 2);
			set(0, X0, y, Z0); set(1, X0, y, Z1); set(2, X1, y, Z1); set(3, X1, y, Z0);
			out.quad(P, A, false);
			for (int k = 0; k < 4; k++) {
				float lo = h[i + N4[k]] + sink;
				if (lo < y) { col(y - lo > S * 0.7f ? &cliff[i * 3] : &c[i * 3], F[k]); wall(F[k], lo, y); }
				if (edge[k]) { // skirts take the light of the ground, so seams stay unseen
					lo = std::min(lo, y);
					col(&c[i * 3], 2);
					wall(F[k], lo - S * 1.5f - 3.0f, lo);
				}
			}
		}
	for (auto &q : g.builders) q->mesh_far(g, bx, bz, LN * step, step, out, ymax);
}
} // namespace globe
