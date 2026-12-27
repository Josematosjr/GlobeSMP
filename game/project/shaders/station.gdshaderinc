// Light of the station, shared by its blocks, furniture and banners. Lamps are baked into the vertices;
// the colour of each hall is worked out here from the position, so no real-time lights are needed.
#include "screen.gdshaderinc"
uniform vec3 origin; // station coordinates of this frame's zero point

uniform vec3 open_air = vec3(0.0); // the soft light of a sky, for a stage that stands under one. Black: open space

const vec3 EARTH_DIR = vec3(0.17, -0.34, -0.92);

float falloff(vec3 d, float reach) { return 1.0 / (1.0 + dot(d, d) / (reach * reach)); }
float facing(vec3 d, vec3 n) { return 0.45 + 0.55 * max(dot(normalize(d), n), 0.0); }

// p: station coordinates, n: normal, corner: 0 in a corner to 1 in the open, sky and lamp: 0 to 1
vec3 station_light(vec3 p, vec3 n, float corner, float sky, float lamp) {
	if (open_air.g > 0.0) { // soft light of that sky, warm lamps, never black
		vec3 o = open_air * (0.32 + 0.58 * sky) * (0.92 + 0.16 * n.y - 0.10 * abs(n.x)) + vec3(1.0, 0.56, 0.24) * (0.75 * lamp * lamp + 0.7 * pow(lamp, 6.0));
		return o * mix(0.62, 1.0, corner);
	}
	float s = sky * sky;
	vec3 c = p - vec3(256.0, 0.0, 256.0);
	float r = length(c.xz);
	// open space: cool fill, and blue light thrown back by the planet below
	vec3 l = s * (vec3(0.16, 0.17, 0.27) + vec3(0.08, 0.20, 0.42) * max(dot(n, EARTH_DIR), 0.0) + vec3(0.03, 0.05, 0.10) * max(-n.y, 0.0));
	// the black market hangs under the ring: red lamps, and the great sign over the counter
	float black = step(377.0, p.x) * step(p.x, 408.0) * step(147.0, p.z) * step(p.z, 176.0) * smoothstep(106.0, 99.0, p.y) * step(88.0, p.y) * (1.0 - s);
	vec3 warm = mix(vec3(1.0, 0.66, 0.36), vec3(1.0, 0.20, 0.34), black);
	l += warm * (0.60 * lamp * lamp + 0.70 * pow(lamp, 6.0));
	float room = 1.0 - s;
	vec3 fill = vec3(0.105, 0.098, 0.165); // the shade: soft blue violet, never grey or black
	if (r < 46.0) {
		if (p.y < 98.0) fill = vec3(0.30, 0.205, 0.17) + vec3(0.05, 0.14, 0.28) * smoothstep(0.0, 46.0, c.x);
		else if (p.y < 147.0) {
			vec3 d = vec3(256.0, 121.5, 256.0) - p;
			fill = vec3(0.10, 0.105, 0.19) + vec3(0.10, 0.42, 1.05) * falloff(d, 13.0) * facing(d, n) * 1.0;
		} else {
			vec3 d = vec3(256.0, 176.0, 256.0) - p;
			vec3 w = vec3(p.x, 151.0, p.z) - vec3(256.0, 151.0, 256.0);
			fill = vec3(0.13, 0.115, 0.22) + vec3(0.50, 0.26, 1.00) * falloff(d, 17.0) * facing(d, n) * 0.75 + vec3(0.05, 0.35, 0.55) * falloff(w, 12.0) * smoothstep(158.0, 150.0, p.y) * 0.6;
			room = max(room, 0.8);
		}
	} else if (r > 150.0 && r < 200.0) {
		// the ring: pink market in the east, green homes, blue transit hall, amber promenade
		vec2 d = c.xz / r;
		fill += vec3(0.20, 0.055, 0.15) * smoothstep(0.6, 1.0, dot(d, vec2(0.707, -0.707))) + vec3(0.045, 0.15, 0.03) * smoothstep(0.3, 1.0, dot(d, vec2(0.707, 0.707)))
			+ vec3(0.01, 0.11, 0.24) * smoothstep(0.3, 1.0, dot(d, vec2(-0.5, 0.866))) + vec3(0.22, 0.105, 0.0) * smoothstep(0.3, 1.0, dot(d, vec2(-0.707, -0.707)))
			+ vec3(0.07, 0.11, 0.22) * smoothstep(0.93, 1.0, -d.y); // and the great window, lit by the planet
		fill *= 0.9 + 0.2 * n.y;
		if (black > 0.0) {
			vec3 sign_ = vec3(392.5, 94.5, 172.5) - p;
			vec3 board = vec3(405.0, 93.0, clamp(p.z, 154.0, 167.0)) - p;
			vec3 stall = vec3(381.5, 92.5, clamp(p.z, 154.0, 171.0)) - p;
			vec3 dark = vec3(0.125, 0.078, 0.225) + vec3(1.05, 0.08, 0.42) * falloff(sign_, 7.0) * facing(sign_, n) + vec3(0.80, 0.05, 0.28) * falloff(board, 3.6) * facing(board, n) + vec3(0.48, 0.16, 0.85) * falloff(stall, 3.8) * facing(stall, n);
			fill = mix(fill, dark, black);
		}
	}
	l += fill * room;
	return l * mix(0.55, 1.0, corner) * (0.94 + 0.06 * n.y - 0.05 * abs(n.x));
}
// Sunlight only where the sky is open.
float sun_open(float sky) { return smoothstep(0.8, 1.0, sky); }
float hash13(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
// Seams between hull plates of different sizes, for faces that are not floors.
float seams(vec3 p, vec3 n) {
	vec2 q = abs(n.x) > 0.5 ? p.zy : (abs(n.y) > 0.5 ? p.xz : p.xy);
	vec2 size = vec2(4.0, 3.0);
	float row = floor(q.y / size.y);
	q.x += row * 1.0 + floor(hash13(vec3(row, 3.0, 9.0)) * 4.0);
	vec2 e = mod(q, size);
	float px = 1.0 / 16.0;
	float k = e.x < px || e.y < px ? 0.62 : 1.0;
	if (e.y > size.y - px && abs(n.y) < 0.5) k = 1.16;
	return k * (0.93 + 0.13 * hash13(vec3(floor(q / size), 5.0)));
}
// Colour of glowing pixels.
vec3 shine(vec3 c) { return c * 1.35 + c * c * 0.25; }
