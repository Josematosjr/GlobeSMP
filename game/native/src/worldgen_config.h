// Reads the settings that data.gd hands over into a Generator.
#pragma once
#include "worldgen.h"
#include "sky.h"
#include "places_config.h"
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>

namespace globe {

inline uint16_t U(const godot::Dictionary &d, const char *k) { return uint16_t(int(d.get(k, 0))); }
inline std::vector<uint16_t> block_list(const godot::Dictionary &d, const char *k) {
	std::vector<uint16_t> out;
	godot::PackedInt32Array a = d.get(k, godot::PackedInt32Array());
	for (int i = 0; i < a.size(); i++) out.push_back(uint16_t(a[i]));
	return out;
}
inline std::vector<PlantDef> plant_list(const godot::Dictionary &d, const char *k) {
	std::vector<PlantDef> out;
	godot::Array ps = d.get(k, godot::Array());
	for (int i = 0; i < ps.size(); i++) {
		godot::Dictionary p = ps[i];
		PlantDef q;
		q.block = U(p, "block"); q.tip = U(p, "tip");
		q.density = p.get("density", 0.1);
		q.tall = uint8_t(int(p.get("tall", 1)));
		q.clump = p.get("clump", false); q.floats = p.get("floats", false);
		out.push_back(q);
	}
	return out;
}

inline Feat feat_of(const godot::Dictionary &d) {
	Feat f;
	f.kind = d.get("kind", 0); f.x = d.get("x", 0); f.z = d.get("z", 0); f.biome = d.get("biome", -1);
	f.r = d.get("r", 100.0); f.H = d.get("h", 0.0); f.len = d.get("len", 0.0);
	f.ux = d.get("ux", 0.0); f.uz = d.get("uz", 0.0); f.y = d.get("y", 0);
	f.a = U(d, "a"); f.b = U(d, "b"); f.c = U(d, "c"); f.sharp = d.get("sharp", false);
	return f;
}

inline std::shared_ptr<Generator> make_generator(const godot::Dictionary &c) {
	using namespace godot;
	auto g = std::make_shared<Generator>();
	g->W = c.get("width", 4096); g->D = c.get("depth", 2048);
	g->wrap = c.get("wrap", true);
	g->kind = Kind(int(c.get("kind", 0)));
	g->seed = uint32_t(int64_t(c.get("seed", 1)));
	g->bedrock = U(c, "bedrock"); g->stone = U(c, "stone"); g->water = U(c, "water"); g->sand = U(c, "sand"); g->ice = U(c, "ice");
	g->deep = U(c, "deep"); g->gravel = U(c, "gravel"); g->clay = U(c, "clay"); g->cave_pool = U(c, "cave_pool");
	g->pool_y = c.get("pool_y", 14);
	g->has_liquid = g->water != 0 && g->kind != SKY; // no sea there, only water on the islands
	g->sky_root = U(c, "sky_root"); g->sky_moss = U(c, "sky_moss"); g->sky_vine = U(c, "sky_vine"); g->sky_pool = U(c, "sky_pool"); g->sky_vent = U(c, "sky_vent"); g->sky_ring = U(c, "sky_ring"); g->sky_road = U(c, "sky_road");
	const int sea = c.get("sea_rgb", 0x2b62ae);
	for (int k = 0; k < 3; k++) g->sea_rgb[k] = float((sea >> (16 - 8 * k)) & 255);
	PackedByteArray lay = c.get("layout", PackedByteArray());
	PackedInt32Array lay_ids = c.get("layout_blocks", PackedInt32Array());
	g->layout.assign(lay.ptr(), lay.ptr() + lay.size());
	for (int i = 0; i < lay_ids.size(); i++) g->layout_ids.push_back(uint16_t(lay_ids[i]));
	g->rock_fill = c.get("rock_fill", 0.3); g->rock_min = c.get("rock_min", 14.0); g->rock_max = c.get("rock_max", 60.0);
	Array rk = c.get("rock_kinds", Array());
	for (int i = 0; i < rk.size(); i++) {
		Dictionary d = rk[i];
		RockKind k;
		k.rock = U(d, "rock"); k.vein = U(d, "vein"); k.crust = U(d, "crust"); k.gem = U(d, "gem");
		k.share = d.get("share", 1.0); k.gems = d.get("gems", 0.0); k.hollow = d.get("hollow", 0.0);
		Array os = d.get("ores", Array());
		for (int j = 0; j < os.size(); j++) {
			Dictionary o = os[j];
			RockOre q;
			q.block = U(o, "block"); q.share = o.get("share", 0.1); q.size = o.get("size", 1.5); q.deep = o.get("deep", 0.0);
			k.ores.push_back(q);
		}
		g->rock_kinds.push_back(k);
	}
	g->starters = std::make_shared<StarterPlans>();
	g->s_iron = U(c, "s_iron"); g->s_copper = U(c, "s_copper"); g->s_coal = U(c, "s_coal"); g->s_log = U(c, "s_log"); g->s_leaves = U(c, "s_leaves"); g->s_food = U(c, "s_food");
	g->mw = c.get("map_w", 0); g->mh = c.get("map_h", 0);
	if (g->mw) {
		PackedByteArray h = c["height_map"], b = c["biome_map"];
		g->hmap.assign(h.ptr(), h.ptr() + h.size());
		g->bmap.assign(b.ptr(), b.ptr() + b.size());
	}
	// from the share of ground a pocket should cover to the noise level that gives it
	static const float SH[10] = { 0, .02f, .05f, .08f, .1f, .12f, .15f, .2f, .3f, .5f }, ZV[10] = { 3, 2.05f, 1.645f, 1.405f, 1.28f, 1.175f, 1.036f, .842f, .524f, 0 };
	Array bs = c.get("biomes", Array());
	for (int i = 0; i < bs.size(); i++) {
		Dictionary d = bs[i];
		BiomeDef b;
		b.top = U(d, "top"); b.under = U(d, "under"); b.rock = U(d, "rock"); b.quarry = U(d, "quarry");
		PackedFloat32Array l = d.get("land", PackedFloat32Array());
		for (int k = 0; k < L_N; k++) b.land[k] = k < l.size() ? l[k] : 0.0f;
		Array ts = d.get("trees", Array());
		for (int k = 0; k < ts.size(); k++) {
			Dictionary t = ts[k];
			TreeDef td;
			td.kind = uint8_t(int(t.get("kind", 0))); td.log = U(t, "log"); td.leaves = U(t, "leaves");
			td.density = float(t.get("density", 0.1)) * 0.55f; // data gives crown cover, one candidate per 4x4 cell
			b.trees.push_back(td);
		}
		b.plants = plant_list(d, "plants");
		Array mx = d.get("mix", Array());
		for (int k = 0; k < mx.size(); k++) {
			Dictionary p = mx[k];
			MixDef m;
			m.top = U(p, "top"); m.under = U(p, "under"); m.rock = p.get("rock", false);
			int size = p.get("size_blocks", 32);
			while (m.cell * 2 <= size && m.cell < 256) m.cell *= 2;
			float share = clampf(p.get("share", 0.1), 0.0f, 0.5f), z = 0;
			for (int j = 1; j < 10; j++) if (share <= SH[j]) { z = lerpf(ZV[j - 1], ZV[j], (share - SH[j - 1]) / (SH[j] - SH[j - 1])); break; }
			m.cut = z * 0.37f;
			b.mix.push_back(m);
		}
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
		b.heads = block_list(d, "heads"); b.strata = block_list(d, "strata");
		b.dome = U(d, "dome");
		b.dome_min = d.get("dome_min", 25); b.dome_max = d.get("dome_max", 70);
		b.isles = d.get("isles", 0.0); b.arches = d.get("arches", 0.0);
		b.rock_y = d.get("rock_y", 999); b.snow_y = d.get("snow_y", 999);
		b.snow = U(d, "snow"); b.crack_fill = U(d, "crack_fill"); b.lava = U(d, "lava");
		b.giant_log = U(d, "giant_log"); b.giant_leaves = U(d, "giant_leaves"); b.giant = d.get("giant", 0.0);
		b.giant_other = U(d, "giant_other"); b.giant_size = d.get("giant_size", 1.0); b.tower = U(d, "tower"); b.zone = d.get("zone", 0);
		b.sea = d.get("sea", false); b.floes = d.get("floes", false);
		g->biomes.push_back(b);
	}
	g->bands = c.get("bands", std::max(1, int(g->biomes.size())));
	Array cs = c.get("caves", Array());
	for (int i = 0; i < cs.size(); i++) {
		Dictionary d = cs[i];
		CaveDef v;
		v.wall = U(d, "wall"); v.floor = U(d, "floor"); v.ceil = U(d, "ceil");
		v.floor2 = U(d, "floor2"); v.ceil2 = U(d, "ceil2");
		v.grows = plant_list(d, "grows"); v.hangs = plant_list(d, "hangs");
		v.share = d.get("share", 0.2);
		v.lo = d.get("min_y", 0); v.hi = d.get("max_y", 255);
		g->caves.push_back(v);
	}
	g->beds = block_list(c, "beds"); g->deep_beds = block_list(c, "deep_beds");
	Array gs = c.get("geodes", Array());
	for (int i = 0; i < gs.size(); i++) {
		Dictionary d = gs[i];
		GeodeDef q;
		q.shell = U(d, "shell"); q.lining = U(d, "lining"); q.min_y = d.get("min_y", 10); q.max_y = d.get("max_y", 80); q.chance = d.get("chance", 0.0);
		g->geodes.push_back(q);
	}
	Array os = c.get("ores", Array());
	for (int i = 0; i < os.size(); i++) {
		Dictionary d = os[i];
		OreDef o;
		o.block = U(d, "block"); o.min_y = d.get("min_y", 4); o.max_y = d.get("max_y", 64); o.vein = d.get("vein", 6); o.per_chunk = d.get("per_chunk", 4.0);
		o.biomes = uint64_t(int64_t(d.get("biomes", int64_t(-1))));
		o.wall = d.get("wall", 0.0);
		Dictionary hs = d.get("hosts", Dictionary());
		Array rocks = hs.keys();
		for (int k = 0; k < rocks.size(); k++) o.hosts.push_back({ uint16_t(int(rocks[k])), uint16_t(int(hs[rocks[k]])) });
		g->ores.push_back(o);
	}
	PackedInt32Array s = c.get("sites", PackedInt32Array());
	for (int i = 0; i + 1 < s.size(); i += 2) g->sites.push_back({ s[i], s[i + 1] });
	Array fs = c.get("wonders", Array());
	for (int i = 0; i < fs.size(); i++) g->feats.push_back(feat_of(fs[i]));
	Array ss = c.get("scatter", Array());
	for (int i = 0; i < ss.size(); i++) {
		Dictionary d = ss[i];
		ScatterDef q;
		q.f = feat_of(d);
		q.biomes = uint64_t(int64_t(d.get("biomes", int64_t(-1))));
		q.chance = d.get("chance", 0.0); q.r2 = d.get("r2", q.f.r); q.H2 = d.get("h2", q.f.H); q.y2 = d.get("y2", 0);
		g->scatter.push_back(q);
	}
	Array hs = c.get("hidden", Array());
	for (int i = 0; i < hs.size(); i++) {
		Dictionary d = hs[i];
		ScatterDef q;
		q.f = feat_of(d);
		q.f.hidden = i;
		q.f.box = U(d, "box");
		q.f.tree.kind = uint8_t(int(d.get("grows", 0))); q.f.tree.log = U(d, "log"); q.f.tree.leaves = U(d, "leaves");
		q.biomes = uint64_t(int64_t(d.get("biomes", int64_t(-1))));
		q.chance = d.get("chance", 0.0); q.r2 = d.get("r2", q.f.r); q.H2 = d.get("h2", q.f.H);
		g->hidden.push_back(q);
	}
	add_places(*g, c);
	g->prepare();
	return g;
}

} // namespace globe
