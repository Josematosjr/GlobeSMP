// Shared by solid and cutout blocks. CUSTOM0 packs layer, face, corner shade, sky and lamp light.
uniform sampler2DArray tex : source_color, filter_nearest_mipmap, repeat_enable;
global uniform vec3 g_ambient;
global uniform float g_sun_vis;
global uniform float g_ambient_side;
global uniform float g_time;
#include "res://shaders/air.gdshaderinc"
#ifdef SIMPLE // all light is worked out at the corners
global uniform vec3 g_sun_dir;
global uniform vec3 g_sun_light;
varying vec3 lit;
#endif
varying flat float layer;
varying vec2 uvc;
varying vec3 shade; // corner, sky, lamp
varying vec4 hz; // air in front of it: colour and amount
varying vec3 amb; // soft light from the sky, by the way a face looks
#ifndef SIMPLE
varying vec3 wp;
#endif
const vec3 N[8] = vec3[](vec3(1,0,0), vec3(-1,0,0), vec3(0,1,0), vec3(0,-1,0), vec3(0,0,1), vec3(0,0,-1), vec3(0,1,0), vec3(0,1,0));

void unpack_block(vec3 v, vec4 c0, out vec3 n, out int face, out float la, out vec2 u, out vec3 sh) {
	int a = int(c0.x * 255.0 + 0.5), b = int(c0.y * 255.0 + 0.5);
	la = float(a | ((b & 3) << 8));
	face = (b >> 2) & 7;
	n = N[face];
	sh = vec3(float(b >> 5) / 3.0, c0.z, c0.w);
	if (face < 2) u = vec2(face == 0 ? -v.z : v.z, -v.y);
	else if (face < 4) u = v.xz;
	else if (face < 6) u = vec2(face == 4 ? v.x : -v.x, -v.y);
	else u = vec2(face == 7 ? 1.0 : 0.0, -v.y);
}
// Air and soft light, worked out at the corners. w: position in the view's frame, n: normal
vec3 soft_light(vec3 n) {
	float to = max(dot(n, normalize(vec3(g_sun.x, 0.15, g_sun.z))), 0.0);
	return g_ambient * (0.86 + 0.2 * n.y) + (g_side + g_hor) * 0.1 * to * g_ambient_side;
}
#ifdef SIMPLE
#define SURROUND(w, n) hz = air_between(w - CAMERA_POSITION_WORLD, CAMERA_POSITION_WORLD.y); amb = soft_light(n);
#else
#define SURROUND(w, n) hz = air_between(w - CAMERA_POSITION_WORLD, CAMERA_POSITION_WORLD.y); amb = soft_light(n); wp = w;
#endif
// How much a pixel shines by itself is kept in its alpha: 1 is not at all, 0.5 is fully.
float shine(float a) { return clamp(2.0 - a * 2.0 - 0.02, 0.0, 1.0); }
#ifndef SIMPLE
uniform ivec4 loose[8]; // one bit per layer: may this face be slid and mirrored from block to block?
varying flat vec2 play; // how much of that this face allows: sideways and mirrored, also upright
bool is_loose(float la) { int i = int(la); return ((loose[i >> 7][(i >> 5) & 3] >> (i & 31)) & 1) != 0; }
// The same picture never sits twice side by side: each block slides, mirrors and tints it by its own place.
// The size to read is worked out before that, or seams would show between blocks.
vec4 natural(float far) {
	vec2 cell = floor(uvc), u = uvc;
	vec2 q = fract(cell * vec2(0.7548777, 0.5698403) + layer * 0.31);
	q += dot(q, q.yx + 3.7);
	float r = fract(q.x * q.y * 7.13);
	vec2 dx = dFdx(uvc) * 16.0, dy = dFdy(uvc) * 16.0;
	float lod = max(0.0, 0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 1e-8)));
	if (play.x > 0.0) {
		float k = floor(r * 32.0);
		if (mod(k, 2.0) > 0.5) u.x = -u.x;
		if (play.y > 0.0 && mod(k, 4.0) > 1.5) u.y = -u.y;
		u += floor(vec2(k * 0.25, k * 0.5)) * 0.25 * play;
	}
	vec4 c = textureLod(tex, vec3(u, layer), lod);
	c.rgb *= 1.0 + (r - 0.5) * 0.14 * (1.0 - smoothstep(30.0, 90.0, far));
	return c;
}
#endif
vec3 indirect() {
	float s = shade.y * shade.y;
	vec3 lamp = vec3(1.0, 0.76, 0.48) * pow(shade.z, 1.65) * 1.1;
	return (amb * s + lamp + vec3(0.019, 0.021, 0.032)) * mix(0.42, 1.0, shade.x);
}
#ifdef SIMPLE
vec3 sunshine(vec3 n, float soft, float sunny) {
	return mix(max(dot(n, g_sun_dir), 0.0), 0.75, soft) * smoothstep(0.75, 1.0, shade.y) * mix(0.7, 1.0, shade.x) * g_sun_light * sunny;
}
vec3 all_light(vec3 n, float soft) { return indirect() + sunshine(n, soft, 1.0); }
vec3 all_light_at(vec3 n, float soft, vec3 w) { return indirect() + sunshine(n, soft, cloud_shade(w)); }
#endif
#ifndef SIMPLE
// Wet ground after rain: darker, and flat places mirror the sky in patches
void rain_on(inout vec3 c, inout vec3 glow, vec3 n, vec3 to) {
	float w = g_cloud2.z * smoothstep(0.75, 1.0, shade.y);
	if (w <= 0.001) return;
	c *= 1.0 - 0.38 * w;
	if (n.y < 0.5) return;
	vec2 p = floor(wp.xz * 8.0) / 8.0 + g_cloud.xy;
	float pool = smoothstep(0.56, 0.7, textureLod(g_puffs, p / 47.0, 0.0).r) * w;
	vec3 r = reflect(to, vec3(0.0, 1.0, 0.0));
	float f = pow(1.0 - max(r.y, 0.0), 3.0);
	vec2 q = wp.xz * 1.5;
	float h = fract(sin(dot(floor(q), vec2(12.9898, 78.233))) * 43758.5453), t = fract(g_time * 1.3 + h);
	float ring = smoothstep(0.06, 0.0, abs(length(fract(q) - 0.5) - t * 0.45)) * (1.0 - t);
	c *= 1.0 - 0.45 * pool;
	glow += air_color(r) * (0.05 * w + pool * (0.14 + 0.6 * f) + ring * pool * 0.25) * shade.y;
}
// Sunlight broken by waves, dancing on the sea floor
float caustic(vec3 p) {
	vec2 q = p.xz * 0.23 + p.y * 0.07;
	float a = abs(sin(q.x * 3.1 + sin(q.y * 2.3 + g_time * 0.9) * 1.6) + sin(q.y * 2.9 - g_time * 0.7 + sin(q.x * 1.9 - g_time * 0.6) * 1.7));
	return pow(clamp(1.0 - a * 0.62, 0.0, 1.0), 3.0);
}
#endif
