shader_type canvas_item;
render_mode blend_premul_alpha;
// Over the whole picture: glow at the edges while the air burns, white when going through clouds, tunnel edges in warp.
uniform float heat = 0.0;
uniform float mist = 0.0;
uniform float rush = 0.0;
uniform vec3 fire : source_color = vec3(1.0, 0.42, 0.12);
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p * vec2(0.86, 0.94));
	float ang = atan(p.y, p.x);
	float tongue = h(vec2(floor(ang * 14.0), floor(TIME * 14.0))) * 0.5 + 0.5;
	float e = pow(smoothstep(0.62, 1.4, r), 1.4) * heat * (0.72 + 0.28 * tongue);
	vec3 c = fire * e * 0.7;
	float w = mist * (0.75 + 0.25 * smoothstep(1.2, 0.0, r));
	c = mix(c, vec3(0.93, 0.96, 1.0), w);
	float v = smoothstep(0.7, 1.5, r) * rush;
	c += vec3(0.16, 0.12, 0.5) * v * 0.5;
	COLOR = vec4(c, clamp(w + e * 0.6 + v * 0.25, 0.0, 1.0));
}
