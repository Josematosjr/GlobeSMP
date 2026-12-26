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
float brim(vec3 to) {
	float past = length(to.xz) * (1.0 + clamp(abs(to.y), 14.0, 60.0) / max(abs(to.y), 1.0)) / max(sqrt(g_near.z) * 32.0, 1.0);
	return smoothstep(0.55, 0.95, past) * step(1.0, g_near.z);
}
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
#ifdef SIMPLE
void fragment() {
	vec3 to = normalize(wpos - CAMERA_POSITION_WORLD), n = is_top > 0.5 ? vec3(0.0, FRONT_FACING ? 1.0 : -1.0, 0.0) : normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float fres = 0.025 + 0.975 * pow(1.0 - clamp(abs(dot(n, to)), 0.0, 1.0), 5.0);
	vec3 r = reflect(to, n);
	r.y = abs(r.y);
	ALBEDO = water_color.rgb * (lit + held_light(shade.z, shade.x)) * (1.0 - fres) + (air_color(r) + g_glow.rgb * g_glow.a * pow(max(dot(r, g_sun), 0.0), 90.0) * 2.0) * fres * shade.y;
	ALPHA = mix(mix(0.66, 0.97, fres), 1.0, brim(wpos - CAMERA_POSITION_WORLD));
	FOG = hz;
}
#else
// Small waves of blocks: heights on a grid of quarter blocks, calmer far away so nothing glitters
vec2 wave(vec2 p, float far) {
	p = floor(p * 4.0) / 4.0;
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
	vec3 c = water_color.rgb;
	float face = clamp(abs(dot(n, to)), 0.0, 1.0);
	if (is_top > 0.5 && !FRONT_FACING) { // from below: a bright window straight up, a mirror of the deep around it
		float window = smoothstep(0.55, 0.8, face);
		ALBEDO = vec3(0.0);
		EMISSION = mix(g_hor * 0.8, g_zen * 1.5 + g_side * 0.3, window) + vec3(0.5, 0.8, 0.9) * g_ambient * caustic(wpos * 1.4) * 0.8;
		ALPHA = 0.88;
	} else {
		float fres = 0.025 + 0.975 * pow(1.0 - face, 5.0);
		vec3 r = reflect(to, n);
		r.y = abs(r.y) + 0.002;
		vec3 sky = sky_mirror(wpos, r, (g_ambient + g_side * 0.6) * 1.1);
		float glint = pow(max(dot(r, g_sun), 0.0), mix(420.0, 160.0, smoothstep(10.0, 200.0, far)));
		float sunny_ = cloud_shade(wpos);
		ALBEDO = c * (1.0 - fres) * sunny_;
		EMISSION = c * (indirect() + held_light(shade.z, shade.x)) * (0.75 + 0.25 * face) * (1.0 - fres) + (sky * fres + g_glow.rgb * g_glow.a * glint * 3.0 * sunny_) * open;
		float foam = 0.0;
		if (is_top > 0.5 && shore_at.w > 0.5 && abs(wpos.y - 96.9) < 1.0) { // small waves that run up and fall back
			vec2 q = floor(wpos.xz * 4.0) / 4.0;
			float s = textureLod(shore, (q - shore_at.xy) * shore_at.z, 0.0).r;
			float g = textureLod(g_puffs, (q + g_cloud.xy * 0.02) / 23.0, 0.0).r;
			float run = 0.5 + 0.5 * sin(g_time * 0.9 + g * 7.0 + q.x * 0.05);
			foam = smoothstep(0.58, 0.68, s + (g - 0.5) * 0.35 - run * 0.16) * 0.8 + smoothstep(0.05, 0.0, abs(s - 0.35 - run * 0.3 + (g - 0.5) * 0.3)) * 0.35 * step(0.02, s);
			foam *= 1.0 - smoothstep(40.0, 62.0, far);
			ALBEDO = mix(ALBEDO, vec3(0.85) * sunny_, foam);
			EMISSION = mix(EMISSION, (g_ambient * open + held_light(shade.z, shade.x)) * 0.9, foam);
		}
		ALPHA = mix(mix(0.62 + 0.2 * smoothstep(0.0, 90.0, far), 0.985, fres), 1.0, max(brim(to * far), foam));
	}
	FOG = hz;
}
void light() {
	float open = smoothstep(0.3, 1.0, shade.y);
	DIFFUSE_LIGHT += (0.35 + 0.65 * max(dot(NORMAL, LIGHT), 0.0)) * mix(0.4, 1.0, ATTENUATION) * LIGHT_COLOR * open * 0.8 / PI;
}
#endif
