// Streaming and drawing: which land is loaded, meshed and shown around the camera. Clients only.
#include "world.h"
#include <array>
#include <chrono>
#include <cstdio>
#ifdef _WIN32
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <malloc.h>
#include <psapi.h>
#undef near
#undef far
#else
#include <malloc.h>
#include <sys/resource.h>
#include <sys/syscall.h>
#include <unistd.h>
#endif
#include <godot_cpp/variant/aabb.hpp>

using namespace godot;
namespace globe {

static const uint32_t GROUND_LAYER = 2; // keeps the small lamps of carried torches off the land, whose own shaders do that (held.gdshaderinc)

// ---------------------------------------------------------------- packing (worker threads)
void Pool::step_back() {
#ifdef _WIN32
	SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_BELOW_NORMAL);
#else
	setpriority(PRIO_PROCESS, id_t(syscall(SYS_gettid)), 5);
#endif
}

// Positions become 16 bit numbers inside a fixed box. 51 divides 65535, so whole blocks land exactly on a step.
static const AABB NEAR_BOX(Vector3(-9, -9, -9), Vector3(51, 51, 51));
constexpr int ROOT = 128; // blocks per cell of the largest distant tiles
constexpr int COARSE = 256; // the same tiles with a quarter of the cells
static AABB lod_box(int step) { return AABB(Vector3(-9.0f * step, -386, -9.0f * step), Vector3(51.0f * step, 771, 51.0f * step)); }
static void pack_geo(const Geo &g, const AABB &box, PackedByteArray &v, PackedByteArray &a, PackedByteArray &ix, Vector3 &lo, Vector3 &hi) {
	const size_t n = g.pos.size() / 3;
	v.resize(n * 8);
	a.resize(g.attr.size());
	memcpy(a.ptrw(), g.attr.data(), g.attr.size());
	uint16_t *o = reinterpret_cast<uint16_t *>(v.ptrw());
	lo = Vector3(1e9f, 1e9f, 1e9f);
	hi = -lo;
	for (size_t i = 0; i < n; i++) {
		for (int k = 0; k < 3; k++) {
			float p = g.pos[i * 3 + k];
			lo[k] = std::min(lo[k], p);
			hi[k] = std::max(hi[k], p);
			*o++ = uint16_t(clampf((p - box.position[k]) / box.size[k] * 65535.0f + 0.5f, 0.0f, 65535.0f));
		}
		*o++ = 0;
	}
	if (n <= 65536) { // the renderer picks the index size by the number of corners
		ix.resize(g.idx.size() * 2);
		uint16_t *w = reinterpret_cast<uint16_t *>(ix.ptrw());
		for (int32_t k : g.idx) *w++ = uint16_t(k);
	} else {
		ix.resize(g.idx.size() * 4);
		memcpy(ix.ptrw(), g.idx.data(), g.idx.size() * 4);
	}
}
void GlobeWorld::pack_near(const Geo &g, SurfaceData &s) {
	s.verts = int(g.pos.size() / 3);
	s.indices = int(g.idx.size());
	if (s.indices) pack_geo(g, NEAR_BOX, s.v, s.a, s.i, s.lo, s.hi);
}
void GlobeWorld::pack_lod(const Geo &g, int step, SurfaceData &s) {
	s.verts = int(g.pos.size() / 3);
	s.indices = int(g.idx.size());
	if (s.indices) pack_geo(g, lod_box(step), s.v, s.a, s.i, s.lo, s.hi);
}
void GlobeWorld::upload(RID mesh, const SurfaceData &s, const AABB &box, const RID &mat) {
	typedef RenderingServer RS;
	Dictionary d;
	const bool coloured = s.verts && s.a.size() == int64_t(s.verts) * 8; // models carry a colour as well
	d["primitive"] = RS::PRIMITIVE_TRIANGLES;
	d["format"] = int64_t(RS::ARRAY_FORMAT_VERTEX) | int64_t(RS::ARRAY_FORMAT_CUSTOM0) | int64_t(RS::ARRAY_FORMAT_INDEX) | int64_t(RS::ARRAY_CUSTOM_RGBA8_UNORM) << RS::ARRAY_FORMAT_CUSTOM0_SHIFT | int64_t(RS::ARRAY_FLAG_COMPRESS_ATTRIBUTES) | int64_t(RS::ARRAY_FLAG_FORMAT_CURRENT_VERSION) | (coloured ? int64_t(RS::ARRAY_FORMAT_COLOR) : 0);
	d["vertex_data"] = s.v; d["vertex_count"] = s.verts; d["attribute_data"] = s.a;
	d["index_data"] = s.i; d["index_count"] = s.indices;
	d["aabb"] = box;
	d["material"] = mat;
	RS::get_singleton()->mesh_add_surface(mesh, d);
}
std::shared_ptr<GlobeWorld::Look> GlobeWorld::look_at(const Column &c) {
	auto l = std::make_shared<Look>();
	for (int s = 0; s < SECS; s++) l->link[s] = section_links(*c.sec[s]);
	l->lit = c.lit();
	return l;
}
void GlobeWorld::relook(uint64_t key, int sy, bool links) {
	auto it = looks.find(key);
	auto c = cols.find(key);
	if (it == looks.end() || c == cols.end()) return;
	Look &l = *it->second;
	if (links) l.link[sy] = section_links(*c->second->sec[sy]);
	l.lit = c->second->lit();
}

