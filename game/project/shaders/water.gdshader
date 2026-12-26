shader_type spatial;
#ifdef SIMPLE
render_mode cull_disabled, unshaded, depth_draw_always;
#else
render_mode cull_disabled, ambient_light_disabled, depth_draw_always;
#endif
#include "block.gdshaderinc"
uniform vec4 water_color : source_color = vec4(0.25, 0.46, 0.84, 1.0);
varying vec3 wpos;
varying flat float is_top;
void vertex() {
	vec3 n; int f;
	float la; vec2 u; vec3 sh;
	unpack_block(VERTEX, CUSTOM0, n, f, la, u, sh);
	layer = la; uvc = u; shade = sh;
	NORMAL = n;
	is_top = f == 2 ? 1.0 : 0.0;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	HELD(wpos, vec3(0.0))
#ifdef SIMPLE
	lit = all_light(n, 0.0);
#endif
}
#ifdef SIMPLE
void fragment() {
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 4.0);
	ALBEDO = water_color.rgb * (lit + held_light(shade.z, shade.x)) + g_ambient * fres * 0.8 * shade.y;
	ALPHA = mix(0.62, 0.93, fres);
}
#else
void fragment() {
	vec3 nw = N[2];
	if (is_top > 0.5) {
		vec2 p = floor(wpos.xz * 4.0) / 4.0;
		float a = sin(p.x * 0.9 + g_time * 1.1) + sin(p.y * 1.1 - g_time * 0.9) + sin((p.x + p.y) * 2.3 + g_time * 1.7) * 0.5;
		float b = cos(p.x * 1.3 - g_time) + cos(p.y * 0.8 + g_time * 1.2) + cos((p.x - p.y) * 1.9 + g_time * 1.5) * 0.5;
		nw = normalize(vec3(a * 0.03, 1.0, b * 0.03));
		NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	}
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 4.0);
	vec2 sq = floor(wpos.xz * 2.0 + vec2(g_time * 0.35, g_time * 0.2)); // chunky patches that drift
	float patch_ = fract(sin(dot(floor(sq / vec2(3.0, 2.0)), vec2(12.99, 78.23))) * 437.58);
	vec3 c = water_color.rgb * (0.86 + 0.28 * patch_ * is_top);
	ALBEDO = c;
	ROUGHNESS = 0.12;
	EMISSION = c * (indirect() + held_light(shade.z, shade.x)) * 0.8 + g_ambient * fres * 0.8 * shade.y;
	ALPHA = mix(0.68, 0.94, fres);
}
void light() {
	float open = smoothstep(0.3, 1.0, shade.y);
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR * open / PI;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), 220.0) * LIGHT_COLOR * ATTENUATION * open * 1.4;
}
#endif
