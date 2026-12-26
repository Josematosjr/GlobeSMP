shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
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
	sp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + origin;
}
void fragment() {
	vec4 t = texture(tex, vec3(uvc, layer));
	if (t.a < 0.5) discard;
	vec3 c = t.rgb * (0.7 + 0.5 * hash13(floor(sp - nw * 0.5)));
	ALBEDO = c;
	vec3 l = station_light(sp, nw, shade.x, shade.y, shade.z);
	// blossom glows by itself
	float violet = smoothstep(0.12, 0.4, t.b - t.g);
	EMISSION = c * l + c * violet * 0.16;
}
void light() {
	DIFFUSE_LIGHT += mix(max(dot(NORMAL, LIGHT), 0.0), 0.5, 0.3) * ATTENUATION * LIGHT_COLOR * sun_open(shade.y) / PI;
}