// ---------------------------------------------------------------- near terrain
void GlobeWorld::set_render(const RID &sc, const TypedArray<RID> &m) {
	scenario = sc;
	for (int i = 0; i < 5 && i < m.size(); i++) mats[i] = m[i];
}
void GlobeWorld::set_origin(int64_t x, int64_t z) {
	if (x == ox && z == oz) return;
	ox = x; oz = z;
	force_place = lod_stale = true;
}
void GlobeWorld::set_camera(const Array &f, float detail, int deep_columns, int fine_columns) {
	planes.clear();
	for (int i = 0; i < f.size(); i++) planes.push_back(f[i]);
	if (detail != lod_detail) lod_stale = true;
	if (int cells = detail < 0.9f ? 2 : 4, least = detail < 0.6f ? 4 : 2; cells != far_cells || least != far_least) { far_cells = cells; far_least = least; clear_lods(); }
	if (deep_columns != deep || fine_columns != fine) stale = true;
	lod_detail = detail;
	deep = deep_columns;
	fine = fine_columns;
}
void GlobeWorld::set_bend(const Vector4 &b, const Vector3 &at, const Transform3D &out) { bend_v = b; bend_at = at; bend_out = out; }

void GlobeWorld::show(PartR &c, bool on) {
	if (!c.inst.is_valid() || c.shown == on) return;
	RenderingServer::get_singleton()->instance_set_visible(c.inst, on);
	c.shown = on;
}
Transform3D GlobeWorld::spot(const ColR &c, int sy) const {
	return Transform3D(Basis(), Vector3(float(near_x(int64_t(c.cx) * CS, int64_t(last_cx) * CS) - ox), float(sy * CS), float(int64_t(c.cz) * CS - oz)));
}
// Puts new geometry in place of the old.
void GlobeWorld::place(PartR &c, const ColR &rc, int sy, const SurfaceData *s, int n, bool on) {
	RenderingServer *rs = RenderingServer::get_singleton();
	bool any = false;
	AABB box;
	c.tris = 0;
	for (int i = 0; i < n; i++)
		if (s[i].indices) {
			AABB b(s[i].lo, s[i].hi - s[i].lo);
			box = any ? box.merge(b) : b;
			any = true;
			c.tris += s[i].indices / 3;
		}
	if (c.mesh.is_valid()) rs->mesh_clear(c.mesh);
	if (!any) {
		if (c.inst.is_valid()) rs->free_rid(c.inst);
		if (c.mesh.is_valid()) rs->free_rid(c.mesh);
		c = PartR();
		return;
	}
	if (!c.mesh.is_valid()) c.mesh = rs->mesh_create();
	for (int i = 0; i < n; i++) if (s[i].indices) upload(c.mesh, s[i], NEAR_BOX, mats[i == G_MODEL ? 4 : i]);
	if (!c.inst.is_valid()) {
		c.inst = rs->instance_create2(c.mesh, scenario);
		rs->instance_set_layer_mask(c.inst, GROUND_LAYER);
		c.shown = true;
		rs->instance_set_transform(c.inst, spot(rc, sy));
		if (n == 1) rs->instance_geometry_set_cast_shadows_setting(c.inst, RenderingServer::SHADOW_CASTING_SETTING_OFF); // the sun never gets there
	}
	rs->instance_set_custom_aabb(c.inst, box.grow(0.1f));
	show(c, on);
}
void GlobeWorld::free_col(ColR &c) {
	RenderingServer *rs = RenderingServer::get_singleton();
	for (ChunkR &s : c.sec)
		for (PartR *p : { &s.lit, &s.dark }) {
			if (p->inst.is_valid()) rs->free_rid(p->inst);
			if (p->mesh.is_valid()) rs->free_rid(p->mesh);
		}
}
bool GlobeWorld::submit_mesh(ColR &c, uint64_t key, int sy, bool rough, bool front) {
	std::array<ColPtr, 9> n;
	for (int z = -1; z <= 1; z++)
		for (int x = -1; x <= 1; x++) {
			auto it = cols.find(ck(c.cx + x, c.cz + z));
			if (it == cols.end()) return false;
			n[(x + 1) + (z + 1) * 3] = it->second;
		}
	ChunkR &k = c.sec[sy];
	k.dirty = false;
	k.rough = rough;
	const bool full = k.full = k.full || (c.see_dark >> sy & 1);
	uint32_t ver = k.want = ++versions;
	auto s = sh;
	inflight++;
	Pool::get().push([s, n, sy, key, ver, full, rough] {
		MeshOut o;
		mesh_section(n.data(), sy, o, rough);
		MeshResult r;
		r.key = key; r.sy = sy; r.ver = ver;
		for (int i = 0; i < (full ? 5 : 4); i++) pack_near(o.g[i], r.s[i]);
		std::lock_guard<std::mutex> l(s->m);
		s->meshes.push_back(std::move(r));
	}, front);
	return true;
}

