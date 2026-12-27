shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// The rooms inside ships: lamps and windows light every corner of the mesh, no real lights. Colours are in the vertices, as in
// hull.gdshader: alpha 0 is a lamp. Places in the ship's own metres.
uniform sampler2D sheet : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 lamps[16];
uniform int lamp_count = 0;
uniform vec3 lamp_tone = vec3(1.0, 0.8, 0.6);
uniform vec4 panes[4]; // place and how large
uniform int pane_count = 0;
uniform float glow = 1.0;
uniform vec4 cloth_a : source_color = vec4(0.8, 0.4, 0.2, 1.0); // the sofa
uniform vec4 cloth_b : source_color = vec4(0.2, 0.3, 0.6, 1.0); // blankets and cushions
global uniform vec3 g_ambient;
global uniform float g_sun_vis;
varying vec3 col;
varying vec3 light;
varying flat float kind;
void vertex() {
	kind = COLOR.a;
	col = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	if (kind > 0.6 && kind < 0.8) col *= kind < 0.73 ? cloth_a.rgb : cloth_b.rgb;
	light = vec3(0.15, 0.13, 0.14) * (1.1 + 0.35 * NORMAL.y);
	for (int i = 0; i < lamp_count; i++) {
		vec3 d = lamps[i].xyz - VERTEX;
		float r = length(d);
		light += lamp_tone * lamps[i].w * (0.3 + 0.7 * max(0.0, dot(NORMAL, d / max(r, 0.01)))) / (0.4 + r * r * 1.5) * 1.05;
	}
	vec3 sky = g_ambient * (0.9 + 0.7 * g_sun_vis) + vec3(0.012, 0.02, 0.04);
	for (int i = 0; i < pane_count; i++) {
		vec3 d = panes[i].xyz - VERTEX;
		float r = length(d);
		light += sky * panes[i].w * (0.2 + 0.8 * max(0.0, dot(NORMAL, d / max(r, 0.01)))) / (0.7 + r * r);
	}
	light = light / (1.0 + 0.22 * dot(light, vec3(0.34))); // no wall burns out beside a lamp
	light *= COLOR.a > 0.2 ? UV2.x : 1.0; // corners are darker
}
void fragment() {
	float t = kind > 0.8 && kind < 0.95 ? mix(1.0, texture(sheet, UV).r, 0.45) : 1.0;
	ALBEDO = kind < 0.25 ? col * 1.45 * mix(0.25, 1.0, glow) : col * light * t;
}
