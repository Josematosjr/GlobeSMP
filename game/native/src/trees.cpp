// Trees that players cut down and grow: which logs fall, which leaves fade, what grows from a sapling.
// All of it only looks at the world. The server changes the blocks, so everybody sees the same.
#include "world.h"
#include <godot_cpp/core/class_db.hpp>

using namespace godot;
namespace globe {

namespace {
constexpr int MOST_LOGS = 700; // more than this is a wood grown together, not a tree
constexpr int REACH = 10; // leaves further from a cut log than this stay
constexpr int HOLD = 6; // as long as part of a tree stands, leaves this near to its logs stay

// Places near one spot, as one number. Sideways up to 500 blocks away.
struct Near {
	int64_t x0; int z0;
	uint32_t key(int64_t x, int y, int64_t z) const { return uint32_t(x - x0 + 512) | uint32_t(z - z0 + 512) << 10 | uint32_t(y) << 20; }
	int64_t x(uint32_t k) const { return x0 + int(k & 1023) - 512; }
	int64_t z(uint32_t k) const { return z0 + int(k >> 10 & 1023) - 512; }
	static int y(uint32_t k) { return int(k >> 20); }
};
template <class F> void around(const Near &n, uint32_t k, F f) {
	const int64_t x = n.x(k), z = n.z(k);
	const int y = Near::y(k);
	for (int dy = -1; dy <= 1; dy++) {
		if (y + dy < 1 || y + dy >= WH) continue;
		for (int dz = -1; dz <= 1; dz++)
			for (int dx = -1; dx <= 1; dx++)
				if (dx || dy || dz) f(x + dx, y + dy, z + dz);
	}
}
} // namespace

// Did this block come with the land, or grow from a sapling? What players place never falls or fades.
bool GlobeWorld::natural(int64_t x64, int y, int64_t z64) const {
	const int x = wrapx(x64), z = int(z64);
	const uint64_t k = ck(x >> 5, z >> 5);
	const uint32_t i = uint32_t(sidx(x & 31, y, z & 31));
	auto e = edits.find(k);
	if (e == edits.end() || !e->second.count(i)) return true;
	auto g = grown.find(k);
	return g != grown.end() && g->second.count(i);
}
// What the land was made with at a spot that somebody or something changed since, or -1 where nothing changed.
int GlobeWorld::origin(int64_t x64, int y, int64_t z64) const {
	const int x = wrapx(x64), z = int(z64);
	if (y < 0 || y >= WH || z < 0 || z >= gen->D) return -1;
	const uint64_t k = ck(x >> 5, z >> 5);
	auto e = edits.find(k);
	if (e == edits.end() || !e->second.count(uint32_t(sidx(x & 31, y, z & 31)))) return -1;
	// Making a column takes a while, and people build for long at the same spots, so they are remembered.
	auto o = origins.find(k);
	if (o != origins.end()) return o->second->get(x & 31, y, z & 31);
	ColPtr made = base_column(x >> 5, z >> 5);
	remember(k, made);
	return made->get(x & 31, y, z & 31);
}
void GlobeWorld::remember(uint64_t k, const ColPtr &c) const {
	if (!c) return;
	if (origins.size() >= 600) origins.erase(origins.begin()); // whichever, it can be made again
	origins[k] = c;
}
void GlobeWorld::set_grown(int cx, int cz, const PackedInt32Array &p) {
	auto &g = grown[ck(cx, cz)];
	g.clear();
	for (int i = 0; i < p.size(); i++) g.insert(uint32_t(p[i]));
}
PackedInt32Array GlobeWorld::get_grown(int cx, int cz) const {
	PackedInt32Array out;
	auto g = grown.find(ck(cx, cz));
	if (g != grown.end()) for (uint32_t i : g->second) out.push_back(int(i));
	return out;
}
void GlobeWorld::add_grown(const PackedInt32Array &p) {
	for (int i = 0; i + 2 < p.size(); i += 3) {
		const int x = wrapx(p[i]), z = p[i + 2];
		const uint64_t k = ck(x >> 5, z >> 5);
		grown[k].insert(uint32_t(sidx(x & 31, p[i + 1], z & 31)));
		grown_dirty.insert(k);
	}
}
// Columns whose list changed since the last call: cx, cz, ...
PackedInt32Array GlobeWorld::take_grown() {
	PackedInt32Array out;
	for (uint64_t k : grown_dirty) { out.push_back(int(k >> 32)); out.push_back(int(uint32_t(k))); }
	grown_dirty.clear();
	return out;
}

// A log at x, y, z was just taken away. Returns the logs that have lost their hold: x, y, z, ...
// A tree stands on trunks: logs on firm ground with another log on top.
PackedInt32Array GlobeWorld::falling_logs(int64_t x, int y, int64_t z, int id) const {
	PackedInt32Array out;
	if (id <= 0 || id >= int(REG.d.size())) return out;
	const Near n{ x, int(z) };
	auto is_log = [&](int64_t a, int b, int64_t c) { return get_block(a, b, c) == id && natural(a, b, c); };
	std::unordered_set<uint32_t> seen, fell;
	auto fall = [&](uint32_t k) { if (fell.insert(k).second) { out.push_back(wrapx(n.x(k))); out.push_back(Near::y(k)); out.push_back(int(n.z(k))); } };
	// A trunk one block thick always comes down, even where its branches touch the tree next to it.
	bool thick = false;
	for (int dz = -1; dz <= 1; dz++) for (int dx = -1; dx <= 1; dx++) if ((dx || dz) && is_log(x + dx, y, z + dz) && is_log(x + dx, y + 1, z + dz)) thick = true; // a root has nothing on top
	if (!thick) for (int i = y + 1; i < WH && is_log(x, i, z); i++) fall(n.key(x, i, z));
	const std::unordered_set<uint32_t> run = fell;
	const BlockDef &foot = REG[uint16_t(std::max(0, get_block(x, y - 1, z)))];
	const bool ground = foot.solid && !foot.wood; // cut at the foot: its roots go with it
	std::vector<uint32_t> start{ n.key(x, y, z) };
	for (uint32_t k : run) start.push_back(k);
	for (uint32_t s : start)
		around(n, s, [&](int64_t a, int b, int64_t c) {
			uint32_t first = n.key(a, b, c);
			if (seen.count(first) || run.count(first) || !is_log(a, b, c)) return;
			std::vector<uint32_t> part{ first };
			seen.insert(first);
			bool held = false, hangs = false;
			for (size_t i = 0; i < part.size(); i++) {
				const int64_t px = n.x(part[i]), pz = n.z(part[i]);
				const int py = Near::y(part[i]);
				const BlockDef &under = REG[uint16_t(std::max(0, get_block(px, py - 1, pz)))];
				const bool firm = under.solid && !under.wood;
				if (!firm) hangs = true;
				else if (is_log(px, py + 1, pz)) held = true;
				if (part.size() > MOST_LOGS || std::llabs(px - x) > 60 || std::llabs(pz - z) > 60) { held = true; break; }
				around(n, part[i], [&](int64_t qa, int qb, int64_t qc) {
					uint32_t k = n.key(qa, qb, qc);
					if (!run.count(k) && !seen.count(k) && is_log(qa, qb, qc)) { seen.insert(k); part.push_back(k); }
				});
			}
			if (!held && (hangs || (ground && part.size() <= 4))) for (uint32_t k : part) fall(k);
		});
	return out;
}

// These logs (x, y, z, ...) of kind id are gone. Returns the leaves that belonged to them and to no log that still stands.
PackedInt32Array GlobeWorld::loose_leaves(const PackedInt32Array &logs, int id) const {
	PackedInt32Array out;
	if (logs.size() < 3) return out;
	const Near n{ logs[0], logs[2] };
	std::unordered_map<uint32_t, int> cut, held; // steps through the leaves from a log that is gone, and from one that stands
	std::vector<uint32_t> now, next, stand;
	std::unordered_set<uint32_t> found;
	bool whole = logs.size() > 9;
	bool rest = false;
	auto wood = [&](int64_t a, int b, int64_t c) { int i = get_block(a, b, c); return i > 0 ? int(REG[uint16_t(i)].wood) : 0; };
	for (int i = 0; i + 2 < logs.size(); i += 3) {
		const int64_t lx = near_x(logs[i], n.x0);
		if (std::llabs(lx - n.x0) > 400) continue;
		uint32_t k = n.key(lx, logs[i + 1], logs[i + 2]);
		if (cut.emplace(k, 0).second) now.push_back(k);
	}
	for (int d = 1; d <= REACH * 2 && !now.empty() && cut.size() < 60000; d++, now.swap(next)) {
		next.clear();
		for (uint32_t k : now)
			around(n, k, [&](int64_t a, int b, int64_t c) {
				uint32_t q = n.key(a, b, c);
				if (cut.count(q)) return;
				int w = wood(a, b, c);
				if (w == 2) { cut.emplace(q, d); next.push_back(q); }
				else if (w == 1) {
					if (d == 1 && get_block(a, b, c) == id && natural(a, b, c)) rest = true;
					if (found.insert(q).second) stand.push_back(q);
				}
			});
	}
	if (!rest) whole = true;
	// What grew from a sapling is held by logs that grew too. The beams of a house beside it hold nothing.
	auto is_grown = [&](uint32_t k) {
		const int64_t a = wrapx(n.x(k)), c = n.z(k);
		auto g = grown.find(ck(int(a >> 5), int(c >> 5)));
		return g != grown.end() && g->second.count(uint32_t(sidx(int(a & 31), Near::y(k), int(c & 31)))) > 0;
	};
	std::vector<uint32_t> planted;
	for (uint32_t k : stand) if (is_grown(k)) planted.push_back(k);
	auto spread = [&](std::vector<uint32_t> &from, std::unordered_map<uint32_t, int> &to) {
		for (int d = 1; d <= REACH * 2 && !from.empty(); d++, from.swap(next)) {
			next.clear();
			for (uint32_t k : from)
				around(n, k, [&](int64_t a, int b, int64_t c) {
					uint32_t q = n.key(a, b, c);
					auto it = cut.find(q);
					if (it != cut.end() && it->second && to.emplace(q, d).second) next.push_back(q);
				});
		}
	};
	std::unordered_map<uint32_t, int> held_planted;
	spread(stand, held);
	spread(planted, held_planted);
	for (auto &l : cut) {
		if (!l.second || l.second > REACH) continue;
		const auto &by = is_grown(l.first) ? held_planted : held;
		auto h = by.find(l.first);
		if (h != by.end() && (whole ? h->second <= l.second : h->second <= HOLD)) continue;
		const int64_t a = n.x(l.first), c = n.z(l.first);
		const int b = Near::y(l.first);
		if (!natural(a, b, c)) continue;
		out.push_back(wrapx(a)); out.push_back(b); out.push_back(int(c));
	}
	return out;
}

// What a sapling grows into: x, y, z from the sapling's own place, and the block. The same trees as in the wild.
PackedInt32Array GlobeWorld::tree_shape(int kind, int log, int leaves, int seed) const {
	PackedInt32Array out;
	uint16_t ground = 0;
	for (size_t i = 1; i < REG.d.size() && !ground; i++) if (REG.d[i].opaque && int(i) != log && int(i) != leaves) ground = uint16_t(i);
	std::vector<uint16_t> b(size_t(CS) * CS * WH, 0);
	const int at = 64;
	for (int i = 0; i < CS * CS * at; i++) b[size_t(i)] = ground;
	TreeDef t;
	t.kind = uint8_t(kind); t.log = uint16_t(log); t.leaves = uint16_t(leaves);
	gen->tree(Generator::Brush{ b }, CS / 2, at, CS / 2, t, Rng{ mix32(uint32_t(seed)) });
	for (int y = at; y < WH; y++)
		for (int z = 0; z < CS; z++)
			for (int x = 0; x < CS; x++)
				if (uint16_t id = b[size_t(sidx(x, y, z))]) { out.push_back(x - CS / 2); out.push_back(y - at); out.push_back(z - CS / 2); out.push_back(id); }
	return out;
}

} // namespace globe
