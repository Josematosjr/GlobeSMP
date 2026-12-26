shader_type spatial;
#ifdef SIMPLE
render_mode cull_back, unshaded;
#else
render_mode cull_back, ambient_light_disabled, specular_disabled;
#endif
#include "block.gdshaderinc"
#include "station.gdshaderinc"
varying vec3 sp;
varying flat vec3 nw;
void vertex() {
	vec3 n; int f;
	float la; vec2 u; vec3 sh;
	unpack_block(VERTEX, CUSTOM0, n, f, la, u, sh);
	layer = la; uvc = u; shade = sh;
	NORMAL = n;
	nw = n;
#ifdef SIMPLE
	lit = sunshine(n, 0.0, 1.0) * 0.8;
#endif
	sp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + origin;
}
void fragment() {
	vec4 t = texture(tex, vec3(uvc, layer));
	t.rgb = ink(t.rgb);
	float glow = clamp((1.0 - t.a) * 2.0, 0.0, 1.0);
#ifdef SIMPLE
	ALBEDO = shown(mix(t.rgb * (station_light(sp, nw, shade.x, shade.y, shade.z) + lit), shine(t.rgb), glow));
}
#else
	// big plates and single blocks differ a little, so long walls do not look printed
	vec3 b = floor(sp - nw * 0.5);
	float v = (0.93 + 0.08 * hash13(b)) * seams(sp, nw);
	vec3 c = t.rgb * mix(v, 1.0, glow);
	vec3 own_sun = c * (1.0 - glow);
	vec3 own_light = mix(c * station_light(sp, nw, shade.x, shade.y, shade.z), shine(c), glow);
	to_screen(own_sun, own_light);
	ALBEDO = own_sun;
	EMISSION = own_light;
}
void light() {
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR * sun_open(shade.y) * mix(0.7, 1.0, shade.x) * 0.8 / PI;
}
#endif
