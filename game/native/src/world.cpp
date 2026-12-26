#include "world.h"
#include "kept.h"
#include "places_config.h"
#include <array>
#include <chrono>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <godot_cpp/variant/aabb.hpp>

using namespace godot;
namespace globe {

Registry REG;

// ---------------------------------------------------------------- worker pool
Pool &Pool::get() { static Pool *p = new Pool; p->start(); return *p; }
void Pool::start() {
	if (!t.empty() || stop) return;
	int n = std::max(1, int(std::thread::hardware_concurrency()) - 2);
	n = std::min(n, 12);
	for (int i = 0; i < n; i++)
		t.emplace_back([this] {
			for (;;) {
				std::function<void()> f;
				{
					std::unique_lock<std::mutex> l(m);
					cv.wait(l, [this] { return stop || !q.empty(); });
					if (stop) return;
					f = std::move(q.front());
					q.pop_front();
				}
				f();
			}
		});
}
void Pool::push(std::function<void()> f, bool front) {
	{
		std::lock_guard<std::mutex> l(m);
		if (front) q.push_front(std::move(f)); else q.push_back(std::move(f));
	}
	cv.notify_one();
}
void Pool::shutdown() {
	{ std::lock_guard<std::mutex> l(m); stop = true; q.clear(); }
	cv.notify_all();
	for (auto &x : t) x.join();
	t.clear();
}
Pool::~Pool() { shutdown(); }

// ---------------------------------------------------------------- configuration
static uint16_t U(const Dictionary &d, const char *k) { return uint16_t(int(d.get(k, 0))); }

void GlobeWorld::set_blocks(const Array &defs) {
	REG.d.assign(defs.size(), BlockDef());
	for (int i = 0; i < defs.size(); i++) {
		Dictionary d = defs[i];
		BlockDef &b = REG.d[i];
		b.shape = uint8_t(int(d.get("shape", 0)));
		b.solid = d.get("solid", false);
		b.opaque = d.get("opaque", false);
		b.sky_block = d.get("sky_block", false);
		b.falls = d.get("falls", false);
		b.wet = d.get("wet", false);
		b.light = uint8_t(int(d.get("light", 0)));
		b.level = uint8_t(int(d.get("level", 0)));
		b.top = U(d, "top"); b.side = U(d, "side"); b.bottom = U(d, "bottom");
		Color c = d.get("color", Color(1, 0, 1));
		b.r = uint8_t(c.r * 255); b.g = uint8_t(c.g * 255); b.b = uint8_t(c.b * 255);
		if (b.shape == SHAPE_LIQUID && b.level < 8) REG.water[b.level] = uint16_t(i);
	}
}
// ids: the save number of each block. also: pairs of (older save number, block) for renamed blocks.
void GlobeWorld::set_save_ids(const PackedInt32Array &ids, const PackedInt32Array &also) {
	REG.to_save.assign(ids.size(), 0);
	int mx = 0;
	for (int i = 0; i < ids.size(); i++) { REG.to_save[i] = uint16_t(ids[i]); mx = std::max(mx, int(ids[i])); }
	for (int i = 0; i + 1 < also.size(); i += 2) mx = std::max(mx, int(also[i]));
	REG.from_save.assign(mx + 1, 0);
	for (int i = 0; i < ids.size(); i++) REG.from_save[ids[i]] = uint16_t(i);
	for (int i = 0; i + 1 < also.size(); i += 2) REG.from_save[also[i]] = uint16_t(also[i + 1]);
}
void GlobeWorld::configure(const Dictionary &c) {
	auto g = std::make_shared<Generator>();
	g->W = c.get("width", 4096); g->D = c.get("depth", 2048);
	g->wrap = c.get("wrap", true);
	g->kind = Kind(int(c.get("kind", 0)));
	g->seed = uint32_t(int64_t(c.get("seed", 1)));
	g->bedrock = U(c, "bedrock"); g->stone = U(c, "stone"); g->water = U(c, "water"); g->sand = U(c, "sand"); g->ice = U(c, "ice");
	g->has_liquid = g->water != 0;
	g->st_floor = U(c, "st_floor"); g->st_wall = U(c, "st_wall"); g->st_glass = U(c, "st_glass"); g->st_lamp = U(c, "st_lamp"); g->st_accent = U(c, "st_accent");
	g->st_terminal = U(c, "st_terminal");
	g->s_iron = U(c, "s_iron"); g->s_copper = U(c, "s_copper"); g->s_coal = U(c, "s_coal"); g->s_log = U(c, "s_log"); g->s_leaves = U(c, "s_leaves"); g->s_food = U(c, "s_food");
	g->mw = c.get("map_w", 0); g->mh = c.get("map_h", 0);
	if (g->mw) {
		PackedByteArray h = c["height_map"], b = c["biome_map"];
		g->hmap.assign(h.ptr(), h.ptr() + h.size());
		g->bmap.assign(b.ptr(), b.ptr() + b.size());
	}
	Array bs = c.get("biomes", Array());
	g->brough.assign(256, 0.2f);
	static const float SH[10] = { 0, .02f, .05f, .08f, .1f, .12f, .15f, .2f, .3f, .5f }, ZV[10] = { 3, 2.05f, 1.645f, 1.405f, 1.28f, 1.175f, 1.036f, .842f, .524f, 0 };
	for (int i = 0; i < bs.size(); i++) {
		Dictionary d = bs[i];
		BiomeDef b;
		b.top = U(d, "top"); b.under = U(d, "under"); b.rock = U(d, "rock");
		b.roughness = d.get("roughness", 0.3);
		if (i < 256) g->brough[i] = b.roughness;
		Array ts = d.get("trees", Array());
		for (int k = 0; k < ts.size(); k++) {
			Dictionary t = ts[k];
			TreeDef td;
			td.kind = uint8_t(int(t.get("kind", 0))); td.log = U(t, "log"); td.leaves = U(t, "leaves");
			td.density = float(t.get("density", 0.1)) * 0.55f; // data gives crown cover, one candidate per 4x4 cell
			b.trees.push_back(td);
			b.tree_total += td.density;
		}
		Array ps = d.get("plants", Array());
		for (int k = 0; k < ps.size(); k++) { Dictionary p = ps[k]; b.plants.push_back({ U(p, "block"), float(p.get("density", 0.1)) }); }
		Array pt = d.get("patches", Array());
		for (int k = 0; k < pt.size(); k++) {
			Dictionary p = pt[k];
			PatchDef q;
			q.biome = p.get("biome", 0);
			int size = p.get("size_blocks", 300);
			q.cell = 32;
			while (q.cell * 2 <= size && q.cell < 1024) q.cell *= 2;
			float share = clampf(p.get("share", 0.1), 0.0f, 0.5f), z = 0;
			for (int j = 1; j < 10; j++) if (share <= SH[j]) { z = lerpf(ZV[j - 1], ZV[j], (share - SH[j - 1]) / (SH[j] - SH[j - 1])); break; }
			q.cut = z * 0.36f;
			b.patches.push_back(q);
		}
		b.dome = U(d, "dome");
		b.heads = U(d, "heads");
		b.dome_min = d.get("dome_min", 25); b.dome_max = d.get("dome_max", 70);
		if (b.dome) g->any_dome = true;
		g->biomes.push_back(b);
	}
	Array os = c.get("ores", Array());
	for (int i = 0; i < os.size(); i++) {
		Dictionary d = os[i];
		OreDef o;
		o.block = U(d, "block"); o.min_y = d.get("min_y", 4); o.max_y = d.get("max_y", 64); o.vein = d.get("vein", 6); o.per_chunk = d.get("per_chunk", 4.0);
		o.biomes = uint64_t(int64_t(d.get("biomes", int64_t(-1))));
		g->ores.push_back(o);
	}
	PackedInt32Array s = c.get("sites", PackedInt32Array());
	for (int i = 0; i + 1 < s.size(); i += 2) g->sites.push_back({ s[i], s[i + 1] });
	built = add_places(*g, c);
	gen = g;
}

// ---------------------------------------------------------------- blocks
const Column *GlobeWorld::col(int x, int z) const {
	auto it = cols.find(ck(x >> 5, z >> 5));
	return it == cols.end() ? nullptr : it->second.get();
}
int64_t GlobeWorld::near_x(int64_t x, int64_t ref) const {
	if (!gen->wrap) return x;
	int64_t d = (x - ref) % gen->W;
	if (d < -gen->W / 2) d += gen->W;
	if (d >= gen->W / 2) d -= gen->W;
	return ref + d;
}
int GlobeWorld::get_block(int64_t x, int y, int64_t z) const {
	const Column *c = col(wrapx(x), int(z));
	if (!c) return -1;
	return c->get(int(x & 31), y, int(z & 31));
}
bool GlobeWorld::is_loaded(int64_t x, int64_t z) const { return col(wrapx(x), int(z)) != nullptr; }

void GlobeWorld::write(int x, int y, int z, uint16_t id) {
	uint64_t k = ck(x >> 5, z >> 5);
	auto it = cols.find(k);
	if (it == cols.end()) return;
	auto c = std::make_shared<Column>(*it->second);
	thread_local std::vector<uint16_t> buf(CS * CS * CS);
	c->sec[y >> 5]->unpack(buf.data());
	uint16_t old = buf[sidx(x & 31, y & 31, z & 31)];
	buf[sidx(x & 31, y & 31, z & 31)] = id;
	c->sec[y >> 5] = Section::pack(buf.data());
	c->rescan(x & 31, z & 31);
	it->second = c;
	const BlockDef &a = REG[old], &b = REG[id];
	bool lit = a.light != b.light || a.opaque != b.opaque || a.sky_block != b.sky_block;
	mark(x, y, z, lit ? PAD : 1);
}
void GlobeWorld::mark(int x, int y, int z, int rad) {
	if (chunks.empty() && rcols.empty()) return;
	int nc = gen->W / CS;
	for (int cz = (z - rad) >> 5; cz <= (z + rad) >> 5; cz++)
		for (int cx = (x - rad) >> 5; cx <= (x + rad) >> 5; cx++) {
			if (!rcols.count(ck(cx, cz))) continue;
			for (int sy = std::max(0, y - rad) >> 5; sy <= std::min(WH - 1, y + rad) >> 5; sy++) {
				int wx = imod(cx, nc);
				ChunkR &c = chunks[chunk_key(wx, cz, sy)];
				c.cx = wx; c.cz = cz; c.sy = sy; c.dirty = true;
			}
		}
}
bool GlobeWorld::set_block(int64_t x64, int y, int64_t z64, int id) {
	int x = wrapx(x64), z = int(z64);
	if (y < 0 || y >= WH || id < 0 || id >= int(REG.d.size())) return false;
	const Column *c = col(x, z);
	if (!c) return false;
	if (c->get(x & 31, y, z & 31) == id) return false;
	uint64_t k = ck(x >> 5, z >> 5);
	edits[k][uint32_t(sidx(x & 31, y, z & 31))] = uint16_t(id);
	dirty_cols.insert(k);
	write(x, y, z, uint16_t(id));
	wake(x, y, z);
	return true;
}
// ---------------------------------------------------------------- kept land
ColPtr GlobeWorld::make_base(const Generator &g, int cx, int cz, const KeptPtr &kp) {
	if (kp) {
		std::vector<uint16_t> b(size_t(CS) * CS * WH, 0);
		if (kept::decode(kp->data(), kp->size(), [&](int i, uint16_t id) { b[i] = id < REG.d.size() ? id : 0; })) return g.finish(b);
	}
	return g.generate(cx, cz, nullptr);
}
ColPtr GlobeWorld::with_edits(const ColPtr &c, const std::unordered_map<uint32_t, uint16_t> &e) const {
	std::vector<uint16_t> b(size_t(CS) * CS * WH);
	for (int s = 0; s < SECS; s++) c->sec[s]->unpack(&b[size_t(s) * CS * CS * CS]);
	for (auto &x : e) if (x.first < b.size()) b[x.first] = x.second;
	return gen->finish(b);
}
// Empty bytes go back to generated land. Returns false, and changes nothing, if the bytes are damaged.
// saved: the block numbers are those of the save. Without it they are those of this version, as players are sent.
bool GlobeWorld::set_kept(int cx, int cz, const PackedByteArray &bytes, bool saved) {
	if (!bytes.is_empty() && !kept_ok(bytes)) return false;
	uint64_t k = ck(cx, cz);
	if (bytes.is_empty()) kept.erase(k);
	else {
		auto v = std::make_shared<std::vector<uint8_t>>(bytes.ptr(), bytes.ptr() + bytes.size());
		if (saved)
			for (size_t i = 0, n = (*v)[1] | size_t((*v)[2]) << 8; i < n; i++) {
				uint8_t *q = &(*v)[3 + i * 2];
				size_t id = q[0] | size_t(q[1]) << 8;
				uint16_t to = id < REG.from_save.size() ? REG.from_save[id] : 0;
				q[0] = uint8_t(to); q[1] = uint8_t(to >> 8);
			}
		kept[k] = v;
	}
	if (asked.count(k)) kept_late.insert(k);
	if (cols.erase(k)) {
		ensure(cx, cz);
		for (int s = 0; s < SECS; s++) mark(wrap_col(cx) * CS + CS / 2, s * CS + CS / 2, cz * CS + CS / 2, CS / 2 + PAD);
	}
	return true;
}
PackedByteArray GlobeWorld::get_kept(int cx, int cz) const {
	PackedByteArray out;
	KeptPtr kp = find_kept(ck(cx, cz));
	if (kp) { out.resize(kp->size()); memcpy(out.ptrw(), kp->data(), kp->size()); }
	return out;
}
bool GlobeWorld::kept_ok(const PackedByteArray &b) { return kept::decode(b.ptr(), size_t(b.size()), [](int, uint16_t) {}); }
// What the generator of this version makes here, without player changes, in the form that is stored.
PackedByteArray GlobeWorld::land(int cx, int cz) const {
	ColPtr c = gen->generate(wrap_col(cx), cz, nullptr);
	std::vector<uint8_t> b = kept::encode([&](int x, int y, int z) { uint16_t id = c->get(x, y, z); return id < REG.to_save.size() ? REG.to_save[id] : id; });
	PackedByteArray out;
	out.resize(b.size());
	memcpy(out.ptrw(), b.data(), b.size());
	return out;
}
#ifndef LAND_CODE
#define LAND_CODE "unknown"
#endif
String GlobeWorld::land_code() { return LAND_CODE; }

void GlobeWorld::ensure(int cx, int cz) {
	uint64_t k = ck(cx, cz);
	if (cols.count(k)) return;
	auto e = edits.find(k);
	bool changed = e != edits.end() && !e->second.empty();
	if (!kept.count(k)) { cols[k] = gen->generate(wrap_col(cx), cz, changed ? &e->second : nullptr); return; }
	ColPtr c = base_column(cx, cz);
	cols[k] = changed ? with_edits(c, e->second) : c;
}
void GlobeWorld::request(int cx, int cz) {
	uint64_t k = ck(cx, cz);
	if (cols.count(k) || asked.count(k)) return;
	asked.insert(k);
	gen_inflight++;
	auto g = gen; auto s = sh;
	int wx = wrap_col(cx);
	KeptPtr kp = find_kept(k);
	Pool::get().push([g, s, k, wx, cz, kp] {
		ColPtr c = make_base(*g, wx, cz, kp);
		std::lock_guard<std::mutex> l(s->m);
		s->cols.push_back({ k, c });
	});
}
// Moves finished columns into the world. Edits are applied here, so edits that arrive while a column
// is still being generated are never lost.
PackedInt32Array GlobeWorld::poll() {
	PackedInt32Array out;
	std::vector<std::pair<uint64_t, ColPtr>> done;
	{ std::lock_guard<std::mutex> l(sh->m); done.swap(sh->cols); }
	for (auto &p : done) {
		gen_inflight--;
		if (!asked.erase(p.first) || cols.count(p.first)) continue;
		int cx = int(p.first >> 32), cz = int(int32_t(p.first & 0xFFFFFFFF));
		if (kept_late.erase(p.first)) p.second = base_column(cx, cz);
		auto e = edits.find(p.first);
		cols[p.first] = e != edits.end() && !e->second.empty() ? with_edits(p.second, e->second) : p.second;
		out.push_back(cx);
		out.push_back(cz);
	}
	return out;
}
void GlobeWorld::unload(int cx, int cz, bool drop) {
	uint64_t k = ck(cx, cz);
	cols.erase(k);
	asked.erase(k);
	if (drop) { edits.erase(k); dirty_cols.erase(k); }
}
PackedInt32Array GlobeWorld::loaded_columns() const {
	PackedInt32Array out;
	for (auto &c : cols) { out.push_back(int(c.first >> 32)); out.push_back(int(int32_t(c.first & 0xFFFFFFFF))); }
	return out;
}
void GlobeWorld::apply_edits(int cx, int cz, const PackedInt32Array &p, bool saved) {
	uint64_t k = ck(cx, cz);
	auto &e = edits[k];
	bool live = cols.count(k);
	int wx = imod(cx, gen->W / CS);
	const int32_t *d = p.ptr();
	for (int i = 0; i + 1 < p.size(); i += 2) {
		uint32_t ix = uint32_t(d[i]);
		int id = d[i + 1];
		if (saved) id = id < int(REG.from_save.size()) ? REG.from_save[id] : 0;
		if (ix >= uint32_t(CS * CS * WH) || id >= int(REG.d.size())) continue;
		e[ix] = uint16_t(id);
		if (live) write(wx * CS + int(ix & 31), int(ix >> 10), cz * CS + int((ix >> 5) & 31), uint16_t(id));
	}
}
PackedInt32Array GlobeWorld::get_edits(int cx, int cz, bool saved) const {
	PackedInt32Array out;
	auto it = edits.find(ck(cx, cz));
	if (it == edits.end()) return out;
	out.resize(it->second.size() * 2);
	int32_t *w = out.ptrw();
	for (auto &e : it->second) { *w++ = int(e.first); *w++ = saved && e.second < REG.to_save.size() ? REG.to_save[e.second] : e.second; }
	return out;
}
int GlobeWorld::edit_count(int cx, int cz) const { auto it = edits.find(ck(cx, cz)); return it == edits.end() ? 0 : int(it->second.size()); }
PackedInt32Array GlobeWorld::take_dirty() {
	PackedInt32Array out;
	for (uint64_t k : dirty_cols) { out.push_back(int(k >> 32)); out.push_back(int(int32_t(k & 0xFFFFFFFF))); }
	dirty_cols.clear();
	return out;
}
// Puts generated blocks from the given list back where players removed them, inside a ring.
PackedInt32Array GlobeWorld::regrow(int64_t x, int64_t z, int rmin, int rmax, const PackedInt32Array &ids) {
	PackedInt32Array out;
	std::unordered_set<int> want;
	for (int i = 0; i < ids.size(); i++) want.insert(ids[i]);
	for (int cz = int((z - rmax) >> 5); cz <= int((z + rmax) >> 5); cz++)
		for (int64_t cx = (x - rmax) >> 5; cx <= (x + rmax) >> 5; cx++) {
			uint64_t k = ck(int(cx), cz);
			auto it = edits.find(k);
			if (it == edits.end() || !cols.count(k)) continue;
			ColPtr base = base_column(int(cx), cz);
			std::vector<uint32_t> back;
			for (auto &e : it->second) {
				if (e.second != 0) continue;
				int lx = e.first & 31, lz = (e.first >> 5) & 31, y = e.first >> 10;
				int64_t dx = cx * CS + lx - x, dz = int64_t(cz) * CS + lz - z;
				int64_t d2 = dx * dx + dz * dz;
				if (d2 < int64_t(rmin) * rmin || d2 > int64_t(rmax) * rmax) continue;
				if (want.count(base->get(lx, y, lz))) back.push_back(e.first);
			}
			for (uint32_t ix : back) {
				int lx = ix & 31, lz = (ix >> 5) & 31, y = ix >> 10;
				uint16_t id = base->get(lx, y, lz);
				it->second.erase(ix);
				dirty_cols.insert(k);
				int bx = wrapx(cx * CS + lx), bz = cz * CS + lz;
				write(bx, y, bz, id);
				out.push_back(bx); out.push_back(y); out.push_back(bz); out.push_back(id);
			}
		}
	return out;
}
double GlobeWorld::height(int64_t x, int64_t z) const {
	int wx = wrapx(x);
	float h = gen->height_f(wx, int(z));
	if (gen->any_dome) { uint16_t b; float in; h = std::max(h, gen->dome(wx, int(z), b, in)); }
	return std::floor(h);
}
// Built places that stand in this world: [{id, index, x, z, y, pieces: [height of each], chests: [Vector3i]}]
Array GlobeWorld::places() const {
	Array out;
	if (!built) return out;
	for (auto &p : built->places) {
		if (p.off) continue;
		Dictionary d;
		PackedInt32Array ys;
		for (auto &q : p.pieces) ys.push_back(q.y0);
		Array ch;
		for (auto &c : p.chests) {
			const PieceDef &q = p.pieces[size_t(c[3])];
			int ox, oz;
			PlaceBuilder::turned(p.turn, q.dx + c[0], q.dz + c[2], ox, oz);
			ch.push_back(Vector3i(wrapx(p.x + ox), q.y0 + c[1], p.z + oz));
		}
		d["id"] = String(p.id.c_str()); d["index"] = p.index; d["x"] = p.x; d["z"] = p.z; d["pieces"] = ys; d["chests"] = ch;
		d["y"] = int(gen->height_f(p.x, p.z));
		out.push_back(d);
	}
	return out;
}
int GlobeWorld::biome(int64_t x, int64_t z) const { return gen->kind == STATION ? 0 : gen->biome_at(wrapx(x), int(z)); }
int GlobeWorld::top_y(int64_t x, int64_t z) const {
	const Column *c = col(wrapx(x), int(z));
	if (!c) return -1;
	for (int y = WH - 1; y > 0; y--) if (REG[c->get(int(x & 31), y, int(z & 31))].solid) return y;
	return 0;
}
bool GlobeWorld::sky_open(int64_t x, int y, int64_t z) const {
	const Column *c = col(wrapx(x), int(z));
	return !c || y > c->sky_top[(x & 31) + (z & 31) * CS];
}

// ---------------------------------------------------------------- collision
bool GlobeWorld::overlaps(int64_t bx, int64_t bz, Vector3 p, float half, float hgt) const {
	for (int64_t z = bz + int64_t(std::floor(p.z - half)); z <= bz + int64_t(std::floor(p.z + half)); z++)
		for (int64_t x = bx + int64_t(std::floor(p.x - half)); x <= bx + int64_t(std::floor(p.x + half)); x++) {
			if (gen->kind != STATION && (z < 0 || z >= gen->D)) return true;
			const Column *c = col(wrapx(x), int(z));
			if (!c) return p.y < WH; // not generated yet: hold still instead of falling through
			for (int y = int(std::floor(p.y)); y <= int(std::floor(p.y + hgt)); y++)
				if (REG[c->get(int(x & 31), y, int(z & 31))].solid) return true;
		}
	return false;
}
PackedFloat32Array GlobeWorld::move(int64_t bx, int64_t bz, Vector3 pos, float half, float hgt, Vector3 mo) const {
	constexpr float E = 0.001f;
	Vector3 hit(0, 0, 0);
	float longest = std::max(std::fabs(mo.x), std::max(std::fabs(mo.y), std::fabs(mo.z)));
	int steps = std::min(64, int(std::ceil(longest / 0.45f)));
	Vector3 st = steps ? mo / float(steps) : Vector3();
	for (int i = 0; i < steps; i++)
		for (int k = 0; k < 3; k++) {
			int a = k == 0 ? 1 : (k == 1 ? 0 : 2);
			if (hit[a] != 0 || st[a] == 0) continue;
			Vector3 np = pos;
			np[a] += st[a];
			if (!overlaps(bx, bz, np, half - E, hgt - E)) { pos = np; continue; }
			// snap to the block face
			if (a == 1) np.y = st.y < 0 ? std::floor(pos.y + E) : std::ceil(pos.y + hgt - E) - hgt;
			else np[a] = st[a] < 0 ? std::floor(pos[a] - half + E) + half : std::ceil(pos[a] + half - E) - half;
			if (std::fabs(np[a] - pos[a]) <= std::fabs(st[a]) + E && !overlaps(bx, bz, np, half - E, hgt - E)) pos = np;
			hit[a] = st[a] < 0 ? -1.0f : 1.0f;
		}
	PackedFloat32Array r;
	r.resize(6);
	float *w = r.ptrw();
	w[0] = pos.x; w[1] = pos.y; w[2] = pos.z; w[3] = hit.x; w[4] = hit.y; w[5] = hit.z;
	return r;
}
Dictionary GlobeWorld::raycast(int64_t bx, int64_t bz, Vector3 f, Vector3 dir, float len, bool liquids) const {
	Dictionary r;
	dir = dir.normalized();
	int64_t c[3] = { int64_t(std::floor(f.x)), int64_t(std::floor(f.y)), int64_t(std::floor(f.z)) };
	int step[3];
	float tm[3], td[3];
	for (int i = 0; i < 3; i++) {
		step[i] = dir[i] > 0 ? 1 : -1;
		td[i] = dir[i] == 0 ? 1e9f : std::fabs(1.0f / dir[i]);
		float fr = f[i] - std::floor(f[i]);
		tm[i] = dir[i] == 0 ? 1e9f : (dir[i] > 0 ? 1 - fr : fr) * td[i];
	}
	int n[3] = { 0, 0, 0 };
	float t = 0;
	for (int guard = 0; guard < 2000 && t <= len; guard++) {
		int id = c[1] >= 0 && c[1] < WH ? get_block(bx + c[0], int(c[1]), bz + c[2]) : 0;
		if (id < 0) break;
		uint8_t s = REG[uint16_t(id)].shape;
		if (s != SHAPE_AIR && (s != SHAPE_LIQUID || (liquids && REG[uint16_t(id)].level == 0))) {
			r["id"] = id;
			r["x"] = int64_t(wrapx(bx + c[0])); r["y"] = c[1]; r["z"] = bz + c[2];
			r["normal"] = Vector3(float(n[0]), float(n[1]), float(n[2]));
			r["local"] = Vector3(float(c[0]), float(c[1]), float(c[2]));
			r["dist"] = t;
			return r;
		}
		int a = tm[0] < tm[1] ? (tm[0] < tm[2] ? 0 : 2) : (tm[1] < tm[2] ? 1 : 2);
		t = tm[a];
		tm[a] += td[a];
		c[a] += step[a];
		n[0] = n[1] = n[2] = 0;
		n[a] = -step[a];
	}
	return r;
}

// ---------------------------------------------------------------- water and falling blocks
static uint64_t pk(int x, int y, int z) { return uint64_t(uint32_t(x)) << 32 | uint64_t(uint32_t(z) & 0xFFFFFF) << 8 | uint32_t(y); }
void GlobeWorld::wake(int x, int y, int z) {
	static const int O[7][3] = { { 0, 0, 0 }, { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } };
	for (auto &o : O) {
		int yy = y + o[1];
		if (yy < 1 || yy >= WH - 1) continue;
		uint64_t k = pk(wrapx(x + o[0]), yy, z + o[2]);
		if (fluid_set.insert(k).second) fluid.push_back(k);
	}
}
// The familiar block-game rules: sources stay, flow weakens over 7 blocks, two sources make a third.
PackedInt32Array GlobeWorld::tick_fluids(int budget) {
	PackedInt32Array out;
	size_t n = std::min(fluid.size(), size_t(budget));
	struct Ch { int x, y, z, id; };
	std::vector<Ch> ch;
	auto lvl = [&](int id) { return id > 0 && watery(REG[uint16_t(id)]) ? int(REG[uint16_t(id)].level) : -1; };
	for (size_t i = 0; i < n; i++) {
		uint64_t k = fluid.front();
		fluid.pop_front();
		fluid_set.erase(k);
		int x = int(k >> 32), z = int((k >> 8) & 0xFFFFFF), y = int(k & 255);
		int id = get_block(x, y, z);
		if (id < 0) continue;
		const BlockDef &b = REG[uint16_t(id)];
		int below = get_block(x, y - 1, z);
		if (b.falls && y > 1) {
			const BlockDef &bb = REG[uint16_t(std::max(0, below))];
			if (below >= 0 && bb.shape != SHAPE_CUBE) {
				int ty = y - 1;
				while (ty > 1 && REG[uint16_t(std::max(0, get_block(x, ty - 1, z)))].shape != SHAPE_CUBE) ty--;
				ch.push_back({ x, y, z, 0 });
				ch.push_back({ x, ty, z, id });
			}
			continue;
		}
		int me = lvl(id);
		if (b.shape == SHAPE_CUBE || me == 0) continue;
		int want = -1, src = 0, best = 99;
		if (lvl(get_block(x, y + 1, z)) >= 0) want = 1;
		else {
			static const int H[4][2] = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } };
			for (auto &h : H) {
				int nb = lvl(get_block(x + h[0], y, z + h[1]));
				if (nb < 0) continue;
				if (nb == 0) src++;
				int nbelow = get_block(x + h[0], y - 1, z + h[1]);
				if (nb == 0 || REG[uint16_t(std::max(0, nbelow))].solid || lvl(nbelow) == 0) best = std::min(best, nb + 1);
			}
			if (src >= 2 && (REG[uint16_t(std::max(0, below))].solid || lvl(below) == 0)) want = 0;
			else if (best <= 7) want = best;
		}
		if (want == me) continue;
		if (want < 0 && me < 0) continue;
		ch.push_back({ x, y, z, want < 0 ? 0 : REG.water[want] });
	}
	for (auto &c : ch)
		if (set_block(c.x, c.y, c.z, c.id)) { out.push_back(c.x); out.push_back(c.y); out.push_back(c.z); out.push_back(c.id); }
	return out;
}

