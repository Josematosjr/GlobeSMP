// Blocks that are not cubes: furniture, doors, stairs. Their shape is a triangle model or a few boxes, and parts of it can
// depend on the neighbours, so sofas, tables and fences join up without needing blocks of their own for that.
#pragma once
#include "voxel.h"

namespace globe {

struct ModelDef {
	struct Corner { float p[3]; int8_t n[3]; uint8_t rgb[3], kind, tint; }; // tint: 0 own colour, 1 or 2 times that colour of the block
	struct Part { uint8_t need = 0, not_ = 0; std::vector<Corner> v; std::vector<int32_t> i; };
	std::vector<Part> parts;
};

constexpr uint8_t FACE_TURN[4][6] = { { 0, 1, 2, 3, 4, 5 }, { 5, 4, 2, 3, 0, 1 }, { 1, 0, 2, 3, 5, 4 }, { 4, 5, 2, 3, 1, 0 } }; // where a face ends up
inline uint8_t turn_faces(uint8_t m, int t) {
	uint8_t o = 0;
	for (int f = 0; f < 6; f++) if (m >> f & 1) o |= uint8_t(1 << FACE_TURN[t][f]);
	return o;
}
inline void turn_point(float &x, float &z, int t, float mid = 0.5f) {
	const float a = x - mid, b = z - mid;
	if (t == 1) { x = mid + b; z = mid - a; }
	else if (t == 2) { x = mid - a; z = mid - b; }
	else if (t == 3) { x = mid - b; z = mid + a; }
}
inline bool joins(const BlockDef &d, const BlockDef &n) {
	return (n.join && n.join == d.join && (!d.join_turn || n.turn == d.turn)) || (d.join_solid && n.opaque);
}
// Which neighbours a block is joined to. get(face) gives the block next to it.
template <class F> inline uint8_t links_of(const BlockDef &d, F get) {
	if (!d.join && !d.join_solid) return 0;
	uint8_t m = 0;
	for (int f = 0; f < 6; f++) if (joins(d, get(f))) m |= uint8_t(1 << f);
	return m;
}
inline bool shown(uint8_t links, uint8_t need, uint8_t not_) { return (links & need) == need && !(links & not_); }

} // namespace globe
