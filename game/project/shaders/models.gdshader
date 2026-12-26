shader_type spatial;
#ifdef SIMPLE
render_mode cull_back, unshaded;
#else
render_mode cull_back, ambient_light_disabled, specular_disabled;
#endif
// Furniture, doors and pads. The core joins them into the mesh of their 32 block section, see native/src/models.h.
// COLOR: colour and material (Models.KINDS). CUSTOM0: normal (two numbers), sky and lamp light.
uniform sampler2DArray grain : filter_nearest_mipmap, repeat_enable;
global uniform vec3 g_ambient;
global uniform vec3 g_sun_dir;
global uniform vec3 g_sun_light;
global uniform float g_ambient_side;
#include "air.gdshaderinc"
#include "held.gdshaderinc"
varying flat int kind;
varying flat vec3 up; // normal in the world
varying vec3 col;
varying vec2 at;
varying vec2 light_in; // sky, lamp
varying vec4 hz; // air in front of it: colour and amount
varying vec3 amb; // soft light from the sky, by the way a face looks
#ifdef SIMPLE
varying vec3 lit;
#else
varying vec3 wp;
#endif

// Without sun every side still gets its own brightness, or a chair indoors would be one flat patch.
float side(vec3 n) { return 0.90 + 0.15 * n.y + 0.05 * abs(n.x) - 0.04 * abs(n.z); }
vec3 indirect(vec3 n) {
	return (amb * light_in.x * light_in.x + lamp_light(light_in.y) + vec3(0.031, 0.035, 0.050)) * side(n);
}
void vertex() {
	vec2 o = CUSTOM0.xy * 255.0 / 127.0 - 1.0;
	vec3 n = vec3(o.x, 1.0 - abs(o.x) - abs(o.y), o.y);
	if (n.y < 0.0) n.xz = (1.0 - abs(n.zx)) * vec2(n.x < 0.0 ? -1.0 : 1.0, n.z < 0.0 ? -1.0 : 1.0);
	n = normalize(n);
	up = n;
	NORMAL = n;
	kind = int(COLOR.a * 255.0 + 0.5);
	col = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	light_in = CUSTOM0.zw;
	vec3 a = abs(n);
	at = (a.y > a.x && a.y > a.z ? VERTEX.xz : (a.x > a.z ? vec2(VERTEX.z, -VERTEX.y) : vec2(VERTEX.x, -VERTEX.y))) * 0.25;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	hz = air_between(w - CAMERA_POSITION_WORLD, CAMERA_POSITION_WORLD.y);
	amb = g_ambient + (g_side + g_hor) * 0.1 * max(dot(n, normalize(vec3(g_sun.x, 0.15, g_sun.z))), 0.0) * g_ambient_side;
	HELD(w, n)
#ifdef SIMPLE
	lit = indirect(n) + max(dot(n, g_sun_dir), 0.0) * smoothstep(0.75, 1.0, light_in.x) * g_sun_light * cloud_shade(w);
#else
	wp = w;
#endif
}
void fragment() {
	vec3 c = col, glow = vec3(0.0);
	if (kind == 0) { c = vec3(0.0); glow = col * 1.35; }
	else if (kind < 5) c *= texture(grain, vec3(at, float(kind - 1))).r;
#ifdef SIMPLE
	ALBEDO = c * (lit + held_light(light_in.y, 1.0)) + glow;
	FOG = hz;
}
#else
	else {
		vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; // the sky in the glass
		glow = g_ambient * vec3(0.5, 0.75, 1.0) * light_in.x * smoothstep(-0.1, 0.9, r.y) * 0.45 + lamp_light(light_in.y) * smoothstep(0.5, 1.0, r.y) * 0.12;
	}
	ALBEDO = c * cloud_shade(wp);
	EMISSION = c * (indirect(up) + held_light(light_in.y, 1.0)) + glow;
	FOG = hz;
}
void light() {
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR * smoothstep(0.75, 1.0, light_in.x) / PI;
}
#endif
