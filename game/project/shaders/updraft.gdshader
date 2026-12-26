shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
// Wind that rises: white lines winding up around a vent (see part_aeris.gd). UV.x runs along the line, UV.y across it.
// INSTANCE_CUSTOM: height in blocks / 256, how wide / 16, a number of its own, how strong.
#include "air.gdshaderinc"
global uniform float g_time;
uniform vec3 colour = vec3(1.0);
varying float bright;
void vertex() {
	float high = INSTANCE_CUSTOM.x * 256.0, luck = INSTANCE_CUSTOM.z, len = min(high * 0.35, 14.0 + 10.0 * luck);
	float t = fract(g_time * 13.0 / (high + len) + luck * 7.0);
	float foot = t * (high + len) - len, y = clamp(foot + UV.x * len, 0.0, high), y2 = clamp(foot + UV.x * len + 0.2, 0.0, high + 0.2);
	float r = INSTANCE_CUSTOM.y * 16.0 * (0.45 + 0.55 * fract(luck * 5.7)) * (0.7 + 0.6 * smoothstep(0.0, high, y));
	float a = luck * 40.0 + y * 0.16, a2 = luck * 40.0 + y2 * 0.16;
	vec3 q = (MODEL_MATRIX * vec4(cos(a) * r, y, sin(a) * r, 1.0)).xyz, ahead = (MODEL_MATRIX * vec4(cos(a2) * r, y2, sin(a2) * r, 1.0)).xyz;
	vec3 v = (VIEW_MATRIX * vec4(q, 1.0)).xyz, w = (VIEW_MATRIX * vec4(ahead, 1.0)).xyz;
	float wide = sin(UV.x * PI) * step(0.001, y) * step(y, high - 0.001) * smoothstep(1.2, 4.0, length(v)) * INSTANCE_CUSTOM.w;
	vec3 across = normalize(cross(w - v, v) + vec3(1e-5, 0.0, 0.0));
	VERTEX = v + across * (UV.y - 0.5) * wide * (0.1 + 0.006 * length(v));
	bright = 0.8 * (1.0 - smoothstep(high * 0.75, high, y));
}
void fragment() {
	ALBEDO = shown(colour);
	ALPHA = bright;
}