// ---------------------------------------------------------------- maps
PackedByteArray GlobeWorld::map_image(int w, int h) const {
	PackedByteArray out;
	out.resize(int64_t(w) * h * 3);
	uint8_t *o = out.ptrw();
	auto g = gen;
	int nt = std::max(1, int(std::thread::hardware_concurrency()) - 1);
	std::vector<std::thread> ts;
	std::atomic<int> row{ 0 };
	for (int t = 0; t < nt; t++)
		ts.emplace_back([&] {
			for (int y; (y = row++) < h;)
				for (int x = 0; x < w; x++) {
					float hh;
					g->far_sample(int(int64_t(x) * g->W / w), int(int64_t(y) * g->D / h), 0, hh, o + (size_t(y) * w + x) * 3);
				}
		});
	for (auto &t : ts) t.join();
	return out;
}
PackedByteArray GlobeWorld::map_tile(int cx, int cz) const {
	PackedByteArray out;
	out.resize(768);
	uint8_t *o = out.ptrw();
	for (int z = 0; z < 16; z++)
		for (int x = 0; x < 16; x++) {
			int bx = wrapx(int64_t(cx) * 64 + x * 4 + 2), bz = cz * 64 + z * 4 + 2;
			uint8_t *p = o + (z * 16 + x) * 3;
			const Column *c = col(bx, bz);
			if (!c) { float h; gen->far_sample(bx, bz, 8, h, p); continue; }
			int i = (bx & 31) + (bz & 31) * CS, y = std::max(c->sky_top[i], c->liq_top[i]);
			const BlockDef &b = REG[c->get(bx & 31, y, bz & 31)];
			float s = c->liq_top[i] > c->sky_top[i] ? lerpf(1.0f, 0.55f, clampf((c->liq_top[i] - c->sky_top[i]) / 30.0f, 0, 1)) : 0.8f + 0.3f * smooth(80, 190, float(y));
			p[0] = uint8_t(clampf(b.r * s, 0, 255)); p[1] = uint8_t(clampf(b.g * s, 0, 255)); p[2] = uint8_t(clampf(b.b * s, 0, 255));
		}
	return out;
}

