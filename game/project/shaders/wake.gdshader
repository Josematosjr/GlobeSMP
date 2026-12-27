shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// Foam behind boats, lying on the water. All of it is one mesh, made anew every frame by client/part_boat.gd.
// COLOR.a: how much is left of it. UV.x: across the strip from -1 to 1. origin: where the view starts, so the foam stays put.
global uniform vec3 g_ambient;
uniform vec2 origin = vec2(0.0);
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float spot(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	vec4 h = fract(sin(vec4(dot(i, vec2(12.99, 78.23)), dot(i + vec2(1, 0), vec2(12.99, 78.23)), dot(i + vec2(0, 1), vec2(12.99, 78.23)), dot(i + vec2(1, 1), vec2(12.99, 78.23)))) * 437.58);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}
void fragment() {
	vec2 p = at.xz + origin;
	float v = spot(p * 1.7) * 0.6 + spot(p * 4.1 + 7.0) * 0.4 + (1.0 - UV.x * UV.x) * 0.5 - 0.5; // ragged at the sides
	float t = mix(0.8, -0.02, COLOR.a); // it breaks into flakes as it goes
	ALBEDO = COLOR.rgb * (0.3 + 1.0 * min(vec3(1.0), g_ambient * 1.5));
	ALPHA = smoothstep(t, t + 0.07, v) * 0.72 + smoothstep(t - 0.25, t, v) * 0.18;
}
