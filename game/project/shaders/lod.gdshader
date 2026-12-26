shader_type spatial;
#ifdef SIMPLE
render_mode cull_back, unshaded, skip_vertex_transform, shadows_disabled;
global uniform vec3 g_sun_dir;
global uniform vec3 g_sun_light;
varying float facing;
#else
render_mode cull_back, ambient_light_disabled, specular_disabled, skip_vertex_transform, shadows_disabled;
#endif
#include "bend.gdshaderinc"
#include "air.gdshaderinc"
#include "wide.gdshaderinc"
#include "window.gdshaderinc"
varying vec4 hz;
varying vec3 wp;
#ifdef SIMPLE
varying float shadow;
#endif
#include "light.gdshaderinc"
varying float dim;

global uniform vec3 g_near; // the player's place in their column, and how far whole columns of blocks are drawn
varying vec3 col;
varying float sea; // 1 on open water, which looks like the water of the real blocks
uniform vec4 water_color : source_color = vec4(0.25, 0.46, 0.84, 1.0);
varying vec2 flatpos;
varying flat float side; // walls with windows: 1 looking east or west, 2 north or south, otherwise 0
varying float shine; // light of this very spot, and how dark it is there
varying float night;
uniform sampler2D lights : filter_linear_mipmap, repeat_enable, hint_default_black; // lamps, and what shines in nature
uniform vec4 here = vec4(0.0); // the view on that picture, and how much of it one block is
uniform vec3 sun = vec3(0.0, 1.0, 0.0);
uniform float steep = 0.0; // 1 for asteroids, which are round from every side
const vec3 N[6] = vec3[](vec3(1,0,0), vec3(-1,0,0), vec3(0,1,0), vec3(0,-1,0), vec3(0,0,1), vec3(0,0,-1));
void vertex() {
	col = pow(CUSTOM0.rgb, vec3(2.2));
	int face = int(CUSTOM0.a * 255.0 + 0.5);
	vec3 n = N[face / 30];
	int code = face % 30;
	side = code != 17 ? 0.0 : (face < 60 ? 1.0 : 2.0);
	sea = code == 16 ? 1.0 : 0.0;
	shine = code < 16 ? float(code) / 15.0 : 0.0;
	if (code == 18) col = mix(col, col * 0.3, 1.0 - smoothstep(-0.16, 0.1, g_sun.y)); // small water, dark at night
	if (code == 16) col = mix(ink(water_color.rgb), col, smoothstep(60.0, 900.0, g_anchor.y - 96.0)); // depths only show from above
	vec3 v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	flatpos = v.xz - g_anchor.xz;
	// seen from afar, step sides melt into the ground instead of glittering at sunset
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), 0.92 * (1.0 - steep) * smoothstep(500.0, 3500.0, length(flatpos) + g_anchor.y)));
	vec3 fv = v;
	wp = fv;
#ifdef SIMPLE
	shadow = cloud_shade(fv);
#endif
	hz = air_between(vec3(flatpos.x, v.y - g_anchor.y, flatpos.y), g_anchor.y);
	bend(v, n);
	night = 1.0 - smoothstep(-0.12, 0.12, dot(n, sun));
	VERTEX = (VIEW_MATRIX * vec4(v, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	dim = mix(face_step(n), 1.0, 0.6 * (1.0 - steep) * smoothstep(300.0, 2500.0, length(flatpos)));
#ifdef SIMPLE
	facing = sun_face(n, dot(n, g_sun_dir));
#endif
}
void fragment() {
	// distant land reaches 4 blocks under the last blocks, so no gap shows between them
	vec2 column = floor((flatpos + sign(flatpos) * 4.0 + g_near.xy) / 32.0);
	if (dot(column, column) < g_near.z) discard;
	// seen as a globe, nothing goes on past the poles
	float pole = here.y + flatpos.y * here.w;
	if (g_bend.w > 0.99 && here.w > 0.0 && (pole < 0.0 || pole > 1.0)) discard;
	float up_ = g_bend.w;
	vec3 cl = mix(col, mix(vec3(dot(col, vec3(0.3, 0.59, 0.11))), col, 0.8) * 0.82, up_);
	if (sea < 0.5) cl *= wide_tint(wide_patch(wp.xz + g_ground_at.xy) * (1.0 - smoothstep(1500.0, 5000.0, length(flatpos) + g_anchor.y)));
	float far = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	vec2 lamp = texture(lights, here.xy + flatpos * here.zw).rg;
	float away = length(flatpos);
	// a town is many small lights, not one patch
	vec2 lot = floor((here.xy / here.zw + flatpos) / 24.0);
	float window = step(0.72, fract(sin(dot(mod(lot, 997.0), vec2(12.9898, 78.233))) * 43758.5453)) * 2.6 + 0.15;
	lamp.r *= smoothstep(400.0, 4000.0, away) * mix(window, 1.0, smoothstep(6000.0, 16000.0, away));
	vec3 panes = vec3(0.0);
	if (side > 0.5 && night > 0.02 && away < 3500.0) { // windows, some of them lit; from further away they melt into a glimmer
		vec2 at = here.xy / here.zw + flatpos;
		vec2 w = vec2(side > 1.5 ? at.x : at.y, wp.y), f = fract(w / vec2(3.0, 4.0));
		vec4 lamp_ = lit_window(w, side);
		float on = lamp_.a * step(0.22, f.x) * step(f.x, 0.78) * step(0.25, f.y) * step(f.y, 0.75);
		panes = mix(lamp_.rgb * on, vec3(1.0, 0.68, 0.36) * 0.13, smoothstep(350.0, 1100.0, away)) * night * (1.0 - smoothstep(2200.0, 3500.0, away));
	}
	vec3 own = (vec3(1.0, 0.56, 0.2) * (lamp.r * 0.8 + shine * shine * step(0.3, shine) * 0.5) + col * shine * 1.6) * (0.12 + 0.88 * night) + panes;
	vec3 dark = g_ambient * (1.0 - 0.7 * night * g_bend.w); // from high up the night side is dark
	vec3 mirror = vec3(0.0);
	float fr = 0.0;
	if (sea > 0.01) { // the far sea mirrors the sky, with a path of light towards the sun
		vec3 to = normalize(vec3(flatpos.x, wp.y - g_anchor.y, flatpos.y));
		vec3 r = vec3(to.x, abs(to.y) + 0.002, to.z);
		fr = water_mirror(abs(to.y));
		vec3 h = normalize(g_sun - to);
#ifdef SIMPLE
		mirror = air_color(r) * fr + g_glow.rgb * g_glow.a * pow(max(h.y, 0.0), 180.0) * 1.6;
#else
		mirror = sky_mirror(wp, r, g_white) * fr + g_glow.rgb * g_glow.a * pow(max(h.y, 0.0), 180.0) * 1.6;
#endif
	}
	vec3 around = own + cl * mix(dim, 1.0, sea) * dark * (1.0 - fr) + mirror * sea * (1.0 - 0.8 * night * g_bend.w);
#ifdef SIMPLE
	ALBEDO = shown(cl * facing * shadow * g_sun_light * (1.0 - fr) + around);
	FOG = hz;
}
#else
	vec3 own_sun = cl * cloud_shade(wp) * (1.0 - fr); // only the sun reaches ALBEDO, soft light goes to EMISSION
	to_screen(own_sun, around);
	ALBEDO = own_sun;
	EMISSION = around;
	FOG = hz;
}
void light() {
	float f = sun_step(dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += mix(f, 0.35 + 0.65 * f, sea * (1.0 - g_bend.w)) * LIGHT_COLOR / PI;
}
#endif
