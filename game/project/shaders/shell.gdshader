shader_type spatial;
render_mode cull_back, unshaded, shadows_disabled, fog_disabled, depth_draw_never;
// Clouds and air of a planet seen from space, a thin ball around the land. The clouds follow the same picture as those near the ground.
uniform sampler2D clouds : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform sampler2D puffs : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform vec4 glow : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform vec3 dusk : source_color = vec3(1.0, 0.45, 0.2);
uniform vec3 tone : source_color = vec3(1.0);
uniform vec3 sun = vec3(1.0, 0.0, 0.0);
uniform float fade = 1.0;
uniform float amount = 1.0;
varying vec3 out_;
void vertex() { out_ = normalize(mat3(MODEL_MATRIX) * NORMAL); }
float cover(vec2 uv) {
	float f = (texture(puffs, uv * vec2(22.0, 11.0)).r - 0.5) * 0.34 + (texture(puffs, uv * vec2(64.0, 32.0)).r - 0.5) * 0.2;
	return smoothstep(0.6, 1.08, texture(clouds, uv).r + f);
}
void fragment() {
	float s = dot(out_, sun);
	float day = smoothstep(-0.12, 0.3, s);
	float k = cover(UV) * amount;
	float lit = clamp(1.0 + (cover(UV + vec2(0.0022, -0.0016)) - k) * -0.55, 0.45, 1.1);
	float evening = smoothstep(0.32, 0.0, s) * smoothstep(-0.22, 0.02, s);
	vec3 white = tone * mix(vec3(1.0), dusk * 1.2, evening * 0.85) * lit * (0.012 + 1.05 * day);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float air = clamp(0.1 + pow(edge, 2.6) * 1.1, 0.0, 0.97);
	vec3 blue = mix(glow.rgb, dusk, evening * 0.75) * (0.004 + day);
	float a = sqrt(k) * 0.92;
	vec3 c = white * a;
	c = c * (1.0 - air) + blue * air;
	a = 1.0 - (1.0 - a) * (1.0 - air);
	ALBEDO = c / max(a, 0.001);
	ALPHA = a * fade;
}