// Which sections could be seen from here: starts at the camera and only passes through sections by open space,
// always moving away. Fills ColR::see and see_dark. Columns are visited in order of steps from the centre, so every section
// is settled after the ones that lead to it.
void GlobeWorld::find_visible(int pcx, int pcz, int csy, int radius) {
	struct Node { uint8_t in, out, depth; };
	const int D = radius * 2 + 3;
	thread_local std::vector<std::array<Node, SECS>> grid;
	grid.assign(size_t(D) * D, {});
	const int start = std::min(csy, SECS - 1);
	bool outside = csy >= SECS;
	for (auto &o : steps) {
		const int dx = o[1], dz = o[2];
		const uint64_t k = ck(pcx + dx, pcz + dz);
		auto lk = looks.find(k);
		if (lk == looks.end()) continue;
		const Look &l = *lk->second;
		auto *at = &grid[size_t(dx + radius + 1) + size_t(dz + radius + 1) * D];
		const auto *xn = dx ? at + (dx > 0 ? -1 : 1) : nullptr;
		const auto *zn = dz ? at + (dz > 0 ? -D : D) : nullptr;
		uint8_t see = 0, dark = 0;
		const bool nearby = dx * dx + dz * dz <= deep * deep;
		auto visit = [&](int sy, int from) { // from: the section of this column nearer to the camera, or -1
			Node &n = (*at)[sy];
			int depth = 99;
			auto enter = [&](const Node &p, int exit, int face) {
				if (!(p.out >> exit & 1)) return;
				n.in |= 1 << face;
				depth = std::min(depth, int(p.depth));
			};
			if (xn) enter((*xn)[sy], dx > 0 ? 0 : 1, dx > 0 ? 1 : 0);
			if (zn) enter((*zn)[sy], dz > 0 ? 4 : 5, dz > 0 ? 5 : 4);
			if (from >= 0) enter((*at)[from], sy > from ? 2 : 3, sy > from ? 3 : 2);
			const bool lit = l.lit >> sy & 1;
			if (csy >= SECS && sy == SECS - 1) { n.in |= 4; depth = 0; }
			if (!dx && !dz && sy == csy) {
				n.in = 63;
				n.out = 63;
				depth = 0;
				outside = lit;
			}
			if (!n.in) return;
			for (int f = 0; f < 6; f++) if (n.in >> f & 1) n.out |= l.link[sy].to[f];
			n.depth = uint8_t(lit ? 0 : std::min(98, depth) + 1);
			// From outside, light reaches one section into a cave. What lies deeper is black, and only drawn nearby.
			if (n.depth <= 1 || !outside || nearby) see |= 1 << sy;
			if (!outside || nearby) dark |= 1 << sy;
		};
		visit(start, -1);
		for (int sy = start + 1; sy < SECS; sy++) visit(sy, sy - 1);
		for (int sy = start - 1; sy >= 0; sy--) visit(sy, sy + 1);
		auto rc = rcols.find(k);
		if (rc != rcols.end()) { rc->second.see = see & half; rc->second.see_dark = dark & half; }
	}
}

// Asks for missing land, decides what is visible, and asks for its meshes. Nearest first.
void GlobeWorld::scan(int pcx, int pcz, int csy, int radius, int64_t pax) {
	const int cap = Pool::get().threads() * 4;
	busy = false;
	for (auto &o : ring) {
		if (gen_inflight >= cap) { busy = true; break; }
		int cx = pcx + o[1], cz = pcz + o[2];
		if (!cols.count(ck(cx, cz))) { request(cx, cz); busy = true; }
	}
	const int R2 = radius * radius;
	for (auto &o : ring) {
		if (o[0] > R2) break;
		int cx = pcx + o[1], cz = pcz + o[2];
		uint64_t k = ck(cx, cz);
		if (!cols.count(k) || rcols.count(k)) continue;
		bool ok = true;
		for (int i = 0; i < 9 && ok; i++) ok = cols.count(ck(cx + i % 3 - 1, cz + i / 3 - 1));
		if (!ok) continue;
		ColR &c = rcols[k];
		c.cx = wrap_col(cx);
		c.cz = cz;
		c.born = versions;
	}
	find_visible(pcx, pcz, csy, radius);
	// columns kept for a while in case the player turns back are not drawn
	for (auto &e : rcols) {
		ColR &c = e.second;
		const int dx = int(near_x(int64_t(c.cx) * CS, pax) >> 5) - pcx, dz = c.cz - pcz;
		if (dx * dx + dz * dz <= R2) continue;
		c.see = c.see_dark = 0;
		for (ChunkR &s : c.sec) { show(s.lit, false); show(s.dark, false); }
	}
	// Dense woods and cities would be too much to draw as far as open land: there the simpler far land starts nearer.
	int want = 1 << 30;
	if (most > 0) {
		int64_t sum = 0;
		for (auto &o : ring) {
			if (o[0] > R2) break;
			auto it = rcols.find(ck(pcx + o[1], pcz + o[2]));
			if (it == rcols.end()) continue;
			for (int sy = 0; sy < SECS; sy++) {
				if (it->second.see >> sy & 1) sum += it->second.sec[sy].lit.tris;
				if (it->second.see_dark >> sy & 1) sum += it->second.sec[sy].dark.tris;
			}
			if (sum > most && o[0] >= (fine + 2) * (fine + 2)) { want = o[0]; break; }
		}
	}
	// small changes don't move that border, so nothing flickers there
	if (want > R2 || cut > R2 || std::fabs(std::sqrt(float(want)) - std::sqrt(float(cut))) >= 1.0f) cut = want;
	int missing = -1;
	for (auto &o : ring) {
		if (o[0] > R2) break;
		uint64_t k = ck(pcx + o[1], pcz + o[2]);
		auto it = rcols.find(k);
		if (it == rcols.end()) { if (missing < 0) missing = o[0]; continue; }
		ColR &c = it->second;
		const Column &me = *cols[k];
		// right beside the player everything is ready, so digging into a cave never shows a hole
		const bool close = std::abs(o[1]) <= 1 && std::abs(o[2]) <= 1;
		// Near land has soft shading and plants, land further away is simpler. Two columns in between keep what they have.
		const bool near_by = o[0] <= fine * fine, far_off = o[0] > (fine + 2) * (fine + 2);
		bool all = true;
		for (int sy = 0; sy < SECS; sy++) {
			ChunkR &s = c.sec[sy];
			const bool see = c.see >> sy & 1, dark = c.see_dark >> sy & 1;
			show(s.lit, see && near_on && o[0] < cut);
			show(s.dark, dark && near_on && o[0] < cut);
			if (close) c.see_dark |= 1 << sy;
			if (!see && !(close && std::abs(sy - csy) <= 1)) continue;
			if (!s.want && me.sec[sy]->is_uniform() && REG[me.sec[sy]->uniform].shape == SHAPE_AIR) continue;
			const bool rough = s.want ? (s.rough ? !near_by : far_off) : !near_by;
			if (!s.want || s.dirty || (dark && !s.full) || rough != s.rough) {
				if (inflight < cap) submit_mesh(c, k, sy, rough, false);
				else busy = true;
			}
			if (see && !s.have) all = false;
		}
		c.done = c.done || all;
		if (!c.done && missing < 0) missing = o[0];
	}
	near_gap = std::min(cut, missing < 0 ? R2 + 1 : missing);
	near_r = missing < 0 ? float(radius * CS) : std::max(0.0f, std::sqrt(float(missing)) * CS - 34.0f);
}
void GlobeWorld::forget_near() {
	for (auto &e : rcols) free_col(e.second);
	rcols.clear();
	cols.clear();
	looks.clear();
	asked.clear();
	dirty_secs.clear();
	near_r = 0;
	near_gap = 0;
	stale = true;
}

