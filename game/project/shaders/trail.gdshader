shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Ribbons of light behind ships, all in one mesh made anew every frame (client/trails.gd, client/flyby.gd). UV.x: across, from -1 to 1.
// COLOR.a: how much is left of it.
void fragment() {
	float k = pow(max(0.0, 1.0 - UV.x * UV.x), 1.5) * COLOR.a;
	float core = pow(max(0.0, 1.0 - abs(UV.x) * 2.2), 2.0) * COLOR.a;
	ALBEDO = COLOR.rgb * k * 1.1 + (COLOR.rgb * 0.5 + 0.5) * core * 0.6;
	ALPHA = clamp(k * 0.5, 0.0, 1.0); // stays visible in front of a bright sky
}
