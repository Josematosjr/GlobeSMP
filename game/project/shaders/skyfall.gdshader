shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Water that leaves a floating island and falls into the sea of clouds. All falls are one draw call: a curved sheet each, solid
// colours in large pixels, holes instead of see-through edges. INSTANCE_CUSTOM: half its width, how far it falls, chance.
#include "air.gdshaderinc"
#include "bend.gdshaderinc"
global uniform float g_time;
uniform vec3 light = vec3(1.0);
varying vec2 q; // across and down, in blocks
varying flat vec3 size;
varying vec4 hz;
void vertex() {
	size = INSTANCE_CUSTOM.xyz;
	float u = VERTEX.x, down = VERTEX.y, wide = size.x * (1.0 + 0.3 * down);
	vec3 l = vec3(u * wide, -down * size.y, -(0.6 + 7.0 * sqrt(down)) + u * u * (0.8 + 1.6 * down));
	vec3 v = (MODEL_MATRIX * vec4(l, 1.0)).xyz, n = vec3(0.0, 1.0, 0.0);
	hz = air_between(v - g_anchor, g_anchor.y);
	q = vec2(u * wide, down * size.y);
	bend(v, n);
	VERTEX = (VIEW_MATRIX * vec4(v, 1.0)).xyz;
}
float chance(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float down = q.y / size.y;
	float col = floor(q.x * 2.0) + floor(size.z * 97.0);
	float fast = 15.0 + 9.0 * chance(vec2(col, 3.0)); // every strand has its own pace
	float y = q.y - g_time * fast;
	float a = chance(vec2(col, floor(y / 3.0))), b = chance(vec2(floor(col / 3.0), floor((q.y - g_time * 14.0) / 9.0)));
	// ragged at the sides, and in pieces before it reaches the clouds
	float edge = abs(q.x) / (size.x * (1.0 + 0.3 * down));
	if (edge > 0.72 + 0.26 * a || down > 0.72 + 0.28 * a * (1.2 - edge * 0.5)) discard;
	float k = 0.3 + 0.35 * b + 0.45 * step(0.62, a) + 0.3 * smoothstep(0.6, 1.0, down);
	vec3 c = mix(vec3(0.16, 0.5, 0.86), vec3(0.86, 0.96, 1.0), clamp(k, 0.0, 1.0));
	ALBEDO = shown(mix(c * (light * 0.72 + vec3(0.13, 0.2, 0.3)), hz.rgb, hz.a));
}
