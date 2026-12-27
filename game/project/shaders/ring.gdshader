shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A ring on the ground that runs outward: two clear bands and short teeth on the outside.
uniform vec3 color : source_color = vec3(1.0, 0.6, 0.2);
uniform float k = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float tooth = step(0.5, fract(atan(p.y, p.x) * 2.546479)) * 0.09; // sixteen of them
	float edge = 0.88 + tooth;
	float thin = mix(0.34, 0.1, k);
	if (r > edge || r < edge - thin) discard;
	float hot = step(edge - thin * 0.4, r);
	ALBEDO = mix(color, vec3(1.35, 1.2, 0.85), hot * (1.0 - k));
	ALPHA = mix(0.55, 0.9, hot) * (1.0 - smoothstep(0.55, 1.0, k));
}
