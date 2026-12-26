shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Chunky flames on torches and camp fires: three flat colours in large pixels that lick upwards ten times a second.
// One draw call for all of them. COLOR: r chance, g how wide compared with its height.
#include "air.gdshaderinc"
#include "screen.gdshaderinc"
global uniform float g_time;
global uniform float g_home;
varying vec2 uv;
varying flat vec2 luck;
varying vec4 hz;
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz, to = at - CAMERA_POSITION_WORLD;
	float tall = length(MODEL_MATRIX[1].xyz);
	vec3 right = normalize(vec3(-to.z, 0.0, to.x) + vec3(1e-4, 0.0, 0.0));
	float sway = sin(g_time * 2.3 + COLOR.r * 40.0) * 0.06 + g_cloud2.w * 0.05 * (1.0 - g_home);
	at += right * VERTEX.x * tall * COLOR.g + vec3(sway * (VERTEX.y + 0.5) * tall, (VERTEX.y + 0.5) * tall, 0.0);
	at -= normalize(to) * 0.12;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	uv = UV;
	luck = COLOR.rg;
	hz = air_between(to, CAMERA_POSITION_WORLD.y);
}
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float lick(float x, float t) { // smooth steps between chances: how high the flame reaches in this column
	float i = floor(x), f = fract(x);
	return mix(mix(rnd(vec2(i, floor(t))), rnd(vec2(i + 1.0, floor(t))), f), mix(rnd(vec2(i, floor(t) + 1.0)), rnd(vec2(i + 1.0, floor(t) + 1.0)), f), fract(t));
}
void fragment() {
	vec2 q = floor(vec2(uv.x, 1.0 - uv.y) * vec2(10.0, 14.0)) + 0.5;
	float t = floor(g_time * 10.0) * 0.45 + luck.x * 60.0;
	float x = (q.x - 5.0) / 5.0, y = q.y / 14.0;
	float wide = 0.86 - 0.34 * smoothstep(0.0, 0.16, 0.16 - y); // drawn in at the foot
	float high = (1.0 - pow(abs(x) / wide, 1.7)) * (0.5 + 0.5 * lick(q.x * 0.55 + luck.x * 9.0, t));
	float d = high - y;
	if (abs(x) > wide || d < 0.0) discard;
	vec3 c = d < 0.13 ? vec3(0.93, 0.2, 0.03) : (d < 0.34 ? vec3(1.0, 0.45, 0.05) : (d < 0.56 ? vec3(1.0, 0.75, 0.2) : vec3(1.0, 0.95, 0.66)));
	ALBEDO = shown(mix(c * 1.15, hz.rgb, hz.a));
}