// Columns never change, an edit puts a new one in place: so comparing pointers finds what has to be drawn again.
void GlobeWorld::draw_ground(int64_t pax, int64_t paz) {
	if (ground_px.is_empty()) return;
	const int cx0 = int((pax - GM / 2 + CS / 2) >> 5), cz0 = int((paz - GM / 2 + CS / 2) >> 5);
	int done = 0;
	for (int k = 0; k < 16 && done < 4; k++) {
		const int cx = cx0 + k % 4, cz = cz0 + k / 4, sx = cx & 3, sz = cz & 3;
		auto it = cols.find(ck(cx, cz));
		if (it == cols.end() || ground_of[sx + sz * 4] == it->second) continue;
		const Column &c = *(ground_of[sx + sz * 4] = it->second);
		uint8_t *px = ground_px.ptrw();
		for (int z = 0; z < CS; z++)
			for (int x = 0; x < CS; x++) {
				uint8_t *o = px + ((sx * CS + x) + (sz * CS + z) * GM) * 4;
				o[0] = o[1] = o[2] = 0; o[3] = 255;
				for (int y = c.sky_top[x + z * CS], lo = std::max(0, y - 48); y > lo; y--) { // down through leaves
					const BlockDef &d = REG[c.get(x, y, z)];
					if (!d.opaque) continue;
					if (d.ground) { o[0] = uint8_t(d.top & 255); o[1] = uint8_t(d.top >> 8 | 4); o[2] = uint8_t(y); }
					break;
				}
			}
		done++;
	}
	if (done) ground_tex->update(Image::create_from_data(GM, GM, false, Image::FORMAT_RGBA8, ground_px));
}
Ref<ImageTexture> GlobeWorld::ground_picture() {
	if (ground_tex.is_null()) {
		ground_px.resize(GM * GM * 4);
		ground_px.fill(0);
		ground_tex = ImageTexture::create_from_image(Image::create_from_data(GM, GM, false, Image::FORMAT_RGBA8, ground_px));
	}
	return ground_tex;
}