// ---------------------------------------------------------------- rendering
void GlobeWorld::set_render(const RID &sc, const TypedArray<RID> &m) {
	scenario = sc;
	for (int i = 0; i < 4 && i < m.size(); i++) mats[i] = m[i];
}
void GlobeWorld::set_origin(int64_t x, int64_t z) {
	if (x == ox && z == oz) return;
	ox = x; oz = z;
	force_place = true;
}
bool GlobeWorld::place_mesh(RID &mesh, RID &inst, SurfaceData *s, int n, int mat0) {
	RenderingServer *rs = RenderingServer::get_singleton();
	bool any = false;
	for (int i = 0; i < n; i++) any = any || s[i].i.size();
	if (mesh.is_valid()) rs->mesh_clear(mesh);
	if (!any) {
		if (inst.is_valid()) { rs->free_rid(inst); inst = RID(); }
		if (mesh.is_valid()) { rs->free_rid(mesh); mesh = RID(); }
		return false;
	}
	if (!mesh.is_valid()) mesh = rs->mesh_create();
	int k = 0;
	for (int i = 0; i < n; i++) {
		if (!s[i].i.size()) continue;
		Array a;
		a.resize(RenderingServer::ARRAY_MAX);
		a[RenderingServer::ARRAY_VERTEX] = s[i].v;
		a[RenderingServer::ARRAY_CUSTOM0] = s[i].a;
		a[RenderingServer::ARRAY_INDEX] = s[i].i;
		rs->mesh_add_surface_from_arrays(mesh, RenderingServer::PRIMITIVE_TRIANGLES, a, Array(), Dictionary(), BitField<RenderingServer::ArrayFormat>(int64_t(RenderingServer::ARRAY_CUSTOM_RGBA8_UNORM) << RenderingServer::ARRAY_FORMAT_CUSTOM0_SHIFT));
		rs->mesh_surface_set_material(mesh, k++, mats[mat0 + i]);
	}
	if (!inst.is_valid()) {
		inst = rs->instance_create2(mesh, scenario);
		rs->instance_geometry_set_cast_shadows_setting(inst, mat0 == 0 ? RenderingServer::SHADOW_CASTING_SETTING_ON : RenderingServer::SHADOW_CASTING_SETTING_OFF);
	}
	return true;
}
void GlobeWorld::submit_mesh(ChunkR &c, uint64_t key, bool front) {
	std::array<ColPtr, 9> n;
	for (int z = -1; z <= 1; z++)
		for (int x = -1; x <= 1; x++) {
			auto it = cols.find(ck(c.cx + x, c.cz + z));
			if (it == cols.end()) return;
			n[(x + 1) + (z + 1) * 3] = it->second;
		}
	c.dirty = false;
	uint32_t ver = ++c.want;
	int sy = c.sy;
	auto s = sh;
	inflight++;
	Pool::get().push([s, n, sy, key, ver] {
		MeshOut o;
		mesh_section(n.data(), sy, o);
		MeshResult r;
		r.key = key; r.ver = ver;
		for (int i = 0; i < 3; i++) {
			Geo &g = o.g[i];
			if (g.idx.empty()) continue;
			r.s[i].v.resize(g.pos.size() / 3); memcpy((void *)r.s[i].v.ptrw(), g.pos.data(), g.pos.size() * 4);
			r.s[i].a.resize(g.attr.size()); memcpy(r.s[i].a.ptrw(), g.attr.data(), g.attr.size());
			r.s[i].i.resize(g.idx.size()); memcpy(r.s[i].i.ptrw(), g.idx.data(), g.idx.size() * 4);
		}
		std::lock_guard<std::mutex> l(s->m);
		s->meshes.push_back(std::move(r));
	}, front);
}
void GlobeWorld::free_chunk(ChunkR &c) {
	RenderingServer *rs = RenderingServer::get_singleton();
	if (c.inst.is_valid()) rs->free_rid(c.inst);
	if (c.mesh.is_valid()) rs->free_rid(c.mesh);
	c.inst = c.mesh = RID();
}
bool GlobeWorld::lod_visit(int step, int tx, int tz, int64_t pax, int64_t paz, float alt, bool) {
	RenderingServer *rs = RenderingServer::get_singleton();
	const int size = LN * step;
	uint64_t key = lod_key(step, imod(tx, gen->W / size), tz);
	LodR &n = lods[key];
	n.used = frame;
	if (!n.asked) {
		if (lod_inflight >= Pool::get().threads() * 3) return false;
		n.asked = true;
		n.tx = imod(tx, gen->W / size); n.tz = tz; n.step = step;
		lod_inflight++;
		auto g = gen; auto s = sh;
		int ax = n.tx;
		Pool::get().push([g, s, key, ax, tz, step] {
			Geo o;
			LodResult r;
			r.key = key;
			mesh_lod(*g, ax, tz, step, o, r.lo, r.hi);
			r.s.v.resize(o.pos.size() / 3); memcpy((void *)r.s.v.ptrw(), o.pos.data(), o.pos.size() * 4);
			r.s.a.resize(o.attr.size()); memcpy(r.s.a.ptrw(), o.attr.data(), o.attr.size());
			r.s.i.resize(o.idx.size()); memcpy(r.s.i.ptrw(), o.idx.data(), o.idx.size() * 4);
			std::lock_guard<std::mutex> l(s->m);
			s->lods.push_back(std::move(r));
		});
		return false;
	}
	if (!n.ready) return false;
	double dx = std::max(0.0, std::fabs(double(tx) * size + size / 2 - double(pax)) - size / 2);
	double dz = std::max(0.0, std::fabs(double(tz) * size + size / 2 - double(paz)) - size / 2);
	double d = std::sqrt(dx * dx + dz * dz + double(alt) * alt);
	bool split = step > 4 && d < size * 1.6;
	if (split) {
		bool ok = true;
		for (int k = 0; k < 4; k++) {
			auto c = lods.find(lod_key(step / 2, imod(tx * 2 + (k & 1), gen->W / (size / 2)), tz * 2 + (k >> 1)));
			if (c == lods.end() || !c->second.ready) ok = false;
		}
		for (int k = 0; k < 4; k++)
			if (ok) lod_visit(step / 2, tx * 2 + (k & 1), tz * 2 + (k >> 1), pax, paz, alt, true);
			else {
				// ask for the children, keep showing the parent until all four are there
				uint64_t ckey = lod_key(step / 2, imod(tx * 2 + (k & 1), gen->W / (size / 2)), tz * 2 + (k >> 1));
				auto c = lods.find(ckey);
				if (c == lods.end() || !c->second.asked) lod_visit(step / 2, tx * 2 + (k & 1), tz * 2 + (k >> 1), pax, paz, 1e6f, false);
				else c->second.used = frame;
			}
		if (ok) return true;
	}
	LodR &m = lods[key]; // the map may have grown above
	if (m.inst.is_valid()) {
		rs->instance_set_transform(m.inst, Transform3D(Basis(), Vector3(float(int64_t(tx) * size - ox), 0, float(int64_t(tz) * size - oz))));
		if (!m.visible) rs->instance_set_visible(m.inst, true);
		m.visible = true;
		m.used = frame | (1ULL << 63);
	}
	return true;
}

