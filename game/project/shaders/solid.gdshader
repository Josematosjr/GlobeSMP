shader_type spatial;
#ifdef SIMPLE
render_mode cull_back, unshaded;
#else
render_mode cull_back, ambient_light_disabled, specular_disabled;
#endif
#include "block.gdshaderinc"
#include "ground.gdshaderinc"
varying flat vec2 kind; // is it natural ground, and does it face up
#define NEAR_WINDOWS
#include "window.gdshaderinc"
#ifndef SIMPLE
global uniform float g_under;
#endif
void vertex() {
	vec3 n; int f;
	float la; vec2 u; vec3 sh;
	unpack_block(VERTEX, CUSTOM0, n, f, la, u, sh);
	layer = la; uvc = u; shade = sh;
	NORMAL = n;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	SURROUND(w, n)
	HELD(w, n)
	kind = vec2(is_loose(la) ? 1.0 : 0.0, f == 2 ? 1.0 : 0.0);
	vec3 win = find_window(la, f, w);
	pane_at = win.xy; pane = win.z;
#ifdef SIMPLE
	lit = all_light_at(n, 0.0, w);
#endif
	play = kind.x > 0.5 ? vec2(1.0, f == 2 || f == 3 ? 1.0 : 0.0) : vec2(0.0);
}
void fragment() {
	float la = layer, k = 0.0;
	if (kind.x > 0.5) {
		vec2 p = held_at.xz + g_ground_at.xy;
		k = wide_patch(p);
		if (kind.y > 0.5) la = ground_layer(la, p, held_at.y, -VERTEX.z, k);
	}
	vec4 q = natural(la, -VERTEX.z);
	vec3 c = ink(q.rgb) * wide_tint(k);
	float glow = shine(q.a);
	vec3 home = vec3(0.0);
	if (pane > 0.5) { vec4 l = window_here(uvc); home = l.rgb * l.a * 0.8; }
#ifdef SIMPLE
	ALBEDO = shown(c * (lit + held_light(shade.z, shade.x)) + c * glow + home);
	FOG = hz;
}
#else
	vec3 wet = vec3(0.0);
	if (g_cloud2.z > 0.001) rain_on(c, wet, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz, normalize(wp - CAMERA_POSITION_WORLD));
	vec3 own_sun = c * cloud_shade(wp); // only the sun reaches ALBEDO, soft light goes to EMISSION
	vec3 own_light = c * (indirect() + held_light(shade.z, shade.x)) + c * glow * 1.35 + wet + home;
	if (g_under > 0.0) own_light += c * caustic(floor(wp * 16.0 + 0.05) / 16.0) * g_under * shade.y * 0.9;
	to_screen(own_sun, own_light);
	ALBEDO = own_sun;
	EMISSION = own_light;
	FOG = hz;
}
void light() {
	float open = smoothstep(0.75, 1.0, shade.y);
	DIFFUSE_LIGHT += sun_step(dot(NORMAL, LIGHT)) * ATTENUATION * LIGHT_COLOR * open * mix(0.7, 1.0, shade.x) / PI;
}
#endif