// Returns the radius around the player that is fully built, in blocks.
double GlobeWorld::update_view(Vector3 p, int radius, float lod_radius, bool near, int budget_us) {
	RenderingServer *rs = RenderingServer::get_singleton();
	frame++;
	auto t0 = std::chrono::steady_clock::now();
	auto us = [&] { return std::chrono::duration_cast<std::chrono::microseconds>(std::chrono::steady_clock::now() - t0).count(); };
	int64_t pax = ox + int64_t(std::floor(p.x)), paz = oz + int64_t(std::floor(p.z));
	const int pcx = int(pax >> 5), pcz = int(paz >> 5), csy = std::min(SECS, std::max(0, int(std::floor(p.y / CS))));
	// a closed sea of clouds hides everything on its other side
	const uint8_t side = gen->kind != SKY ? 255 : (p.y < float(GLOW_AT + 6) ? 0x07 : 0xfc);
	if (side != half) { half = side; stale = lod_stale = true; }
	if (ring_r != radius) {
		ring_r = radius;
		ring.clear();
		steps.clear();
		const int r1 = radius + 2; // meshes need the columns next to them
		for (int z = -r1; z <= r1; z++)
			for (int x = -r1; x <= r1; x++) {
				int d = x * x + z * z;
				if (d <= radius * radius) steps.push_back({ std::abs(x) + std::abs(z), x, z });
				if (d <= radius * radius || (std::max(0, std::abs(x) - 1) * std::max(0, std::abs(x) - 1) + std::max(0, std::abs(z) - 1) * std::max(0, std::abs(z) - 1)) <= radius * radius) ring.push_back({ d, x, z });
			}
		std::sort(ring.begin(), ring.end());
		std::sort(steps.begin(), steps.end());
		stale = true;
	}
	const bool moved = pcx != last_cx || pcz != last_cz || csy != last_sy;
	last_cx = pcx; last_cz = pcz; last_sy = csy;
	// finished meshes
	std::vector<MeshResult> ms;
	std::vector<LodResult> ls;
	{
		std::lock_guard<std::mutex> l(sh->m);
		ms.swap(sh->meshes);
		ls.swap(sh->lods);
	}
	size_t mi = 0;
	for (; mi < ms.size() && (mi < 2 || us() < budget_us); mi++) {
		MeshResult &r = ms[mi];
		inflight--;
		busy = true;
		auto it = rcols.find(r.key);
		if (it == rcols.end()) continue;
		ColR &rc = it->second;
		ChunkR &c = rc.sec[r.sy];
		if (r.ver <= c.have || r.ver <= rc.born) continue;
		c.have = r.ver;
		place(c.lit, rc, r.sy, r.s, G_DARK, near && (rc.see >> r.sy & 1));
		place(c.dark, rc, r.sy, r.s + G_DARK, 1, near && (rc.see_dark >> r.sy & 1));
	}
	if (mi < ms.size()) {
		std::lock_guard<std::mutex> l(sh->m);
		sh->meshes.insert(sh->meshes.begin(), std::make_move_iterator(ms.begin() + mi), std::make_move_iterator(ms.end()));
	}
	for (auto &r : ls) {
		lod_inflight--;
		lod_stale = true;
		auto it = lods.find(r.key);
		if (it == lods.end()) continue;
		LodR &n = it->second;
		n.ready = true;
		n.lo = r.s.lo.y;
		n.hi = r.s.hi.y;
		n.tris = r.s.indices / 3;
		if (!r.s.indices) continue;
		n.mesh = rs->mesh_create();
		upload(n.mesh, r.s, lod_box(std::min(n.step, ROOT)), mats[3]);
		n.inst = rs->instance_create2(n.mesh, scenario);
		rs->instance_set_layer_mask(n.inst, GROUND_LAYER);
		rs->instance_geometry_set_cast_shadows_setting(n.inst, RenderingServer::SHADOW_CASTING_SETTING_OFF);
		// the shader bends distant land into a globe, so the engine cannot tell where it is: draw_lods() sorts it out
		rs->instance_set_custom_aabb(n.inst, AABB(Vector3(-60000, -60000, -60000), Vector3(120000, 120000, 120000)));
		rs->instance_set_visible(n.inst, false);
		n.at = Vector3(1e9f, 0, 0);
	}
	// edits first
	if (!dirty_secs.empty()) {
		std::vector<uint64_t> todo;
		todo.swap(dirty_secs);
		for (size_t i = 0; i < todo.size(); i += 2) {
			auto it = rcols.find(todo[i]);
			if (it == rcols.end()) continue;
			ColR &c = it->second;
			int sy = int(todo[i + 1]);
			if (c.sec[sy].dirty && (c.see >> sy & 1) && !submit_mesh(c, todo[i], sy, c.sec[sy].rough, true)) busy = true; // hidden ones wait until they are seen
		}
	}
	// drop what is out of range
	if (near != near_on) {
		near_on = near;
		away_since = frame;
		stale = true;
		if (!near) for (auto &e : rcols) for (ChunkR &s : e.second.sec) { show(s.lit, false); show(s.dark, false); }
	}
	if (near) {
		draw_ground(pax, paz);
		if (moved || force_place || (frame & 63) == 0) {
			for (auto it = rcols.begin(); it != rcols.end();) {
				int dx = int(near_x(int64_t(it->second.cx) * CS, pax) >> 5) - pcx, dz = it->second.cz - pcz;
				if (dx * dx + dz * dz > (radius + 2) * (radius + 2)) { free_col(it->second); it = rcols.erase(it); }
				else ++it;
			}
			// land nobody is near is made again when needed; changes to it are kept in edits
			for (auto it = cols.begin(); it != cols.end();) {
				int dx = int(near_x(int64_t(it->first >> 32) * CS, pax) >> 5) - pcx, dz = int(int32_t(it->first & 0xFFFFFFFF)) - pcz;
				if (dx * dx + dz * dz > (radius + 5) * (radius + 5)) { looks.erase(it->first); it = cols.erase(it); }
				else ++it;
			}
			if (force_place)
				for (auto &e : rcols)
					for (int sy = 0; sy < SECS; sy++)
						for (PartR *q : { &e.second.sec[sy].lit, &e.second.sec[sy].dark })
							if (q->inst.is_valid()) rs->instance_set_transform(q->inst, spot(e.second, sy));
			force_place = false;
		}
		if (moved || stale || busy) {
			stale = false;
			float was = near_r;
			scan(pcx, pcz, csy, radius, pax);
			if (near_r != was) lod_stale = true;
		}
	} else {
		if (near_r != 0) lod_stale = true;
		near_r = 0;
		near_gap = 0;
		busy = false;
		if (frame - away_since > 300 && !cols.empty()) forget_near();
	}
	// distant terrain, which has only what stands above the clouds
	if (half == 0x07) { for (LodDraw &d : lod_list) if (d.n->shown) { rs->instance_set_visible(d.n->inst, false); d.n->shown = false; } drawn_lods = 0; }
	else if (gen->kind != STATION) { // the rocks of a belt too
		if (lod_stale || lod_inflight > 0 || lod_far != lod_radius || lod_at.distance_squared_to(p) > 36.0f) {
			lod_stale = false;
			lod_at = p;
			lod_far = lod_radius;
			for (LodDraw &d : lod_list) d.n->used = frame - 1;
			std::vector<LodDraw> before;
			before.swap(lod_list);
			const int root = ROOT, size = LN * root;
			int r = int(lod_radius / size) + 1;
			int rx = int(std::floor(double(pax) / size)), rz = int(std::floor(double(paz) / size));
			float alt = std::max(0.0f, p.y - 120.0f);
			const bool high = alt > size * 4.5f * lod_detail; // from here on, a quarter of the pieces looks the same
			for (int z = -r; z <= r; z++)
				for (int x = -r; x <= r; x++) {
					double cx = (rx + x + 0.5) * size - double(pax), cz = (rz + z + 0.5) * size - double(paz);
					if (rz + z < 0 || int64_t(rz + z) * size >= gen->D || (!gen->wrap && rx + x != 0)) continue;
					if (cx * cx + cz * cz > (lod_radius + size * 0.7) * (lod_radius + size * 0.7)) continue;
					if (lod_visit(high ? COARSE : root, rx + x, rz + z, pax, paz, alt)) continue;
					auto other = lods.find(lod_key(high ? root : COARSE, imod(rx + x, gen->W / size), rz + z)); // until it is made, what is there stays
					if (other != lods.end() && other->second.ready) lod_visit(high ? root : COARSE, rx + x, rz + z, pax, paz, high ? 1e5f : alt);
				}
			std::unordered_set<LodR *> now;
			for (LodDraw &d : lod_list) now.insert(d.n);
			for (LodDraw &d : before) if (!now.count(d.n) && d.n->shown) { rs->instance_set_visible(d.n->inst, false); d.n->shown = false; }
			for (auto it = lods.begin(); it != lods.end();) {
				LodR &n = it->second;
				if (n.ready && !n.shown && frame - n.used > 900 && !now.count(&n)) {
					if (n.inst.is_valid()) rs->free_rid(n.inst);
					if (n.mesh.is_valid()) rs->free_rid(n.mesh);
					it = lods.erase(it);
				} else ++it;
			}
		}
		draw_lods(p);
	}
	return near_r;
}