// Returns the radius around the player that is fully built, in blocks.
double GlobeWorld::update_view(Vector3 p, int radius, float lod_radius, bool near, int budget_us) {
	RenderingServer *rs = RenderingServer::get_singleton();
	frame++;
	auto t0 = std::chrono::steady_clock::now();
	auto us = [&] { return std::chrono::duration_cast<std::chrono::microseconds>(std::chrono::steady_clock::now() - t0).count(); };
	const int nc = gen->W / CS;
	int64_t pax = ox + int64_t(std::floor(p.x)), paz = oz + int64_t(std::floor(p.z));
	int pcx = int(pax >> 5), pcz = int(paz >> 5);
	if (ring_r != radius) {
		ring_r = radius;
		ring.clear();
		for (int z = -radius; z <= radius; z++)
			for (int x = -radius; x <= radius; x++)
				if (x * x + z * z <= radius * radius) ring.push_back({ x * x + z * z, x, z });
		std::sort(ring.begin(), ring.end());
	}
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
		auto it = chunks.find(r.key);
		if (it == chunks.end() || r.ver <= it->second.have) continue;
		ChunkR &c = it->second;
		if (!c.have) {
			auto rc = rcols.find(ck(c.cx, c.cz));
			if (rc != rcols.end()) { rc->second.pending--; if (rc->second.pending <= 0) rc->second.done = true; }
		}
		c.have = r.ver;
		if (place_mesh(c.mesh, c.inst, r.s, 3, 0)) {
			rs->instance_set_transform(c.inst, Transform3D(Basis(), Vector3(float(near_x(int64_t(c.cx) * CS, pax) - ox), float(c.sy * CS), float(int64_t(c.cz) * CS - oz))));
			rs->instance_set_visible(c.inst, near);
		}
	}
	if (mi < ms.size()) {
		std::lock_guard<std::mutex> l(sh->m);
		sh->meshes.insert(sh->meshes.begin(), std::make_move_iterator(ms.begin() + mi), std::make_move_iterator(ms.end()));
	}
	for (auto &r : ls) {
		lod_inflight--;
		auto it = lods.find(r.key);
		if (it == lods.end()) continue;
		LodR &n = it->second;
		n.ready = true;
		if (place_mesh(n.mesh, n.inst, &r.s, 1, 3)) {
			// bending moves vertices away from where the engine thinks they are
			rs->instance_set_custom_aabb(n.inst, AABB(Vector3(-60000, -60000, -60000), Vector3(120000, 120000, 120000)));
			rs->instance_set_visible(n.inst, false);
		}
	}
	// edits first
	for (auto &e : chunks)
		if (e.second.dirty) submit_mesh(e.second, e.first, true);
	int cap = Pool::get().threads() * 4;
	near_r = 0;
	if (near) {
		int first_missing = -1;
		for (auto &o : ring) {
			int cx = pcx + o[1], cz = pcz + o[2];
			uint64_t k = ck(cx, cz);
			auto rc = rcols.find(k);
			if (rc != rcols.end()) {
				if (!rc->second.done && first_missing < 0) first_missing = o[0];
				continue;
			}
			if (first_missing < 0) first_missing = o[0];
			if (inflight >= cap && gen_inflight >= cap) break;
			bool ok = true;
			for (int z = -1; z <= 1; z++)
				for (int x = -1; x <= 1; x++)
					if (!cols.count(ck(cx + x, cz + z))) { ok = false; if (gen_inflight < cap) request(cx + x, cz + z); }
			if (!ok || inflight >= cap) continue;
			ColR c;
			c.cx = imod(cx, nc); c.cz = cz;
			const Column &me = *cols[k];
			for (int sy = 0; sy < SECS; sy++) {
				if (me.sec[sy]->is_uniform() && REG[me.sec[sy]->uniform].shape == SHAPE_AIR) continue;
				uint64_t key = chunk_key(c.cx, cz, sy);
				ChunkR &r = chunks[key];
				r.cx = c.cx; r.cz = cz; r.sy = sy;
				if (!r.have) c.pending++;
				submit_mesh(r, key, false);
			}
			c.done = c.pending == 0;
			rcols[k] = c;
		}
		near_r = first_missing < 0 ? float(radius * CS) : std::max(0.0f, std::sqrt(float(first_missing)) * CS - 34.0f);
	}
	// drop what is out of range
	if ((frame & 15) == 0 || force_place || near != near_on) {
		for (auto it = rcols.begin(); it != rcols.end();) {
			int dx = int(near_x(int64_t(it->second.cx) * CS, pax) >> 5) - pcx, dz = it->second.cz - pcz;
			if (dx * dx + dz * dz > (radius + 2) * (radius + 2)) {
				for (int sy = 0; sy < SECS; sy++) {
					auto c = chunks.find(chunk_key(it->second.cx, it->second.cz, sy));
					if (c != chunks.end()) { free_chunk(c->second); chunks.erase(c); }
				}
				it = rcols.erase(it);
			} else ++it;
		}
		for (auto &e : chunks) {
			ChunkR &c = e.second;
			if (!c.inst.is_valid()) continue;
			if (force_place) rs->instance_set_transform(c.inst, Transform3D(Basis(), Vector3(float(near_x(int64_t(c.cx) * CS, pax) - ox), float(c.sy * CS), float(int64_t(c.cz) * CS - oz))));
			if (near != near_on) rs->instance_set_visible(c.inst, near);
		}
		near_on = near;
		force_place = false;
	}
	// distant terrain
	if (gen->kind != STATION) {
		const int root = 128, size = LN * root;
		int r = int(lod_radius / size) + 1;
		int rx = int(std::floor(double(pax) / size)), rz = int(std::floor(double(paz) / size));
		float alt = std::max(0.0f, p.y - 120.0f);
		for (int z = -r; z <= r; z++)
			for (int x = -r; x <= r; x++) {
				double cx = (rx + x + 0.5) * size - double(pax), cz = (rz + z + 0.5) * size - double(paz);
				if (rz + z < 0 || int64_t(rz + z) * size >= gen->D) continue;
				if (cx * cx + cz * cz > (lod_radius + size * 0.7) * (lod_radius + size * 0.7)) continue;
				lod_visit(root, rx + x, rz + z, pax, paz, alt, true);
			}
		for (auto it = lods.begin(); it != lods.end();) {
			LodR &n = it->second;
			bool shown = n.used == (frame | (1ULL << 63));
			if (!shown && n.visible) { if (n.inst.is_valid()) rs->instance_set_visible(n.inst, false); n.visible = false; }
			uint64_t last = n.used & ~(1ULL << 63);
			if (frame - last > 900 && n.ready) {
				if (n.inst.is_valid()) rs->free_rid(n.inst);
				if (n.mesh.is_valid()) rs->free_rid(n.mesh);
				it = lods.erase(it);
			} else { n.used = last; ++it; }
		}
	}
	return near_r;
}
void GlobeWorld::clear_render() {
	RenderingServer *rs = RenderingServer::get_singleton();
	for (auto &e : chunks) free_chunk(e.second);
	chunks.clear();
	rcols.clear();
	for (auto &e : lods) {
		if (e.second.inst.is_valid()) rs->free_rid(e.second.inst);
		if (e.second.mesh.is_valid()) rs->free_rid(e.second.mesh);
	}
	lods.clear();
}
GlobeWorld::~GlobeWorld() { if (!chunks.empty() || !lods.empty()) clear_render(); }

