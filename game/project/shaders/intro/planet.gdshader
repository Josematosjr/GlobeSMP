shader_type spatial;
render_mode diffuse_lambert, specular_disabled, shadows_disabled;
// Blocky planets seen from space. The surface is cut into square cells, each with its own height and shade.
uniform int kind = 0; // 0 T'vara, 1 painted from a map, 2 banded giant, 3 rocky moon
uniform sampler2D map : source_color, filter_linear_mipmap, repeat_enable;
uniform float cells = 90.0; // per cube side
uniform float crack = 0.35; // how far the planet has broken open
uniform float heat = 1.0;
uniform float swell = 0.0;
uniform float clouds = 0.0;
uniform float cities = 0.0;
uniform vec3 rim_col : source_color = vec3(0.3, 0.5, 1.0);
uniform float rim = 1.0;
uniform vec3 a_col : source_color = vec3(0.16, 0.115, 0.2);
uniform vec3 b_col : source_color = vec3(0.36, 0.17, 0.34);
uniform vec3 light_dir = vec3(0.5, 0.5, 0.6);
uniform float night = 0.02;
#include "fog.gdshaderinc"
varying vec3 d;
varying vec3 on;
float fbm(vec3 p) { return noise3(p) * 0.52 + noise3(p * 2.1 + 7.0) * 0.27 + noise3(p * 4.3 + 3.0) * 0.14 + noise3(p * 8.7) * 0.07; }
vec3 snap(vec3 v, float n, out vec2 f, out vec3 ta, out vec3 tb) {
	vec3 a = abs(v);
	float m = max(a.x, max(a.y, a.z));
	vec3 c = v / m;
	vec3 ax = step(vec3(0.99999), abs(c));
	ta = ax.x > 0.5 ? vec3(0, 1, 0) : vec3(1, 0, 0);
	tb = ax.x > 0.5 ? vec3(0, 0, 1) : (ax.y > 0.5 ? vec3(0, 0, 1) : vec3(0, 1, 0));
	vec2 u = (vec2(dot(c, ta), dot(c, tb)) * 0.5 + 0.5) * n;
	f = fract(u);
	u = (floor(u) + 0.5) / n * 2.0 - 1.0;
	return c * (1.0 - ta - tb) + ta * u.x + tb * u.y;
}
float rise(vec3 q) { return hash1(floor(q * 173.0)) * 0.35 + fbm(q * 3.2) ; }
float vein(vec3 q, float s) { return abs(noise3(q * s + 11.0) + 0.45 * noise3(q * s * 2.3 + 5.0) + 0.2 * noise3(q * s * 6.0) - 0.83); }
void vertex() { d = normalize(VERTEX); on = (MODEL_MATRIX * vec4(d, 0.0)).xyz; VERTEX *= 1.0 + swell * noise3(d * 5.0); }
void fragment() {
	vec3 v = normalize(d), ta, tb;
	vec2 f;
	vec3 q = snap(v, cells, f, ta, tb);
	vec3 qn = normalize(q);
	float st = 2.0 / cells;
	float h0 = rise(qn);
	vec3 c, n = v, glow = vec3(0.0);
	float relief = 1.0;
	if (kind == 0) {
		vec2 f2; vec3 tc, td;
		vec3 big = normalize(snap(v, cells / 6.0, f2, tc, td));
		float plate = hash1(floor(big * 51.0));
		c = mix(a_col, b_col, smoothstep(0.3, 0.75, fbm(qn * 2.6)));
		c = mix(c, vec3(0.2, 0.06, 0.12), smoothstep(0.55, 0.8, noise3(qn * 5.0 + 20.0)) * 0.7);
		c *= 0.45 + 0.5 * hash1(floor(qn * 211.0)) + plate * 0.35;
		float w = mix(0.01, 0.06, crack);
		float v1 = vein(qn, 1.9), v2 = vein(qn + 3.0, 4.2);
		float open = smoothstep(1.05 - crack * 1.15, 1.25 - crack * 1.15, noise3(qn * 1.7 + 2.0) + 0.25);
		float k = smoothstep(w, w * 0.25, v1) * max(open, crack * 0.6) + smoothstep(w * 0.75, w * 0.1, v2) * open * 0.8;
		float halo = smoothstep(w * 5.0, 0.0, v1) * max(open, crack * 0.5) * 0.22;
		vec3 hot = mix(vec3(0.95, 0.12, 0.85), vec3(1.0, 0.32, 0.06), smoothstep(0.42, 0.66, noise3(qn * 2.2 + 40.0) + crack * 0.16));
		float beat = 0.8 + 0.3 * sin(t * 2.0 + noise3(qn * 3.0) * 9.0);
		glow = hot * (k * 1.15 + halo * 0.7) * heat * beat * (0.65 + 0.7 * hash1(floor(qn * 97.0)));
		c *= 1.0 - 0.7 * k;
	} else if (kind == 1) { // the game's own map of the planet
		vec2 uv = vec2(fract(atan(-qn.z, qn.x) / TAU), 0.5 - asin(clamp(qn.y, -1.0, 1.0)) / PI);
		c = textureLod(map, uv, 0.0).rgb;
		float sea = step(max(c.r, c.g) * 1.05, c.b);
		c *= mix(0.72 + 0.55 * hash1(floor(qn * 187.0)), 0.9 + 0.2 * h0, sea);
		c = mix(c * vec3(0.62, 0.66, 0.6), c * vec3(0.12, 0.27, 0.32), sea);
		relief = 1.0 - sea * 0.85;
		float town = step(0.8, noise3(qn * 26.0)) * step(0.45, noise3(qn * 6.0 + 9.0)) * (1.0 - sea) * step(0.45, hash1(floor(qn * 301.0)));
		glow = vec3(1.0, 0.55, 0.16) * town * cities * 2.5 * smoothstep(0.25, -0.1, dot(normalize(on), normalize(light_dir)));
		if (clouds > 0.0) {
			vec3 cq = normalize(snap(v, cells * 0.75, f, ta, tb));
			vec3 cp = cq + vec3(t * 0.003, 0.0, t * 0.002);
			float k = step(0.67, fbm(cp * vec3(4.0, 6.5, 4.0) + 3.0) + 0.1 * noise3(cq * 40.0)) * clouds;
			c = mix(c, vec3(0.52, 0.58, 0.7) * (0.8 + 0.3 * hash1(floor(cq * 131.0))), k * 0.92);
			glow *= 1.0 - k;
		}
	} else if (kind == 2) {
		float b = noise3(vec3(qn.y * 14.0, 1.0, 2.0)) * 0.7 + 0.3 * noise3(qn * vec3(4.0, 26.0, 4.0));
		c = mix(a_col, b_col, b) * (0.85 + 0.25 * hash1(floor(qn * 160.0)));
		relief = 0.15;
	} else {
		float pit = smoothstep(0.6, 0.7, noise3(qn * 7.0)) ;
		c = mix(a_col, b_col, fbm(qn * 4.0)) * (0.7 + 0.5 * hash1(floor(qn * 160.0))) * (1.0 - 0.45 * pit);
	}
	// step edges between cells of different height
	float px = rise(normalize(q + ta * st)) - h0, py = rise(normalize(q + tb * st)) - h0;
	float mx = rise(normalize(q - ta * st)) - h0, my = rise(normalize(q - tb * st)) - h0;
	n += relief * 0.55 * (ta * (mx * smoothstep(0.35, 0.0, f.x) - px * smoothstep(0.65, 1.0, f.x)) + tb * (my * smoothstep(0.35, 0.0, f.y) - py * smoothstep(0.65, 1.0, f.y)));
	vec3 wn = normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz);
	float day = smoothstep(-0.12, 0.75, dot(wn, normalize(light_dir)));
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.5);
	float side = smoothstep(-0.55, 0.5, dot(normalize(on), normalize(light_dir)));
	ALBEDO = vec3(0.0);
	EMISSION = c * (day * 1.05 + night) + glow + rim_col * edge * rim * side;
}
