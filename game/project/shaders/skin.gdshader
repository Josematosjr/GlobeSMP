shader_type spatial;
render_mode cull_back;
// One 128x128 picture holds everything for body, clothes and jewellery:
// top left colour, top right height, bottom left shine (R metal, G smooth, B glow).
uniform sampler2D skin : source_color, filter_nearest;
uniform sampler2D skin_raw : filter_nearest;
uniform float bump = 1.2;
void fragment() {
	vec2 uv = UV * 0.5;
	vec4 c = texture(skin, uv);
	if (c.a < 0.5) discard;
	ALBEDO = c.rgb;
	float px = 0.5 / 64.0;
	vec2 hu = uv + vec2(0.5, 0.0);
	float h = texture(skin_raw, hu).r;
	float hx = texture(skin_raw, hu + vec2(px * 0.5, 0.0)).r - texture(skin_raw, hu - vec2(px * 0.5, 0.0)).r;
	float hy = texture(skin_raw, hu + vec2(0.0, px * 0.5)).r - texture(skin_raw, hu - vec2(0.0, px * 0.5)).r;
	NORMAL = normalize(NORMAL - (TANGENT * hx - BINORMAL * hy) * bump);
	vec3 m = texture(skin_raw, uv + vec2(0.0, 0.5)).rgb;
	METALLIC = m.r;
	ROUGHNESS = mix(0.95, 0.15, m.g);
	EMISSION = c.rgb * m.b * 1.5;
	ALBEDO *= mix(0.85, 1.0, h);
}
