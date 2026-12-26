shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// The glowing crescent behind a blade: a white edge, the weapon's colour, then nothing. Clear steps, no blur.
// COLOR.a: how fresh this part is, UV.y: 0 at the tip, 1 at the inner side.
void fragment() {
	float k = COLOR.a;
	float w = UV.y / max(k, 0.05); // it gets thinner towards its tail
	if (w > 1.0) discard;
	float white = step(w, 0.2) * step(0.3, k);
	float edge = step(w, 0.55);
	ALBEDO = mix(COLOR.rgb * (0.95 + 0.55 * edge), vec3(1.6), white);
	ALPHA = mix(0.34, 0.85, edge) * smoothstep(0.0, 0.35, k);
}
