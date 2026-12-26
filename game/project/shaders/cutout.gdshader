shader_type spatial;
#ifdef SIMPLE
render_mode cull_disabled, unshaded;
#else
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#endif
#include "block.gdshaderinc"
varying flat float plant;
void vertex() {
	vec3 n; int f;
	float la; vec2 u; vec3 sh;
	unpack_block(VERTEX, CUSTOM0, n, f, la, u, sh);
	layer = la; uvc = u; shade = sh;
	NORMAL = n;
	HELD((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, f >= 6 ? vec3(0.0) : n)
#ifdef SIMPLE
	lit = all_light(n, 0.35);
#else
	play = is_loose(la) ? vec2(1.0) : vec2(0.0);
#endif
	plant = f >= 6 ? 1.0 : 0.0;
	if (f >= 6) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX.xz += sin(g_time * 1.7 + w.x * 0.6 + w.z * 0.4) * 0.05;
	}
}
void fragment() {
#ifdef SIMPLE
	vec4 c = texture(tex, vec3(uvc, layer));
#else
	vec4 c = plant > 0.5 ? texture(tex, vec3(uvc, layer)) : natural(-VERTEX.z);
#endif
	if (c.a < 0.4) discard;
	float glow = shine(c.a);
#ifdef SIMPLE
	ALBEDO = c.rgb * (lit + held_light(shade.z, shade.x)) + c.rgb * glow;
}
#else
	ALBEDO = c.rgb;
	EMISSION = c.rgb * (indirect() + held_light(shade.z, shade.x)) + c.rgb * glow * 1.35;
	NORMAL = plant > 0.5 ? normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) : NORMAL;
}
void light() {
	float open = smoothstep(0.75, 1.0, shade.y);
	float d = mix(max(dot(NORMAL, LIGHT), 0.0), 0.75, 0.35);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR * open * mix(0.7, 1.0, shade.x) / PI;
}
#endif
