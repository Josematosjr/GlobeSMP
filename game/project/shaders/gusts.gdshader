shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
// Wind you can see: white lines that sweep past, curl once and are gone. UV.x runs along the line, with most of its corners in the curl, UV.y across it.
#include "air.gdshaderinc"
#include "roof.gdshaderinc"
global uniform float g_time;
uniform vec3 home; // the eye in a frame that never jumps
uniform vec3 colour = vec3(1.0);
uniform float strength = 1.0;
varying float bright;
const vec3 BOX = vec3(56.0, 13.0, 56.0);
vec3 way(float s, vec3 dir, float luck) {
	float turn = clamp((s - 0.4) / 0.24, 0.0, 1.0) * TAU, r = 0.8 + 1.1 * luck;
	vec3 p = dir * (s * 24.0 + sin(turn) * r) + vec3(0.0, (1.0 - cos(turn)) * r, 0.0);
	return p + vec3(0.0, sin(s * 7.0 + luck * 20.0) * 0.5, 0.0) + cross(dir, vec3(0.0, 1.0, 0.0)) * sin(s * 5.0 + luck * 9.0) * 0.8;
}
void vertex() {
	float luck = INSTANCE_CUSTOM.w, period = 4.6 + 3.0 * luck, k = g_time / period + luck * 7.0, round_ = floor(k), t = fract(k);
	vec3 seed = fract(INSTANCE_CUSTOM.xyz + vec3(0.618, 0.414, 0.732) * round_);
	vec3 dir = normalize(vec3(1.0, 0.0, 0.35));
	vec3 at = CAMERA_POSITION_WORLD + vec3(0.0, 4.0, 0.0) - dir * 12.0;
	vec3 p = seed * BOX;
	p.xz -= home.xz;
	p = mod(p, BOX) - BOX * 0.5;
	p.y = (seed.y - 0.35) * BOX.y;
	at += p;
	float s = UV.x < 0.3 ? UV.x * 1.4 : (UV.x < 0.75 ? 0.42 + (UV.x - 0.3) * 0.4444 : 0.62 + (UV.x - 0.75) * 1.52), head = t * 1.5, tail = 0.42;
	vec3 q = at + way(s, dir, luck), ahead = at + way(s + 0.01, dir, luck);
	float inside = clamp((head - s) / tail, 0.0, 1.0); // the piece that shows right now, pointed at both ends
	float wide = sin(inside * PI) * step(s, head) * smoothstep(3.0, 7.0, distance(q, CAMERA_POSITION_WORLD)) * strength * step(roof_top(q.xz), q.y); // never through a house
	vec3 v = (VIEW_MATRIX * vec4(q, 1.0)).xyz, w = (VIEW_MATRIX * vec4(ahead, 1.0)).xyz;
	vec3 across = normalize(cross(w - v, v));
	VERTEX = v + across * (UV.y - 0.5) * wide * (0.055 + 0.0032 * length(v));
	bright = 0.75;
}
void fragment() {
	ALBEDO = shown(colour);
	ALPHA = bright;
}
