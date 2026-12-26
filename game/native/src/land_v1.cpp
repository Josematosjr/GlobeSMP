// The terrain of game 0.1.0 and 0.1.1, frozen. Saves from those versions did not store their land, so upgrading
// them needs the generator that made it. land_v1/voxel.h is that generator, unchanged; never edit it.
#include "land_v1.h"
#include "kept.h"
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <memory>
#include <string>
#include <unordered_map>
#include <vector>
#define globe globe_v1
#include "land_v1/voxel.h"
namespace globe { Registry REG; }
#undef globe
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/color.hpp>

using namespace godot;
namespace globe {
using namespace globe_v1;

struct LandV1::Gen { Generator g; };
LandV1::LandV1() {}
LandV1::~LandV1() {}

static uint16_t U(const Dictionary &d, const char *k) { return uint16_t(int(d.get(k, 0))); }

void LandV1::set_blocks(const Array &defs) {
	Registry &R = globe_v1::REG;
	R.d.assign(defs.size(), BlockDef());
	for (int i = 0; i < defs.size(); i++) {
		Dictionary d = defs[i];
		BlockDef &b = R.d[i];
		b.shape = uint8_t(int(d.get("shape", 0)));
		b.solid = d.get("solid", false);
		b.opaque = d.get("opaque", false);
		b.sky_block = d.get("sky_block", false);
		b.wet = d.get("wet", false);
		b.level = uint8_t(int(d.get("level", 0)));
		if (b.shape == SHAPE_LIQUID && b.level < 8) R.water[b.level] = uint16_t(i);
	}
}
void LandV1::configure(const Dictionary &c) {
	gen = std::make_shared<Gen>();
	Generator *g = &gen->g;
	g->W = c.get("width", 4096); g->D = c.get("depth", 2048);
	g->wrap = c.get("wrap", true);
	g->kind = Kind(int(c.get("kind", 0)));
	g->seed = uint32_t(int64_t(c.get("seed", 1)));
	g->bedrock = U(c, "bedrock"); g->stone = U(c, "stone"); g->water = U(c, "water"); g->sand = U(c, "sand"); g->ice = U(c, "ice");
	g->has_liquid = g->water != 0;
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
			td.density = float(t.get("density", 0.1)) * 0.55f;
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
}
PackedByteArray LandV1::column(int cx, int cz, const PackedInt32Array &to_save) const {
	PackedByteArray out;
	if (!gen) return out;
	auto c = gen->g.generate(globe_v1::imod(cx, gen->g.W / 32), cz, nullptr);
	const int32_t *m = to_save.ptr();
	int n = to_save.size();
	std::vector<uint8_t> b = kept::encode([&](int x, int y, int z) { int id = c->get(x, y, z); return id < n ? m[id] : 0; });
	out.resize(b.size());
	memcpy(out.ptrw(), b.data(), b.size());
	return out;
}
void LandV1::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_blocks", "defs"), &LandV1::set_blocks);
	ClassDB::bind_method(D_METHOD("configure", "cfg"), &LandV1::configure);
	ClassDB::bind_method(D_METHOD("column", "cx", "cz", "to_save"), &LandV1::column);
}
} // namespace globe
