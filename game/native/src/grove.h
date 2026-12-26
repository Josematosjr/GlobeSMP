// The trees of all worlds, and the rocks, crystals and corals that stand where trees would.
// One function grows them all: in the wild, beside crash sites, and from saplings.
// Rules every shape keeps: no part further than SPAN blocks sideways; the same tree from every column it reaches into, so
// nothing here may look at x and z themselves; roots beside the trunk one block high, or cutting the trunk doesn't fell it;
// leaves within 6 blocks of wood (HOLD in trees.cpp). To add one: TreeKind in worldgen.h, TREES in data.gd, a case here,
// `crown_height` below, then a line in a biome.
#pragma once

namespace globe {
constexpr int SPAN = 8;

// Where a tree stands: how the wind bends it (blocks sideways per block of height), and whether the place keeps it small.
struct Stand { float lx = 0, lz = 0; bool small = false; };

// How high the crown sits over the ground, for land too far away to show single trees.
inline int crown_height(int kind) {
	switch (kind) {
		case T_JUNGLE: return 17;
		case T_REDWOOD: return 26;
		case T_PINE: return 13;
		case T_SPRUCE: case T_BAOBAB: case T_BIRCH: case T_FLAT: return 10;
		case T_MAPLE: return 9;
		default: return 7;
	}
}

template <class Brush>
void grow_tree(const Brush &w, int x, int y, int z, const TreeDef &t, Rng r, const Stand &at) {
	const uint16_t lg = t.log, lf = t.leaves;
	auto ab = [](int v) { return v < 0 ? -v : v; };
	auto nearest = [](float v) { return int(std::floor(v + 0.5f)); };
	float lx = at.lx, lz = at.lz; // the lean, a little of it also without wind
	auto lean = [&](float most) { lx += (r.f() - 0.5f) * most; lz += (r.f() - 0.5f) * most; };
	const uint32_t salt = r.next();
	// Everything of a living tree goes through these: dx, dy, dz from its foot.
	auto place = [&](int dx, int dy, int dz, uint16_t id, bool wood) {
		if (dy > 2) { dx += nearest(lx * (dy - 2)); dz += nearest(lz * (dy - 2)); }
		if (ab(dx) <= SPAN && ab(dz) <= SPAN) w.put(x + dx, y + dy, z + dz, id, wood);
	};
	auto wood = [&](int dx, int dy, int dz) { place(dx, dy, dz, lg, true); };
	auto leaf = [&](int dx, int dy, int dz) { place(dx, dy, dz, lf, false); };
	auto trunk = [&](int h, int wide = 1) {
		for (int i = -1; i < h; i++)
			for (int a = 0; a < wide; a++)
				for (int c = 0; c < wide; c++) wood(a, i, c);
	};
	// Eight ways round, in order, so that limbs can be spread evenly.
	static const int WAY[8][2] = { { 1, 0 }, { 1, 1 }, { 0, 1 }, { -1, 1 }, { -1, 0 }, { -1, -1 }, { 0, -1 }, { 1, -1 } };
	struct At { int x, y, z; };
	// A straight branch from one place to another.
	auto branch = [&](At a, At b) {
		int n = std::max(std::max(ab(b.x - a.x), ab(b.z - a.z)), ab(b.y - a.y));
		At was = a;
		for (int i = 1; i <= n; i++) {
			float k = float(i) / n;
			At p{ nearest(a.x + (b.x - a.x) * k), nearest(a.y + (b.y - a.y) * k), nearest(a.z + (b.z - a.z) * k) };
			if (p.y != was.y && (p.x != was.x || p.z != was.z)) wood(p.x, was.y, p.z); // an elbow, or the branch seems to hang in the air
			wood(p.x, p.y, p.z);
			was = p;
		}
	};
	// A limb out of the trunk: `out` blocks sideways one of the eight ways, `up` blocks up. Tells where it ends.
	auto limb = [&](At a, int way, int out, int up) {
		const int *d = WAY[way & 7];
		if (d[0] && d[1] && out > 2) out--;
		At b{ a.x + d[0] * out, a.y + up, a.z + d[1] * out };
		branch(a, b);
		return b;
	};
	// Roots that show: one block high, only where there is ground under them.
	auto roots = [&](int wide, int most) {
		int turn = r.range(4);
		for (int k = 0; k < 4 && k < most; k++) {
			int q = (k + turn) & 3, side = wide > 1 ? r.range(wide) : 0;
			int dx = q == 0 ? wide : (q == 2 ? -1 : side), dz = q == 1 ? wide : (q == 3 ? -1 : side);
			uint16_t *under = w.cell(x + dx, y - 1, z + dz);
			if (under && REG[*under].opaque && REG[*under].shape == SHAPE_CUBE) w.put(x + dx, y, z + dz, lg, true);
		}
	};
	// One rounded clump of leaves with a flat underside: the piece all crowns are made of. Bites out of it are two blocks wide, so it looks grown, not torn.
	auto cloud = [&](At c, float rad, int up, int down) {
		int q = int(rad) + 1;
		for (int dy = -down; dy <= up; dy++) {
			float k = dy > 0 ? float(dy) / (up + 0.8f) : float(-dy) / (down * 2.0f + 0.8f), rr = rad * std::sqrt(1.0f - k * k * 0.9f);
			for (int dz = -q; dz <= q; dz++)
				for (int dx = -q; dx <= q; dx++) {
					float bite = float(hash3((c.x + dx + 64) >> 1, (c.y + dy + 64) >> 1, (c.z + dz + 64) >> 1, salt) & 3) * 0.28f;
					float reach = rr + 0.45f - bite;
					if (reach > 0 && dx * dx + dz * dz <= reach * reach) leaf(c.x + dx, c.y + dy, c.z + dz);
				}
		}
	};
	// Leaves hanging from the rim of a crown, one block wide.
	auto drape = [&](At c, int wide, int n, int longest) {
		for (int k = 0; k < n; k++) {
			int dx = r.range(wide * 2 + 1) - wide, dz = r.range(wide * 2 + 1) - wide, len = 1 + r.range(longest);
			if (dx * dx + dz * dz > wide * wide) continue;
			for (int i = 0; i < len; i++) leaf(c.x + dx, c.y - i, c.z + dz);
		}
	};
	// young, grown, old
	const int roll = r.range(100), age = at.small ? 0 : (roll < 22 ? 0 : (roll < 88 ? 1 : 2));
	static const int D8[8][2] = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } };
	int h;
	switch (t.kind) {
		case T_BIRCH: { // slim and airy: a few small clumps up a white stem, sometimes two stems from one foot
			lean(0.14f);
			h = age == 0 ? 5 + r.range(2) : 8 + r.range(4) + age;
			trunk(h);
			int turn = r.range(8);
			cloud({ 0, h, 0 }, 1.7f, 2, 1);
			for (int k = 0; k < 1 + age * 2 && h - 2 - k * 2 > 3; k++) {
				At e = limb({ 0, h - 3 - k * 2 + 1, 0 }, turn + k * 3, 1 + (k & 1), 1);
				cloud(e, 1.8f + 0.3f * (k & 1), 1, k & 1);
			}
			if (age == 2) { At e = limb({ 0, 1, 0 }, turn + 5, 3, h - 4); cloud(e, 2.2f, 2, 1); }
		} break;
		case T_SPRUCE: { // skirts one above another, each wider than the last
			h = age == 0 ? 6 + r.range(3) : (age == 1 ? 12 + r.range(7) : 20 + r.range(6));
			int bare = age == 0 ? 1 : 2 + r.range(2) + age, wide = age == 0 ? 2 : 3 + r.range(2) + (age == 2), tiers = std::max(1, (h - bare) * 2 / 5), rad = 1, left = 0;
			leaf(0, h + 1, 0); leaf(0, h, 0);
			for (int i = h - 1; i >= bare; left++) {
				int skirt = std::min(wide, 1 + left * wide / tiers), deep = left < 1 ? 1 : 2 + (skirt > 2);
				if (i - deep + 1 < bare && left) deep = i - bare + 1;
				for (int k = 0; k < deep; k++, i--) {
					rad = std::max(int(k > 0), skirt - (deep - 1 - k)); // between skirts the stem shows
					for (int dz = -rad; dz <= rad; dz++)
						for (int dx = -rad; dx <= rad; dx++) {
							if (ab(dx) + ab(dz) > rad + rad / 2) continue;
							if (k == deep - 1 && rad > 2 && ab(dx) + ab(dz) == rad + rad / 2 && (hash3(dx, i, dz, salt) & 1)) continue;
							leaf(dx, i, dz);
						}
				}
			}
			trunk(h);
		} break;
		case T_PINE: { // a tall bare stem with flat shelves of needles near the top
			lean(0.2f);
			h = age == 0 ? 7 + r.range(3) : 11 + r.range(5) + age;
			trunk(h);
			int turn = r.range(8), n = 2 + age;
			for (int k = 0; k < n; k++) {
				At e = limb({ 0, h - 2 - k * 2 - (k > 1), 0 }, turn + k * 3, 2 + (k > 0) + (age == 2), 1);
				cloud(e, (k ? 2.4f : 2.8f) + age * 0.2f, 1, 0);
			}
			cloud({ 0, h, 0 }, 2.6f + age * 0.4f, 1, 0);
			if (age) limb({ 0, h / 2, 0 }, turn + 6, 1, 1); // a broken branch
			if (age == 2) roots(1, 3);
		} break;
		case T_PALM: { // a stem in one long curve, and fronds that rise before they fall
			h = age == 0 ? 5 + r.range(2) : 8 + r.range(5);
			int way = r.range(8), stems = age == 2 ? 2 : 1;
			for (int s = 0; s < stems; s++) {
				const int *d = WAY[(way + s * 3) & 7];
				float bend = 1.2f + r.f() * 2.2f;
				int top = h - s * 3, cx = 0, cz = 0;
				for (int i = -1; i < top; i++) {
					float k = i > 0 ? float(i) / top : 0;
					int px = nearest(d[0] * bend * k * k), pz = nearest(d[1] * bend * k * k);
										cx = px; cz = pz;
					wood(cx, i, cz); // steps join corner to corner
				}
				for (int q = 0; q < 8; q++) {
					const int *f = WAY[q];
					int len = f[0] && f[1] ? 3 : 4 + int(salt >> q & 1);
					if (top < 6) len--;
					for (int i = 1; i <= len; i++) {
						int dy = i == 1 ? 0 : (i < len - 1 ? 1 : (i == len - 1 ? 0 : -1));
						leaf(cx + f[0] * i, top + dy, cz + f[1] * i);
						if (i == 1) leaf(cx + f[0], top + 1, cz + f[1]);
					}
				}
				leaf(cx, top, cz); leaf(cx, top + 1, cz);
			}
		} break;
		case T_ACACIA: { // forks low, and every arm carries a flat table of leaves at its own height
			h = age == 0 ? 3 + r.range(2) : 4 + r.range(3) + age;
			lean(0.25f);
			trunk(h);
			int turn = r.range(8), n = 1 + age + (age == 1 && r.range(2));
			for (int k = 0; k < n; k++) {
				At e = limb({ 0, h - 2 - (k & 1), 0 }, turn + k * 8 / n + (k & 1), 2 + (k > 0) + age / 2, 3 + ((k + 1) & 1) + age / 2);
				cloud({ e.x, e.y + 1, e.z }, (k ? 2.7f : 3.4f) + age * 0.25f, 1, 0);
			}
			if (age == 2) roots(1, 3);
		} break;
		case T_BAOBAB: { // a barrel of a trunk with a thin crown of short arms, like roots in the air
			h = age == 0 ? 6 : 8 + r.range(3) + age;
			for (int i = -1; i < h; i++)
				for (int dz = -1; dz <= 1; dz++)
					for (int dx = -1; dx <= 1; dx++) if (i < h - 3 || !(dx && dz) ) if (age || !(dx && dz)) wood(dx, i, dz);
			int turn = r.range(2), n = 4 + age * 2;
			for (int k = 0; k < n; k++) {
				At e = limb({ 0, h - 2, 0 }, turn + k * 8 / n, 4 + (k & 1), 2 + ((k + (salt & 1)) & 1) * 2);
				cloud({ e.x, e.y + 1, e.z }, 1.9f + 0.4f * (k & 1), 1, 0);
			}
		} break;
		case T_CACTUS:
			h = 3 + r.range(4);
			for (int i = 0; i < h; i++) w.put(x, y + i, z, lg, true);
			for (int k = 0; k < 2; k++)
				if (h > 3 && r.range(3)) {
					int d = k * 2 + r.range(2), at = 1 + r.range(h - 3);
					w.put(x + D8[d][0], y + at, z + D8[d][1], lg, true);
					for (int i = 0; i < 2; i++) w.put(x + D8[d][0] * 2, y + at + i, z + D8[d][1] * 2, lg, true);
				}
			if (lf && r.range(2)) w.put(x, y + h, z, lf, false);
			break;
		case T_MUSHROOM: {
			h = 6 + r.range(10);
			int rad = 3 + r.range(3);
			trunk(h);
			if (h > 11) for (auto &d : D8) if (!(d[0] && d[1])) for (int i = -1; i < 2; i++) w.put(x + d[0], y + i, z + d[1], lg, true);
			for (int dy = 0; dy < 4; dy++) {
				int q = dy == 0 || dy == 1 ? rad : (dy == 2 ? rad - 1 : rad - 3);
				for (int dz = -q; dz <= q; dz++)
					for (int dx = -q; dx <= q; dx++) {
						int d = dx * dx + dz * dz;
						if (d > q * q + 1 || (dy == 0 && d < (q - 1) * (q - 1))) continue;
						w.put(x + dx, y + h - 1 + dy, z + dz, lf, false);
					}
			}
		} break;
		case T_CRYSTAL: case T_SHARDS: {
			// leaning prisms from one root
			int n = t.kind == T_CRYSTAL ? 3 + r.range(4) : 2 + r.range(2);
			for (int k = 0; k < n; k++) {
				int len = t.kind == T_CRYSTAL ? (k ? 4 + r.range(6) : 8 + r.range(9)) : 2 + r.range(3);
				float lx = k ? (r.f() - 0.5f) * 1.1f : 0.1f, lz = k ? (r.f() - 0.5f) * 1.1f : 0.1f;
				bool fat = k == 0 && len > 8;
				for (int i = -1; i < len; i++) {
					int px = x + int(std::floor(lx * i + 0.5f)), pz = z + int(std::floor(lz * i + 0.5f));
					uint16_t m = (k & 1) && lf ? lf : lg;
					w.put(px, y + i, pz, m, true);
					if (fat && i < len - 3) { w.put(px + 1, y + i, pz, m, true); w.put(px, y + i, pz + 1, m, true); }
					if (fat && i < len / 2) w.put(px + 1, y + i, pz + 1, m, true);
				}
			}
		} break;
		case T_SPIRE: case T_HOODOO: case T_ICESPIKE: {
			h = t.kind == T_HOODOO ? 6 + r.range(9) : 9 + r.range(17);
			for (int i = -3; i < h; i++) {
				int rad = t.kind == T_HOODOO ? (i > h - 4 && i < h - 1 ? 2 : (i < 1 ? 2 : 1)) : (i < h / 4 ? 2 : (i < h * 2 / 3 ? 1 : 0));
				for (int dz = -rad; dz <= rad; dz++)
					for (int dx = -rad; dx <= rad; dx++)
						if (ab(dx) + ab(dz) <= rad + 1) w.put(x + dx, y + i, z + dz, (lf && (t.kind == T_HOODOO ? (i / 2) % 2 == 0 : i >= h - 2)) ? lf : lg, true);
			}
		} break;
		case T_DEAD: { // bare and crooked, snapped off at the top
			lean(0.3f);
			h = 4 + r.range(3) + age * 2;
			trunk(h);
			int turn = r.range(8);
			for (int k = 0; k < 2 + age; k++) {
				At e = limb({ 0, h - 1 - k * (age > 1 ? 2 : 1), 0 }, turn + k * 3, 1 + r.range(3), 1 + r.range(2));
				if (r.range(2)) limb(e, turn + k * 3 + 1, 1, 1 + r.range(2));
			}
			if (age == 2) roots(1, 4);
		} break;
		case T_JUNGLE: { // a giant above the others: roots like walls, a bare column, and an umbrella on spread arms
			h = age == 0 ? 9 + r.range(3) : 14 + r.range(6) + age * 2;
			int wide = age ? 2 : 1, turn = r.range(8), n = 3 + age;
			trunk(h, wide);
			roots(wide, 4);
			for (int k = 0; k < n; k++) {
				At e = limb({ k & 1 & (wide - 1), h - 2, k >> 1 & (wide - 1) }, turn + k * 8 / n, 3 + (age > 0), 2 + (k & 1));
				cloud({ e.x, e.y + 1, e.z }, 2.5f + age * 0.3f, 2, 0);
				if (age) drape({ e.x, e.y, e.z }, 3, 2, 5);
			}
			cloud({ 0, h + 3, 0 }, 3.0f + age * 0.3f, 3, 1);
			if (age) { At e = limb({ 0, h / 2 + 1, 0 }, turn + 1, 3, 1); cloud({ e.x, e.y + 1, e.z }, 2.0f, 1, 0); }
		} break;
		case T_REDWOOD: { // a pillar: a third of it bare, the rest in short separate boughs, thin at the top
			h = age == 0 ? 16 + r.range(6) : 26 + r.range(10) + age * 3;
			for (int i = h + 2; i >= h / 3; i--) {
				int left = h + 2 - i, step = left % 4, rad = std::min(3, 1 + left / 7) + (step == 3) - (step == 0) - (step == 1 && left > 12);
				if (left < 3) rad = 0;
				for (int dz = -rad; dz <= rad + 1; dz++)
					for (int dx = -rad; dx <= rad + 1; dx++) {
						int ax = dx > 0 ? dx - 1 : -dx, az = dz > 0 ? dz - 1 : -dz;
						if (ax + az > rad + rad / 2) continue;
						if (rad > 2 && ax + az >= rad && (hash3((dx + 8) >> 1, i >> 2, (dz + 8) >> 1, salt) & 3) == 0) continue;
						leaf(dx, i, dz);
					}
			}
			trunk(h, 2);
			for (int i = -1; i < 3; i++) { wood(-1, i, 0); wood(2, i, 1); wood(1, i, -1); wood(0, i, 2); }
			for (int i = -1; i < 1; i++) { wood(-1, i, 1); wood(2, i, 0); wood(0, i, -1); wood(1, i, 2); }
		} break;
		case T_CHERRY: { // short and thick, with arms held wide and blossom hanging from them
			h = age == 0 ? 4 : 5 + r.range(2) + age;
			lean(0.16f);
			int wide = age == 2 ? 2 : 1, turn = r.range(8), n = 2 + age;
			trunk(h, wide);
			if (age) roots(wide, 2 + age);
			for (int k = 0; k < n; k++) {
				At e = limb({ 0, h - 2 - (k & 1), 0 }, turn + k * 8 / n, 2 + age, 2 + (k & 1));
				cloud({ e.x, e.y + 1, e.z }, 2.3f + age * 0.35f, 2, 0);
				drape({ e.x, e.y, e.z }, 3, 4, 3);
			}
			cloud({ 0, h + 2, 0 }, 2.6f + age * 0.4f, 2, 1);
		} break;
		case T_MAPLE: { // an egg of a crown, clump on clump
			h = age == 0 ? 6 : 7 + r.range(3) + age * 2;
			lean(0.1f);
			trunk(h + 1);
			if (age == 2) roots(1, 4);
			int turn = r.range(8), n = 2 + age;
			for (int k = 0; k < n; k++) {
				At e = limb({ 0, h - 3 - (k & 1), 0 }, turn + k * 8 / n, 2 + (age == 2), 2);
				cloud(e, 1.9f + age * 0.4f, 2, age > 0);
			}
			cloud({ 0, h + 1, 0 }, 2.3f + age * 0.3f, 3, 1);
		} break;
		case T_WILLOW: { // a dome whose branches hang almost to the ground
			h = age == 0 ? 4 : 5 + r.range(2) + age;
			int wide = age == 2 ? 2 : 1, turn = r.range(8);
			lean(0.2f);
			trunk(h, wide);
			roots(wide, 4);
			for (int k = 0; k < 3 + age; k++) {
				At e = limb({ 0, h - 2, 0 }, turn + k * 8 / (3 + age), 2 + (age > 0), 2);
				cloud({ e.x, e.y, e.z }, 2.0f + age * 0.3f, 1, 0);
				for (int q = 0; q < 8; q++) { // strands from the outer rim
					const int *d = WAY[q];
					int px = e.x + d[0] * (2 + (age > 0 && !(d[0] && d[1]))), pz = e.z + d[1] * (2 + (age > 0 && !(d[0] && d[1])));
					if (px * px + pz * pz < 14 || r.range(3) == 0) continue;
					int len = std::min(e.y - 1, 2 + r.range(4) + age);
					for (int i = 0; i < len; i++) leaf(px, e.y - i, pz);
				}
			}
			cloud({ 0, h + 1, 0 }, 3.0f + age * 0.3f, 2, 0);
		} break;
		case T_BAMBOO: {
			h = 9 + r.range(9);
			lean(0.16f);
			for (int i = -1; i < h; i++) wood(0, i, 0);
			for (int i = h / 2; i <= h; i += 2) { int d = r.range(4); leaf(D8[d][0], i, D8[d][1]); if (i > h - 5) { leaf(D8[d ^ 1][0], i, D8[d ^ 1][1]); leaf(D8[d][0] * 2, i, D8[d][1] * 2); } }
			leaf(0, h, 0);
		} break;
		case T_MANGROVE: { // stands on its roots
			h = 6 + r.range(3) + age;
			for (int i = 3; i < h; i++) wood(0, i, 0);
			for (int k = 0; k < 4; k++) {
				int px = 0, pz = 0;
				for (int i = 3; i >= -4; i--) { if (i == 2 || i == 0) { px += D8[k][0]; pz += D8[k][1]; } wood(px, i, pz); }
			}
			int turn = r.range(8);
			for (int k = 0; k < 3; k++) { At e = limb({ 0, h - 2, 0 }, turn + k * 3, 3, 1 + (k & 1)); cloud({ e.x, e.y + 1, e.z }, 2.5f, 1, 0); drape({ e.x, e.y, e.z }, 3, 2, 3); }
			cloud({ 0, h + 1, 0 }, 2.8f, 1, 0);
		} break;
		case T_CYPRESS: { // a narrow flame
			h = 6 + r.range(4) + age * 3;
			for (int i = 1; i <= h; i++) {
				int rad = i > h - 2 ? 0 : 1 + (age == 2 && i > 2 && i < h / 3);
				for (int dz = -rad; dz <= rad; dz++) for (int dx = -rad; dx <= rad; dx++) if (ab(dx) + ab(dz) < 2 || (rad == 1 ? i > 2 && i < h - 4 : ab(dx) + ab(dz) < 4)) leaf(dx, i, dz);
			}
			trunk(h - 2);
		} break;
		case T_BUSH:
			wood(0, 0, 0);
			cloud({ 0, r.range(2), 0 }, 1.4f + r.range(3) * 0.4f, 1, 0);
			break;
		case T_LOG: {
			int d = r.range(2) * 2, len = 4 + r.range(4);
			for (int i = 0; i < len; i++) {
				w.put(x + D8[d][0] * i, y, z + D8[d][1] * i, lg, false);
				if (lf && r.range(3) == 0) w.put(x + D8[d][0] * i, y + 1, z + D8[d][1] * i, lf, false);
			}
		} break;
		case T_PUFF: { // round pads of blossom on a trunk that winds: the shape of the second planet
			h = 4 + r.range(3) + age * 2;
			int turn = r.range(8), n = 2 + age;
			At a{ 0, -1, 0 };
			for (int k = 0; k < n; k++) { // the trunk goes one way, then back
				const int *d = WAY[(turn + (k & 1) * 4) & 7];
				At b{ k & 1 ? 0 : d[0] * 2, h * (k + 1) / n, k & 1 ? 0 : d[1] * 2 };
				if (k == 0) { for (int i = -1; i < 2; i++) wood(0, i, 0); a.y = 1; }
				branch(a, b);
				if (k < n - 1) {
					At e = limb(b, turn + (k & 1) * 4 + 1 + r.range(2) - (k & 1), 3, 1);
					cloud({ e.x, e.y + 1, e.z }, 2.2f + age * 0.3f, 1, 0);
				}
				a = b;
			}
			cloud({ a.x, a.y + 1, a.z }, 3.0f + age * 0.5f, 1, 0);
			cloud({ a.x, a.y + 3, a.z }, 1.8f + age * 0.3f, 0, 0);
		} break;
		case T_FLAT: { // one great parasol, thin at the edge, with streamers
			h = age == 0 ? 6 + r.range(2) : 8 + r.range(5) + age;
			const int *d = WAY[r.range(8)];
			int cx = 0, cz = 0;
			for (int i = -1; i < h; i++) {
				if (i == h / 3 || i == h * 2 / 3) { cx += d[0]; cz += d[1]; wood(cx, i - 1, cz); }
				wood(cx, i, cz);
				if (age && i < h / 2) { wood(cx + 1, i, cz); wood(cx, i, cz + 1); }
			}
			for (int k = 0; k < 4; k++) limb({ cx, h - 3, cz }, k * 2 + int(salt & 1), 2 + (age > 0), 2);
			float rad = 3.6f + age * 1.0f;
			cloud({ cx, h, cz }, rad, 0, 0);
			cloud({ cx, h + 1, cz }, rad - 1.2f, 1, 0);
			drape({ cx, h - 1, cz }, int(rad), 6 + age * 2, 4);
		} break;
		case T_COIL: { // climbs, then rolls itself up like a fern, with leaves along its back and a lamp of them at the end
			int way = r.range(4) * 2, big = 2 + (age > 0);
			const int *d = WAY[way];
			h = 4 + r.range(4) + age * 3;
			trunk(h);
			if (age) roots(1, 4);
			static const int ROLL[12][2] = { { 0, 0 }, { 0, 1 }, { 1, 2 }, { 2, 3 }, { 3, 3 }, { 4, 3 }, { 5, 2 }, { 6, 1 }, { 6, 0 }, { 5, -1 }, { 4, -1 }, { 3, 0 } };
			int n = big > 2 ? 12 : 8;
			At a{ 0, h - 1, 0 };
			for (int i = 0; i < n; i++) {
				At b{ d[0] * ROLL[i][0], h + ROLL[i][1], d[1] * ROLL[i][0] };
				branch(a, b);
				if (i && i < 8) leaf(b.x, b.y + 1, b.z);
				if (i > 1 && i < 8 && !(i & 1)) for (int s = -1; s <= 1; s += 2) for (int q = 1; q < 3; q++) leaf(b.x + d[1] * s * q, b.y + 1 - q / 2, b.z + d[0] * s * q);
				a = b;
			}
			cloud({ a.x, a.y - 1, a.z }, 1.0f, 0, 1);
		} break;
		case T_BOULDER: {
			int a = 1 + r.range(3), c = 1 + r.range(3), e = 1 + r.range(3);
			for (int dy = -1; dy <= e; dy++)
				for (int dz = -c; dz <= c; dz++)
					for (int dx = -a; dx <= a; dx++) {
						float q = float(dx * dx) / (a * a + 0.5f) + float(dz * dz) / (c * c + 0.5f) + float(dy * dy) / (e * e + 0.5f);
						if (q < 1.15f) w.put(x + dx, y + dy, z + dz, lf && (hash3(x + dx, y + dy, z + dz, 4) & 3) == 0 ? lf : lg, dy < 0);
					}
		} break;
		case T_CORAL: // branching
			for (int k = 0; k < 4; k++) {
				int px = x, pz = z, py = y, len = 3 + r.range(5);
				for (int i = 0; i < len; i++) {
					w.put(px, py, pz, (k & 1) && lf ? lf : lg, false);
					if (i & 1 || r.range(3) == 0) { px += D8[k][0]; pz += D8[k][1]; w.put(px, py, pz, (k & 1) && lf ? lf : lg, false); }
					py++;
				}
			}
			break;
		case T_TUBES:
			for (int k = 0; k < 5; k++) { int px = x + r.range(4), pz = z + r.range(4); for (int i = 0, n = 2 + r.range(5); i < n; i++) w.put(px, y + i, pz, (k & 1) && lf ? lf : lg, false); }
			break;
		case T_FANPILE: {
			int d = r.range(2), wide = 2 + r.range(2);
			for (int dy = 0; dy <= wide + 1; dy++)
				for (int i = -wide; i <= wide; i++)
					if (i * i + (dy - 1) * (dy - 1) <= wide * wide + 1 && (dy > 1 || std::abs(i) < 2)) w.put(x + (d ? i : 0), y + dy, z + (d ? 0 : i), lg, false);
		} break;
		case T_VENT:
			h = 3 + r.range(5);
			for (int i = -1; i < h; i++)
				for (auto &d : D8) if (!(d[0] && d[1]) || i < h / 2) w.put(x + d[0], y + i, z + d[1], lg, true);
			for (int i = -1; i < h - 1; i++) w.put(x, y + i, z, lf ? lf : lg, true);
			break;
		case T_BERG: {
			int rad = 4 + r.range(4), up = 3 + r.range(9);
			for (int dy = -rad; dy <= up; dy++) {
				float q = dy >= 0 ? rad * (1.0f - float(dy) / (up + 1)) : rad * (1.0f - float(dy * dy) / float((rad + 1) * (rad + 1)));
				for (int dz = -rad; dz <= rad; dz++)
					for (int dx = -rad; dx <= rad; dx++)
						if (ab(dx) + ab(dz) * 1.2f <= q * 1.25f) w.put(x + dx, SEA + 1 + dy, z + dz, dy == up || (dy > 0 && ab(dx) + ab(dz) * 1.2f > q * 0.9f) ? (lf ? lf : lg) : lg, false);
			}
		} break;
		default: { // oak: wide, low and lumpy, on arms you can see from below
			h = age == 0 ? 4 + r.range(2) : 6 + r.range(3) + age;
			lean(0.16f);
			int wide = age == 2 ? 2 : 1, turn = r.range(8), n = 2 + age;
			trunk(h + (age > 0), wide);
			if (age) roots(wide, 1 + age + r.range(2));
			for (int k = 0; k < n && age; k++) {
				At e = limb({ 0, h - 2 - (k & 1), 0 }, turn + k * 8 / n, 2 + age, 2 + (k & 1) * (age - 1));
				cloud({ e.x, e.y + (k & 1), e.z }, 2.2f + age * 0.3f, 1 + (k & 1), 0);
			}
			cloud({ 0, h + (age > 0), 0 }, 2.4f + age * 0.45f, 2, 1);
			if (age == 2) { At e = limb({ 0, h / 2, 0 }, turn + 3, 2, 1); cloud(e, 1.5f, 1, 0); }
		}
	}
}
} // namespace globe
