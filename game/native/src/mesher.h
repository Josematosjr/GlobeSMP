// Turns voxel data into render geometry on worker threads. Lighting is worked out locally for each
// section from a 15 block margin, so there is no shared light state to keep in sync after edits.
#pragma once
#include "models.h"
#include "station.h"
#include "starter.h"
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
struct MeshOut { Geo g[5]; }; // solid, cutout, liquid, models (8 bytes per corner), and solid faces no light reaches
enum { G_SOLID, G_CUTOUT, G_LIQUID, G_MODEL, G_DARK };

inline int low_bit(uint64_t v) { return __builtin_ctzll(v); }

// ---------------------------------------------------------------- what can be seen through a section
// Faces are numbered 0 +x, 1 -x, 2 +y, 3 -y, 4 +z, 5 -z. link[a] holds the faces that open space joins to face a.
struct Links { uint8_t to[6]; };
inline Links section_links(const Section &s) {
	Links l;
	auto all = [&](uint8_t v) { for (auto &x : l.to) x = v; return l; };
	if (s.is_uniform()) return all(REG[s.uniform].opaque ? 0 : 63);
	uint32_t open[CS * CS], seen[CS * CS] = { 0 };
	uint8_t clear[256];
	const bool small = s.wide.empty();
	if (small) for (size_t i = 0; i < s.pal.size(); i++) clear[i] = !REG[s.pal[i]].opaque;
	int shut = CS * CS * CS;
	for (int r = 0; r < CS * CS; r++) {
		uint32_t m = 0;
		for (int x = 0; x < CS; x++) m |= uint32_t(small ? clear[s.index(r * CS + x)] : !REG[s.wide[r * CS + x]].opaque) << x;
		open[r] = m;
		shut -= __builtin_popcount(m);
	}
	if (shut < CS * CS) return all(63); // too few blocks to part any two faces
	all(0);
	thread_local std::vector<std::pair<int, uint32_t>> st;
	auto push = [&](int r, uint32_t m) {
		uint32_t o = open[r] & ~seen[r];
		m &= o;
		if (!m) return;
		for (uint32_t n; (n = (m | m << 1 | m >> 1) & o) != m;) m = n;
		seen[r] |= m;
		st.push_back({ r, m });
	};
	for (int r = 0; r < CS * CS; r++) {
		int y = r / CS, z = r % CS;
		uint32_t rim = (y == 0 || z == 0 || y == CS - 1 || z == CS - 1) ? ~0u : 0x80000001u;
		while (uint32_t left = open[r] & ~seen[r] & rim) {
			uint8_t f = 0;
			st.clear();
			push(r, left & (~left + 1));
			while (!st.empty()) {
				auto [q, m] = st.back();
				st.pop_back();
				int qy = q / CS, qz = q % CS;
				f |= uint8_t((m >> 31) | (m & 1) << 1);
				if (qy < CS - 1) push(q + CS, m); else f |= 4;
				if (qy > 0) push(q - CS, m); else f |= 8;
				if (qz < CS - 1) push(q + 1, m); else f |= 16;
				if (qz > 0) push(q - 1, m); else f |= 32;
			}
			for (int i = 0; i < 6; i++) if (f >> i & 1) l.to[i] |= f;
		}
	}
	return l;
}

constexpr int PAD = 15, RS = CS + 2 * PAD;
inline int ridx(int x, int y, int z) { return (x + PAD) + (z + PAD) * RS + (y + PAD) * RS * RS; }

inline void transpose32(uint32_t a[32]) { // bit x of row z becomes bit z of row x
	uint32_t m = 0x0000FFFF;
	for (int j = 16; j; j >>= 1, m ^= m << j)
		for (int k = 0; k < 32; k = (k + j + 1) & ~j) {
			uint32_t t = ((a[k] >> j) ^ a[k + j]) & m;
			a[k] ^= t << j;
			a[k + j] ^= t;
		}
}

// One light level for a whole face, in steps of 3 (or 1 when exact). Only a face without any light becomes 0.
inline int even_light(int four, bool exact) {
	const int v = (four + 2) / 4;
	return four == 0 ? 0 : exact ? std::max(1, v) : (v >= 14 ? 15 : std::max(2, (v + 1) / 3 * 3));
}