Dictionary GlobeWorld::stats() const {
	Dictionary d;
	int64_t bytes = 0;
	for (auto &c : cols) { bytes += sizeof(Column); for (auto &s : c.second->sec) bytes += sizeof(Section) + s->idx.size() + s->wide.size() * 2 + s->pal.size() * 2; }
	int lv = 0;
	for (auto &l : lods) lv += l.second.visible;
	d["columns"] = int64_t(cols.size()); d["chunks"] = int64_t(chunks.size()); d["lods"] = lv; d["block_mb"] = double(bytes) / 1048576.0;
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

// ---- water currents
// Which way the water pushes at one spot, in blocks per second. Three things add up: water running downhill from
// block to block, narrow natural water (rivers, straits) running along its own length, and slow wide sea currents.
Vector3 GlobeWorld::current(int64_t x64, int y, int64_t z64) const {
	int x = wrapx(x64), z = int(z64);
	auto lvl = [&](int id) { return id > 0 && watery(REG[uint16_t(id)]) ? int(REG[uint16_t(id)].level) : -1; };
	int me = lvl(get_block(x, y, z));
	if (me < 0) return Vector3();
	static const int H[4][2] = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } };
	float fx = 0, fz = 0, fy = 0;
	for (auto &h : H) {
		int id = get_block(x + h[0], y, z + h[1]);
		int nb = lvl(id);
		if (nb < 0) { // an edge the water falls over
			if (id < 0 || REG[uint16_t(id)].solid) continue;
			int b = lvl(get_block(x + h[0], y - 1, z + h[1]));
			if (b < 0) continue;
			nb = 8;
		}
		fx += float(h[0] * (nb - me));
		fz += float(h[1] * (nb - me));
	}
	float len = std::sqrt(fx * fx + fz * fz);
	if (me > 0 && lvl(get_block(x, y + 1, z)) >= 0 && lvl(get_block(x, y - 1, z)) != 0) fy = -4.0f; // inside a fall
	if (len > 0.01f) return Vector3(fx / len * 2.6f, fy, fz / len * 2.6f);
	if (me > 0) return Vector3(0, fy, 0);
	if (!gen->has_liquid || y > SEA || y < SEA - 40 || gen->kind == STATION) return Vector3();
	// Natural water: look around for its shape. Water that reaches far along one line only is a channel.
	const int N = 8;
	float reach[N];
	float longest = 0, all = 0;
	int best = 0;
	auto wet = [&](double px, double pz) { return pz >= 0 && pz < gen->D && gen->height_f(gen->wrap ? imod(int(std::floor(px)), gen->W) : int(px), int(std::floor(pz))) < float(SEA) - 0.5f; };
	for (int i = 0; i < N; i++) {
		double a = i * 3.14159265358979 / N, c = std::cos(a), s = std::sin(a);
		int n = 0;
		for (int side = -1; side <= 1; side += 2)
			for (int d = 6; d <= 48; d += 6) {
				if (!wet(x + c * d * side, z + s * d * side)) break;
				n++;
			}
		reach[i] = float(n);
		all += n;
		if (n > longest) { longest = float(n); best = i; }
	}
	float across = reach[(best + N / 2) % N];
	float narrow = clampf((longest - across - 3.0f) / 7.0f, 0.0f, 1.0f) * clampf((9.0f - across) / 5.0f, 0.0f, 1.0f);
	float t = float(SEA - y), calm = 1.0f - smooth(6.0f, 30.0f, t) * 0.7f;
	if (narrow > 0.05f) {
		// Weighted direction, then downhill at a large scale decides which end is the mouth.
		double a = best * 3.14159265358979 / N, vx = std::cos(a), vz = std::sin(a);
		double sx = 0, sz = 0;
		for (int i = 0; i < N; i++) {
			double b = i * 3.14159265358979 / N, cx = std::cos(b), cz = std::sin(b), w = std::pow(reach[i] / std::max(1.0f, longest), 4.0);
			if (cx * vx + cz * vz < 0) { cx = -cx; cz = -cz; }
			sx += cx * w; sz += cz * w;
		}
		double l = std::sqrt(sx * sx + sz * sz);
		vx = sx / l; vz = sz / l;
		int gx = int(std::floor(x / 512.0)) * 512 + 256, gz = std::min(gen->D - 1, int(std::floor(z / 512.0)) * 512 + 256);
		auto far_h = [&](int ox, int oz) { return gen->height_f(gen->wrap ? imod(gx + ox, gen->W) : gx + ox, std::max(0, std::min(gen->D - 1, gz + oz))); };
		double dx = far_h(-700, 0) - far_h(700, 0), dz = far_h(0, -700) - far_h(0, 700);
		if (dx * vx + dz * vz < 0 || (dx == 0 && dz == 0 && vx + vz * 0.3 < 0)) { vx = -vx; vz = -vz; }
		float sp = (1.2f + 1.0f * (1.0f - across / 9.0f)) * narrow * calm;
		return Vector3(float(vx) * sp, 0, float(vz) * sp);
	}
	// Open sea: broad bands, stronger away from the shore, turning slowly from place to place.
	auto pot = [&](double px, double pz) { return gen->n2(px, pz, 768, 91) + 0.5f * gen->n2(px, pz, 256, 92); };
	float e = 24.0f;
	float cx = (pot(x, z + e) - pot(x, z - e)), cz = -(pot(x + e, z) - pot(x - e, z));
	float l = std::sqrt(cx * cx + cz * cz);
	if (l < 1e-5f) return Vector3();
	float open = clampf(all / float(N * 14), 0.0f, 1.0f);
	float sp = std::min(1.8f, l * l * 9.0f + 0.12f) * open * open * calm;
	return Vector3(cx / l * sp, 0, cz / l * sp);
}

