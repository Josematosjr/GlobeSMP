shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Burning air around the ship while it enters the atmosphere. UV.y: 0 at the nose, 1 at the tail.
uniform float power = 0.0;
uniform float run = 0.0;
uniform vec3 inner : source_color = vec3(1.0, 0.82, 0.5);
uniform vec3 outer : source_color = vec3(1.0, 0.32, 0.06);
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void fragment() {
	float rim = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float x = UV.x * 22.0;
	float n = noise(vec2(x, UV.y * 4.0 - run * 5.0)) * 0.6 + noise(vec2(x * 2.6, UV.y * 7.0 - run * 9.0)) * 0.4;
	float fade = pow(1.0 - UV.y, 1.2);
	float body = smoothstep(0.4, 0.85, n + fade * 0.28);
	float nose = pow(fade, 6.0);
	float k = clamp(body * fade * (0.35 + 0.65 * rim) + nose * 0.6 + pow(rim, 2.5) * fade * 0.45, 0.0, 1.0) * power;
	vec3 c = mix(outer, inner, clamp(body * fade * 1.3 + nose, 0.0, 1.0));
	ALBEDO = c * k * 1.35;
	ALPHA = clamp(k * 0.75, 0.0, 1.0);
}