// ---------------------------------------------------------------- models
// A box face: 0 +x, 1 -x, 2 +y, 3 -y, 4 +z, 5 -z, corners counter-clockwise from outside.
inline void box_face(const Box &b, int f, float x, float y, float z, float P[4][3]) {
	static const uint8_t C[6][4][3] = { { { 1, 0, 1 }, { 1, 0, 0 }, { 1, 1, 0 }, { 1, 1, 1 } }, { { 0, 0, 0 }, { 0, 0, 1 }, { 0, 1, 1 }, { 0, 1, 0 } }, { { 0, 1, 1 }, { 1, 1, 1 }, { 1, 1, 0 }, { 0, 1, 0 } },
		{ { 0, 0, 0 }, { 1, 0, 0 }, { 1, 0, 1 }, { 0, 0, 1 } }, { { 0, 0, 1 }, { 1, 0, 1 }, { 1, 1, 1 }, { 0, 1, 1 } }, { { 1, 0, 0 }, { 0, 0, 0 }, { 0, 1, 0 }, { 1, 1, 0 } } };
	for (int c = 0; c < 4; c++) {
		P[c][0] = x + (C[f][c][0] ? b.hi[0] : b.lo[0]);
		P[c][1] = y + (C[f][c][1] ? b.hi[1] : b.lo[1]);
		P[c][2] = z + (C[f][c][2] ? b.hi[2] : b.lo[2]);
	}
}
inline bool on_rim(const Box &b, int f) { return f & 1 ? b.lo[f / 2] <= 0.0f : b.hi[f / 2] >= 1.0f; }
// Stairs, slabs and fences: boxes cut out of a full block, with its pictures.
template <class F> inline void draw_boxes(const BlockDef &d, uint8_t links, int x, int y, int z, uint8_t s, uint8_t l, Geo &g, F shut) {
	for (const Box &b : d.boxes) {
		if (!shown(links, b.need, b.not_)) continue;
		for (int f = 0; f < 6; f++) {
			if (on_rim(b, f) && shut(f)) continue;
			bool hidden = false; // lies against another box of the same block
			for (const Box &o : d.boxes) {
				if (&o == &b || !shown(links, o.need, o.not_)) continue;
				const int a = f / 2, u = (a + 1) % 3, v = (a + 2) % 3;
				const float at = f & 1 ? b.lo[a] : b.hi[a];
				if ((f & 1 ? o.hi[a] >= at && o.lo[a] < at : o.lo[a] <= at && o.hi[a] > at) && o.lo[u] <= b.lo[u] && o.hi[u] >= b.hi[u] && o.lo[v] <= b.lo[v] && o.hi[v] >= b.hi[v]) hidden = true;
			}
			if (hidden) continue;
			float P[4][3];
			uint8_t A[4][4];
			box_face(b, f, float(x), float(y), float(z), P);
			const uint16_t layer = f == 2 ? d.top : (f == 3 ? d.bottom : d.side);
			for (auto &a : A) { a[0] = uint8_t(layer & 255); a[1] = uint8_t((layer >> 8) | f << 2 | (f == 3 ? 2 : 3) << 5); a[2] = uint8_t(s * 17); a[3] = uint8_t(l * 17); }
			g.quad(P, A, false);
		}
	}
}
inline uint8_t oct(float v) { return uint8_t(clampf(v * 0.5f + 0.5f, 0, 1) * 254.0f + 0.5f); }
inline void model_corner(Geo &g, float x, float y, float z, const float n[3], const uint8_t rgbk[4], uint8_t s, uint8_t l) {
	g.pos.insert(g.pos.end(), { x, y, z });
	const float k = std::fabs(n[0]) + std::fabs(n[1]) + std::fabs(n[2]);
	float a = n[0] / k, b = n[2] / k;
	if (n[1] < 0) { const float t = a; a = (1 - std::fabs(b)) * (t < 0 ? -1.0f : 1.0f); b = (1 - std::fabs(t)) * (b < 0 ? -1.0f : 1.0f); }
	g.attr.insert(g.attr.end(), { rgbk[0], rgbk[1], rgbk[2], rgbk[3], oct(a), oct(b), s, l });
}
// Light at the eight corners of a cell, so pieces that touch are lit without steps between them. Index: x + 2 y + 4 z.
struct Corners {
	float s[8], l[8];
	void at(float x, float y, float z, uint8_t &a, uint8_t &b) const {
		x = clampf(x, 0, 1); y = clampf(y, 0, 1); z = clampf(z, 0, 1);
		float u = 0, v = 0;
		for (int i = 0; i < 8; i++) {
			const float w = (i & 1 ? x : 1 - x) * (i & 2 ? y : 1 - y) * (i & 4 ? z : 1 - z);
			u += w * s[i]; v += w * l[i];
		}
		a = uint8_t(u * 17.0f + 0.5f); b = uint8_t(v * 17.0f + 0.5f);
	}
};
inline void draw_model(const BlockDef &d, uint8_t links, int x, int y, int z, const Corners &lit, Geo &g, int turn) {
	if (d.model >= REG.models.size() || !REG.models[d.model]) return;
	const uint8_t own = turn_faces(links, (4 - turn) & 3);
	for (const ModelDef::Part &p : REG.models[d.model]->parts) {
		if (!shown(own, p.need, p.not_)) continue;
		const int32_t at = int32_t(g.pos.size() / 3);
		for (const ModelDef::Corner &c : p.v) {
			float px = c.p[0], pz = c.p[2], n[3] = { float(c.n[0]), float(c.n[1]), float(c.n[2]) };
			turn_point(px, pz, turn);
			turn_point(n[0], n[2], turn, 0.0f);
			uint8_t k[4] = { c.rgb[0], c.rgb[1], c.rgb[2], c.kind };
			if (c.tint) for (int j = 0; j < 3; j++) k[j] = uint8_t(int(k[j]) * int(d.tint[c.tint - 1] >> (16 - 8 * j) & 255) / 255);
			uint8_t s, l;
			lit.at(px, c.p[1], pz, s, l);
			model_corner(g, x + px, y + c.p[1], z + pz, n, k, s, l);
		}
		for (int32_t k : p.i) g.idx.push_back(at + k);
	}
}
// From far away: just the boxes one bumps into.
inline void draw_rough(const BlockDef &d, uint8_t links, int x, int y, int z, uint8_t s, uint8_t l, Geo &g) {
	const uint8_t k[4] = { d.r, d.g, d.b, 0 };
	for (const Box &b : d.boxes) {
		if (!b.solid || !shown(links, b.need, b.not_)) continue;
		for (int f = 0; f < 6; f++) {
			if (f == 3) continue;
			float P[4][3], n[3] = { 0, 0, 0 };
			n[f / 2] = f & 1 ? -1.0f : 1.0f;
			box_face(b, f, float(x), float(y), float(z), P);
			const int32_t at = int32_t(g.pos.size() / 3);
			for (auto &p : P) model_corner(g, p[0], p[1], p[2], n, k, uint8_t(s * 17), uint8_t(l * 17));
			for (int j : { 0, 2, 1, 0, 3, 2 }) g.idx.push_back(at + j);
		}
	}
}

