shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled, shadows_disabled;
// Robots, trams, small craft and floating animals of the station. The processor places each one; what moves on it moves here.
// COLOR: colour and glow. CUSTOM0: how this box moves and around which point. Per copy: luck, squash, sky light, lamp light.
#include "station.gdshaderinc"
global uniform float g_time;
varying vec3 sp;
varying vec3 wn;
varying vec2 li;
vec2 turn(vec2 p, float a) { return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)); }
void vertex() {
	vec3 pivot = CUSTOM0.yzw, p = VERTEX - pivot, n = NORMAL;
	int kind = int(CUSTOM0.x + 0.5);
	float luck = INSTANCE_CUSTOM.x, t = g_time + luck * 37.0;
	if (kind == 1) { p.xz = turn(p.xz, t * 24.0); n.xz = turn(n.xz, t * 24.0); } // rotors and brushes
	else if (kind == 2) p.y *= mix(1.0, 0.12, step(0.965, fract(t * 0.29)) + step(0.93, fract(t * 0.29)) * step(fract(t * 0.29), 0.945)); // eyes blink
	else if (kind == 3) { float a = sin(t * 1.5) * 0.42 * sign(pivot.x); p.xy = turn(p.xy, a); n.xy = turn(n.xy, a); } // fins
	else if (kind == 4) p.x += sin(t * 5.0 - VERTEX.z * 5.0) * 0.12 * smoothstep(-0.4, 0.5, VERTEX.z); // small fish
	else if (kind == 5) { float k = 1.0 + 0.16 * sin(t * 2.0); p.xz *= k; p.y /= k; } // the bell of a jelly
	else if (kind == 6) { float d = max(-VERTEX.y, 0.0); p.xz += vec2(sin(t * 1.4 + d * 1.3), cos(t * 1.1 + d * 1.1)) * 0.10 * d; } // its arms
	else if (kind == 7) { float a = sin(t * 1.1) * 0.09; p.xy = turn(p.xy, a); n.xy = turn(n.xy, a); } // hanging loads
	p += pivot;
	if (kind == 8 || kind == 3) p.y += sin(t * 1.5 - p.z * 0.42) * 0.06 * (4.0 + max(p.z, -2.0)); // the whale
	float s = INSTANCE_CUSTOM.y;
	VERTEX = p * vec3(1.0 + s, 1.0 - s, 1.0 + s);
	NORMAL = n;
	li = INSTANCE_CUSTOM.zw;
	sp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + origin;
	wn = normalize(mat3(MODEL_MATRIX) * n);
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
#ifdef SPIRIT
	// a picture made of light: stripes that run upwards, brighter at the edges
	float line = step(0.5, fract(sp.y * 2.0 - g_time * 0.7));
	float rim = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = vec3(0.0);
	EMISSION = shown(c * (1.25 + 0.25 * line + 0.5 * rim));
	ALPHA = 0.50 + 0.14 * line;
}
#else
	vec3 own_sun = c * (1.0 - COLOR.a) * 0.8;
	// clean toy colours in every hall: bright from above, blue violet below
	vec3 toy = mix(vec3(0.40, 0.37, 0.60), vec3(0.86, 0.83, 0.80), clamp(wn.y * 0.5 + 0.5 + 0.12 * abs(wn.z), 0.0, 1.0)) * (1.0 - 0.45 * li.x * li.x);
	vec3 own_light = mix(c * (station_light(sp, wn, 1.0, li.x, li.y) * 0.55 + toy), shine(c), COLOR.a);
	to_screen(own_sun, own_light);
	ALBEDO = own_sun;
	EMISSION = own_light;
}
#endif
void light() { DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * LIGHT_COLOR * sun_open(li.x) / PI; }