// ---- what the server tells a client
// Writes a block somebody else changed. Kept even when that column is not loaded yet, so nothing is lost.
void GlobeWorld::remote_block(int64_t x64, int y, int64_t z64, int id) {
	int x = wrapx(x64), z = int(z64);
	if (y < 0 || y >= WH || z < 0 || z >= gen->D || id < 0 || id >= int(REG.d.size())) return;
	const Column *c = col(x, z);
	if (c && c->get(x & 31, y, z & 31) == id) {
		auto e = edits.find(ck(x >> 5, z >> 5));
		if (e != edits.end()) { auto o = e->second.find(uint32_t(sidx(x & 31, y, z & 31))); if (o != e->second.end()) o->second = uint16_t(id); }
		return;
	}
	edits[ck(x >> 5, z >> 5)][uint32_t(sidx(x & 31, y, z & 31))] = uint16_t(id);
	if (c) write(x, y, z, uint16_t(id));
}
// Replaces everything known about the changes in one column. Blocks no longer in the list go back to nature.
void GlobeWorld::set_edits(int cx, int cz, const PackedInt32Array &p) {
	uint64_t k = ck(cx, cz);
	auto it = edits.find(k);
	if (it != edits.end() && !it->second.empty()) {
		std::unordered_set<uint32_t> now;
		for (int i = 0; i + 1 < p.size(); i += 2) now.insert(uint32_t(p[i]));
		std::vector<uint32_t> gone;
		for (auto &e : it->second) if (!now.count(e.first)) gone.push_back(e.first);
		if (!gone.empty() && cols.count(k)) {
			int wx = imod(cx, gen->W / CS);
			ColPtr base = base_column(cx, cz);
			for (uint32_t ix : gone) write(wx * CS + int(ix & 31), int(ix >> 10), cz * CS + int((ix >> 5) & 31), base->get(ix & 31, ix >> 10, (ix >> 5) & 31));
		}
		for (uint32_t ix : gone) it->second.erase(ix);
	}
	apply_edits(cx, cz, p, false);
}

