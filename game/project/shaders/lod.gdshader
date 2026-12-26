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
global uniform vec3 g_ambient;
global uniform vec3 g_near; // the player's place in their column, and how far whole columns of blocks are drawn
varying vec3 col;
varying float sea;
varying vec2 flatpos;
const vec3 N[6] = vec3[](vec3(1,0,0), vec3(-1,0,0), vec3(0,1,0), vec3(0,-1,0), vec3(0,0,1), vec3(0,0,-1));
void vertex() {
	col = pow(CUSTOM0.rgb, vec3(2.2));
	vec3 n = N[int(CUSTOM0.a * 255.0 / 30.0 + 0.5)];
	sea = smoothstep(0.12, 0.35, col.b - col.r) * step(0.5, n.y);
	vec3 v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	flatpos = v.xz - g_anchor.xz;
	// seen from afar, step sides melt into the ground instead of glittering at sunset
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), 0.92 * smoothstep(500.0, 3500.0, length(flatpos) + CAMERA_POSITION_WORLD.y)));
	bend(v, n);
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
	float far = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	vec3 around = (col * 0.92 + vec3(0.62) * sea * (0.25 + 0.75 * far)) * g_ambient;
#ifdef SIMPLE
	ALBEDO = col * facing * g_sun_light + around;
}
#else
	ALBEDO = col;
	EMISSION = around;
}
void light() { DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * LIGHT_COLOR / PI; }
#endif
