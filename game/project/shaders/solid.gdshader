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
	HELD((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, n)
#ifdef SIMPLE
	lit = all_light(n, 0.0);
#else
	play = is_loose(la) ? vec2(1.0, f == 2 || f == 3 ? 1.0 : 0.0) : vec2(0.0);
#endif
}
void fragment() {
#ifdef SIMPLE
	vec4 q = texture(tex, vec3(uvc, layer));
#else
	vec4 q = natural(-VERTEX.z);
#endif
	vec3 c = q.rgb;
	float glow = shine(q.a);
#ifdef SIMPLE
	ALBEDO = c * (lit + held_light(shade.z, shade.x)) + c * glow;
}
#else
	ALBEDO = c;
	EMISSION = c * (indirect() + held_light(shade.z, shade.x)) + c * glow * 1.35;
}
void light() {
	float open = smoothstep(0.75, 1.0, shade.y);
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR * open * mix(0.7, 1.0, shade.x) / PI;
}
#endif