#define B(name, ...) ClassDB::bind_method(D_METHOD(#name, ##__VA_ARGS__), &GlobeWorld::name)
void GlobeWorld::_bind_methods() {
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("set_blocks", "defs"), &GlobeWorld::set_blocks);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("set_save_ids", "ids", "also"), &GlobeWorld::set_save_ids, DEFVAL(PackedInt32Array()));
	B(configure, "cfg"); B(get_block, "x", "y", "z"); B(set_block, "x", "y", "z", "id"); B(is_loaded, "x", "z");
	B(ensure, "cx", "cz"); B(request, "cx", "cz"); B(poll); B(unload, "cx", "cz", "drop_edits"); B(loaded_columns);
	B(apply_edits, "cx", "cz", "pairs", "saved_ids"); B(get_edits, "cx", "cz", "saved_ids"); B(edit_count, "cx", "cz"); B(take_dirty);
	B(current, "x", "y", "z"); B(remote_block, "x", "y", "z", "id"); B(set_edits, "cx", "cz", "pairs");
	B(set_kept, "cx", "cz", "bytes", "saved_ids"); B(get_kept, "cx", "cz"); B(land, "cx", "cz");
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("kept_ok", "bytes"), &GlobeWorld::kept_ok);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("land_code"), &GlobeWorld::land_code);
	B(regrow, "x", "z", "rmin", "rmax", "ids"); B(height, "x", "z"); B(biome, "x", "z"); B(top_y, "x", "z"); B(sky_open, "x", "y", "z");
	B(move, "ox", "oz", "pos", "half", "height", "motion"); B(overlaps, "ox", "oz", "pos", "half", "height");
	B(raycast, "ox", "oz", "from", "dir", "len", "liquids"); B(tick_fluids, "budget"); B(map_image, "w", "h"); B(map_tile, "cx", "cz");
	B(set_render, "scenario", "materials"); B(set_origin, "x", "z"); B(update_view, "pos", "radius", "lod_radius", "near", "budget_us");
	B(places); B(clear_render); B(stats); B(bench, "cx", "cz", "n");
}
} // namespace globe
