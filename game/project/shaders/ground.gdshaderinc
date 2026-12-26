// Natural ground: turf has several pictures, and where two kinds of ground meet, the stronger one hangs over the other
// in short, crisp teeth, like turf over the side of a block. Nothing is mixed or dithered.
#include "res://shaders/wide.gdshaderinc"
global uniform sampler2D g_ground : filter_nearest, repeat_enable; // 128 x 128 blocks: face on top (10 bits), natural or not, height
uniform ivec4 turf[8]; // one bit per layer: is it the top of turf? Three more pictures of it come right after
bool is_turf(float la) { int i = int(la); return ((turf[i >> 7][(i >> 5) & 3] >> (i & 31)) & 1) != 0; }
vec3 toss(vec2 q) { // three numbers from 0 to 1 for a place
	vec3 a = fract(vec3(q.xyx) * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yxz + 33.33);
	return fract((a.xxy + a.yzz) * a.zyx);
}
int top_layer(vec4 g) { return int(g.r * 255.0 + 0.5) | (int(g.g * 255.0 + 0.5) & 3) << 8; }
int rank(float la) { return int(la) + (is_turf(la) ? 2048 : 0); } // turf lies over all, the rest in a fixed order
// The face to show here instead of la. p: place on the map in blocks, y: height, far: how far away, k: wide_patch
float ground_layer(float la, vec2 p, float y, float far, float k) {
	vec2 cell = floor(p);
	if (far < g_ground_at.z) {
		vec2 px = floor(fract(p) * 16.0), rim = min(px, 15.0 - px); // pixels to the nearest side, both ways
		if (min(rim.x, rim.y) < 4.0) {
			vec2 side = floor(p + 0.5), bit = floor(p * 8.0); // the borders this lies at, and which tooth along them
			vec2 reach = 1.0 + floor(vec2(toss(vec2(side.x * 31.0, bit.y)).x, toss(vec2(bit.x, side.y * 31.0 + 7.0)).y) * 3.6);
			vec4 a = texelFetch(g_ground, ivec2(mod(cell, 128.0)), 0);
			if (a.g * 255.0 > 3.5 && top_layer(a) == int(la) && abs(a.b * 255.0 + 1.0 - y) < 0.5) {
				int best = rank(la);
				vec2 dir = sign(px - 7.5), mine = cell;
				for (int i = 0; i < 2; i++) {
					if ((i == 0 ? rim.x : rim.y) >= (i == 0 ? reach.x : reach.y)) continue;
					vec2 to = mine + (i == 0 ? vec2(dir.x, 0.0) : vec2(0.0, dir.y));
					vec4 b = texelFetch(g_ground, ivec2(mod(to, 128.0)), 0);
					// only natural ground, at most one step apart, and only the stronger kind reaches over
					if (b.g * 255.0 < 3.5 || abs(a.b - b.b) > 0.006 || rank(float(top_layer(b))) <= best) continue;
					la = float(top_layer(b));
					best = rank(la);
					cell = to;
				}
			}
		}
	}
	if (is_turf(la)) {
		vec2 r = toss(cell).xy;
		if (r.x < 0.36) la += 1.0; // tufts
		else if (r.x < 0.38 + 0.20 * smoothstep(0.1, 0.8, k)) la += 2.0; // flowers, in drifts
		else if (r.x > 0.98 - 0.08 * smoothstep(0.1, 0.8, -k)) la += 3.0; // worn
	}
	return la;
}
