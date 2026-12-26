shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// A soft square of shade under people, animals and ships, for computers without real shadows.
varying float k;
void vertex() { k = COLOR.a; }
void fragment() {
	vec2 q = (floor(UV * 12.0) + 0.5) / 12.0;
	ALBEDO = vec3(0.0);
	ALPHA = k * smoothstep(1.0, 0.25, length(q - 0.5) * 2.0);
}
