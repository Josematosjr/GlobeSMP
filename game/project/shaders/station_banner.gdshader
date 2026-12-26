shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "station.gdshaderinc"
uniform sampler2D cloth : source_color, filter_nearest_mipmap;
global uniform float g_time;
varying vec3 sp;
varying flat vec2 li;
varying flat vec3 nw;
void vertex() {
	li = INSTANCE_CUSTOM.xy;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nw = normalize((MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	float loose = UV.y * UV.y * (1.0 - 0.8 * li.x);
	w += nw * (sin(g_time * 0.9 + w.x + w.z + UV.y * 3.0) * 0.12 + 0.05) * loose;
	sp = w + origin;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec4 t = texture(cloth, UV);
	if (t.a < 0.5) discard;
	vec3 n = FRONT_FACING ? nw : -nw;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 own_sun = ink(t.rgb);
	vec3 own_light = own_sun * (station_light(sp, n, 1.0, li.x, li.y) + 0.22);
	to_screen(own_sun, own_light);
	ALBEDO = own_sun;
	EMISSION = own_light;
}
void light() { DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR * sun_open(li.x) / PI; }
