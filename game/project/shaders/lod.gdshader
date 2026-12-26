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
varying vec4 hz;
varying vec3 wp;
#ifdef SIMPLE
varying float shadow;
#endif
global uniform vec3 g_ambient;
global uniform vec3 g_near; // the player's place in their column, and how far whole columns of blocks are drawn
varying vec3 col;
varying float sea;
varying vec2 flatpos;
varying float shine; // light of this very spot, and how dark it is there
varying float night;
uniform sampler2D lights : filter_linear_mipmap, repeat_enable, hint_default_black; // lamps, and what shines in nature
uniform vec4 here = vec4(0.0); // the view on that picture, and how much of it one block is
uniform vec3 sun = vec3(0.0, 1.0, 0.0);
const vec3 N[6] = vec3[](vec3(1,0,0), vec3(-1,0,0), vec3(0,1,0), vec3(0,-1,0), vec3(0,0,1), vec3(0,0,-1));
void vertex() {
	col = pow(CUSTOM0.rgb, vec3(2.2));
	int face = int(CUSTOM0.a * 255.0 + 0.5);
	vec3 n = N[face / 30];
	shine = float(face % 30) / 15.0;
	sea = smoothstep(0.12, 0.35, col.b - col.r) * step(0.5, n.y);
	vec3 v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	flatpos = v.xz - g_anchor.xz;
	// seen from afar, step sides melt into the ground instead of glittering at sunset
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), 0.92 * smoothstep(500.0, 3500.0, length(flatpos) + g_anchor.y)));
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
#ifdef SIMPLE
	facing = max(dot(n, g_sun_dir), 0.0);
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
	float far = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	vec2 lamp = texture(lights, here.xy + flatpos * here.zw).rg;
	float away = length(flatpos);
	// a town is many small lights, not one patch
	vec2 lot = floor((here.xy / here.zw + flatpos) / 24.0);
	float window = step(0.72, fract(sin(dot(mod(lot, 997.0), vec2(12.9898, 78.233))) * 43758.5453)) * 2.6 + 0.15;
	lamp.r *= smoothstep(400.0, 4000.0, away) * mix(window, 1.0, smoothstep(6000.0, 16000.0, away));
	vec3 own = (vec3(1.0, 0.56, 0.2) * (lamp.r * 0.8 + shine * shine * step(0.3, shine) * 0.5) + col * shine * 1.6) * (0.12 + 0.88 * night);
	vec3 dark = g_ambient * (1.0 - 0.7 * night * g_bend.w); // from high up the night side is dark
	vec3 mirror = vec3(0.0);
	if (sea > 0.01) { // the far sea mirrors the sky, with a path of light towards the sun
		vec3 to = normalize(vec3(flatpos.x, wp.y - g_anchor.y, flatpos.y));
		vec3 r = normalize(vec3(to.x, abs(to.y) + 0.04, to.z));
		float fr = 0.03 + 0.97 * pow(1.0 - clamp(r.y, 0.0, 1.0), 5.0);
		vec3 h = normalize(g_sun - to);
		mirror = air_color(r) * fr * 0.85 + g_glow.rgb * g_glow.a * pow(max(h.y, 0.0), 180.0) * 1.6;
	}
	vec3 around = own + cl * 0.92 * dark * (1.0 - 0.5 * sea) + mirror * sea * (1.0 - 0.8 * night * g_bend.w);
#ifdef SIMPLE
	ALBEDO = cl * facing * shadow * g_sun_light + around;
	FOG = hz;
}
#else
	ALBEDO = cl * cloud_shade(wp); // only the sun reaches ALBEDO, soft light is in EMISSION
	EMISSION = around;
	FOG = hz;
}
void light() { DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * LIGHT_COLOR / PI; }
#endif
