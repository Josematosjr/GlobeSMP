shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, skip_vertex_transform;
// A column of smoke over a wreck: cubes that rise, grow, drift with the wind and shrink away. One draw call, nothing on
// the processor. COLOR: r where in its rise it starts, g and b chance.
#include "air.gdshaderinc"
#include "screen.gdshaderinc"
global uniform float g_time;
const float LIFE = 9.0;
const float HIGH = 24.0;
varying vec4 hz;
varying flat vec3 tint;
void vertex() {
	float t = fract(g_time / LIFE + COLOR.r);
	float size = 1.9 * smoothstep(0.0, 0.45, t + 0.12) * (1.0 - smoothstep(0.62, 1.0, t));
	float turn = COLOR.g * 40.0 + t * 2.4;
	vec3 v = VERTEX * size * (0.7 + 0.6 * COLOR.b);
	mat2 r = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	v.xz = r * v.xz;
	vec3 n = NORMAL;
	n.xz = r * n.xz;
	vec3 at = MODEL_MATRIX[3].xyz + v;
	at.y += t * HIGH * (0.8 + 0.3 * COLOR.g);
	at.xz += (vec2(COLOR.g, COLOR.b) - 0.5) * (0.5 + 3.2 * t) + vec2(1.0, 0.4) * t * t * (2.0 + 7.0 * g_cloud2.w);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	float light = clamp(0.16 + 0.84 * smoothstep(-0.12, 0.25, g_sun.y), 0.0, 1.0);
	tint = mix(vec3(0.16, 0.15, 0.17), vec3(0.46, 0.45, 0.48), smoothstep(0.0, 0.6, t)) * (0.78 + 0.22 * n.y) * light;
	tint += vec3(0.9, 0.35, 0.08) * (1.0 - smoothstep(0.0, 0.09, t)) * 0.7; // lit from below
	hz = air_between(at - CAMERA_POSITION_WORLD, CAMERA_POSITION_WORLD.y);
}
void fragment() { ALBEDO = shown(mix(tint, hz.rgb, hz.a)); }
