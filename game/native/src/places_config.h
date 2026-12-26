// Reads the list of built places that data.gd hands over.
#pragma once
#include "places.h"
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>

namespace globe {

inline std::shared_ptr<PlaceBuilder> add_places(Generator &g, const godot::Dictionary &cfg) {
	using namespace godot;
	Array list = cfg.get("places", Array());
	if (list.is_empty()) return nullptr;
	auto out = std::make_shared<PlaceBuilder>();
	auto I = [](const Dictionary &d, const char *k, int other) { return int(d.get(k, other)); };
	for (int i = 0; i < list.size(); i++) {
		Dictionary d = list[i];
		PlaceDef p;
		p.id = String(d.get("id", "")).utf8().get_data();
		p.index = I(d, "index", i);
		p.x = imod(I(d, "x", 0), g.W); p.z = I(d, "z", 0);
		p.turn = I(d, "turn", 0) & 3;
		p.fill = I(d, "fill", 0);
		p.off = d.get("off", false);
		PackedInt32Array pal = d.get("palette", PackedInt32Array());
		for (int k = 0; k < pal.size(); k++) p.pal.push_back(uint16_t(pal[k]));
		Array pads = d.get("pads", Array());
		for (int k = 0; k < pads.size(); k++) {
			Dictionary q = pads[k];
			Pad a;
			a.x = I(q, "dx", 0); a.z = I(q, "dz", 0);
			a.r = q.get("radius", 20.0); a.edge = q.get("edge", 12.0);
			a.y = I(q, "y", 0); a.flags = I(q, "flags", 0);
			p.pads.push_back(a);
		}
		Array ps = d.get("pieces", Array());
		for (int k = 0; k < ps.size(); k++) {
			Dictionary q = ps[k];
			PieceDef a;
			a.dx = I(q, "dx", 0); a.dz = I(q, "dz", 0);
			a.w = I(q, "w", 0); a.h = I(q, "h", 0); a.d = I(q, "d", 0);
			a.sit = I(q, "sit", 0); a.with = std::min(std::max(0, I(q, "with", 0)), std::max(0, k - 1)); a.y = I(q, "y", 0);
			if (k == 0 && a.sit == SIT_WITH) a.sit = SIT_GROUND;
			a.ax = I(q, "ax", a.w / 2); a.az = I(q, "az", a.d / 2);
			a.base = uint16_t(I(q, "base", 0));
			p.pieces.push_back(a);
		}
		Array cs = d.get("chests", Array());
		for (int k = 0; k < cs.size() && !p.pieces.empty(); k++) {
			Dictionary q = cs[k];
			p.chests.push_back({ I(q, "x", 0), I(q, "y", 0), I(q, "z", 0), std::min(std::max(0, I(q, "piece", 0)), int(p.pieces.size()) - 1) });
		}
		PackedByteArray raw = d.get("data", PackedByteArray());
		p.load = [raw](std::vector<uint8_t> &v) {
			PackedByteArray u = raw.decompress_dynamic(64 << 20, 3); // 3: gzip
			v.assign(u.ptr(), u.ptr() + u.size());
			return !v.empty();
		};
		out->places.push_back(std::move(p));
	}
	out->init(g);
	g.builders.push_back(out);
	return out;
}

} // namespace globe
