shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "block.gdshaderinc"
varying flat float plant;
void vertex() {
	vec3 n; int f;
	float la; vec2 u; vec3 sh;
	unpack_block(VERTEX, CUSTOM0, n, f, la, u, sh);
	layer = la; uvc = u; shade = sh;
	NORMAL = n;
	plant = f >= 6 ? 1.0 : 0.0;
	if (f >= 6) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX.xz += sin(g_time * 1.7 + w.x * 0.6 + w.z * 0.4) * 0.05;
	}
}
void fragment() {
	vec4 c = texture(tex, vec3(uvc, layer));
	if (c.a < 0.5) discard;
	ALBEDO = c.rgb;
	EMISSION = c.rgb * indirect();
	NORMAL = plant > 0.5 ? normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) : NORMAL;
}
void light() {
	float open = smoothstep(0.75, 1.0, shade.y);
	float d = mix(max(dot(NORMAL, LIGHT), 0.0), 0.75, 0.35);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR * open * mix(0.7, 1.0, shade.x) / PI;
}
