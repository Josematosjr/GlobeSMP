shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled, shadows_disabled;
// The whole station from outside. The picture holds colour, and light of its own in alpha.
#include "screen.gdshaderinc"
uniform sampler2D paint : source_color, filter_nearest_mipmap_anisotropic;
uniform vec3 near = vec3(0.0, 0.0, -1.0); // middle column and squared radius of the blocks that are drawn for real
varying vec3 at;
varying flat vec3 nw;
void vertex() {
	at = VERTEX - NORMAL;
	nw = NORMAL;
}
void fragment() {
	vec2 k = floor(at.xz / 32.0) - near.xy;
	if (dot(k, k) <= near.z) discard;
	vec4 t = texture(paint, UV);
	t.rgb = ink(t.rgb);
	vec3 own_sun = t.rgb * (1.0 - t.a * 0.8);
	vec3 l = vec3(0.105, 0.115, 0.17) + vec3(0.06, 0.17, 0.36) * max(dot(nw, vec3(0.17, -0.34, -0.92)), 0.0) + vec3(0.03, 0.05, 0.10) * max(-nw.y, 0.0);
	vec3 own_light = t.rgb * l + t.rgb * t.a * t.a * 1.5;
	to_screen(own_sun, own_light);
	ALBEDO = own_sun;
	EMISSION = own_light;
}
void light() { DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * LIGHT_COLOR * 0.8 / PI; }
