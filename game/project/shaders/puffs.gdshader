shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Smoke over volcanoes, steam over hot springs, spray under waterfalls: a few round puffs drawn in large pixels.
// They pop up, rise, swell and shrink away. Solid colours in two steps, nothing see-through, so they cost next to nothing.
// All of them are one draw call, moved only here. COLOR: kind / 4, size / 64, number of the puff, chance.
#include "air.gdshaderinc"
global uniform float g_time;
uniform vec3 light = vec3(1.0);
varying vec3 tint;
varying vec2 uv;
varying vec4 hz;
void vertex() {
	int kind = int(COLOR.r * 4.0 + 0.5);
	float size = COLOR.g * 64.0, turn = COLOR.b, luck = COLOR.a;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float life = kind == 0 ? 44.0 : (kind == 1 ? 6.0 : 1.8), rise = kind == 0 ? 12.0 : (kind == 1 ? 2.4 : 2.2);
	float t = fract(g_time / life + turn), sec = t * life;
	vec2 wind = vec2(1.0, 0.35) * g_cloud2.w * (kind == 0 ? 4.0 : 1.6);
	at += vec3(sin(luck * 40.0), 0.0, cos(luck * 91.0)) * size * (kind == 0 ? 0.35 : 0.9);
	at.y += rise * sec * (1.0 - 0.35 * t) + (kind == 2 ? -1.0 : 0.0);
	at.xz += wind * sec * t + vec2(sin(t * 9.0 + luck * 20.0), 0.0) * size * 0.12;
	float wide = kind == 0 ? size * (1.2 + 3.0 * t) : (kind == 1 ? min(size, 4.0) * (0.28 + 0.3 * luck) : min(size, 5.0) * (0.2 + 0.18 * luck));
	float grow = smoothstep(0.0, 0.1, t) * (1.0 + 0.25 * sin(clamp(t * 7.0, 0.0, 1.0) * PI)) * (1.0 - smoothstep(0.6, 1.0, t));
	vec3 to = at - CAMERA_POSITION_WORLD;
	wide *= grow * smoothstep(wide * 0.6, wide * 1.4, length(to)); // nobody ends up inside a puff that fills the picture
	vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	v.xy += VERTEX.xy * wide;
	VERTEX = v;
	vec3 smoke = mix(vec3(0.42, 0.34, 0.38), vec3(0.28, 0.23, 0.28), step(0.5, luck));
	tint = kind == 0 ? mix(vec3(1.0, 0.36, 0.08), light * smoke, smoothstep(0.04, 0.24, t)) : min(light * vec3(0.94, 0.97, 1.0), vec3(1.0));
	hz = air_between(to, CAMERA_POSITION_WORLD.y);
	uv = UV;
}
void fragment() {
	vec2 q = floor(uv * 9.0) - 4.0; // a ball of 9 by 9 pixels
	if (dot(q, q) > 18.5) discard;
	vec2 l = q - vec2(-1.0, -1.5);
	float k = dot(l, l) < 7.0 ? 1.12 : (q.y > 1.5 ? 0.78 : 0.94); // light from above, shade below
	ALBEDO = shown(mix(tint * k, hz.rgb, hz.a));
}