// ---------------------------------------------------------------- distant terrain
bool GlobeWorld::lod_visit(int step, int tx, int tz, int64_t pax, int64_t paz, float alt) {
	const int size = LN * std::min(step, ROOT);
	uint64_t key = lod_key(step, imod(tx, gen->W / size), tz);
	LodR &n = lods[key];
	n.used = frame;
	if (!n.asked) {
		if (lod_inflight >= Pool::get().threads() * 3) { lod_stale = true; return false; }
		n.asked = true;
		n.tx = imod(tx, gen->W / size); n.tz = tz; n.step = step;
		lod_inflight++;
		auto g = gen; auto s = sh;
		int ax = n.tx;
		Pool::get().push([g, s, key, ax, tz, step] {
			Geo o;
			LodResult r;
			r.key = key;
			mesh_lod(*g, ax, tz, std::min(step, ROOT), o, r.lo, r.hi, step == COARSE ? LN / 2 : LN);
			pack_lod(o, std::min(step, ROOT), r.s);
			std::lock_guard<std::mutex> l(s->m);
			s->lods.push_back(std::move(r));
		});
		return false;
	}
	if (!n.ready) return false;
	double dx = std::max(0.0, std::fabs(double(tx) * size + size / 2 - double(pax)) - size / 2);
	double dz = std::max(0.0, std::fabs(double(tz) * size + size / 2 - double(paz)) - size / 2);
	double d = std::sqrt(dx * dx + dz * dz + double(alt) * alt);
	bool split = step > 4 && step != COARSE && d < size * 1.6 * lod_detail;
	if (split) {
		bool ok = true;
		for (int k = 0; k < 4; k++) {
			auto c = lods.find(lod_key(step / 2, imod(tx * 2 + (k & 1), gen->W / (size / 2)), tz * 2 + (k >> 1)));
			if (c == lods.end() || !c->second.ready) ok = false;
		}
		for (int k = 0; k < 4; k++)
			if (ok) lod_visit(step / 2, tx * 2 + (k & 1), tz * 2 + (k >> 1), pax, paz, alt);
			else {
				// ask for the children, keep showing the parent until all four are there
				uint64_t ckey = lod_key(step / 2, imod(tx * 2 + (k & 1), gen->W / (size / 2)), tz * 2 + (k >> 1));
				auto c = lods.find(ckey);
				if (c == lods.end() || !c->second.asked) lod_visit(step / 2, tx * 2 + (k & 1), tz * 2 + (k >> 1), pax, paz, 1e6f);
				else c->second.used = frame;
			}
		if (ok) return true;
	}
	LodR &m = lods[key]; // the map may have grown above
	if (alt < 1e6f && m.inst.is_valid()) lod_list.push_back({ &m, Vector3(float(int64_t(tx) * size + size / 2 - ox), (m.lo + m.hi) * 0.5f, float(int64_t(tz) * size + size / 2 - oz)), float(size) });
	return true;
}
// The same sums as bend.gdshaderinc.
Vector3 GlobeWorld::bent(const Vector3 &v) const {
	const float R = bend_v.x, s0 = bend_v.y, c0 = bend_v.z, t = bend_v.w;
	Vector3 d(v.x - bend_at.x, v.y, v.z - bend_at.z);
	if (t > 0.0f) {
		float dl = d.x / R, dp = -d.z / R, r = R + v.y - float(SEA);
		float cd = std::cos(dp), sd = std::sin(dp), cp = c0 * cd - s0 * sd;
		float hl = std::sin(dl * 0.5f), hp = std::sin(dp * 0.5f), k = 2.0f * hl * hl;
		d = d.lerp(Vector3(cp * std::sin(dl) * r, v.y - r * (2.0f * hp * hp + cp * c0 * k), -r * (sd + cp * s0 * k)), t);
	}
	return bend_out.xform(d);
}
// Shows the tiles that are in front of the camera, not covered by near terrain and not behind the horizon.
void GlobeWorld::draw_lods(const Vector3 &p) {
	RenderingServer *rs = RenderingServer::get_singleton();
	const bool round = bend_v.w >= 1.0f;
	const float R = bend_v.x, cover = std::sqrt(float(near_gap)) * CS - CS * 1.42f - 5.0f; // sure to be real blocks
	const float reach = round ? std::acos(clampf(R / (R + std::max(0.0f, p.y - float(SEA))), -1.0f, 1.0f)) + std::acos(clampf(R / (R + 190.0f), -1.0f, 1.0f)) : 0.0f;
	drawn_lods = 0;

	for (LodDraw &d : lod_list) {
		bool on = true;
		const float half = d.size * 0.5f, dx = std::fabs(d.mid.x - p.x) + half, dz = std::fabs(d.mid.z - p.z) + half;
		if (cover > 0 && dx * dx + dz * dz < cover * cover) on = false;
		if (on && !planes.empty() && R > 0) {
			const Vector3 c = bent(d.mid);
			const float rad = d.size * 0.74f + (d.n->hi - d.n->lo) * 0.5f + 8.0f;
			for (const Plane &q : planes) if (q.distance_to(c) > rad) { on = false; break; }
			if (on && round) {
				Vector3 q = bend_out.affine_inverse().xform(c) - Vector3(0, float(SEA) - R, 0);
				if (std::acos(clampf(q.y / q.length(), -1.0f, 1.0f)) - rad / R > reach) on = false;
			}
		}
		if (on) {
			drawn_lods++;
			const Vector3 at(d.mid.x - half, 0, d.mid.z - half);
			if (d.n->at != at) { rs->instance_set_transform(d.n->inst, Transform3D(Basis(), at)); d.n->at = at; }
		}
		if (on != d.n->shown) { rs->instance_set_visible(d.n->inst, on); d.n->shown = on; }
	}
}
void GlobeWorld::clear_lods() {
	RenderingServer *rs = RenderingServer::get_singleton();
	for (auto &e : lods) {
		if (e.second.inst.is_valid()) rs->free_rid(e.second.inst);
		if (e.second.mesh.is_valid()) rs->free_rid(e.second.mesh);
	}
	lods.clear();
	lod_list.clear();
	lod_stale = true;
}
void GlobeWorld::clear_render() {
	forget_near();
	clear_lods();
}

