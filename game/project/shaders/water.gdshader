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
global uniform vec3 g_near;
uniform sampler2D shore : filter_linear, repeat_disable, hint_default_black; // 1 beside land, 0 from five blocks on
uniform vec4 shore_at = vec4(0.0); // corner of that picture in the view, 1 / size, on or off
// Water hides what lies behind it where a look through it would reach past the edge of the real blocks,
// because there is no sea floor any more. The simpler far sea takes over at that edge.
uniform float deep = 14.0; // how far down the floor is around here
float brim(vec3 to) {
	float past = length(to.xz) * (1.0 + max(deep, 14.0) / max(abs(to.y), 1.0)) / max(sqrt(g_near.z) * 32.0, 1.0);
	return smoothstep(0.55, 0.95, past) * step(1.0, g_near.z);
}
float murk() { return mix(0.72, 0.88, smoothstep(12.0, 45.0, deep)); } // the floor of a deep sea is hardly seen
void vertex() {
	vec3 n; int f;
	float la; vec2 u; vec3 sh;
	unpack_block(VERTEX, CUSTOM0, n, f, la, u, sh);
	layer = la; uvc = u; shade = sh;
	NORMAL = n;
	is_top = f == 2 ? 1.0 : 0.0;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	SURROUND(wpos, n)
	HELD(wpos, vec3(0.0))
	if (f == 2 && fract(wpos.y) > 0.8) VERTEX.y += (sin(wpos.x * 0.35 + g_time * 1.1) + sin(wpos.z * 0.42 - g_time * 0.9)) * 0.03 * step(0.5, shade.y) * (1.0 - smoothstep(10.0, 40.0, distance(wpos.xz, CAMERA_POSITION_WORLD.xz))); // still further out, or pieces of water would part
#ifdef SIMPLE
	lit = all_light(n, 0.0);
#endif
}
// Calm water in flat colours: wide patches one step lighter that drift, and square sparks towards the sun.
vec3 patches(vec3 c, float far) {
	vec2 q = floor(wpos.xz * 2.0) / 2.0;
	float n = textureLod(g_puffs, q * vec2(0.011, 0.019) + g_time * vec2(0.0035, 0.002), 0.0).r + textureLod(g_puffs, q * vec2(0.023, 0.017) - g_time * vec2(0.003, 0.0035), 0.0).r;
	return c * mix(1.0, 1.0 + 0.16 * smoothstep(1.02, 1.22, n) - 0.08 * smoothstep(0.9, 0.7, n), 1.0 - smoothstep(60.0, 220.0, far));
}
float sparks(vec3 r, float far) {
	float size = 0.25 * exp2(floor(max(log2(far / 14.0), 0.0))); // about as large on the picture near and far
	vec2 id = mod(floor(wpos.xz / size), 4096.0);
	float luck = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
	float on = step(0.72, sin(g_time * (1.2 + luck) + luck * 60.0)); // each is there for a moment
	float near_sun = pow(max(dot(normalize(vec3(r.x, r.y * 0.5, r.z)), normalize(vec3(g_sun.x, max(g_sun.y, 0.0) * 0.5, g_sun.z))), 0.0), 22.0);
	return step(1.0 - 0.17 * near_sun, luck) * on * step(0.02, near_sun);
}
#ifdef SIMPLE
void fragment() {
	vec3 to = wpos - CAMERA_POSITION_WORLD;
	float far = length(to);
	to /= max(far, 0.01);
	vec3 n = is_top > 0.5 ? vec3(0.0, FRONT_FACING ? 1.0 : -1.0, 0.0) : normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float fres = water_mirror(abs(dot(n, to))) * shade.y;
	vec3 r = reflect(to, n);
	r.y = abs(r.y);
	vec3 c = is_top > 0.5 ? patches(ink(water_color.rgb), far) : ink(water_color.rgb);
	ALBEDO = mix(c * (lit + held_light(shade.z, shade.x)), air_color(r), fres);
	if (is_top > 0.5) ALBEDO += g_glow.rgb * g_glow.a * sparks(r, far) * shade.y * 1.6;
	ALBEDO = shown(ALBEDO);
	ALPHA = mix(mix(murk(), 0.97, fres), 1.0, brim(wpos - CAMERA_POSITION_WORLD));
	FOG = hz;
}
#else
// Small waves, calmer far away so nothing glitters
vec2 wave(vec2 p, float far) {
	p = floor(p * 8.0) / 8.0;
	float a = sin(p.x * 0.9 + g_time * 1.1) + sin(p.y * 1.1 - g_time * 0.9) + sin((p.x + p.y) * 2.3 + g_time * 1.7) * 0.6;
	float b = cos(p.x * 1.3 - g_time) + cos(p.y * 0.8 + g_time * 1.2) + cos((p.x - p.y) * 1.9 + g_time * 1.5) * 0.6;
	return vec2(a, b) * mix(0.026, 0.0015, smoothstep(6.0, 110.0, far));
}
void fragment() {
	vec3 to = wpos - CAMERA_POSITION_WORLD;
	float far = length(to);
	to /= max(far, 0.01);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (is_top > 0.5) {
		vec2 v = wave(wpos.xz, far) * (1.0 + g_cloud2.w * 0.6);
		n = normalize(vec3(v.x, 1.0, v.y));
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
	}
	float open = shade.y;
	float face = clamp(abs(dot(n, to)), 0.0, 1.0);
	vec3 own_sun, own_light;
	if (is_top > 0.5 && !FRONT_FACING) { // from below: a bright window straight up, a mirror of the deep around it
		float window = smoothstep(0.55, 0.8, face);
		own_sun = vec3(0.0);
		own_light = mix(g_hor * 0.8, g_zen * 1.5 + g_side * 0.3, window) + vec3(0.5, 0.8, 0.9) * g_ambient * caustic(wpos * 1.4) * 0.6;
		ALPHA = 0.88;
	} else {
		vec3 c = is_top > 0.5 ? patches(ink(water_color.rgb), far) : ink(water_color.rgb);
		float fres = water_mirror(face) * open;
		vec3 r = reflect(to, n);
		r.y = abs(r.y) + 0.002;
		float sunny_ = cloud_shade(wpos);
		own_sun = c * (1.0 - fres) * sunny_;
		own_light = c * (indirect() + held_light(shade.z, shade.x)) * (0.75 + 0.25 * face) * (1.0 - fres) + sky_mirror(wpos, r, g_white) * fres;
		float foam = 0.0;
		if (is_top > 0.5) {
			own_light += g_glow.rgb * g_glow.a * (sparks(r, far) * 1.6 + pow(max(dot(r, g_sun), 0.0), mix(420.0, 160.0, smoothstep(10.0, 200.0, far))) * 2.0) * sunny_ * open;
			if (shore_at.w > 0.5 && abs(wpos.y - 96.9) < 1.0) { // a white edge along the land, and small waves that run up to it
				vec2 q = floor(wpos.xz * 4.0) / 4.0;
				float s = textureLod(shore, (q - shore_at.xy) * shore_at.z, 0.0).r;
				float g = textureLod(g_puffs, q / 23.0, 0.0).r;
				float run = fract(g_time * 0.16 + g * 0.5);
				foam = step(0.62, s + (g - 0.5) * 0.3 + 0.06 * sin(g_time * 1.1 + g * 9.0));
				foam = max(foam, step(abs(s - 0.1 - run * 0.5 + (g - 0.5) * 0.25), 0.035 * sin(run * PI)) * step(0.02, s)) * step(far, 58.0);
				own_sun = mix(own_sun, vec3(0.95) * sunny_, foam);
				own_light = mix(own_light, g_ambient * open + held_light(shade.z, shade.x), foam);
			}
		}
		ALPHA = mix(mix(murk() + 0.09 * smoothstep(0.0, 90.0, far), 0.98, fres), 1.0, max(brim(to * far), foam));
	}
	to_screen(own_sun, own_light);
	ALBEDO = own_sun;
	EMISSION = own_light;
	FOG = hz;
}
void light() {
	float open = smoothstep(0.3, 1.0, shade.y);
	DIFFUSE_LIGHT += (0.35 + 0.65 * sun_step(dot(NORMAL, LIGHT))) * mix(0.3, 1.0, ATTENUATION) * LIGHT_COLOR * open / PI;
}
#endif
