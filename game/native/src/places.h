// Stamps ruins, towns and landmarks into the land. The buildings are drawn in Python (design/places) and
// arrive here as runs of blocks, so there is no maths at run time that could differ between computers.
#pragma once
#include "mesher.h"
#include <array>
#include <functional>
#include <mutex>

namespace globe {

enum Sit { SIT_GROUND, SIT_FLOOR, SIT_SEA, SIT_FIXED, SIT_WITH, SIT_BELOW }; // below: on the land under the clouds
struct PieceDef {
	int dx = 0, dz = 0, w = 0, h = 0, d = 0; // smallest corner relative to the centre of the place
	int sit = SIT_GROUND, with = 0, y = 0, ax = 0, az = 0;
	uint16_t base = 0;
	int y0 = 0; // world height of the lowest layer, worked out at start
};
struct PieceData {
	std::vector<uint32_t> at; // where each column's runs begin
	std::vector<uint8_t> len, pal;
};
struct PlaceData { std::vector<PieceData> pieces; size_t bytes = 0; };
struct PlaceDef {
	std::string id;
	int index = 0, x = 0, z = 0, turn = 0, fill = 0; // fill: palette entry used where nobody can see it
	bool off = false, below = false; // below: it stands under the clouds of a sky world
	std::vector<uint16_t> pal; // 0 keep, 1 air, then blocks
	std::vector<Pad> pads;
	std::vector<PieceDef> pieces;
	std::vector<std::array<int, 4>> chests; // x, y, z inside a piece, and which piece
	int x0 = 0, z0 = 0, x1 = 0, z1 = 0; // everything it touches, relative to the centre
	std::function<bool(std::vector<uint8_t> &)> load;
};

struct PlaceBuilder : Builder {
	static constexpr int C = 512, FOOT = 48;
	static constexpr size_t KEEP_BYTES = 96u << 20;
	std::vector<PlaceDef> places;
	std::vector<std::vector<int>> cells;
	int W = 0, D = 0;
	struct Held { std::shared_ptr<const PlaceData> data; uint64_t used = 0; };
	mutable std::mutex m;
	mutable std::vector<Held> held;
	mutable uint64_t clock = 0;
	mutable size_t held_bytes = 0;

