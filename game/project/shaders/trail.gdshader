shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Ribbons of light behind passing ships. All of them are one mesh, made anew every frame by client/flyby.gd.
void fragment() {
	float side = 1.0 - UV.x * UV.x;
	ALBEDO = mix(COLOR.rgb, vec3(1.0), side * side * COLOR.a * 0.7);
	ALPHA = COLOR.a * side;
}
