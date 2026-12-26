shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Glow moths around the player: all of it happens here, see client/sky_life.gd. UV.x: how far out on a wing, UV.y: body or wing.
#include "air.gdshaderinc"
global uniform float g_time;
uniform vec3 home; // the eye in a frame that never jumps
uniform float glow = 1.0;
varying vec3 col;
const vec3 BOX = vec3(44.0, 15.0, 44.0);
vec3 path(vec3 seed, float t) {
	return vec3(sin(t * 0.31 + seed.x * 40.0) * 3.2 + sin(t * 1.3 + seed.z * 9.0) * 0.6, sin(t * 0.47 + seed.y * 30.0) * 1.3 + sin(t * 2.1 + seed.x * 20.0) * 0.25, cos(t * 0.27 + seed.z * 50.0) * 3.2 + cos(t * 1.1 + seed.y * 7.0) * 0.6);
}
void vertex() {
	vec3 seed = INSTANCE_CUSTOM.xyz, p = seed * BOX + path(seed, g_time), ahead = path(seed, g_time + 0.1) - path(seed, g_time);
	p -= home;
	p = mod(p, BOX) - BOX * 0.5;
	float edge = 1.0 - smoothstep(0.8, 1.0, max(max(abs(p.x), abs(p.z)) / (BOX.x * 0.5), abs(p.y) / (BOX.y * 0.5)));
	vec3 f = normalize(vec3(ahead.x, 0.0, ahead.z) + vec3(1e-4, 0.0, 0.0)), r = vec3(-f.z, 0.0, f.x);
	float a = sin(g_time * (13.0 + 4.0 * seed.x) + seed.y * 40.0) * 0.95 + 0.25, big = (0.5 + 0.35 * INSTANCE_CUSTOM.w) * edge;
	vec3 v = VERTEX * big;
	float out_ = abs(v.x);
	v = r * sign(v.x) * out_ * cos(a * step(0.5, UV.y)) + vec3(0.0, v.y + out_ * sin(a * step(0.5, UV.y)), 0.0) - f * v.z;
	VERTEX = (VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + p + v, 1.0)).xyz;
	col = COLOR.rgb * mix(vec3(1.0, 0.86, 1.25), vec3(0.75, 1.15, 1.2), step(0.5, INSTANCE_CUSTOM.w)) * glow;
}
void fragment() { ALBEDO = shown(col); }