static int64_t column_bytes(const Column &c) {
	int64_t b = sizeof(Column);
	for (auto &s : c.sec) b += sizeof(Section) + s->idx.size() + s->wide.size() * 2 + s->pal.size() * 2;
	return b;
}
GlobeWorld::~GlobeWorld() { if (!rcols.empty() || !lods.empty()) clear_render(); }

Dictionary GlobeWorld::stats() const {
	Dictionary d;
	int64_t bytes = 0;
	for (auto &c : cols) bytes += column_bytes(*c.second);
	int shown = 0, made = 0, near_t = 0, dark_t = 0, lod_t = 0;
	for (auto &c : rcols) {
		for (int s = 0; s < SECS; s++) {
			const ChunkR &k = c.second.sec[s];
			shown += k.lit.shown + k.dark.shown; made += k.lit.inst.is_valid() + k.dark.inst.is_valid();
			near_t += k.lit.shown * k.lit.tris; dark_t += k.dark.shown * k.dark.tris;
		}
	}
	for (auto &d : lod_list) if (d.n->shown) lod_t += d.n->tris;
	d["lit_tris"] = near_t; d["dark_tris"] = dark_t; d["lod_tris"] = lod_t; // around the camera, before the engine drops what is behind it
	d["columns"] = int64_t(cols.size()); d["chunks"] = made; d["shown"] = shown; d["lods"] = drawn_lods; d["lods_made"] = int64_t(lods.size()); d["busy"] = near_on && (busy || stale); d["block_mb"] = double(bytes) / 1048576.0;
	d["inflight"] = inflight; d["gen"] = gen_inflight; d["lod_inflight"] = lod_inflight; d["near"] = near_r; d["fluid"] = int64_t(fluid.size());
	return d;
}
// Microseconds per column for generation (n > 0) or for meshing every section of generated columns (n < 0).
int64_t GlobeWorld::bench(int cx, int cz, int n) {
	auto now = [] { return std::chrono::steady_clock::now(); };
	int c = std::abs(n);
	std::vector<ColPtr> g;
	auto t = now();
	int side = c + (n < 0 ? 2 : 0);
	for (int z = 0; z < side; z++) for (int x = 0; x < side; x++) g.push_back(gen->generate(imod(cx + x, gen->W / CS), cz + z, nullptr));
	if (n > 0) return std::chrono::duration_cast<std::chrono::microseconds>(now() - t).count() / (int64_t(c) * c);
	t = now();
	for (int z = 0; z < c; z++) for (int x = 0; x < c; x++) {
		ColPtr nb[9];
		for (int k = 0; k < 9; k++) nb[k] = g[(z + k / 3) * side + x + k % 3];
		for (int s = 0; s < SECS; s++) { MeshOut o; mesh_section(nb, s, o); }
	}
	return std::chrono::duration_cast<std::chrono::microseconds>(now() - t).count() / (int64_t(c) * c);
}

