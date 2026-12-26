shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
global uniform float g_time;
global uniform vec3 g_ambient;
uniform vec2 offset;
uniform float cover = 0.56;
uniform vec4 tint : source_color = vec4(1.0);
uniform float sunlight = 1.0;
varying vec3 w;
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = floor((w.xz + offset + vec2(g_time * 1.6, 0.0)) / 14.0);
	float v = n(p * 0.09) * 0.65 + n(p * 0.23) * 0.35;
	if (v < cover) discard;
	float d = length(w.xz - CAMERA_POSITION_WORLD.xz);
	ALBEDO = tint.rgb * (g_ambient * 0.9 + vec3(0.75) * sunlight);
	ALPHA = 0.78 * (1.0 - smoothstep(1500.0, 3400.0, d));
}
