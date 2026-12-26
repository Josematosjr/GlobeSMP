shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
// Smoke over volcanoes, steam over hot springs, spray under waterfalls: a few large puffs that rise, grow and fade.
// All of them are one draw call, moved only here. COLOR: kind / 4, size / 64, number of the puff, chance.
#include "air.gdshaderinc"
global uniform float g_time;
uniform vec3 light = vec3(1.0);
varying vec4 tint;
varying vec2 uv;
varying vec2 pick;
varying vec4 hz;
void vertex() {
	int kind = int(COLOR.r * 4.0 + 0.5);
	float size = COLOR.g * 64.0, turn = COLOR.b, luck = COLOR.a;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float life = kind == 0 ? 26.0 : (kind == 1 ? 7.0 : 2.6), rise = kind == 0 ? 10.0 : (kind == 1 ? 2.4 : 1.6);
	float t = fract(g_time / life + turn), sec = t * life;
	vec2 wind = vec2(1.0, 0.35) * g_cloud2.w * (kind == 0 ? 5.5 : 1.6);
	at += vec3(sin(luck * 40.0), 0.0, cos(luck * 91.0)) * size * (kind == 0 ? 0.35 : 0.9);
	at.y += rise * sec * (1.0 - 0.35 * t) + (kind == 2 ? -1.0 : 0.0);
	at.xz += wind * sec * t;
	float wide = size * (kind == 0 ? 1.2 + 3.6 * t : (kind == 1 ? min(1.0, 16.0 / size) * (0.5 + 1.1 * t) : 0.45 + 0.8 * t));
	vec3 to = at - CAMERA_POSITION_WORLD;
	float away = length(to);
	float a = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.45, 1.0, t)) * (kind == 0 ? 0.85 : (kind == 1 ? 0.42 : 0.34));
	a *= smoothstep(wide * 0.6, wide * 1.6, away); // nobody ends up inside a puff that fills the picture
	float s = sin(luck * 60.0 + t * 0.6), c = cos(luck * 60.0 + t * 0.6);
	vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	if (a > 0.004) v.xy += mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy * wide;
	VERTEX = v;
	vec3 ember = vec3(1.0, 0.32, 0.08) * (1.0 - smoothstep(0.0, 0.35, t)) * 0.9;
	tint = kind == 0 ? vec4(light * vec3(0.17, 0.155, 0.15) + ember, a) : vec4(light * vec3(0.92, 0.95, 1.0), a);
	hz = air_between(to, CAMERA_POSITION_WORLD.y);
	uv = UV;
	pick = vec2(luck, turn) * 7.0;
}
void fragment() {
	vec2 q = floor(uv * 14.0) / 14.0 + 0.5 / 14.0; // made of blocks, like everything here
	float r = length(q - 0.5) * 2.0;
	float n = textureLod(g_puffs, q * 0.055 + pick, 0.0).r;
	float a = tint.a * smoothstep(1.0, 0.5, r + (n - 0.5) * 0.9);
	if (a < 0.01) discard;
	ALBEDO = mix(tint.rgb * (0.8 + 0.4 * n), hz.rgb, hz.a);
	ALPHA = a;
}
