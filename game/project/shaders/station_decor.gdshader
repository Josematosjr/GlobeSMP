shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled;
// Furniture. COLOR: colour and glow. CUSTOM0: sky and lamp light.
#include "station.gdshaderinc"
varying vec3 sp;
varying vec2 li;
void vertex() {
	li = CUSTOM0.xy;
	sp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + origin;
}
void fragment() {
	vec3 n = normalize(cross(dFdy(sp), dFdx(sp)));
	if (dot(n, (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz) < 0.0) n = -n;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * (0.93 + 0.12 * hash13(floor(sp * 8.0 - n * 0.4)));
	vec3 own_sun = c * (1.0 - COLOR.a);
	vec3 own_light = mix(c * station_light(sp, n, 1.0, li.x, li.y) * (0.92 + 0.12 * n.y), shine(c), COLOR.a);
	to_screen(own_sun, own_light);
	ALBEDO = own_sun;
	EMISSION = own_light;
}
void light() { DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR * sun_open(li.x) / PI; }