// Time and geometry of n x n columns, for the speed test: how much is drawn, and how much of it is dark cave.
Dictionary GlobeWorld::survey(int cx, int cz, int n) const {
	auto us = [](auto a) { return double(std::chrono::duration_cast<std::chrono::microseconds>(std::chrono::steady_clock::now() - a).count()); };
	std::vector<ColPtr> g;
	auto t = std::chrono::steady_clock::now();
	const int side = n + 2;
	for (int z = 0; z < side; z++) for (int x = 0; x < side; x++) g.push_back(gen->generate(imod(cx + x, gen->W / CS), cz + z, nullptr));
	Dictionary d;
	d["gen_us"] = us(t) / (side * side);
	int64_t quads[5] = { 0, 0, 0, 0, 0 }, bytes = 0, secs = 0;
	double block = 0;
	for (auto &c : g) block += double(column_bytes(*c));
	t = std::chrono::steady_clock::now();
	for (int z = 0; z < n; z++) for (int x = 0; x < n; x++) {
		ColPtr nb[9];
		for (int k = 0; k < 9; k++) nb[k] = g[(z + k / 3) * side + x + k % 3];
		for (int s = 0; s < SECS; s++) {
			MeshOut o;
			mesh_section(nb, s, o);
			bool any = false;
			for (int i = 0; i < 5; i++) {
				size_t q = o.g[i].idx.size() / 6;
				quads[i] += q;
				any = any || q;
				bytes += o.g[i].attr.size() * 3 + o.g[i].idx.size() * 2;
			}
			secs += any;
		}
	}
	double c = n * n;
	d["mesh_us"] = us(t) / c; d["solid"] = quads[0] / c; d["cutout"] = quads[1] / c; d["water"] = quads[2] / c; d["models"] = quads[G_MODEL] / c; d["dark"] = quads[G_DARK] / c;
	d["sections"] = secs / c; d["mesh_kb"] = bytes / c / 1024.0; d["block_kb"] = block / (side * side) / 1024.0;
	return d;
}

// Bytes of real memory this process holds.
int64_t GlobeWorld::process_memory() {
#ifdef _WIN32
	PROCESS_MEMORY_COUNTERS c;
	return K32GetProcessMemoryInfo(GetCurrentProcess(), &c, sizeof(c)) ? int64_t(c.WorkingSetSize) : 0;
#else
	long a = 0, b = 0;
	if (FILE *f = fopen("/proc/self/statm", "r")) {
		if (fscanf(f, "%ld %ld", &a, &b) != 2) b = 0;
		fclose(f);
	}
	return int64_t(b) * sysconf(_SC_PAGESIZE);
#endif
}

// Making land needs a lot of memory for a moment. What was freed stays with the program until this hands it back to the
// computer. Off the main thread; a call while the last one still runs does nothing.
void GlobeWorld::tidy_memory() {
	static struct Tidy {
		std::thread t;
		std::atomic<bool> busy{ false };
		~Tidy() { if (t.joinable()) t.join(); }
	} tidy;
	if (tidy.busy.exchange(true)) return;
	if (tidy.t.joinable()) tidy.t.join();
	tidy.t = std::thread([] {
#ifdef _WIN32
		_heapmin();
#elif defined(__GLIBC__)
		malloc_trim(0);
#endif
		tidy.busy = false;
	});
}
} // namespace globe