	static void turned(int turn, int x, int z, int &ox, int &oz) {
		switch (turn & 3) {
			case 1: ox = -z; oz = x; break;
			case 2: ox = -x; oz = -z; break;
			case 3: ox = z; oz = -x; break;
			default: ox = x; oz = z;
		}
	}
	// Signed distance west to east from a to b, the short way around the planet.
	int across(int a, int b) const {
		int d = imod(b - a, W);
		return d > W / 2 ? d - W : d;
	}
	void init(Generator &g) override {
		W = g.W; D = g.D;
		held.assign(places.size(), Held());
		cells.assign(size_t(W / C) * (D / C + 1), {});
		for (auto &p : places) {
			if (p.off) continue;
			for (Pad q : p.pads) {
				int ox, oz;
				turned(p.turn, q.x, q.z, ox, oz);
				q.x = p.x + ox; q.z = p.z + oz;
				g.add_pad(q);
			}
		}
	}
	void ready(const Generator &g) override {
		for (size_t i = 0; i < places.size(); i++) {
			PlaceDef &p = places[i];
			p.x0 = p.z0 = 1 << 20; p.x1 = p.z1 = -(1 << 20);
			for (auto &q : p.pieces) {
				for (int k = 0; k < 4; k++) {
					int ox, oz;
					turned(p.turn, q.dx + (k & 1 ? q.w - 1 : 0), q.dz + (k & 2 ? q.d - 1 : 0), ox, oz);
					p.x0 = std::min(p.x0, ox); p.x1 = std::max(p.x1, ox);
					p.z0 = std::min(p.z0, oz); p.z1 = std::max(p.z1, oz);
				}
				int ax, az;
				turned(p.turn, q.dx + q.ax, q.dz + q.az, ax, az);
				int wz = std::min(D - 1, std::max(0, p.z + az)), h = int(std::floor(g.height_f(imod(p.x + ax, W), wz)));
				switch (q.sit) {
					case SIT_GROUND: q.y0 = q.y + (g.has_liquid ? std::max(h, SEA) : h); break;
					case SIT_FLOOR: q.y0 = q.y + h; break;
					case SIT_SEA: q.y0 = q.y + SEA + 1; break;
					case SIT_FIXED: q.y0 = q.y; break;
					case SIT_BELOW: q.y0 = q.y + int(std::floor(sky_ground(g, imod(p.x + ax, W), wz))); p.below = true; break;
					default: q.y0 = q.y + p.pieces[size_t(q.with)].y0;
				}
			}
			if (p.off) continue;
			for (int cz = std::max(0, p.z + p.z0) / C; cz <= std::min(D - 1, p.z + p.z1) / C; cz++)
				for (int cx = int(std::floor((p.x + p.x0) / double(C))); cx <= int(std::floor((p.x + p.x1) / double(C))); cx++) cells[size_t(cz) * (W / C) + imod(cx, W / C)].push_back(int(i));
		}
	}
	std::shared_ptr<const PlaceData> data(int i) const {
		{
			std::lock_guard<std::mutex> l(m);
			if (held[i].data) { held[i].used = ++clock; return held[i].data; }
		}
		auto d = std::make_shared<PlaceData>();
		const PlaceDef &p = places[i];
		std::vector<uint8_t> raw;
		d->pieces.resize(p.pieces.size());
		bool good = p.load && p.load(raw) && raw.size() > 4 && !memcmp(raw.data(), "GPL1", 4);
		size_t at = 4;
		for (size_t k = 0; k < p.pieces.size(); k++) {
			PieceData &q = d->pieces[k];
			size_t n = size_t(p.pieces[k].w) * p.pieces[k].d;
			q.at.assign(n + 1, 0);
			if (!good || at + n * 2 > raw.size()) { good = false; continue; }
			for (size_t c = 0; c < n; c++) q.at[c + 1] = q.at[c] + raw[at + c * 2] + raw[at + c * 2 + 1] * 256u;
			at += n * 2;
			size_t r = q.at[n];
			if (at + r * 2 > raw.size()) { good = false; std::fill(q.at.begin(), q.at.end(), 0); continue; }
			q.len.assign(raw.begin() + at, raw.begin() + at + r);
			q.pal.assign(raw.begin() + at + r, raw.begin() + at + r * 2);
			at += r * 2;
			d->bytes += n * 4 + r * 2;
		}
		std::lock_guard<std::mutex> l(m);
		if (held[i].data) return held[i].data;
		held[i].data = d;
		held[i].used = ++clock;
		held_bytes += d->bytes;
		while (held_bytes > KEEP_BYTES) { // forget the places nobody has been near for longest
			int old = -1;
			for (size_t k = 0; k < held.size(); k++) if (held[k].data && int(k) != i && (old < 0 || held[k].used < held[old].used)) old = int(k);
			if (old < 0) break;
			held_bytes -= held[old].data->bytes;
			held[old].data = nullptr;
		}
		return d;
	}
	// Calls f(place index) for places whose box touches the given one. x may lie outside 0..W.
	template <class F> void touching(int x0, int z0, int x1, int z1, F f) const {
		if (cells.empty()) return;
		thread_local std::vector<int> seen;
		seen.clear();
		for (int cz = std::max(0, z0) / C; cz <= std::min(D - 1, std::max(0, z1)) / C; cz++)
			for (int cx = int(std::floor(x0 / double(C))); cx <= int(std::floor(x1 / double(C))); cx++)
				for (int i : cells[size_t(cz) * (W / C) + imod(cx, W / C)]) {
					const PlaceDef &p = places[i];
					int px = across(p.x, x0), pz = z0 - p.z;
					if (px > p.x1 || px + x1 - x0 < p.x0 || pz > p.z1 || pz + z1 - z0 < p.z0) continue;
					if (std::find(seen.begin(), seen.end(), i) == seen.end()) seen.push_back(i);
				}
		std::sort(seen.begin(), seen.end());
		std::vector<int> todo = seen; // f may come back here
		for (int i : todo) f(i);
	}
	// Column inside a piece for a point relative to the centre of the place, or -1.
	static int column(const PlaceDef &p, const PieceDef &q, int rx, int rz) {
		int x, z;
		turned(4 - p.turn, rx, rz, x, z);
		x -= q.dx; z -= q.dz;
		return x < 0 || z < 0 || x >= q.w || z >= q.d ? -1 : x + z * q.w;
	}
	void build(const Generator &g, std::vector<uint16_t> &b, int bx, int bz) const override {
		touching(bx, bz, bx + CS - 1, bz + CS - 1, [&](int i) {
			const PlaceDef &p = places[i];
			auto d = data(i);
			int ox = across(p.x, bx), oz = bz - p.z;
			for (size_t k = 0; k < p.pieces.size(); k++) {
				const PieceDef &q = p.pieces[k];
				const PieceData &pd = d->pieces[k];
				for (int z = 0; z < CS; z++)
					for (int x = 0; x < CS; x++) {
						int c = column(p, q, ox + x, oz + z);
						if (c < 0) continue;
						int y = q.y0;
						for (uint32_t r = pd.at[c]; r < pd.at[c + 1]; r++) {
							int n = pd.len[r], v = pd.pal[r];
							if (v) {
								uint16_t id = v < int(p.pal.size()) ? p.pal[v] : 0;
								for (int e = std::min(y + n, WH - 1), t = std::max(y, 2); t < e; t++) b[sidx(x, t, z)] = id;
							}
							if (r == pd.at[c] && q.base && v > 1)
								for (int t = y - 1; t > std::max(1, y - FOOT); t--) {
									uint16_t &o = b[sidx(x, t, z)];
									if (REG[o].opaque) break;
									o = q.base;
								}
							y += n;
						}
					}
			}
		});
	}
	void lights(const Generator &g, const std::function<void(int, int, int)> &f) const override {
		for (size_t i = 0; i < places.size(); i++) {
			const PlaceDef &p = places[i];
			if (p.off || !std::any_of(p.pal.begin(), p.pal.end(), [](uint16_t id) { return REG[id].light > 5; })) continue;
			auto d = data(int(i));
			for (size_t k = 0; k < p.pieces.size(); k++) {
				const PieceDef &q = p.pieces[k];
				const PieceData &pd = d->pieces[k];
				if (pd.pal.empty()) continue;
				for (int c = 0; c < q.w * q.d; c++)
					for (uint32_t r = pd.at[c]; r < pd.at[c + 1]; r++) {
						int v = pd.pal[r], l = v > 1 && v < int(p.pal.size()) ? REG[p.pal[v]].light : 0, ox, oz;
						if (l < 6) continue;
						turned(p.turn, q.dx + c % q.w, q.dz + c / q.w, ox, oz);
						f(imod(p.x + ox, W), p.z + oz, l * pd.len[r]);
					}
			}
		}
	}
	// What a point looks like from far away at ground level. Everything that stands above is added by mesh_far.
	int far(const Generator &g, int x, int z, int step, float &h, uint8_t *rgb, uint8_t *side) const override {
		int hit = 0;
		if (step > 32) return 0;
		touching(x, z, x, z, [&](int i) {
			const PlaceDef &p = places[i];
			auto d = data(i);
			for (size_t k = 0; k < p.pieces.size(); k++) {
				const PieceDef &q = p.pieces[k];
				int c = column(p, q, across(p.x, x), z - p.z);
				if (c < 0) continue;
				const PieceData &pd = d->pieces[k];
				int y = q.y0, floor_y = -1, wet = -1;
				uint16_t id = 0;
				const int lim = g.has_liquid ? std::max(int(h), SEA) : int(h);
				for (uint32_t r = pd.at[c]; r < pd.at[c + 1] && y <= lim; r++) {
					int v = pd.pal[r], top = std::min(y + pd.len[r] - 1, lim);
					if (v > 1) {
						const BlockDef &bd = REG[p.pal[v]];
						if (bd.shape == SHAPE_LIQUID) wet = top;
						else if (bd.shape == SHAPE_CUBE) { floor_y = top; id = p.pal[v]; wet = -1; }
					} else if (v == 1) wet = floor_y < 0 ? wet : wet;
					y += pd.len[r];
				}
				if (wet >= 0) {
					const BlockDef &w = REG[g.water];
					h = float(wet);
					rgb[0] = uint8_t(w.r * 0.8f); rgb[1] = uint8_t(w.g * 0.9f); rgb[2] = uint8_t(w.b * 0.9f);
					hit = 2;
				} else if (floor_y >= 0) {
					const BlockDef &w = REG[id];
					h = float(floor_y);
					rgb[0] = w.r; rgb[1] = w.g; rgb[2] = w.b;
					hit = 1;
				}
			}
		});
		return hit;
	}
	// Buildings seen from far away: the same blocks, melted into cells of a quarter of the land's step (bigger on Low), with
	// arches and bridge decks still open underneath.
	void mesh_far(const Generator &g, int x0, int z0, int size, int step, Geo &out, float &ymax) const override {
		if (step > 64) return;
		const int cells = far_cells, s = std::max(int(far_least), step / cells), N = size / s, M = N + 2;
		touching(x0 - s, z0 - s, x0 + size + s - 1, z0 + size + s - 1, [&](int i) {
			const PlaceDef &p = places[i];
			auto d = data(i);
			int lo = WH, hi = 0;
			for (auto &q : p.pieces) { lo = std::min(lo, q.y0); hi = std::max(hi, q.y0 + q.h); }
			int ground = int(g.height_f(p.x, p.z));
			if ((g.has_liquid && ground < SEA) || g.kind == SKY) ground = lo + 8; // under water, and on cliffs, everything counts
			lo = std::max(0, std::max(lo, ground - 8)) / s; hi = std::min(WH, hi) / s + 1;
			const int H = hi - lo;
			if (H <= 0) return;
			// a building with glass in it gets lit windows at night, painted by lod.gdshader (code 17)
			bool glazed = H * s > 11;
			if (glazed) { glazed = false; for (uint16_t id : p.pal) glazed = glazed || REG[id].window; }
			// the part of the tile that this place touches
			const int px = across(p.x, x0), pz = z0 - p.z;
			auto cell = [&](int v) { return int(std::floor(v / double(s))); };
			const int cx0 = std::max(-1, cell(p.x0 - px)), cx1 = std::min(N, cell(p.x1 - px)), cz0 = std::max(-1, cell(p.z0 - pz)), cz1 = std::min(N, cell(p.z1 - pz));
			const int wx = cx1 - cx0 + 1, wz = cz1 - cz0 + 1;
			if (wx <= 0 || wz <= 0) return;
			std::vector<uint16_t> cnt(size_t(wx) * wz * H, 0);
			std::vector<uint32_t> who(cnt.size(), 0);
			std::vector<uint8_t> lit(cnt.size(), 0); // the brightest lamp in it
			std::vector<std::array<uint32_t, 4>> sum(cnt.size(), { 0, 0, 0, 0 }); // colour of what can be seen, and how much of it
			for (size_t k = 0; k < p.pieces.size(); k++) {
				const PieceDef &q = p.pieces[k];
				const PieceData &pd = d->pieces[k];
				for (int z = cz0 * s; z < (cz1 + 1) * s; z++)
					for (int x = cx0 * s; x < (cx1 + 1) * s; x++) {
						int c = column(p, q, px + x, pz + z);
						if (c < 0) continue;
						size_t at = size_t(cell(x) - cx0) + size_t(cell(z) - cz0) * wx;
						int y = q.y0;
						for (uint32_t r = pd.at[c]; r < pd.at[c + 1]; r++) {
							int a = std::max(y, lo * s), e = std::min(y + pd.len[r], hi * s), v = pd.pal[r];
							y += pd.len[r];
							if (v < 2) continue;
							uint16_t id = p.pal[v];
							const int lamp = REG[id].light;
							if (REG[id].shape != SHAPE_CUBE && lamp < 6) continue;
							while (a < e) {
								int n = std::min(e, (a / s + 1) * s) - a;
								size_t j = at + size_t(a / s - lo) * wx * wz;
								if (lamp > lit[j]) lit[j] = uint8_t(lamp);
								if (REG[id].shape != SHAPE_CUBE) break;
								cnt[j] = uint16_t(cnt[j] + n);
								const BlockDef &bd = REG[id];
								const uint32_t much = v == p.fill ? 1 : uint32_t(n) * 64;
								sum[j][0] += bd.r * much; sum[j][1] += bd.g * much; sum[j][2] += bd.b * much; sum[j][3] += much;
								a += n;
							}
						}
					}
			}
			const int need = std::max(1, s * s * s * 28 / 100);
			// One flat colour per cell, 15 bits so that neighbours that look the same still join up.
			for (size_t j = 0; j < cnt.size(); j++)
				if (cnt[j] >= need) {
					uint32_t t = std::max(1u, sum[j][3]);
					who[j] = uint32_t(0x8000 | lit[j] << 16 | std::min(31u, (sum[j][0] / t + 4) / 8) << 10 | std::min(31u, (sum[j][1] / t + 4) / 8) << 5 | std::min(31u, (sum[j][2] / t + 4) / 8));
				}
			auto full = [&](int x, int y, int z) -> uint32_t {
				if (x < 0 || z < 0 || y < 0 || x >= wx || z >= wz || y >= H) return 0;
				size_t j = size_t(x) + size_t(z) * wx + size_t(y) * wx * wz;
				return who[j];
			};
			std::vector<uint32_t> mask;
			const int dim[3] = { wx, H, wz };
			for (int f = 0; f < 6; f++) {
				if (f == 3 && s > 4) continue;
				const int ax = f / 2, u = ax == 0 ? 2 : 0, v = ax == 1 ? 2 : 1, dir = f & 1 ? -1 : 1;
				mask.assign(size_t(dim[u]) * dim[v], 0);
				for (int k = 0; k < dim[ax]; k++) {
					bool any = false;
					for (int b = 0; b < dim[v]; b++)
						for (int a = 0; a < dim[u]; a++) {
							int c[3];
							c[ax] = k; c[u] = a; c[v] = b;
							uint32_t &t = mask[size_t(a) + size_t(b) * dim[u]];
							t = 0;
							if (c[0] + cx0 < 0 || c[0] + cx0 >= N || c[2] + cz0 < 0 || c[2] + cz0 >= N) continue; // the neighbour tile draws it
							uint32_t id = full(c[0], c[1], c[2]);
							if (!id) continue;
							c[ax] += dir;
							if (full(c[0], c[1], c[2])) continue;
							t = id;
							any = true;
						}
					if (!any) continue;
					for (int b = 0; b < dim[v]; b++)
						for (int a = 0; a < dim[u];) {
							uint32_t id = mask[size_t(a) + size_t(b) * dim[u]];
							if (!id) { a++; continue; }
							int w = 1, h = 1;
							while (a + w < dim[u] && mask[size_t(a + w) + size_t(b) * dim[u]] == id) w++;
							for (; b + h < dim[v]; h++) {
								bool ok = true;
								for (int t = 0; t < w && ok; t++) ok = mask[size_t(a + t) + size_t(b + h) * dim[u]] == id;
								if (!ok) break;
							}
							for (int y = 0; y < h; y++) for (int t = 0; t < w; t++) mask[size_t(a + t) + size_t(b + y) * dim[u]] = 0;
							float P[4][3];
							uint8_t A[4][4];
							const int off[3] = { cx0, lo, cz0 };
							const uint8_t red = uint8_t((id >> 10 & 31) * 8), green = uint8_t((id >> 5 & 31) * 8), blue = uint8_t((id & 31) * 8);
							for (int c = 0; c < 4; c++) {
								P[c][ax] = float((k + off[ax] + (f & 1 ? 0 : 1)) * s);
								P[c][u] = float((a + off[u] + (c == 1 || c == 2 ? w : 0)) * s);
								P[c][v] = float((b + off[v] + (c >= 2 ? h : 0)) * s);
								P[c][1] += 0.45f;
								ymax = std::max(ymax, P[c][1]);
								A[c][0] = red; A[c][1] = green; A[c][2] = blue; A[c][3] = uint8_t(f * 30 + (glazed && ax != 1 && !(id >> 16 & 15) ? 17 : (id >> 16 & 15)));
							}
							if ((dir < 0) != (ax == 2)) out.quad(P, A, false);
							else {
								float Q[4][3];
								for (int c = 0; c < 4; c++) memcpy(Q[c], P[3 - c], 12);
								out.quad(Q, A, false);
							}
							a += w;
						}
				}
			}
		});
	}
};

} // namespace globe
