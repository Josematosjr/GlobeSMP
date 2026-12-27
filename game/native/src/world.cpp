#include "world.h"
#include "worldgen_config.h"
#include "kept.h"
#ifdef GLOBE_DEV
#include "devview.h"
#endif
#include <array>
#include <godot_cpp/classes/file_access.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
#include <godot_cpp/variant/aabb.hpp>

using namespace godot;
namespace globe {

Registry REG;

// ---------------------------------------------------------------- worker pool
int Pool::share = 1;
Pool &Pool::get() { static Pool *p = new Pool; p->start(); return *p; }
void Pool::start() {
	if (!t.empty() || stop) return;
	int n = std::min(workers(), 8);
	for (int i = 0; i < n; i++)
		t.emplace_back([this] {
			step_back();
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
// Is a side of the cell (0 east, 1 top, 2 south) closed by these boxes, all but a quarter of it?
static bool closes(const std::vector<Box> &boxes, int axis) {
	const int u = axis == 0 ? 2 : 0, v = axis == 1 ? 2 : 1;
	int n = 0;
	for (int a = 0; a < 16; a++)
		for (int b = 0; b < 16; b++)
			for (const Box &o : boxes) {
				const float p = (a + 0.5f) / 16.0f, q = (b + 0.5f) / 16.0f;
				if (o.solid && p > o.lo[u] && p < o.hi[u] && q > o.lo[v] && q < o.hi[v]) { n++; break; }
			}
	return n >= 192;
}

void GlobeWorld::set_blocks(const Array &defs) {
	REG.d.assign(defs.size(), BlockDef());
	for (int i = 0; i < defs.size(); i++) {
		Dictionary d = defs[i];
		BlockDef &b = REG.d[i];
		b.shape = uint8_t(int(d.get("shape", 0)));
		b.solid = d.get("solid", false);
		b.opaque = d.get("opaque", false);
		b.window = d.get("window", false);
		b.sky_block = d.get("sky_block", false);
		b.made = d.get("made", false);
		b.cover = b.shut = b.shape == SHAPE_CUBE && b.solid;
		b.cover = b.cover && !bool(d.get("leaky", false));
		b.falls = d.get("falls", false);
		b.wet = d.get("wet", false);
		b.wood = uint8_t(int(d.get("wood", 0)));
		b.light = uint8_t(int(d.get("light", 0)));
		b.level = uint8_t(int(d.get("level", 0)));
		b.top = U(d, "top"); b.side = U(d, "side"); b.bottom = U(d, "bottom"); b.edge = U(d, "edge");
		b.ground = d.get("ground", false);
		Color c = d.get("color", Color(1, 0, 1));
		b.r = uint8_t(c.r * 255); b.g = uint8_t(c.g * 255); b.b = uint8_t(c.b * 255);
		if (b.shape == SHAPE_LIQUID && b.level < 8) REG.water[b.level] = uint16_t(i);
		if (b.shape != SHAPE_MODEL) continue;
		b.dim = d.get("dim", false); b.pass = d.get("pass", false); b.step = d.get("step", false); b.cut = d.get("cut", false); b.clear = d.get("clear", false); b.thin = d.get("thin", false);
		b.join_solid = d.get("join_solid", false); b.join_turn = d.get("join_turn", false); b.look = d.get("look", false); b.weak = d.get("weak", false);
		b.join = U(d, "join"); b.model = U(d, "model");
		b.turn = uint8_t(int(d.get("turn", 0)) & 3);
		b.tint[0] = uint32_t(int64_t(d.get("tint", 0xFFFFFF))); b.tint[1] = uint32_t(int64_t(d.get("tint2", 0xFFFFFF)));
		const PackedFloat32Array q = d.get("boxes", PackedFloat32Array()); // lo, hi, need, not, solid
		for (int k = 0; k + 8 < q.size(); k += 9) {
			Box o;
			float x0 = q[k], z0 = q[k + 2], x1 = q[k + 3], z1 = q[k + 5];
			turn_point(x0, z0, b.turn);
			turn_point(x1, z1, b.turn);
			o.lo[0] = std::min(x0, x1); o.hi[0] = std::max(x0, x1);
			o.lo[1] = q[k + 1]; o.hi[1] = q[k + 4];
			o.lo[2] = std::min(z0, z1); o.hi[2] = std::max(z0, z1);
			o.need = turn_faces(uint8_t(int(q[k + 6])), b.turn); o.not_ = turn_faces(uint8_t(int(q[k + 7])), b.turn);
			o.solid = q[k + 8] > 0;
			b.boxes.push_back(o);
		}
		if (!b.solid) continue;
		b.cover = closes(b.boxes, 1) && !bool(d.get("leaky", false));
		b.shut = b.dim || b.cover || closes(b.boxes, 0) || closes(b.boxes, 2);
		b.sky_block = b.cover && b.dim; // a roof of slabs or stairs makes a room as dark as one of full blocks
	}
}
// Shapes of furniture and doors: [{parts: [{need, not, pos, nor, col, tint}]}], three corners per triangle. The alpha of
// col is the material, tint says which corners take the block's own colours.
void GlobeWorld::set_models(const Array &list) {
	REG.models.assign(list.size(), nullptr);
	for (int i = 0; i < list.size(); i++) {
		auto m = std::make_shared<ModelDef>();
		const Array parts = Dictionary(list[i]).get("parts", Array());
		for (int k = 0; k < parts.size(); k++) {
			const Dictionary d = parts[k];
			const PackedVector3Array v = d["pos"], n = d["nor"];
			const PackedColorArray c = d["col"];
			const PackedByteArray t = d["tint"];
			ModelDef::Part p;
			p.need = uint8_t(int(d.get("need", 0)));
			p.not_ = uint8_t(int(d.get("not", 0)));
			for (int j = 0; j < v.size(); j++) {
				ModelDef::Corner q;
				for (int a = 0; a < 3; a++) {
					q.p[a] = v[j][a];
					q.n[a] = int8_t(std::lround(n[j][a] * 127.0f));
					q.rgb[a] = uint8_t(clampf(c[j][a], 0, 1) * 255.0f + 0.5f);
				}
				q.kind = uint8_t(clampf(c[j].a, 0, 1) * 255.0f + 0.5f);
				q.tint = t[j];
				int at = -1; // corners of one flat face are shared
				for (int b = int(p.v.size()) - 1; b >= 0 && b >= int(p.v.size()) - 24 && at < 0; b--) if (memcmp(&p.v[b], &q, sizeof(q)) == 0) at = b;
				if (at < 0) { at = int(p.v.size()); p.v.push_back(q); }
				p.i.push_back(at);
			}
			m->parts.push_back(std::move(p));
		}
		REG.models[i] = m;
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
	auto g = make_generator(c);
	built = nullptr;
	for (auto &b : g->builders) if (auto p = std::dynamic_pointer_cast<PlaceBuilder>(b)) built = p;
	gen = g;
	origins.clear();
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
	if (!drawing()) return;
	const BlockDef &a = REG[old], &b = REG[id];
	bool lit = a.light != b.light || a.opaque != b.opaque || a.sky_block != b.sky_block;
	if (lit) relook(k, y >> 5, a.opaque != b.opaque);
	mark(x, y, z, lit ? PAD : 1);
}
void GlobeWorld::mark(int x, int y, int z, int rad) {
	if (rcols.empty()) return;
	stale = true;
	for (int cz = (z - rad) >> 5; cz <= (z + rad) >> 5; cz++)
		for (int cx = (x - rad) >> 5; cx <= (x + rad) >> 5; cx++) {
			auto it = rcols.find(ck(cx, cz));
			if (it == rcols.end()) continue;
			for (int sy = std::max(0, y - rad) >> 5; sy <= std::min(WH - 1, y + rad) >> 5; sy++) {
				ChunkR &c = it->second.sec[sy];
				if (!c.want || c.dirty) continue; // never drawn, or already on the list
				c.dirty = true;
				dirty_secs.push_back(it->first);
				dirty_secs.push_back(uint64_t(sy));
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
	auto before = edits.find(k);
	if (before == edits.end() || before->second.empty()) remember(k, cols[k]); // still as it was made, and somebody will ask for that
	last_natural = natural(x, y, z);
	edits[k][uint32_t(sidx(x & 31, y, z & 31))] = uint16_t(id);
	dirty_cols.insert(k);
	auto g = grown.find(k);
	if (g != grown.end() && g->second.erase(uint32_t(sidx(x & 31, y, z & 31)))) grown_dirty.insert(k);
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
	origins.clear();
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
static PackedByteArray saved_form(const Column &c) {
	thread_local std::vector<uint16_t> all(size_t(CS) * CS * WH);
	for (int s = 0; s < SECS; s++) {
		uint16_t *to = &all[size_t(s) * CS * CS * CS];
		c.sec[s]->unpack(to);
		for (int i = 0; i < CS * CS * CS; i++) if (to[i] < REG.to_save.size()) to[i] = REG.to_save[to[i]];
	}
	const uint16_t *from = all.data();
	std::vector<uint8_t> b = kept::encode([from](int x, int y, int z) { return from[x | z << 5 | y << 10]; });
	PackedByteArray out;
	out.resize(b.size());
	memcpy(out.ptrw(), b.data(), b.size());
	return out;
}
// What the generator of this version makes here, without player changes, in the form that is stored.
PackedByteArray GlobeWorld::land(int cx, int cz) const {
	return saved_form(*gen->generate(wrap_col(cx), cz, nullptr));
}
// The same, made (or taken from what is loaded) and packed by the worker threads. The answers come with take_land(): [cx, cz, packed bytes, ...].
void GlobeWorld::ask_land(int cx, int cz, bool soon) {
	uint64_t k = ck(cx, cz);
	if (!land_asked.insert(k).second) return;
	auto g = gen; auto s = sh;
	int wx = wrap_col(cx);
	// Land that is loaded and as nature made it is what the generator would make again.
	ColPtr had;
	auto c = cols.find(k);
	auto e = edits.find(k);
	if (c != cols.end() && !kept.count(k) && (e == edits.end() || e->second.empty())) had = c->second;
	Pool::get().push([g, s, k, wx, cz, had] {
		PackedByteArray p = saved_form(had ? *had : *g->generate(wx, cz, nullptr)).compress(FileAccess::COMPRESSION_GZIP);
		std::lock_guard<std::mutex> l(s->m);
		s->lands.emplace_back(k, p);
	}, soon);
}
Array GlobeWorld::take_land() {
	Array out;
	if (land_asked.empty()) return out;
	std::vector<std::pair<uint64_t, PackedByteArray>> done;
	{ std::lock_guard<std::mutex> l(sh->m); done.swap(sh->lands); }
	for (auto &d : done) {
		land_asked.erase(d.first);
		out.push_back(int(d.first >> 32));
		out.push_back(int(int32_t(d.first & 0xFFFFFFFF)));
		out.push_back(d.second);
	}
	return out;
}
void GlobeWorld::set_share(int games) { Pool::share = std::max(1, games); }
#ifndef LAND_CODE
#define LAND_CODE "unknown"
#endif
String GlobeWorld::land_code() { return LAND_CODE; }

void GlobeWorld::ensure(int cx, int cz) {
	uint64_t k = ck(cx, cz);
	if (cols.count(k)) return;
	auto e = edits.find(k);
	bool changed = e != edits.end() && !e->second.empty();
	if (!kept.count(k)) cols[k] = gen->generate(wrap_col(cx), cz, changed ? &e->second : nullptr);
	else {
		ColPtr c = base_column(cx, cz);
		cols[k] = changed ? with_edits(c, e->second) : c;
	}
	if (drawing()) { looks[k] = look_at(*cols[k]); stale = true; }
}
void GlobeWorld::request(int cx, int cz) {
	uint64_t k = ck(cx, cz);
	if (cols.count(k) || asked.count(k)) return;
	asked.insert(k);
	gen_inflight++;
	auto g = gen; auto s = sh;
	int wx = wrap_col(cx);
	KeptPtr kp = find_kept(k);
	bool look = drawing();
	Pool::get().push([g, s, k, wx, cz, kp, look] {
		Fresh f;
		f.key = k;
		f.col = make_base(*g, wx, cz, kp);
		if (look) f.look = look_at(*f.col);
		std::lock_guard<std::mutex> l(s->m);
		s->cols.push_back(std::move(f));
	});
}
// Moves finished columns into the world. Edits are applied here, so edits that arrive while a column
// is still being generated are never lost.
PackedInt32Array GlobeWorld::poll() {
	PackedInt32Array out;
	std::vector<Fresh> done;
	{ std::lock_guard<std::mutex> l(sh->m); done.swap(sh->cols); }
	for (auto &p : done) {
		gen_inflight--;
		if (!asked.erase(p.key) || cols.count(p.key)) continue;
		int cx = int(p.key >> 32), cz = int(int32_t(p.key & 0xFFFFFFFF));
		bool changed = false;
		if (kept_late.erase(p.key)) { p.col = base_column(cx, cz); changed = true; }
		auto e = edits.find(p.key);
		if (e != edits.end() && !e->second.empty()) { p.col = with_edits(p.col, e->second); changed = true; }
		cols[p.key] = p.col;
		if (p.look) {
			if (changed) p.look = look_at(*p.col);
			looks[p.key] = p.look;
			stale = true;
		}
		out.push_back(cx);
		out.push_back(cz);
	}
	return out;
}
void GlobeWorld::unload(int cx, int cz, bool drop) {
	uint64_t k = ck(cx, cz);
	cols.erase(k);
	looks.erase(k);
	asked.erase(k);
	if (drop) { edits.erase(k); dirty_cols.erase(k); }
}
// For the server: loads the land around these columns [cx, cz, ...] and lets go of all other land, except the columns in "also".
void GlobeWorld::look_after(const PackedInt32Array &centres, int r, const PackedInt32Array &also) {
	std::unordered_set<uint64_t> want;
	for (int i = 0; i + 1 < also.size(); i += 2) want.insert(ck(also[i], also[i + 1]));
	for (int i = 0; i + 1 < centres.size(); i += 2)
		for (int z = centres[i + 1] - r; z <= centres[i + 1] + r; z++)
			for (int x = centres[i] - r; x <= centres[i] + r; x++)
				if (want.insert(ck(x, z)).second) request(x, z);
	if (cols.size() <= want.size() + 40) return;
	std::vector<uint64_t> out;
	for (auto &c : cols) if (!want.count(c.first)) out.push_back(c.first);
	for (uint64_t k : out) unload(int(k >> 32), int(int32_t(k & 0xFFFFFFFF)), false);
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
	if (live && p.size() > 32) { // many at once: rebuild the column a single time
		std::vector<uint16_t> b(size_t(CS) * CS * WH);
		ColPtr c = cols[k];
		for (int s = 0; s < SECS; s++) c->sec[s]->unpack(&b[size_t(s) * CS * CS * CS]);
		for (int i = 0; i + 1 < p.size(); i += 2) {
			uint32_t ix = uint32_t(d[i]);
			int id = d[i + 1];
			if (saved) id = id < int(REG.from_save.size()) ? REG.from_save[id] : 0;
			if (ix >= b.size() || id >= int(REG.d.size())) continue;
			e[ix] = uint16_t(id);
			if (b[ix] == id) continue;
			b[ix] = uint16_t(id);
			mark(wx * CS + int(ix & 31), int(ix >> 10), cz * CS + int((ix >> 5) & 31), PAD);
		}
		cols[k] = gen->finish(b);
		if (drawing()) { looks[k] = look_at(*cols[k]); stale = true; }
		return;
	}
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
// Puts single places [x, y, z, ...] back to how the land was made. Returns what changed: [x, y, z, id, ...].
PackedInt32Array GlobeWorld::restore(const PackedInt32Array &at) {
	PackedInt32Array out;
	std::unordered_map<uint64_t, ColPtr> bases;
	for (int i = 0; i + 2 < at.size(); i += 3) {
		const int x = wrapx(at[i]), y = at[i + 1], z = at[i + 2];
		if (y < 0 || y >= WH || z < 0 || z >= gen->D) continue;
		const uint64_t k = ck(x >> 5, z >> 5);
		if (!cols.count(k)) continue;
		ColPtr &base = bases[k];
		if (!base) base = base_column(x >> 5, z >> 5);
		const uint16_t id = base->get(x & 31, y, z & 31);
		if (!id || get_block(x, y, z) == id) continue;
		edits[k].erase(uint32_t(sidx(x & 31, y, z & 31)));
		dirty_cols.insert(k);
		write(x, y, z, id);
		out.push_back(x); out.push_back(y); out.push_back(z); out.push_back(id);
	}
	return out;
}
// The boulders, rocks, trees and bushes the tutorial needs around this crash site, as the land was made: [x, y, z, id, ...].
PackedInt32Array GlobeWorld::starter(int64_t sx, int64_t sz) const {
	return starter_of(*gen, kept_around(sx, sz), sx, sz);
}
// The stored land that a site may stand on, for a worker thread.
std::unordered_map<uint64_t, GlobeWorld::KeptPtr> GlobeWorld::kept_around(int64_t sx, int64_t sz) const {
	std::unordered_map<uint64_t, KeptPtr> out;
	constexpr int R = StarterPlans::MID + 8;
	for (int cz = int(sz - R) >> 5; cz <= int(sz + R) >> 5; cz++)
		for (int cx = int(sx - R) >> 5; cx <= int(sx + R) >> 5; cx++)
			if (KeptPtr p = find_kept(ck(cx, cz))) out[ck(cx, cz)] = p;
	return out;
}
// The same list, made by the worker threads: it takes a tenth of a second. It comes with take_starters(): [x, z, list, ...].
void GlobeWorld::ask_starter(int64_t sx, int64_t sz) {
	auto g = gen; auto s = sh;
	auto kp = kept_around(sx, sz);
	Pool::get().push([g, s, kp, sx, sz] {
		PackedInt32Array l = starter_of(*g, kp, sx, sz);
		std::lock_guard<std::mutex> lock(s->m);
		s->starters.push_back({ sx, sz, l });
	}, true);
}
Array GlobeWorld::take_starters() {
	Array out;
	std::lock_guard<std::mutex> l(sh->m);
	for (auto &d : sh->starters) { out.push_back(std::get<0>(d)); out.push_back(std::get<1>(d)); out.push_back(std::get<2>(d)); }
	sh->starters.clear();
	return out;
}
PackedInt32Array GlobeWorld::starter_of(const Generator &g, const std::unordered_map<uint64_t, KeptPtr> &kp, int64_t sx, int64_t sz) {
	PackedInt32Array out;
	const Generator *gen = &g;
	if (!gen->starters || !gen->s_iron) return out;
	auto wrapx = [&](int64_t x) { return int(((x % g.W) + g.W) % g.W); };
	std::unordered_map<uint64_t, ColPtr> bases;
	std::unordered_set<uint64_t> seen;
	auto plan = gen->starters->at(*gen, wrapx(sx), int(sz));
	for (const StarterPlans::Spot &s : *plan) {
		const bool tree = s.what == StarterPlans::TREE, food = s.what == StarterPlans::FOOD;
		const int r = tree ? 6 : (food ? 0 : 2);
		for (int dz = -r; dz <= r; dz++)
			for (int dx = -r; dx <= r; dx++) {
				const int x = wrapx(sx + s.x + dx), z = int(sz) + s.z + dz;
				if (z < 0 || z >= gen->D) continue;
				const uint64_t k = uint64_t(uint32_t(x >> 5)) << 32 | uint32_t(z >> 5);
				ColPtr &base = bases[k];
				if (!base) {
					auto st = kp.find(k);
					base = make_base(g, x >> 5, z >> 5, st == kp.end() ? nullptr : st->second);
				}
				for (int y = tree || food ? s.h + 1 : s.h; y <= s.h + (tree ? 16 : (food ? 1 : 3)) && y < WH; y++) {
					const uint16_t id = base->get(x & 31, y, z & 31);
					if (!id || REG[id].shape == SHAPE_LIQUID || (tree && id != gen->s_log && id != gen->s_leaves) || (food && id != gen->s_food)) continue;
					if (!seen.insert(uint64_t(x) << 32 | uint32_t(z) << 8 | uint32_t(y)).second) continue;
					out.push_back(x); out.push_back(y); out.push_back(z); out.push_back(id);
				}
			}
	}
	return out;
}
// Those of the listed blocks [x, y, z, id, ...] that are not there now, in loaded land.
PackedInt32Array GlobeWorld::missing(const PackedInt32Array &list) const {
	PackedInt32Array out;
	for (int i = 0; i + 3 < list.size(); i += 4) {
		const int id = get_block(list[i], list[i + 1], list[i + 2]);
		if (id >= 0 && id != list[i + 3]) for (int k = 0; k < 4; k++) out.push_back(list[i + k]);
	}
	return out;
}
// Where this block is in loaded land, from one corner to the other: [x, y, z, ...]. For checks; whole sections without it cost nothing.
PackedInt32Array GlobeWorld::find_block(const Vector3i &a, const Vector3i &b, int id) const {
	PackedInt32Array out;
	for (int z = a.z; z <= b.z; z++)
		for (int x = a.x; x <= b.x; x++) {
			const Column *c = col(wrapx(x), z);
			if (!c) continue;
			for (int y = std::max(0, a.y); y <= std::min(WH - 1, b.y); y++) {
				const Section &s = *c->sec[y >> 5];
				if (s.wide.empty() && (s.idx.empty() ? s.uniform != id : std::find(s.pal.begin(), s.pal.end(), uint16_t(id)) == s.pal.end())) { y |= CS - 1; continue; }
				if (s.get(sidx(x & 31, y & 31, z & 31)) == id) { out.push_back(x); out.push_back(y); out.push_back(z); }
			}
		}
	return out;
}
double GlobeWorld::height(int64_t x, int64_t z) const {
	int wx = wrapx(x);
	float h = gen->height_f(wx, int(z));
	std::vector<Over> overs;
	gen->gather(wx, int(z), wx, int(z), overs);
	for (const Over &o : overs) {
		int bot, top;
		if (o.kind == O_DOME && gen->over_at(o, wx, int(z), int(h), bot, top)) h = std::max(h, float(top));
	}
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
int GlobeWorld::biome(int64_t x, int64_t z) const { return gen->empty() ? 0 : gen->biome_at(wrapx(x), int(z)); }
// The same questions as biome, height and top_y for somebody at height y: under a sea of clouds the answers are about the ground
// down there, not about the island far above. On all other worlds y changes nothing.
static bool under(const Generator &g, double y) { return g.kind == SKY && y < GLOW_AT + 6; }
int GlobeWorld::biome_at(int64_t x, int64_t z, double y) const { return under(*gen, y) ? sky_biome(*gen, wrapx(x), int(std::min<int64_t>(gen->D - 1, std::max<int64_t>(0, z))), true) : biome(x, z); }
double GlobeWorld::height_at(int64_t x, int64_t z, double y) const {
	if (!under(*gen, y)) return height(x, z);
	SkyCol c;
	sky_low(*gen, wrapx(x), int(std::min<int64_t>(gen->D - 1, std::max<int64_t>(0, z))), c);
	return std::floor(c.low);
}
int GlobeWorld::top_at(int64_t x, int64_t z, double y) const { return under(*gen, y) ? floor_y(x, GLOW_AT + 5, z) : top_y(x, z); }
// The first solid block straight down from y, or -1 if the land there isn't loaded.
int GlobeWorld::floor_y(int64_t x, int y, int64_t z) const {
	const Column *c = col(wrapx(x), int(z));
	if (!c) return -1;
	for (y = std::min(y, WH - 1); y > 0; y--) if (REG[c->get(int(x & 31), y, int(z & 31))].solid) return y;
	return 0;
}
// Waterfalls that leave floating islands: x, height, z, the way they go (x and z), half their width and how far down they reach.
PackedFloat32Array GlobeWorld::sky_falls(double x, double z, double r) const {
	PackedFloat32Array out;
	if (gen->kind != SKY) return out;
	std::vector<SkyFall> v;
	globe::sky_falls(*gen, x, z, float(r), v);
	for (const SkyFall &f : v) for (float k : { float(f.x), f.top, float(f.z), f.ux, f.uz, f.wide, f.bottom }) out.push_back(k);
	return out;
}
// Winds that rise from the storm ground: x, the ground there, z, and how far up they carry.
PackedFloat32Array GlobeWorld::sky_vents(double x, double z, double r) const {
	PackedFloat32Array out;
	if (gen->kind != SKY) return out;
	std::vector<SkyVent> v;
	globe::sky_vents(*gen, x, z, float(r), v);
	for (const SkyVent &f : v) for (float k : { float(f.x), f.low, float(f.z), f.high }) out.push_back(k);
	return out;
}
// The asteroids of a belt: x, y, z, radius, kind, height of the level ground on top (0: none), crystals inside.
PackedFloat32Array GlobeWorld::rocks() const {
	PackedFloat32Array out;
	for (const Rock &r : gen->rocks) for (float v : { r.x, r.y, r.z, r.r, float(r.kind), r.flat < 900 ? r.y + r.flat : 0.0f, float(r.hollow) }) out.push_back(v);
	return out;
}
int GlobeWorld::cave_at(int64_t x, int y, int64_t z) const {
	if (gen->empty()) return 0;
	const int wx = wrapx(x);
	for (uint16_t i : gen->feat_at.at(wx, int(z))) { // the great halls first
		const Feat &f = gen->feats[i];
		if ((f.kind != F_CAVERN && !under_ground(f.kind)) || std::abs(float(y - f.y)) > (f.kind == F_HEART ? f.r : f.H) + 8) continue;
		const float dx = float(std::remainder(double(wx - f.x), double(gen->W))), dz = float(z - f.z);
		if (dx * dx + dz * dz < f.r * f.r * 1.2f) return f.c ? f.c : f.a;
	}
	const CaveDef *c = gen->cave_style(wx, int(z));
	if (!c || y < c->lo || y > c->hi) return 0;
	return c->floor ? c->floor : (c->ceil ? c->ceil : (c->floor2 ? c->floor2 : c->ceil2));
}
// The hidden places (see secrets.h) within r blocks: which one of the world's list, x, y, z, size, for each.
PackedInt32Array GlobeWorld::hidden_near(int64_t x, int64_t z, int r) const {
	PackedInt32Array out;
	if (gen->kind == STATION) return out;
	auto add = [&](const Feat &f) {
		const double dx = std::remainder(double(wrapx(x) - f.x), double(gen->W)), dz = double(z - f.z);
		if (f.kind < F_GIANT || dx * dx + dz * dz > double(r) * r) return;
		const int parts[5] = { f.hidden, f.x, f.y ? f.y : int(f.base), f.z, int(f.r) };
		for (int v : parts) out.push_back(v);
	};
	if (r <= 64) { for (uint16_t i : gen->feat_at.at(wrapx(x), int(z))) add(gen->feats[i]); } // everything reaches its own cell and its neighbours
	else for (const Feat &f : gen->feats) add(f);
	return out;
}
int GlobeWorld::top_y(int64_t x, int64_t z) const {
	const Column *c = col(wrapx(x), int(z));
	if (!c) return -1;
	for (int y = WH - 1; y > 0; y--) if (REG[c->get(int(x & 31), y, int(z & 31))].solid) return y;
	return 0;
}
// For rain: the first free height above every one of n by n columns of blocks, for somebody at height y. 0 where nothing is loaded.
PackedByteArray GlobeWorld::roofs(int64_t x, int64_t z, int n, int y) const {
	PackedByteArray out;
	out.resize(int64_t(n) * n);
	uint8_t *o = out.ptrw();
	const Column *c = nullptr;
	int64_t cx = INT64_MIN, cz = 0;
	for (int64_t j = z; j < z + n; j++)
		for (int64_t i = x; i < x + n; i++) {
			if (!c || (i >> 5) != cx || (j >> 5) != cz) { c = col(wrapx(i), int(j)); cx = i >> 5; cz = j >> 5; }
			int at = int(i & 31) + int(j & 31) * CS;
			int wet = c ? c->liq_top[at] : 0;
			if (y < GLOW_AT && wet >= GLOW_AT) wet = 0; // a lake of the land above
			*o++ = c ? uint8_t(std::min(255, std::max(c->cover(at, y), wet) + 1)) : 0;
		}
	return out;
}
// The room around one spot, or nothing when there is only sky or leaves above it. It walks through the air from there, as far
// as there is a roof overhead: [sides closed by a block, sides open to the outside, closed sides somebody made, pieces of
// furniture, cells]. A room is one when hardly any of its sides are open, see scripts/client/indoors.gd. What is close counts
// most, a side right here 64 times: the porch behind an open door does not make a cabin any less of a room.
PackedInt32Array GlobeWorld::room(int64_t x0, int y0, int64_t z0) const {
	constexpr int R = 16, W = R * 2 + 1, MOST = 5000;
	PackedInt32Array out;
	if (gen->kind == STATION || y0 < 1 || y0 >= WH - 1) return out;
	thread_local std::vector<uint8_t> seen(size_t(W) * W * W);
	thread_local std::vector<int> todo;
	std::fill(seen.begin(), seen.end(), uint8_t(0));
	todo.clear();
	const Column *cs[W * W];
	int roof[W * W]; // the highest block over each column that is no leaf
	for (int k = 0; k < W * W; k++) roof[k] = -1;
	auto under = [&](int dx, int y, int dz) {
		const int k = (dx + R) + (dz + R) * W;
		const int64_t x = x0 + dx, z = z0 + dz;
		if (roof[k] < 0) {
			const Column *c = cs[k] = col(wrapx(x), int(z));
			int t = c ? c->cover(int(x & 31) + int(z & 31) * CS, y0) : 0;
			while (t > 0) { const BlockDef &b = REG[c->get(int(x & 31), t, int(z & 31))]; if (b.cover && b.wood != 2) break; t--; }
			roof[k] = t;
		}
		return roof[k] > y;
	};
	if (!under(0, y0, 0)) return out;
	auto key = [&](int dx, int dy, int dz) { return (dx + R) + (dz + R) * W + (dy + R) * W * W; };
	static const int D[6][3] = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } };
	int closed = 0, open = 0, made = 0, things = 0;
	todo.push_back(key(0, 0, 0));
	seen[todo[0]] = 1;
	size_t ring = 1; // where the cells one step further away begin
	float near = 64.0f;
	for (size_t h = 0; h < todo.size() && h < size_t(MOST) && near >= 1.0f; h++) {
		if (h == ring) { ring = todo.size(); near *= 0.87f; }
		const int each = int(near);
		const int at = todo[h], x = at % W - R, z = at / W % W - R, y = at / (W * W) - R;
		for (auto &d : D) {
			const int a = x + d[0], b = y + d[1], e = z + d[2];
			if (std::abs(a) > R || std::abs(b) > R || std::abs(e) > R || y0 + b < 1 || y0 + b >= WH) continue; // too far to matter
			uint8_t &s = seen[key(a, b, e)];
			if (s == 1) continue;
			const bool in = under(a, y0 + b, e);
			const Column *c = cs[(a + R) + (e + R) * W];
			if (!c) continue;
			const BlockDef &q = REG[c->get(int((x0 + a) & 31), y0 + b, int((z0 + e) & 31))];
			if (!s && q.shape == SHAPE_MODEL && q.made && !q.dim && !q.weak && !q.cut) { things++; s = 2; }
			if (q.shut || q.shape == SHAPE_LIQUID) { closed += each; made += q.made ? each : 0; continue; }
			if (!in) { open += each; continue; }
			s = 1;
			todo.push_back(key(a, b, e));
		}
	}
	for (int v : { closed, open, made, things, int(todo.size()) }) out.push_back(v);
	return out;
}
// How near the land is, for n by n columns of sea: 255 beside it, 0 from five blocks on and on land itself.
PackedByteArray GlobeWorld::shore(int64_t x, int64_t z, int n) const {
	PackedByteArray out;
	out.resize(int64_t(n) * n);
	std::vector<uint8_t> dry(size_t(n) * n);
	const Column *c = nullptr;
	int64_t cx = INT64_MIN, cz = 0;
	for (int j = 0; j < n; j++)
		for (int i = 0; i < n; i++) {
			const int64_t wx = x + i, wz = z + j;
			if (!c || (wx >> 5) != cx || (wz >> 5) != cz) { c = col(wrapx(wx), int(wz)); cx = wx >> 5; cz = wz >> 5; }
			dry[size_t(j) * n + i] = c && c->sky_top[int(wx & 31) + int(wz & 31) * CS] >= SEA; // piers and boats count too
		}
	// steps to the nearest land, forwards and backwards over the picture
	std::vector<uint8_t> far(dry.size());
	for (size_t i = 0; i < far.size(); i++) far[i] = dry[i] ? 0 : 20;
	auto near = [&](int i, int j, int di, int dj) {
		const int a = i + di, b = j + dj;
		if (a < 0 || b < 0 || a >= n || b >= n) return;
		uint8_t &f = far[size_t(j) * n + i];
		f = std::min(f, uint8_t(far[size_t(b) * n + a] + (di && dj ? 3 : 2)));
	};
	for (int j = 0; j < n; j++) for (int i = 0; i < n; i++) { near(i, j, -1, 0); near(i, j, 0, -1); near(i, j, -1, -1); near(i, j, 1, -1); }
	for (int j = n - 1; j >= 0; j--) for (int i = n - 1; i >= 0; i--) { near(i, j, 1, 0); near(i, j, 0, 1); near(i, j, 1, 1); near(i, j, -1, 1); }
	uint8_t *o = out.ptrw();
	for (size_t i = 0; i < far.size(); i++) o[i] = uint8_t(std::max(0, 255 - (far[i] > 1 ? far[i] - 2 : 0) * 28));
	return out;
}
// Places around here that smoke or steam: kind (0 volcano, 1 hot spring, 2 waterfall), x, y, z and size for each.
PackedFloat32Array GlobeWorld::plumes(double x, double z, double r) const {
	PackedFloat32Array out;
	if (gen->empty()) return out;
	if (gen->kind == SKY) { // where falling water reaches the clouds
		std::vector<SkyFall> v;
		globe::sky_falls(*gen, x, z, float(std::min(r, 600.0)), v);
		for (const SkyFall &f : v) for (float k : { 2.0f, float(f.x + f.ux * 9), f.bottom, float(f.z + f.uz * 9), 5.0f + f.wide * 1.5f }) out.push_back(k);
		return out;
	}
	auto add = [&](int kind, double px, double pz, float y, float size) {
		double dx = px - x;
		if (gen->wrap) dx -= std::round(dx / gen->W) * gen->W;
		if (dx * dx + (pz - z) * (pz - z) > r * r) return;
		out.push_back(float(kind)); out.push_back(float(px)); out.push_back(y); out.push_back(float(pz)); out.push_back(size);
	};
	for (const Feat &f : gen->feats) {
		if (std::abs(f.z - z) > r + f.r) continue;
		if (f.kind == F_VOLCANO && !f.sharp) add(0, f.x, f.z, gen->height_f(f.x, f.z), f.r * 0.11f);
		else if (f.kind == F_SPRINGS) add(1, f.x, f.z, gen->height_f(f.x, f.z), f.r * 0.3f);
		else if (f.kind == F_FALLS) { // where the water lands, a little in front of the edge
			const float u = -0.2f * f.r + 4.0f; // see F_FALLS in sculpt
			const int px = int(f.x + u * f.ux), pz = int(f.z + u * f.uz);
			add(2, px, pz, float(std::max(gen->surface(imod(px, gen->W), pz).wet, int16_t(gen->height_f(px, pz)))), std::min(14.0f, f.r * 0.12f));
		}
	}
	constexpr int C = 2048; // the cones of volcanic land, see Generator::volcano
	const int k = int(r / C) + 1, cx = int(std::floor(x / C)), cz = int(std::floor(z / C));
	for (int dz = -k; dz <= k; dz++)
		for (int dx = -k; dx <= k; dx++) {
			const uint32_t q = hash2(imod(cx + dx, gen->W / C), cz + dz, gen->seed ^ 8181u);
			const double px = (cx + dx + 0.25 + 0.5 * h01(mix32(q + 1))) * C, pz = (cz + dz + 0.25 + 0.5 * h01(mix32(q + 2))) * C;
			if (pz < 0 || pz >= gen->D) continue;
			const Surface s = gen->surface(imod(int(px), gen->W), int(pz));
			if (s.volcano == 2) add(0, px, pz, s.h, 26.0f);
		}
	return out;
}
bool GlobeWorld::sky_open(int64_t x, int y, int64_t z) const {
	const Column *c = col(wrapx(x), int(z));
	return !c || c->open(int(x & 31), y, int(z & 31));
}

// What small effects can hang on around here: five numbers each (kind, block, x, y, z). `kinds` says for every block what to look
// for: 1 fire, 2 hot ground under open air, 4 a gem with an open side, 8 leaves with air below, 16 rock that can drip.
// Found by themselves: 32 water at the foot of a fall, 64 water under the open sky. The first four things that stay in one
// place come nearest first; of leaves, ceilings and open water only a few by chance, others with another `luck`. The first five
// numbers are 0, how many leaves, ceilings and waters there are altogether, 0. h: how far up; half of it down.
PackedInt32Array GlobeWorld::spots(int64_t x0, int y0, int64_t z0, int r, int h, const PackedByteArray &kinds, int luck) const {
	constexpr int STAY = 48, SOME = 24;
	struct Hit { int d, kind, id; int64_t x; int y; int64_t z; };
	std::vector<Hit> stay, some[3];
	int seen[3] = { 0, 0, 0 };
	uint32_t dice = mix32(uint32_t(luck) + 77u);
	const int n = int(kinds.size());
	const uint8_t *want = kinds.ptr();
	auto chance = [&](int k, const Hit &q) { // every one of them is as likely to be picked
		dice = mix32(dice + 0x9E3779B1u);
		if (int(some[k].size()) < SOME) some[k].push_back(q);
		else if (const uint32_t at = dice % uint32_t(seen[k] + 1); at < uint32_t(SOME)) some[k][at] = q;
		seen[k]++;
	};
	auto open = [&](int64_t x, int y, int64_t z) { const int b = get_block(x, y, z); return b >= 0 && !REG[b].opaque; };
	const int lo = std::max(2, y0 - h / 2), hi = std::min(WH - 2, y0 + h);
	for (int dz = -r; dz <= r; dz++)
		for (int dx = -r; dx <= r; dx++) {
			if (dx * dx + dz * dz > r * r) continue;
			const int64_t x = x0 + dx, z = z0 + dz;
			const Column *c = col(wrapx(x), int(z));
			if (!c) continue;
			const int i = int(x & 31), j = int(z & 31), top = c->sky_top[i + j * CS];
			int below = c->get(i, lo - 1, j), id = c->get(i, lo, j);
			for (int y = lo; y <= hi; y++) {
				const int above = c->get(i, y + 1, j), k = id < n ? want[id] : 0;
				const Hit q{ dx * dx + dz * dz + (y - y0) * (y - y0), k, id, x, y, z };
				if (k == 1 || (k == 2 && above == 0)) stay.push_back(q);
				else if (k == 4) {
					if (!REG[above].opaque || !REG[below].opaque || open(x + 1, y, z) || open(x - 1, y, z) || open(x, y, z + 1) || open(x, y, z - 1)) stay.push_back(q);
				} else if (k == 8 && below == 0) chance(0, q);
				else if (k == 16 && below == 0 && y < top && c->get(i, y - 2, j) == 0) chance(1, q);
				else if (REG[id].shape == SHAPE_LIQUID) {
					if (above != 0) { below = id; id = above; continue; }
					auto pours = [&](int64_t a, int64_t b) { return REG[std::max(0, get_block(a, y + 1, b))].shape == SHAPE_LIQUID && REG[std::max(0, get_block(a, y + 2, b))].shape == SHAPE_LIQUID; };
					if (pours(x + 1, z) || pours(x - 1, z) || pours(x, z + 1) || pours(x, z - 1)) stay.push_back({ q.d, 32, id, x, y, z });
					else if (y > c->cover_top[i + j * CS]) chance(2, { q.d, 64, id, x, y, z });
				}
				below = id;
				id = above;
			}
		}
	std::sort(stay.begin(), stay.end(), [](const Hit &a, const Hit &b) { return a.d < b.d; });
	PackedInt32Array out;
	int each[33] = {};
	auto put = [&](const Hit &q) { for (int v : { q.kind, q.id, int(q.x), q.y, int(q.z) }) out.push_back(v); };
	for (int v : { 0, seen[0], seen[1], seen[2], 0 }) out.push_back(v);
	for (const Hit &q : stay) if (each[q.kind]++ < STAY) put(q);
	for (auto &l : some) for (const Hit &q : l) put(q);
	return out;
}

// How many blocks of floor somebody standing here can walk, jump or swim to when they can't get away: a hole, a crack or a
// closed cave. 0 when there is a way on (more than `most` blocks, or ground that isn't loaded). Same steps as tools/walk.
int GlobeWorld::pocket(double px, double py, double pz, int most) const {
	auto id = [&](int64_t x, int y, int64_t z) { int b = get_block(x, y, z); return b < 0 ? 0 : b; };
	auto open = [&](int64_t x, int y, int64_t z) { const BlockDef &b = REG[id(x, y, z)]; return !b.solid || b.pass; };
	auto wet = [&](int64_t x, int y, int64_t z) { return REG[id(x, y, z)].shape == SHAPE_LIQUID; };
	auto room = [&](int64_t x, int y, int64_t z) { return y > 0 && y < WH - 1 && open(x, y, z) && open(x, y + 1, z); };
	auto stand = [&](int64_t x, int y, int64_t z) { return room(x, y, z) && (wet(x, y, z) || !open(x, y - 1, z)); };
	const int64_t ox = int64_t(std::floor(px)), oz = int64_t(std::floor(pz));
	std::unordered_set<uint32_t> seen;
	std::vector<uint32_t> todo;
	bool out = false;
	auto add = [&](int64_t x, int y, int64_t z) {
		int64_t dx = x - ox + 2048, dz = z - oz + 2048;
		if (dx < 0 || dz < 0 || dx > 4095 || dz > 4095) { out = true; return; }
		uint32_t k = uint32_t(dx) << 20 | uint32_t(dz) << 8 | uint32_t(y);
		if (seen.insert(k).second) todo.push_back(k);
	};
	auto fall = [&](int64_t x, int y, int64_t z) { // from an open spot down to the floor or the water
		while (y > 1 && !stand(x, y, z)) y--;
		if (stand(x, y, z)) add(x, y, z); else out = true;
	};
	const int y0 = std::clamp(int(std::floor(py + 0.05)), 1, WH - 2);
	for (double a : { -0.29, 0.29 }) for (double b : { -0.29, 0.29 }) { // feet can rest on the edge of a block
		int64_t x = int64_t(std::floor(px + a)), z = int64_t(std::floor(pz + b));
		if (!is_loaded(x, z)) return 0;
		if (stand(x, y0, z)) add(x, y0, z);
	}
	if (todo.empty()) fall(ox, y0, oz);
	static const int DX[4] = { 1, -1, 0, 0 }, DZ[4] = { 0, 0, 1, -1 };
	while (!out && !todo.empty()) {
		uint32_t k = todo.back(); todo.pop_back();
		int64_t x = int64_t(k >> 20) - 2048 + ox, z = int64_t(k >> 8 & 4095) - 2048 + oz;
		int y = int(k & 255);
		for (int i = 0; i < 4; i++) {
			int64_t a = x + DX[i], b = z + DZ[i];
			if (b < 0 || b >= gen->D) continue;
			if (!is_loaded(a, b)) return 0;
			if (room(a, y, b)) fall(a, y, b);
			if (open(x, y + 2, z) && stand(a, y + 1, b)) add(a, y + 1, b);
		}
		if (wet(x, y, z)) for (int t : { y + 1, y - 1 }) if (room(x, t, z) && wet(x, t, z)) add(x, t, z);
		if (int(seen.size()) > most) return 0;
	}
	return out ? 0 : int(seen.size());
}

// The blocks of these kinds that somebody can reach on foot from here, without digging, inside r blocks: [x, y, z, id, ...].
// Steps up one block, drops at most four, and doesn't swim. For the check of the crash sites.
PackedInt32Array GlobeWorld::forage(double px, double py, double pz, int r, const PackedInt32Array &ids) const {
	std::unordered_set<int> want;
	for (int i = 0; i < ids.size(); i++) want.insert(ids[i]);
	const int64_t ox = int64_t(std::floor(px)), oz = int64_t(std::floor(pz));
	auto id = [&](int64_t x, int y, int64_t z) { int b = y < 0 || y >= WH ? 0 : get_block(x, y, z); return b < 0 ? 0 : b; };
	auto open = [&](int64_t x, int y, int64_t z) { const BlockDef &b = REG[id(x, y, z)]; return !b.solid && b.shape != SHAPE_LIQUID; };
	auto room = [&](int64_t x, int y, int64_t z) { return y > 0 && open(x, y, z) && open(x, y + 1, z); };
	auto stand = [&](int64_t x, int y, int64_t z) { return room(x, y, z) && REG[id(x, y - 1, z)].solid; };
	std::unordered_set<uint32_t> seen, found;
	std::vector<uint32_t> todo;
	auto key = [&](int64_t x, int y, int64_t z) { return uint32_t(x - ox + 2048) << 20 | uint32_t(z - oz + 2048) << 8 | uint32_t(y); };
	auto add = [&](int64_t x, int y, int64_t z) {
		if ((x - ox) * (x - ox) + (z - oz) * (z - oz) > int64_t(r) * r) return;
		if (seen.insert(key(x, y, z)).second) todo.push_back(key(x, y, z));
	};
	int y0 = std::clamp(int(std::floor(py + 0.05)), 1, WH - 2);
	while (y0 > 1 && !stand(ox, y0, oz)) y0--;
	add(ox, y0, oz);
	PackedInt32Array out;
	static const int DX[4] = { 1, -1, 0, 0 }, DZ[4] = { 0, 0, 1, -1 };
	while (!todo.empty()) {
		uint32_t k = todo.back(); todo.pop_back();
		int64_t x = int64_t(k >> 20) - 2048 + ox, z = int64_t(k >> 8 & 4095) - 2048 + oz;
		int y = int(k & 255);
		for (int i = 0; i < 4; i++) {
			int64_t a = x + DX[i], b = z + DZ[i];
			if (room(a, y, b)) { for (int d = 0; d <= 4; d++) if (stand(a, y - d, b)) { add(a, y - d, b); break; } }
			else if (open(x, y + 2, z) && stand(a, y + 1, b)) add(a, y + 1, b);
		}
		for (int dy = -1; dy <= 4; dy++) for (int dz = -3; dz <= 3; dz++) for (int dx = -3; dx <= 3; dx++) {
			if (dx * dx + dz * dz + (dy - 1) * (dy - 1) > 14) continue;
			int64_t a = x + dx, b = z + dz;
			int t = id(a, y + dy, b);
			if (!want.count(t) || found.count(key(a, y + dy, b))) continue;
			bool bare = false;
			for (int i = 0; i < 6 && !bare; i++) bare = !REG[id(a + (i == 0) - (i == 1), y + dy + (i == 2) - (i == 3), b + (i == 4) - (i == 5))].opaque;
			if (!bare) continue;
			found.insert(key(a, y + dy, b));
			out.push_back(wrapx(a)); out.push_back(y + dy); out.push_back(int(b)); out.push_back(t);
		}
	}
	return out;
}

// ---------------------------------------------------------------- collision
uint8_t GlobeWorld::links(int64_t x, int y, int64_t z, const BlockDef &d) const {
	static const int O[6][3] = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } };
	return links_of(d, [&](int f) -> const BlockDef & { return def_at(x + O[f][0], y + O[f][1], z + O[f][2]); });
}
int GlobeWorld::links_at(int64_t x, int y, int64_t z) const {
	const BlockDef &d = def_at(x, y, z);
	return d.shape == SHAPE_MODEL ? links(x, y, z, d) : 0;
}
// A guess at the light in one spot, sky and lamps from 0 to 1, for things that stand there only for a moment.
Vector2 GlobeWorld::light_near(int64_t x, int y, int64_t z) const {
	int sky = 0, lamp = 0;
	for (int dy = -7; dy <= 7; dy++)
		for (int dz = -7; dz <= 7; dz++)
			for (int dx = -7; dx <= 7; dx++) {
				const int far_ = std::abs(dx) + std::abs(dy) + std::abs(dz);
				if (far_ > 12) continue;
				if (dy == 0 && 15 - far_ > sky && sky_open(x + dx, y, z + dz)) sky = 15 - far_;
				lamp = std::max(lamp, int(def_at(x + dx, y + dy, z + dz).light) - far_);
			}
	return Vector2(float(sky) / 15.0f, float(lamp) / 15.0f);
}
// Calls f(lo, hi, block, is it part of a model) for everything solid that a body touches, until f returns true.
template <class F> bool GlobeWorld::meet(int64_t bx, int64_t bz, const Vector3 &p, float half, float hgt, F f) const {
	const int fx = int(std::floor(p.x - half)), tx = int(std::floor(p.x + half)), fz = int(std::floor(p.z - half)), tz = int(std::floor(p.z + half)), fy = int(std::floor(p.y)), ty = int(std::floor(p.y + hgt));
	for (int z = fz; z <= tz; z++)
		for (int x = fx; x <= tx; x++) {
			const Column *c = col(wrapx(bx + x), int(bz + z));
			if (!c) continue;
			for (int y = fy - 1; y <= ty; y++) { // a fence reaches into the block above it
				const BlockDef &d = REG[c->get(int((bx + x) & 31), y, int((bz + z) & 31))];
				if (!d.solid) continue;
				if (d.shape != SHAPE_MODEL) {
					if (y >= fy && f(Vector3(float(x), float(y), float(z)), Vector3(float(x + 1), float(y + 1), float(z + 1)), d, false)) return true;
					continue;
				}
				int l = -1;
				for (const Box &b : d.boxes) {
					if (!b.solid) continue;
					const Vector3 lo(x + b.lo[0], y + b.lo[1], z + b.lo[2]), hi(x + b.hi[0], y + b.hi[1], z + b.hi[2]);
					if (lo.x >= p.x + half || hi.x <= p.x - half || lo.z >= p.z + half || hi.z <= p.z - half || lo.y >= p.y + hgt || hi.y <= p.y) continue;
					if (b.need || b.not_) {
						if (l < 0) l = links(bx + x, y, bz + z, d);
						if (!shown(uint8_t(l), b.need, b.not_)) continue;
					}
					if (f(lo, hi, d, true)) return true;
				}
			}
		}
	return false;
}
bool GlobeWorld::overlaps(int64_t bx, int64_t bz, Vector3 p, float half, float hgt) const {
	for (int64_t z = bz + int64_t(std::floor(p.z - half)); z <= bz + int64_t(std::floor(p.z + half)); z++)
		for (int64_t x = bx + int64_t(std::floor(p.x - half)); x <= bx + int64_t(std::floor(p.x + half)); x++) {
			if (!gen->empty() && (z < 0 || z >= gen->D)) return true;
			if (!col(wrapx(x), int(z))) return p.y < WH; // not generated yet: hold still instead of falling through
		}
	return meet(bx, bz, p, half, hgt, [](const Vector3 &, const Vector3 &, const BlockDef &, bool) { return true; });
}
PackedFloat32Array GlobeWorld::move(int64_t bx, int64_t bz, Vector3 pos, float half, float hgt, Vector3 mo) const {
	constexpr float E = 0.001f, STEP = 0.6f;
	Vector3 hit(0, 0, 0);
	float longest = std::max(std::fabs(mo.x), std::max(std::fabs(mo.y), std::fabs(mo.z)));
	int steps = std::min(64, int(std::ceil(longest / 0.45f)));
	Vector3 st = steps ? mo / float(steps) : Vector3();
	// is there something to stand on right below, and is it something with low steps?
	auto footing = [&](const Vector3 &p, float deep, float &top, bool &stairs) {
		top = -1e9f;
		meet(bx, bz, p - Vector3(0, deep, 0), half - E, deep, [&](const Vector3 &, const Vector3 &hi, const BlockDef &d, bool model) {
			if (hi.y > p.y + E) return false;
			if (hi.y > top + E) { top = hi.y; stairs = false; }
			if (hi.y > top - E) stairs = stairs || (model && d.step);
			return false;
		});
		return top > -1e8f;
	};
	float top = 0;
	bool on_stairs = false;
	const bool standing = mo.y <= 0 && footing(pos, 0.02f, top, on_stairs);
	for (int i = 0; i < steps; i++)
		for (int k = 0; k < 3; k++) {
			int a = k == 0 ? 1 : (k == 1 ? 0 : 2);
			if (hit[a] != 0 || st[a] == 0) continue;
			Vector3 np = pos;
			np[a] += st[a];
			if (!overlaps(bx, bz, np, half - E, hgt - E)) { pos = np; continue; }
			bool odd = false, low = true;
			float limit = st[a] < 0 ? -1e9f : 1e9f, high = -1e9f;
			meet(bx, bz, np, half - E, hgt - E, [&](const Vector3 &lo, const Vector3 &hi, const BlockDef &d, bool model) {
				odd = odd || model;
				low = low && (!model || d.step);
				high = std::max(high, hi.y);
				limit = st[a] < 0 ? std::max(limit, hi[a]) : std::min(limit, lo[a]);
				return false;
			});
			if (a != 1 && standing && low && high > pos.y && high - pos.y <= STEP) { // walk up a step
				Vector3 up = pos;
				up.y = high;
				np.y = high;
				if (!overlaps(bx, bz, up, half - E, hgt - E) && !overlaps(bx, bz, np, half - E, hgt - E)) { pos = np; continue; }
				np.y = pos.y;
			}
			// snap to the face
			if (odd) np[a] = a == 1 ? (st.y < 0 ? limit : limit - hgt) : (st[a] < 0 ? limit + half : limit - half);
			else if (a == 1) np.y = st.y < 0 ? std::floor(pos.y + E) : std::ceil(pos.y + hgt - E) - hgt;
			else np[a] = st[a] < 0 ? std::floor(pos[a] - half + E) + half : std::ceil(pos[a] + half - E) - half;
			if (std::fabs(np[a] - pos[a]) <= std::fabs(st[a]) + E && !overlaps(bx, bz, np, half - E, hgt - E)) pos = np;
			hit[a] = st[a] < 0 ? -1.0f : 1.0f;
		}
	if (standing && hit.y == 0 && steps) { // walk down a step without falling
		bool stairs = false;
		if (footing(pos, STEP, top, stairs) && (stairs || on_stairs) && pos.y - top > 0) { pos.y = top; hit.y = -1.0f; }
	}
	PackedFloat32Array r;
	r.resize(6);
	float *w = r.ptrw();
	w[0] = pos.x; w[1] = pos.y; w[2] = pos.z; w[3] = hit.x; w[4] = hit.y; w[5] = hit.z;
	return r;
}
// What lies flat on the ground, such as pebbles, takes no more room than one sees.
static std::vector<Box> low_box() {
	Box b;
	b.lo[0] = b.lo[2] = 1 / 16.0f; b.lo[1] = 0; b.hi[0] = b.hi[2] = 15 / 16.0f; b.hi[1] = 1 / 16.0f;
	return { b };
}
static const std::vector<Box> LOW = low_box();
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
		if (s == SHAPE_MODEL || s == SHAPE_FLAT) { // only its own shape is in the way, one can look past it
			const BlockDef &d = REG[uint16_t(id)];
			const uint8_t l = links(bx + c[0], int(c[1]), bz + c[2], d);
			float best = 1e9f;
			int face = 0;
			Vector3 lo(1, 1, 1), hi(0, 0, 0);
			for (const Box &b : s == SHAPE_FLAT ? LOW : d.boxes) {
				if (!shown(l, b.need, b.not_)) continue;
				float in = -1e9f, out = 1e9f;
				int fa = 0;
				for (int a = 0; a < 3; a++) {
					lo[a] = std::min(lo[a], b.lo[a]);
					hi[a] = std::max(hi[a], b.hi[a]);
					const float p0 = float(c[a]) + b.lo[a] - f[a], p1 = float(c[a]) + b.hi[a] - f[a];
					if (dir[a] == 0) { if (p0 > 0 || p1 < 0) out = -1e9f; continue; }
					const float near_ = (dir[a] > 0 ? p0 : p1) / dir[a], far_ = (dir[a] > 0 ? p1 : p0) / dir[a];
					if (near_ > in) { in = near_; fa = a; }
					out = std::min(out, far_);
				}
				if (in <= out && out > 0 && in > -0.01f && in < best) { best = in; face = fa; }
			}
			if (best <= len) {
				r["id"] = id;
				r["x"] = int64_t(wrapx(bx + c[0])); r["y"] = c[1]; r["z"] = bz + c[2];
				Vector3 nn;
				nn[face] = float(-step[face]);
				r["normal"] = nn;
				r["local"] = Vector3(float(c[0]), float(c[1]), float(c[2]));
				r["dist"] = std::max(0.0f, best);
				r["lo"] = lo;
				r["hi"] = hi;
				return r;
			}
		} else if (s != SHAPE_AIR && (s != SHAPE_LIQUID || (liquids && REG[uint16_t(id)].level == 0))) {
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
			if (below >= 0 && !bb.full()) {
				int ty = y - 1;
				while (ty > 1 && !REG[uint16_t(std::max(0, get_block(x, ty - 1, z)))].full()) ty--;
				ch.push_back({ x, y, z, 0 });
				ch.push_back({ x, ty, z, id });
			}
			continue;
		}
		int me = lvl(id);
		if (b.full() || me == 0) continue;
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
#ifdef GLOBE_DEV
PackedByteArray GlobeWorld::dev_view(double x, double y, double z, double yaw, double pitch, int w, int h, int near_) {
	auto v = globe::dev_view(*gen, x, y, z, float(yaw), float(pitch), w, h, near_);
	PackedByteArray out;
	out.resize(v.size());
	memcpy(out.ptrw(), v.data(), v.size());
	return out;
}
#endif
PackedByteArray GlobeWorld::map_image(int w, int h) const {
	PackedByteArray out;
	out.resize(int64_t(w) * h * 3);
	uint8_t *o = out.ptrw();
	auto g = gen;
	int nt = Pool::workers();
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
// The planet from space, four pictures one after the other: colours (3 bytes a pixel), height, what shines by
// itself in nature, and the lamps of built places. Light that players place comes from the server, see lights.gd.
PackedByteArray GlobeWorld::sky_image(int w, int h) const {
	PackedByteArray out;
	const size_t n = size_t(w) * h;
	out.resize(int64_t(n) * 6);
	uint8_t *o = out.ptrw();
	auto g = gen;
	std::vector<std::thread> ts;
	std::atomic<int> row{ 0 };
	for (int t = Pool::workers(); t > 0; t--)
		ts.emplace_back([&] {
			for (int y; (y = row++) < h;)
				for (int x = 0; x < w; x++) {
					float hh;
					size_t i = size_t(y) * w + x;
					int l = g->far_sample(int(int64_t(x) * g->W / w), int(int64_t(y) * g->D / h), 0, hh, o + i * 3);
					o[n * 3 + i] = uint8_t(clampf(hh, 1, 255));
					if (g->kind == SKY && hh > CLOUD_HI) { // its woods in the colour of their crowns
						const BiomeDef &b = g->biomes[globe::sky_biome(*g, int(int64_t(x) * g->W / w), int(int64_t(y) * g->D / h), false)];
						const float woods = std::min(0.88f, b.giant * 0.6f + b.canopy * 13.0f);
						if (b.giant_leaves && woods > 0.15f) { const BlockDef &l = REG[b.giant_leaves]; const float leaf[3] = { float(l.r), float(l.g), float(l.b) }; for (int j = 0; j < 3; j++) o[i * 3 + j] = uint8_t(lerpf(o[i * 3 + j], leaf[j] * 0.95f, woods)); }
					}
					o[n * 4 + i] = uint8_t(std::min(255, l * 17));
					if (g->kind == SKY && hh <= CLOUD_HI) { // the sea of clouds, in wide soft bands of lavender and rose
						const float u = 6.2831853f * x / w, v = 3.1415927f * y / h;
						const float k = 0.5f + 0.5f * std::sin(v * 11 + 1.5f * std::sin(u * 2 + v * 3) + 0.8f * std::sin(u * 5 - v * 7));
						const float light = 0.94f + 0.06f * o[i * 3 + 1] / 255.0f;
						const float lav[3] = { 186, 194, 250 }, rose[3] = { 250, 214, 234 };
						for (int j = 0; j < 3; j++) o[i * 3 + j] = uint8_t(lerpf(lav[j], rose[j], k) * light);
					}
				}
		});
	for (auto &t : ts) t.join();
	if (g->kind == SKY) { // a pixel stands for a hundred blocks: without this every pond and grove becomes a speck
		const std::vector<uint8_t> was(o, o + n * 4);
		auto land = [&](size_t i) { return was[n * 3 + i] > CLOUD_HI; };
		for (int y = 1; y < h - 1; y++)
			for (int x = 0; x < w; x++) {
				const size_t i = size_t(y) * w + x;
				int sum[3] = {}, many = 0, same = 0, high = 0;
				const int me = land(i);
				for (int k = 0; k < 9; k++) same += land(size_t(y + k / 3 - 1) * w + imod(x + k % 3 - 1, w)) == me;
				const int want = same <= 3 ? !me : me; // the odd one out joins the others
				for (int k = 0; k < 9; k++) {
					const size_t j = size_t(y + k / 3 - 1) * w + imod(x + k % 3 - 1, w);
					if (land(j) != want) continue;
					many++; high += was[n * 3 + j];
					for (int c = 0; c < 3; c++) sum[c] += was[j * 3 + c];
				}
				for (int c = 0; c < 3; c++) o[i * 3 + c] = uint8_t(sum[c] / many);
				o[n * 3 + i] = uint8_t(high / many);
			}
	}
	std::vector<float> sum(n, 0.0f);
	for (const auto &b : g->builders)
		b->lights(*g, [&](int x, int z, int l) { if (z >= 0 && z < g->D) sum[size_t(int64_t(z) * h / g->D) * w + size_t(int64_t(x) * w / g->W)] += l; });
	for (size_t i = 0; i < n; i++) o[n * 5 + i] = uint8_t(255.0f * (1.0f - std::exp(-sum[i] / 90.0f)));
	return out;
}
// Pixels from a sky_image and the light players placed (brightness << 21 | pixel):
// "ground" RGBA with height in alpha, "glow" RGB on black, "night" RG8 for the globe shader: lamps, nature.
PackedByteArray GlobeWorld::sky_pixels(const PackedByteArray &sky, const PackedInt32Array &placed, const String &kind) {
	const bool ground = kind == "ground", glow = kind == "glow";
	const size_t n = size_t(sky.size()) / 6;
	const uint8_t *s = sky.ptr();
	PackedByteArray out;
	const int bpp = ground ? 4 : glow ? 3 : 2;
	out.resize(int64_t(n * bpp));
	uint8_t *o = out.ptrw();
	if (ground) {
		for (size_t i = 0; i < n; i++) { memcpy(o + i * 4, s + i * 3, 3); o[i * 4 + 3] = s[n * 3 + i]; }
		return out;
	}
	std::vector<uint8_t> lamp(s + n * 5, s + n * 6);
	for (int64_t k = 0; k < placed.size(); k++) {
		const uint32_t v = uint32_t(placed[k]);
		const size_t i = v & 0x1fffff;
		if (i < n) lamp[i] = uint8_t(255 - (255 - lamp[i]) * (255 - int(v >> 21)) / 255);
	}
	for (size_t i = 0; i < n; i++) {
		const int l = lamp[i], g = s[n * 4 + i];
		if (glow) {
			static const int AMBER[3] = { 255, 190, 105 };
			for (int k = 0; k < 3; k++) o[i * 3 + k] = uint8_t(std::min(255, l * AMBER[k] / 255 + g * s[i * 3 + k] / 255));
		} else { o[i * 2] = uint8_t(l); o[i * 2 + 1] = uint8_t(g); }
	}
	return out;
}
// How much light players have placed in a column where it can be seen from above. Lamps deep in a mine don't count.
int GlobeWorld::lamps(int cx, int cz) const {
	auto it = edits.find(ck(cx, cz));
	if (it == edits.end()) return 0;
	int sum = 0;
	for (auto &e : it->second) {
		const int l = REG[e.second].light;
		if (l < 6) continue;
		float h;
		uint8_t rgb[3];
		gen->far_sample(wrap_col(cx) * CS + int(e.first & 31), cz * CS + int((e.first >> 5) & 31), 0, h, rgb);
		if (int(e.first >> 10) >= int(h) - 5) sum += l;
	}
	return sum;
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

// Slopes that face north-west are lit, the others lie in shade, so hills can be read from above.
static void hillshade(uint8_t *p, float rise, int step) {
	const float k = clampf(1.0f + rise * 0.34f / std::sqrt(float(step)), 0.62f, 1.3f);
	for (int i = 0; i < 3; i++) p[i] = uint8_t(clampf(p[i] * k, 0, 255));
}
// One page of the player's map: n by n pixels RGBA, a pixel every `step` blocks from (bx, bz) on. `found` has one byte
// for each square of 64 blocks; squares not found stay empty. Uses only the generator, so any thread may ask.
PackedByteArray GlobeWorld::map_page(int bx, int bz, int step, int n, const PackedByteArray &found) const {
	PackedByteArray out;
	const int side = n * step / 64;
	if (n < 1 || step < 1 || side < 1 || found.size() < int64_t(side) * side) return out;
	out.resize(int64_t(n) * n * 4);
	uint8_t *o = out.ptrw();
	std::memset(o, 0, size_t(out.size()));
	const uint8_t *f = found.ptr();
	auto g = gen;
	std::vector<float> hs(size_t(n) * n, -1.0f);
	for (int z = 0; z < n; z++)
		for (int x = 0; x < n; x++) {
			if (!f[(z * step / 64) * side + x * step / 64]) continue;
			const size_t i = size_t(z) * n + x;
			g->far_sample(bx + x * step + step / 2, bz + z * step + step / 2, 8, hs[i], o + i * 4);
			o[i * 4 + 3] = 255;
			float w = x && z ? hs[i - n - 1] : -1.0f;
			if (!x || !z) { // the shading goes on from the page before
				uint8_t none[3];
				g->far_sample(bx + x * step - step / 2, bz + z * step - step / 2, 8, w, none);
			}
			if (w >= 0) hillshade(o + i * 4, hs[i] - w, step);
		}
	return out;
}
// The same page with the ground that is loaded right now put on top, so what players built can be seen. Main thread only.
PackedByteArray GlobeWorld::map_live(const PackedByteArray &page, int bx, int bz, int step, int n) const {
	PackedByteArray out = page;
	if (out.size() != int64_t(n) * n * 4) return out;
	uint8_t *o = out.ptrw();
	auto top = [&](const Column *c, int x, int z) { const int i = (x & 31) + (z & 31) * CS; return int(std::max(c->sky_top[i], c->liq_top[i])); };
	for (int z = 0; z < n; z++)
		for (int x = 0; x < n; x++) {
			uint8_t *p = o + (size_t(z) * n + x) * 4;
			if (!p[3]) continue;
			const int px = wrapx(int64_t(bx) + x * step + step / 2), pz = bz + z * step + step / 2;
			const Column *c = col(px, pz);
			if (!c) continue;
			const int i = (px & 31) + (pz & 31) * CS, y = top(c, px, pz);
			if (gen->kind == SKY && y < GLOW_AT) continue; // clouds lie over it
			const BlockDef &b = REG[c->get(px & 31, y, pz & 31)];
			const bool wet = c->liq_top[i] > c->sky_top[i];
			const float s = wet ? lerpf(1.0f, 0.55f, clampf((c->liq_top[i] - c->sky_top[i]) / 30.0f, 0, 1)) : 1.0f;
			p[0] = uint8_t(clampf(b.r * s, 0, 255)); p[1] = uint8_t(clampf(b.g * s, 0, 255)); p[2] = uint8_t(clampf(b.b * s, 0, 255));
			const int qx = wrapx(int64_t(px) - step), qz = pz - step;
			const Column *w = qz >= 0 ? col(qx, qz) : nullptr;
			if (w && !wet) hillshade(p, float(y - top(w, qx, qz)), step);
		}
	return out;
}

PackedByteArray GlobeWorld::map_plan() const {
	PackedByteArray out;
	auto g = gen;
	const int w = g->W, n = w / CS;
	if (g->layout.empty()) return out;
	out.resize(int64_t(w) * w * 4);
	uint8_t *o = out.ptrw();
	std::memset(o, 0, size_t(out.size()));
	std::vector<uint16_t> c(size_t(CS) * CS * WH);
	std::vector<int> top(size_t(w) * w, -1);
	for (int cz = 0; cz < n; cz++)
		for (int cx = 0; cx < n; cx++) {
			std::fill(c.begin(), c.end(), uint16_t(0));
			station_column(*g, cx, cz, c.data());
			for (int z = 0; z < CS; z++)
				for (int x = 0; x < CS; x++) {
					int y = WH - 1;
					while (y >= 0 && !c[sidx(x, y, z)]) y--;
					if (y < 0) continue;
					const size_t i = size_t(cz * CS + z) * w + cx * CS + x;
					const BlockDef &b = REG[c[sidx(x, y, z)]];
					top[i] = y;
					o[i * 4] = b.r; o[i * 4 + 1] = b.g; o[i * 4 + 2] = b.b; o[i * 4 + 3] = 255;
				}
		}
	for (int z = 1; z < w; z++)
		for (int x = 1; x < w; x++) {
			const size_t i = size_t(z) * w + x;
			if (top[i] >= 0) hillshade(o + i * 4, float(top[i] - std::max(0, top[i - w - 1])), 4);
		}
	return out;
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
	if (!gen->has_liquid || y > SEA || y < SEA - 40 || gen->empty()) return Vector3();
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
	if (y < 0 || y >= WH || (!gen->empty() && (z < 0 || z >= gen->D)) || id < 0 || id >= int(REG.d.size())) return;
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
	std::vector<uint32_t> gone;
	if (it != edits.end() && !it->second.empty()) {
		std::unordered_set<uint32_t> now;
		for (int i = 0; i + 1 < p.size(); i += 2) now.insert(uint32_t(p[i]));
		for (auto &e : it->second) if (!now.count(e.first)) gone.push_back(e.first);
	}
	if (gone.empty() || !cols.count(k)) {
		for (uint32_t ix : gone) it->second.erase(ix);
		apply_edits(cx, cz, p, false);
		return;
	}
	// Everything in one go: a cleared stage is thousands of blocks, and one at a time that is seconds.
	ColPtr base = base_column(cx, cz);
	PackedInt32Array all = p;
	int64_t n = p.size() & ~int64_t(1);
	all.resize(n + int64_t(gone.size()) * 2);
	int32_t *w = all.ptrw() + n;
	for (uint32_t ix : gone) { *w++ = int32_t(ix); *w++ = base->get(ix & 31, ix >> 10, (ix >> 5) & 31); }
	apply_edits(cx, cz, all, false);
	auto &e = edits[k];
	for (uint32_t ix : gone) e.erase(ix);
}

#define B(name, ...) ClassDB::bind_method(D_METHOD(#name, ##__VA_ARGS__), &GlobeWorld::name)
void GlobeWorld::_bind_methods() {
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("set_blocks", "defs"), &GlobeWorld::set_blocks);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("set_models", "list"), &GlobeWorld::set_models);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("draw_icon", "pos", "col", "size"), &GlobeWorld::draw_icon);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("set_save_ids", "ids"), &GlobeWorld::set_save_ids);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("sky_pixels", "sky", "placed", "kind"), &GlobeWorld::sky_pixels);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("process_memory"), &GlobeWorld::process_memory);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("tidy_memory"), &GlobeWorld::tidy_memory);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("share_out", "who", "text", "ends", "turn"), &GlobeWorld::share_out);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("share_near", "eyes", "at", "text", "size", "width", "r", "turn"), &GlobeWorld::share_near);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("network_room", "port", "bytes"), &GlobeWorld::network_room);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("within", "places", "x", "z", "width", "r"), &GlobeWorld::within);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("pairs", "places", "names", "width", "r"), &GlobeWorld::pairs);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("names_near", "places", "names", "x", "z", "width", "r"), &GlobeWorld::names_near);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("closest", "places", "x", "z", "width"), &GlobeWorld::closest);
	B(configure, "cfg"); B(get_block, "x", "y", "z"); B(set_block, "x", "y", "z", "id"); B(is_loaded, "x", "z");
	B(ensure, "cx", "cz"); B(request, "cx", "cz"); B(poll); B(unload, "cx", "cz", "drop_edits"); B(loaded_columns);
	B(apply_edits, "cx", "cz", "pairs", "saved_ids"); B(get_edits, "cx", "cz", "saved_ids"); B(edit_count, "cx", "cz"); B(take_dirty);
	B(current, "x", "y", "z"); B(remote_block, "x", "y", "z", "id"); B(set_edits, "cx", "cz", "pairs");
	B(set_kept, "cx", "cz", "bytes", "saved_ids"); B(get_kept, "cx", "cz"); B(land, "cx", "cz"); B(ask_land, "cx", "cz", "soon"); B(take_land);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("set_share", "games"), &GlobeWorld::set_share);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("kept_ok", "bytes"), &GlobeWorld::kept_ok);
	ClassDB::bind_static_method("GlobeWorld", D_METHOD("land_code"), &GlobeWorld::land_code);
	B(rocks); B(regrow, "x", "z", "rmin", "rmax", "ids"); B(restore, "places"); B(starter, "x", "z"); B(ask_starter, "x", "z"); B(take_starters); B(look_after, "centres", "r", "also"); B(missing, "list"); B(find_block, "from", "to", "id"); B(height, "x", "z"); B(biome, "x", "z"); B(biome_at, "x", "z", "y"); B(height_at, "x", "z", "y"); B(top_at, "x", "z", "y"); B(floor_y, "x", "y", "z"); B(sky_falls, "x", "z", "r"); B(sky_vents, "x", "z", "r"); B(cave_at, "x", "y", "z"); B(hidden_near, "x", "z", "r"); B(top_y, "x", "z"); B(room, "x", "y", "z"); B(shore, "x", "z", "n"); B(plumes, "x", "z", "r"); B(sky_open, "x", "y", "z"); B(spots, "x", "y", "z", "r", "h", "kinds", "luck"); B(pocket, "x", "y", "z", "most"); B(forage, "x", "y", "z", "r", "ids");
	ClassDB::bind_method(D_METHOD("roofs", "x", "z", "n", "y"), &GlobeWorld::roofs, DEFVAL(999)); // y: whose roofs, only asked in worlds with two lands
	B(natural, "x", "y", "z"); B(origin, "x", "y", "z"); B(was_natural); B(set_grown, "cx", "cz", "list"); B(get_grown, "cx", "cz"); B(add_grown, "xyz"); B(take_grown);
	B(falling_logs, "x", "y", "z", "id"); B(loose_leaves, "logs", "id"); B(tree_shape, "kind", "log", "leaves", "seed");
	B(move, "ox", "oz", "pos", "half", "height", "motion"); B(overlaps, "ox", "oz", "pos", "half", "height"); B(links_at, "x", "y", "z"); B(light_near, "x", "y", "z");
	B(raycast, "ox", "oz", "from", "dir", "len", "liquids"); B(tick_fluids, "budget"); B(map_image, "w", "h"); B(sky_image, "w", "h"); B(lamps, "cx", "cz"); B(map_tile, "cx", "cz"); B(map_page, "bx", "bz", "step", "n", "found"); B(map_plan); B(map_live, "page", "bx", "bz", "step", "n");
	B(set_render, "scenario", "materials"); B(set_origin, "x", "z"); B(ground_picture); B(set_camera, "frustum", "detail", "deep_columns", "fine_columns"); B(set_most, "tris"); B(set_bend, "bend", "anchor", "out"); B(update_view, "pos", "radius", "lod_radius", "near", "budget_us");
	B(places); B(clear_render); B(near_columns); B(stats); B(bench, "cx", "cz", "n"); B(survey, "cx", "cz", "n");
#ifdef GLOBE_DEV
	B(dev_view, "x", "y", "z", "yaw", "pitch", "w", "h", "near");
#endif
}
} // namespace globe