// cols: 3x3 columns, index (dx+1)+(dz+1)*3
// rough: for land further away. Every face has one light level and there are no small plants, so far fewer, larger faces are needed.
inline void mesh_section(const ColPtr cols[9], int sy, MeshOut &out, bool rough = false) {
	{
		const Section &me = *cols[4]->sec[sy];
		if (me.is_uniform()) {
			const BlockDef &d = REG[me.uniform];
			if (d.shape == SHAPE_AIR) return;
			bool same = d.shape != SHAPE_MODEL;
			auto chk = [&](const SecPtr &s) { same = same && s->is_uniform() && (s->uniform == me.uniform || REG[s->uniform].opaque); };
			chk(cols[1]->sec[sy]); chk(cols[3]->sec[sy]); chk(cols[5]->sec[sy]); chk(cols[7]->sec[sy]);
			if (sy > 0) chk(cols[4]->sec[sy - 1]);
			if (sy < SECS - 1) chk(cols[4]->sec[sy + 1]); else same = false;
			if (same) return;
		}
	}
	const int N = RS * RS * RS;
	const uint16_t FLOOR = 0xFFFF;
	const int y0 = sy * CS;
	thread_local std::vector<uint16_t> R(N);
	thread_local std::vector<uint8_t> sky(N), blk(N, 0); // blk is put back to zero after use
	thread_local std::vector<uint8_t> flags; // per block id
	thread_local std::vector<int> q, lamps, dims;
	thread_local std::vector<uint64_t> shut(RS * RS); // opaque blocks, one bit per x
	enum { OPAQUE = 1, CUBE = 2, OTHER = 4, LAMP = 8, DIM = 16, LEAF = 32 };
	flags.assign(65536, 0);
	for (size_t i = 0; i < REG.d.size(); i++) {
		const BlockDef &d = REG.d[i];
		flags[i] = (d.opaque ? OPAQUE : 0) | (d.shape == SHAPE_CUBE ? CUBE : 0) | (plantlike(d) || d.shape == SHAPE_MODEL || watery(d) ? OTHER : 0) | (d.light ? LAMP : 0) | (d.dim ? DIM : 0) | (d.shape == SHAPE_CUBE && !d.opaque && d.sky_block ? LEAF : 0);
	}
	flags[FLOOR] = OPAQUE;
	const uint8_t *fl = flags.data();
	uint32_t cube[CS * CS] = { 0 }, glass[CS * CS] = { 0 }, other[CS * CS] = { 0 }; // own blocks by row (y, z)
	lamps.clear();
	dims.clear();
	bool any_glass = false;
	for (int y = -PAD; y < CS + PAD; y++) {
		const int wy = y0 + y;
		for (int z = -PAD; z < CS + PAD; z++) {
			uint16_t *row = &R[ridx(-PAD, y, z)];
			uint64_t &sh = shut[(z + PAD) + (y + PAD) * RS];
			if (wy >= WH) { std::fill(row, row + RS, uint16_t(0)); sh = 0; continue; }
			if (wy < 0) { std::fill(row, row + RS, FLOOR); sh = ~0ULL; continue; }
			const int cz = z < 0 ? 0 : (z >= CS ? 2 : 1), lz = z & 31;
			uint8_t any = 0;
			for (int x = -PAD; x < CS + PAD;) {
				int cx = x < 0 ? 0 : (x >= CS ? 2 : 1), lx = x & 31, n = std::min(CS - lx, CS + PAD - x);
				cols[cx + cz * 3]->sec[wy >> 5]->row(sidx(lx, wy & 31, lz), n, row + x + PAD);
				x += n;
			}
			uint64_t m = 0;
			for (int x = 0; x < RS; x++) { uint8_t f = fl[row[x]]; m |= uint64_t(f & OPAQUE) << x; any |= f; }
			sh = m;
			if (any & LAMP) for (int x = 0; x < RS; x++) if (fl[row[x]] & LAMP) lamps.push_back(int(row - R.data()) + x);
			if (any & DIM) for (int x = 0; x < RS; x++) if (fl[row[x]] & DIM) dims.push_back(int(row - R.data()) + x);
			if (y >= 0 && y < CS && z >= 0 && z < CS && (any & (CUBE | OTHER))) {
				uint32_t c = 0, g = 0, o = 0;
				for (int x = 0; x < CS; x++) {
					uint8_t f = fl[row[x + PAD]];
					c |= uint32_t((f & (CUBE | OPAQUE)) == (CUBE | OPAQUE)) << x;
					g |= uint32_t((f & (CUBE | OPAQUE)) == CUBE) << x;
					o |= uint32_t((f & OTHER) != 0) << x;
				}
				cube[z + y * CS] = c; glass[z + y * CS] = g; other[z + y * CS] = o;
				any_glass = any_glass || g;
			}
		}
	}
	// Crowns further away lose their notches and single twigs, which take many small faces and can't be seen from there.
	if (rough && any_glass) {
		const int E = CS + 2, E2 = E + 2; // one block more than the section on every side, so sections fit together
		uint64_t leaf[E2 * E2], full[E2 * E2], put[E * E], cut[E * E]; // by row, from -2 and from -1
		for (int y = 0; y < E2; y++)
			for (int z = 0; z < E2; z++) {
				const uint16_t *row = &R[ridx(-PAD, y - 2, z - 2)];
				uint64_t l = 0;
				for (int x = PAD - 2; x < PAD + CS + 2; x++) l |= uint64_t((fl[row[x]] & LEAF) != 0) << x;
				leaf[z + y * E2] = l;
				full[z + y * E2] = l | shut[(z - 2 + PAD) + (y - 2 + PAD) * RS];
			}
		auto count = [](const uint64_t n[6], uint64_t &one, uint64_t &two, uint64_t &four) { // six bits added up, for all x at once
			one = two = four = 0;
			for (int k = 0; k < 6; k++) { uint64_t c = one & n[k]; one ^= n[k]; uint64_t e = two & c; two ^= c; four |= e; }
		};
		for (int y = 0; y < E; y++)
			for (int z = 0; z < E; z++) {
				const int i = (z + 1) + (y + 1) * E2;
				uint64_t one, two, four, air = ~full[i];
				const uint64_t a[6] = { full[i] << 1, full[i] >> 1, full[i + 1], full[i - 1], full[i + E2], full[i - E2] };
				count(a, one, two, four);
				put[z + y * E] = air & four; // four sides or more are closed
				const uint64_t b[6] = { leaf[i] << 1, leaf[i] >> 1, leaf[i + 1], leaf[i - 1], leaf[i + E2], leaf[i - E2] };
				count(b, one, two, four);
				cut[z + y * E] = leaf[i] & ~two & ~four; // one neighbour at most
			}
		const uint64_t in = ((1ull << E) - 1) << (PAD - 1);
		for (int y = -1; y <= CS; y++)
			for (int z = -1; z <= CS; z++) {
				const int i = (z + 1) + (y + 1) * E;
				uint16_t *row = &R[ridx(-PAD, y, z)];
				for (uint64_t m = cut[i] & in; m; m &= m - 1) row[__builtin_ctzll(m)] = 0;
				uint64_t m = put[i] & in, own = 0;
				for (; m; m &= m - 1) {
					const int x = __builtin_ctzll(m);
					if (row[x]) continue; // only air
					uint16_t id = 0;
					for (int o : { RS * RS, 1, -1, RS, -RS, -RS * RS }) if (const uint16_t n = row[x + o]; n != FLOOR && fl[n] & LEAF) { id = n; break; }
					if (id) { row[x] = id; own |= 1ull << x; }
				}
				if (y >= 0 && y < CS && z >= 0 && z < CS) glass[z + y * CS] = (glass[z + y * CS] | uint32_t(own >> PAD)) & ~uint32_t(cut[i] >> PAD);
			}
	}
	const uint16_t *Rp = R.data();
	auto opaque = [&](int i) { return bool(fl[Rp[i]] & OPAQUE); };
	const int DI[6] = { 1, -1, RS * RS, -RS * RS, RS, -RS };
	// Light further from the section than it can still reach is not worked out.
	int away[RS];
	for (int i = 0; i < RS; i++) away[i] = std::max(0, std::max(PAD - 1 - i, i - (PAD + CS)));
	auto flood = [&](std::vector<uint8_t> &L) {
		static const int8_t DX[6] = { 1, -1, 0, 0, 0, 0 }, DY[6] = { 0, 0, 1, -1, 0, 0 }, DZ[6] = { 0, 0, 0, 0, 1, -1 };
		uint8_t *l = L.data();
		for (size_t h = 0; h < q.size(); h++) {
			int i = q[h], v = l[i] - 1;
			if (v <= 0) continue;
			int x = i % RS, z = (i / RS) % RS, y = i / (RS * RS);
			for (int k = 0; k < 6; k++) {
				unsigned nx = x + DX[k], ny = y + DY[k], nz = z + DZ[k];
				if (nx >= RS || ny >= RS || nz >= RS) continue;
				int j = i + DI[k];
				if (l[j] < v && v > away[nx] + away[ny] + away[nz] && !(fl[Rp[j]] & (OPAQUE | DIM))) { l[j] = uint8_t(v); q.push_back(j); }
			}
		}
	};
	// Blocks that stop light without filling their cell, such as stairs, are as bright as the brightest spot beside them.
	auto dim_light = [&](std::vector<uint8_t> &L, bool own) {
		q.clear();
		for (int i : dims) {
			const int x = i % RS, z = (i / RS) % RS, y = i / (RS * RS);
			int v = own ? L[i] : 0;
			if (x > 0 && x < RS - 1 && y > 0 && y < RS - 1 && z > 0 && z < RS - 1)
				for (int k = 0; k < 6; k++) if (!(fl[Rp[i + DI[k]]] & (OPAQUE | DIM))) v = std::max(v, L[i + DI[k]] - (k == 2 ? 0 : 1));
			q.push_back(v);
		}
		for (size_t k = 0; k < dims.size(); k++) L[dims[k]] = uint8_t(q[k]);
	};
	// direct sky light
	uint8_t top[RS * RS], liq[RS * RS];
	int top_lo = 255, top_hi = 0, liq_hi = 0;
	for (int z = 0; z < RS; z++)
		for (int x = 0; x < RS; x++) {
			const Column &c = *cols[(x < PAD ? 0 : (x >= CS + PAD ? 2 : 1)) + (z < PAD ? 0 : (z >= CS + PAD ? 2 : 1)) * 3];
			int ci = ((x - PAD) & 31) + ((z - PAD) & 31) * CS, i = x + z * RS;
			top[i] = c.sky_top[ci];
			liq[i] = c.liq_top[ci];
			top_lo = std::min(top_lo, int(top[i])); top_hi = std::max(top_hi, int(top[i])); liq_hi = std::max(liq_hi, int(liq[i]));
		}
	const bool cloudy = !cols[4]->glow.empty() && y0 + CS + PAD > 0; // light also comes from the sea of clouds, up and down
	uint8_t up_to[RS * RS], down_to[RS * RS];
	bool shone = false;
	if (cloudy)
		for (int z = 0; z < RS; z++)
			for (int x = 0; x < RS; x++) {
				const Column &c = *cols[(x < PAD ? 0 : (x >= CS + PAD ? 2 : 1)) + (z < PAD ? 0 : (z >= CS + PAD ? 2 : 1)) * 3];
				const int ci = ((x - PAD) & 31) + ((z - PAD) & 31) * CS, i = x + z * RS;
				up_to[i] = c.glow[ci]; down_to[i] = c.glow[ci + CS * CS];
				shone = shone || (up_to[i] >= y0 - PAD && down_to[i] < y0 + CS + PAD && (y0 < GLOW_AT || top[i] > y0 - PAD));
			}
	const bool dark = !shone && y0 + CS + PAD <= top_lo + 1;
	if (dark) std::fill(sky.begin(), sky.end(), uint8_t(0));
	else {
		for (int y = -PAD; y < CS + PAD; y++) {
			const int wy = y0 + y;
			uint8_t *p = &sky[(y + PAD) * RS * RS];
			if (shone) { // softer under an island, the same everywhere under the clouds
				for (int i = 0; i < RS * RS; i++) {
					int dep = liq[i] - wy + 1, v = dep > 0 ? std::max(3, 15 - dep / 2) : 15;
					if (wy >= GLOW_AT) p[i] = uint8_t(wy > top[i] ? v : (wy <= up_to[i] ? 11 : 0));
					else p[i] = uint8_t(wy >= down_to[i] ? 14 : 0);
				}
			}
			else if (wy <= top_lo) memset(p, 0, RS * RS);
			else if (wy > top_hi && wy > liq_hi) memset(p, 15, RS * RS);
			else
				for (int i = 0; i < RS * RS; i++) {
					int dep = liq[i] - wy + 1, v = dep > 0 ? std::max(3, 15 - dep / 2) : 15;
					p[i] = uint8_t(wy > top[i] ? v : 0);
				}
		}
		q.clear();
		if (shone)
			for (int y = 0, c = 0; y < RS; y++)
				for (int z = 0; z < RS; z++)
					for (int x = 0; x < RS; x++, c++) {
						const int v = sky[c];
						if (v <= 1 || v <= away[x] + away[y] + away[z]) continue;
						auto less = [&](int j) { return sky[j] + 1 < v && !opaque(j); };
						if ((x > 0 && less(c - 1)) || (x < RS - 1 && less(c + 1)) || (z > 0 && less(c - RS)) || (z < RS - 1 && less(c + RS)) || (y > 0 && less(c - RS * RS)) || (y < RS - 1 && less(c + RS * RS))) q.push_back(c);
					}
		else for (int z = 0; z < RS; z++)
			for (int x = 0; x < RS; x++) {
				const int i = x + z * RS, t = top[i], w = liq[i];
				int hi = t + 1; // open cells up to here can have a darker neighbour
				auto side = [&](int j) { hi = std::max(hi, std::max(int(top[j]), liq[j] == w ? 0 : std::max(int(liq[j]), w))); };
				if (x > 0) side(i - 1);
				if (x < RS - 1) side(i + 1);
				if (z > 0) side(i - RS);
				if (z < RS - 1) side(i + RS);
				for (int y = std::max(0, t + 1 - y0 + PAD), e = std::min(RS - 1, hi - y0 + PAD); y <= e; y++) {
					const int c = i + y * RS * RS, v = sky[c];
					if (v <= 1 || v <= away[x] + away[y] + away[z]) continue;
					auto less = [&](int j) { return sky[j] + 1 < v && !opaque(j); };
					if ((x > 0 && less(c - 1)) || (x < RS - 1 && less(c + 1)) || (z > 0 && less(c - RS)) || (z < RS - 1 && less(c + RS)) || (y > 0 && less(c - RS * RS))) q.push_back(c);
				}
			}
		flood(sky);
		if (!dims.empty()) dim_light(sky, false);
	}
	if (!lamps.empty()) {
		for (int i : lamps) blk[i] = REG.d[Rp[i]].light;
		q = lamps;
		std::stable_sort(q.begin(), q.end(), [&](int a, int b) { return blk[a] > blk[b]; });
		flood(blk);
		if (!dims.empty()) {
			thread_local std::vector<int> lit;
			lit = q;
			dim_light(blk, true);
			q = lit;
			q.insert(q.end(), dims.begin(), dims.end()); // to be put back to zero as well
		}
	}
	// faces
	uint64_t mask[CS * CS];
	uint32_t vis[CS][CS]; // [slice][b], one bit per a
	for (int f = 0; f < 6; f++) {
		const int ax = f / 2, u = ax == 0 ? 2 : 0, v = ax == 1 ? 2 : 1; // axis: 0 x, 1 y, 2 z
		const int stepv[3] = { 1, RS * RS, RS };
		const int nI = (f & 1) ? -stepv[ax] : stepv[ax], uI = stepv[u], vI = stepv[v];
		for (int cut = 0; cut < (any_glass ? 2 : 1); cut++) {
			const uint32_t *own = cut ? glass : cube;
			uint32_t seen = 0;
			for (int y = 0; y < CS; y++) {
				uint32_t line[CS];
				for (int z = 0; z < CS; z++) {
					const int r = (z + PAD) + (y + PAD) * RS;
					uint32_t m = own[z + y * CS];
					if (m) {
						uint64_t n = f == 0 ? shut[r] >> 1 : (f == 1 ? shut[r] << 1 : (f == 2 ? shut[r + RS] : (f == 3 ? shut[r - RS] : (f == 4 ? shut[r + 1] : shut[r - 1]))));
						m &= ~uint32_t(n >> PAD);
						if (cut)
							for (uint32_t k = m; k; k &= k - 1) {
								int i = ridx(low_bit(k), y, z);
								if (Rp[i + nI] == Rp[i]) m &= ~(k & (~k + 1));
							}
					}
					line[z] = m;
				}
				if (ax == 0) { transpose32(line); for (int s = 0; s < CS; s++) { vis[s][y] = line[s]; seen |= uint32_t(line[s] != 0) << s; } }
				else if (ax == 1) for (int z = 0; z < CS; z++) { vis[y][z] = line[z]; seen |= uint32_t(line[z] != 0) << y; }
				else for (int z = 0; z < CS; z++) { vis[z][y] = line[z]; seen |= uint32_t(line[z] != 0) << z; }
			}
			for (; seen; seen &= seen - 1) {
				const int s = low_bit(seen);
				uint32_t *rows = vis[s];
				for (int b = 0; b < CS; b++)
					for (uint32_t k = rows[b]; k; k &= k - 1) {
						const int a = low_bit(k);
						int p[3];
						p[ax] = s; p[u] = a; p[v] = b;
						const int i = ridx(p[0], p[1], p[2]), n = i + nI;
						const BlockDef &d = REG.d[Rp[i]];
						uint64_t key = 0;
						int all_sk = 0, all_bl = 0;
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
							if (rough) { all_sk += sk; all_bl += std::max(bl, int(d.light)); continue; }
							key |= uint64_t(ao) << (12 + c * 2) | uint64_t(sk) << (20 + c * 4) | uint64_t(std::max(bl, int(d.light))) << (36 + c * 4);
						}
						if (rough && cut && d.sky_block && all_sk) all_sk = f == 2 ? 60 : (f == 3 ? 24 : 48); // crowns are lit by the way they face, so whole sides become one face
						if (rough) key = 255ull << 12 | uint64_t(even_light(all_sk, watery(REG.d[Rp[n]])) * 0x1111) << 20 | uint64_t(even_light(all_bl, false) * 0x1111) << 36;
						const bool step = d.edge && ax != 1 && REG[Rp[n - RS * RS]].ground;
						mask[a + b * CS] = key | (f == 2 ? d.top : (f == 3 ? d.bottom : (step ? d.edge : d.side)));
					}
				for (int b = 0; b < CS; b++)
					while (rows[b]) {
						const int a = low_bit(rows[b]);
						const uint64_t m = mask[a + b * CS];
						const int ao = int(m >> 12) & 255, sk = int(m >> 20) & 65535, bl = int(m >> 36) & 65535;
						// A quad may grow in a direction along which its corner shading does not change.
						const bool gu = (ao & 3) == (ao >> 2 & 3) && (ao >> 4 & 3) == (ao >> 6) && (sk & 15) == (sk >> 4 & 15) && (sk >> 8 & 15) == (sk >> 12) && (bl & 15) == (bl >> 4 & 15) && (bl >> 8 & 15) == (bl >> 12);
						const bool gv = (ao & 3) == (ao >> 6) && (ao >> 2 & 3) == (ao >> 4 & 3) && (sk & 15) == (sk >> 12) && (sk >> 4 & 15) == (sk >> 8 & 15) && (bl & 15) == (bl >> 12) && (bl >> 4 & 15) == (bl >> 8 & 15);
						int w = 1, h = 1;
						if (gu) while (a + w < CS && (rows[b] >> (a + w) & 1) && mask[a + w + b * CS] == m) w++;
						const uint32_t span = (w == 32 ? ~0u : (1u << w) - 1) << a;
						rows[b] &= ~span;
						if (gv)
							for (; b + h < CS && (rows[b + h] & span) == span; h++) {
								bool same = true;
								for (int k = 0; k < w && same; k++) same = mask[a + k + (b + h) * CS] == m;
								if (!same) break;
								rows[b + h] &= ~span;
							}
						float P[4][3];
						uint8_t A[4][4];
						const int layer = int(m & 4095);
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
						Geo &to = out.g[cut ? G_CUTOUT : (sk | bl ? G_SOLID : G_DARK)];
						const bool flip = aov[0] + aov[2] < aov[1] + aov[3];
						// u x v points along the positive axis only for z
						if (((f & 1) != 0) != (ax == 2)) {
							to.quad(P, A, flip);
						} else {
							float P2[4][3];
							uint8_t A2[4][4];
							for (int c = 0; c < 4; c++) { memcpy(P2[c], P[3 - c], 12); memcpy(A2[c], A[3 - c], 4); }
							to.quad(P2, A2, !flip);
						}
					}
			}
		}
	}
	// plants and liquids
	auto wat = [&](uint16_t k) { return k && k != FLOOR && watery(REG.d[k]); };
	for (int y = 0; y < CS; y++) {
		uint32_t covered[CS] = { 0 }; // open water already part of a larger quad
		for (int z = 0; z < CS; z++)
			for (uint32_t bits = other[z + y * CS]; bits; bits &= bits - 1) {
				const int x = low_bit(bits), i = ridx(x, y, z);
				const uint16_t id = Rp[i];
				const BlockDef &d = REG.d[id];
				if (d.shape == SHAPE_CROSS && !rough) {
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
				if ((d.shape == SHAPE_BUSH || d.shape == SHAPE_CROP) && !rough) {
					const uint8_t s = uint8_t(sky[i] * 17), l = uint8_t(std::max(blk[i], d.light) * 17);
					// one upright or level sheet: four corners, its picture, its facing (6 is a picture that runs from edge to edge), how dark
					auto sheet = [&](const float (&P)[4][3], uint16_t la, int face, int ao) {
						uint8_t A[4][4];
						for (int c = 0; c < 4; c++) {
							A[c][0] = uint8_t(la & 255);
							A[c][1] = uint8_t((la >> 8) | (face == 6 ? 6 + (c == 1 || c == 2) : face) << 2 | ao << 5);
							A[c][2] = s; A[c][3] = l;
						}
						out.g[1].quad(P, A, false);
					};
					const float X = float(x), Y = float(y), Z = float(z);
					if (d.shape == SHAPE_CROP) // four rows, like a hash sign, so a field looks full from every side
						for (int k = 0; k < 2; k++) {
							const float o = k ? 0.75f : 0.25f;
							const float A1[4][3] = { { X, Y, Z + o }, { X + 1, Y, Z + o }, { X + 1, Y + 1, Z + o }, { X, Y + 1, Z + o } };
							const float B1[4][3] = { { X + o, Y, Z }, { X + o, Y, Z + 1 }, { X + o, Y + 1, Z + 1 }, { X + o, Y + 1, Z } };
							sheet(A1, d.side, 6, 3); sheet(B1, d.side, 6, 3);
						}
					else { // a rounded heap of leaves: a box a little smaller than the block, with twigs sticking out of it
						const uint32_t r = hash3(x, y0 + y, z, 7);
						const float a = 0.1f + 0.05f * h01(r), b = 0.9f - 0.05f * h01(mix32(r)), h = Y + 0.74f + 0.1f * h01(mix32(r + 9));
						const float T1[4][3] = { { X + a, h, Z + a }, { X + a, h, Z + b }, { X + b, h, Z + b }, { X + b, h, Z + a } };
						const float E1[4][3] = { { X + b, Y, Z + b }, { X + b, Y, Z + a }, { X + b, h, Z + a }, { X + b, h, Z + b } };
						const float W1[4][3] = { { X + a, Y, Z + a }, { X + a, Y, Z + b }, { X + a, h, Z + b }, { X + a, h, Z + a } };
						const float S1[4][3] = { { X + a, Y, Z + b }, { X + b, Y, Z + b }, { X + b, h, Z + b }, { X + a, h, Z + b } };
						const float N1[4][3] = { { X + b, Y, Z + a }, { X + a, Y, Z + a }, { X + a, h, Z + a }, { X + b, h, Z + a } };
						sheet(T1, d.top, 2, 3); sheet(E1, d.top, 0, 2); sheet(W1, d.top, 1, 2); sheet(S1, d.top, 4, 2); sheet(N1, d.top, 5, 2);
						for (int k = 0; k < 2; k++) {
							const float z1 = Z + (k ? 0.98f : 0.02f), z2 = Z + (k ? 0.02f : 0.98f);
							const float C1[4][3] = { { X + 0.02f, Y, z1 }, { X + 0.98f, Y, z2 }, { X + 0.98f, Y + 1, z2 }, { X + 0.02f, Y + 1, z1 } };
							sheet(C1, d.side, 6, 3);
						}
					}
				}
				if (d.shape == SHAPE_FLAT && !rough) { // petals, pads and fallen leaves, at a slightly different height on every block
					float Y = y + 0.03f + 0.04f * h01(hash3(x, y0 + y, z, 6));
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
				if (d.shape == SHAPE_MODEL) {
					const uint8_t s = sky[i], l = std::max(blk[i], d.light);
					auto def = [&](int o) -> const BlockDef & { return REG.d[Rp[o] == FLOOR ? 0 : Rp[o]]; };
					// A rug goes on under furniture that stands between two pieces of it.
					auto rug_under = [&](int o) -> const BlockDef * {
						const BlockDef &m = def(o);
						if (m.shape != SHAPE_MODEL || m.thin) return nullptr;
						for (int k : { 1, RS }) if (Rp[o + k] == Rp[o - k] && def(o + k).thin) return &def(o + k);
						return nullptr;
					};
					auto links_from = [&](const BlockDef &b) {
						return links_of(b, [&](int f) -> const BlockDef & {
							const BlockDef *r = b.thin ? rug_under(i + DI[f]) : nullptr;
							return r ? *r : def(i + DI[f]);
						});
					};
					const uint8_t links = links_from(d);
					if (d.cut) draw_boxes(d, links, x, y, z, s, l, out.g[d.clear ? G_CUTOUT : G_SOLID], [&](int f) { return opaque(i + DI[f]); });
					else if (rough) draw_rough(d, links, x, y, z, s, l, out.g[G_MODEL]);
					else {
						Corners c;
						for (int k = 0; k < 8; k++) {
							int a = 0, b = 0, n = 0;
							for (int j = 0; j < 8; j++) { // the eight cells around this corner
								const int o = i + (j & 1 ? (k & 1 ? 1 : -1) : 0) + (j & 2 ? (k & 2 ? RS * RS : -RS * RS) : 0) + (j & 4 ? (k & 4 ? RS : -RS) : 0);
								if (opaque(o)) continue;
								a += sky[o]; b += blk[o]; n++;
							}
							c.s[k] = float(a) / n; c.l[k] = std::max(float(b) / n, float(d.light) * 0.8f);
						}
						int turn = d.turn;
						if (d.look) { // best with a wall behind it, else just open in front. The same rule is in Pieces.facing.
							auto wall = [&](int t) { return opaque(i + DI[FACE_TURN[t & 3][4]]); };
							int best = 0;
							for (int t : { 3, 1, 2, 0 }) if (const int k = wall(d.turn + t) ? 0 : (wall(d.turn + t + 2) ? 2 : 1); k && k >= best) { best = k; turn = (d.turn + t) & 3; }
						}
						draw_model(d, links, x, y, z, c, out.g[G_MODEL], turn);
						if (const BlockDef *r = rug_under(i)) draw_model(*r, links_from(*r), x, y, z, c, out.g[G_MODEL], r->turn);
					}
					continue;
				}
				if (!watery(d)) continue;
				const uint16_t face = REG.d[REG.water[0]].top;
				const bool under = wat(Rp[i + RS * RS]);
				const float top_y = under ? 1.0f : 0.875f - d.level * 0.11f;
				for (int f = 0; f < 6; f++) {
					const int j = i + DI[f];
					if (Rp[j] == FLOOR) continue;
					const BlockDef &n = REG.d[Rp[j]];
					float lo = 0;
					if (watery(n)) {
						if (f == 2 || f == 3) continue;
						lo = wat(Rp[j + RS * RS]) ? 1.0f : 0.875f - n.level * 0.11f;
						if (lo >= top_y) continue;
					} else if (n.opaque && f != 2) continue;
					else if (f == 2 && n.opaque && under) continue;
					// still open water joins into large quads
					int w = 1, h = 1;
					if (f == 2 && !d.level) {
						if (covered[z] >> x & 1) continue;
						auto same = [&](int a, int b) {
							int o = i + a + b * RS, p = o + RS * RS;
							return Rp[o] == id && Rp[p] == Rp[j] && sky[p] == sky[j] && blk[p] == blk[j];
						};
						while (x + w < CS && !(covered[z] >> (x + w) & 1) && same(w, 0)) w++;
						const uint32_t span = (w == 32 ? ~0u : (1u << w) - 1) << x;
						for (; z + h < CS; h++) {
							bool ok = !(covered[z + h] & span);
							for (int a = 0; a < w && ok; a++) ok = same(a, h);
							if (!ok) break;
						}
						for (int b = 0; b < h; b++) covered[z + b] |= span;
					}
					float P[4][3];
					const float X0 = float(x), X1 = float(x + w), Y0 = y + lo, Y1 = y + top_y, Z0 = float(z), Z1 = float(z + h);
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
	if (!lamps.empty()) for (int i : q) blk[i] = 0;
}
} // namespace globe
