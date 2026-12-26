shader_type spatial;
#ifdef SIMPLE
render_mode cull_back, unshaded;
#else
render_mode cull_back, ambient_light_disabled, specular_disabled;
#endif
#include "block.gdshaderinc"
void vertex() {
	vec3 n; int f;
	float la; vec2 u; vec3 sh;
	unpack_block(VERTEX, CUSTOM0, n, f, la, u, sh);
	layer = la; uvc = u; shade = sh;
	NORMAL = n;
#ifdef SIMPLE
	lit = all_light(n, 0.0);
#endif
}
void fragment() {
	vec3 c = texture(tex, vec3(uvc, layer)).rgb;
#ifdef SIMPLE
	ALBEDO = c * lit;
}
#else
	ALBEDO = c;
	EMISSION = c * indirect();
}
void light() {
	float open = smoothstep(0.75, 1.0, shade.y);
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR * open * mix(0.7, 1.0, shade.x) / PI;
}
#endif
