// Natural ground: turf has several pictures, and where two kinds of ground meet, each reaches into the other in chunky bits.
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
// The face to show here instead of la. p: place on the map in blocks, y: height, far: how far away, k: wide_patch
float ground_layer(float la, vec2 p, float y, float far, float k) {
	vec2 cell = floor(p);
	if (far < g_ground_at.z) {
		vec2 px = floor(p * 16.0) + 0.5;
		vec2 off = (toss(floor(px / 4.0)).xy - 0.5) * 0.62 + (toss(floor(px / 2.0) + 71.0).xy - 0.5) * 0.36;
		vec2 to = floor(px / 16.0 + off * (1.0 - smoothstep(g_ground_at.z * 0.6, g_ground_at.z, far)));
		if (to != cell) {
			vec4 a = texelFetch(g_ground, ivec2(mod(cell, 128.0)), 0), b = texelFetch(g_ground, ivec2(mod(to, 128.0)), 0);
			// only between natural ground, at most one step apart, and only on what is the top there
			if (a.g * 255.0 > 3.5 && b.g * 255.0 > 3.5 && abs(a.b - b.b) < 0.006 && top_layer(a) == int(la) && abs(a.b * 255.0 + 1.0 - y) < 0.5) {
				la = float(top_layer(b));
				cell = to;
			}
		}
	}
	if (is_turf(la)) {
		vec2 r = toss(cell).xy;
		if (r.x < 0.36) la += 1.0; // tufts
		else if (r.x < 0.40 + 0.34 * smoothstep(0.1, 0.8, k)) la += 2.0; // flowers, in drifts
		else if (r.x > 0.97 - 0.2 * smoothstep(0.1, 0.8, -k)) la += 3.0; // worn
	}
	return la;
}
