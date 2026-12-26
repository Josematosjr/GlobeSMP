shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// The tunnel of light at the highest speeds. UV.x around, UV.y along: 0 beside the ship, 1 far ahead.
uniform float power = 0.0;
uniform float run = 0.0;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void fragment() {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		float n = i == 0 ? 150.0 : 64.0;
		float ax = UV.x * n;
		float id = floor(ax);
		float r = h(vec2(id, 3.0 + float(i)));
		float y = UV.y * (i == 0 ? 1.4 : 0.9) + run * (0.7 + r * 0.9) + r * 17.0;
		float on = step(0.45, h(vec2(id, floor(y))));
		float f = fract(y);
		float streak = on * smoothstep(0.0, 0.5, f) * (1.0 - smoothstep(0.8, 1.0, f));
		float x = abs(fract(ax) - 0.5) * 2.0;
		streak *= 1.0 - smoothstep(0.15, 0.75 - 0.3 * UV.y, x);
		vec3 k = r < 0.45 ? vec3(0.18, 0.5, 1.0) : (r < 0.7 ? vec3(0.42, 0.24, 1.0) : (r < 0.87 ? vec3(0.8, 0.26, 1.0) : vec3(0.7, 0.92, 1.0)));
		c += k * streak * (i == 0 ? 0.9 : 0.6);
	}
	float far = smoothstep(0.62, 1.0, UV.y);
	c += vec3(0.05, 0.1, 0.32) * (0.4 + far);
	c += vec3(0.55, 0.8, 1.0) * (far * far * 0.8 + pow(far, 9.0) * 6.0);
	ALBEDO = c * power * smoothstep(0.0, 0.16, UV.y);
}
