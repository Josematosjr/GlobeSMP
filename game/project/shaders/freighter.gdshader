shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// The inside of the Halcyon, one draw call for each room. The light is painted into the vertices by freighter_look.gd.
// UV.x says what a face is: 0 painted, 1 a lamp that always shines, 2 a lamp of the ship, 3 a blinking light,
// 4 something that flows, 5 a screen (UV.y: which picture, UV2: where on it).
uniform float alarm = 0.0; // 0 to 1: something in this room is broken
uniform float unrest = 0.0; // 0 to 1: something somewhere is broken
uniform float dark = 0.0; // 0 to 1: the lights are out
varying flat vec2 kind;
varying vec3 col;
varying vec3 spot;
void vertex() {
	kind = UV;
	col = pow(COLOR.rgb, vec3(2.2));
	spot = VERTEX;
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float line_(float d, float w) { return 1.0 - smoothstep(w, w * 1.8, abs(d)); }
vec3 screen_(int n, vec2 u, vec3 c) {
	float t = TIME;
	vec3 o = c * 0.1 * (0.8 + 0.2 * sin(u.y * 160.0));
	float on = 0.0;
	if (n == 0) { // a wave
		on = line_(u.y - 0.5 - 0.2 * sin(u.x * 14.0 + t * 3.0) * sin(u.x * 3.0 + t), 0.02) + 0.25 * (line_(fract(u.x * 6.0) - 0.5, 0.02) + line_(fract(u.y * 4.0) - 0.5, 0.02));
	} else if (n == 1) { // bars
		float k = floor(u.x * 9.0);
		float h = 0.25 + 0.5 * abs(sin(k * 2.3 + t * (0.6 + 0.2 * k)));
		on = step(u.y, h) * step(0.18, fract(u.x * 9.0)) * step(0.25, fract(u.y * 14.0));
	} else if (n == 2) { // a radar
		vec2 p = (u - 0.5) * vec2(1.5, 1.0);
		float r = length(p);
		float a = atan(p.y, p.x);
		on = line_(r - 0.42, 0.012) + line_(r - 0.24, 0.008) + step(r, 0.42) * pow(fract((a + t * 1.4) / 6.2832), 5.0) * 0.8;
		for (int i = 0; i < 4; i++) { vec2 q = vec2(sin(float(i) * 2.7 + t * 0.05), cos(float(i) * 4.1 + t * 0.04)) * 0.3; on += step(length(p - q), 0.022); }
	} else if (n == 3) { // lines of text that move up
		float row = floor(u.y * 11.0 - t * 1.2);
		float w = 0.25 + 0.65 * hash(vec2(row, 3.0));
		on = step(u.x, w) * step(0.06, u.x) * step(0.45, fract(u.y * 11.0 - t * 1.2)) * step(0.2, hash(vec2(floor(u.x * 22.0), row)));
	} else if (n == 4) { // a course between worlds
		vec2 p = u - vec2(0.2, 0.3);
		on = line_(length(p) - 0.2, 0.006) + line_(length(p) - 0.45, 0.006) + line_(length(p) - 0.72, 0.006) + step(length(u - vec2(0.2, 0.3)), 0.05);
		float x = fract(t * 0.12);
		on += line_(u.y - 0.3 - 0.5 * pow(max(0.0, u.x - 0.2) / 0.65, 1.6), 0.008) * step(0.2, u.x) * step(u.x, 0.85) + step(length(u - vec2(0.2 + 0.65 * x, 0.3 + 0.5 * pow(x, 1.6))), 0.03) * 1.5;
	} else { // a heart
		float x = fract(u.x - t * 0.25);
		float y = 0.45 + 0.35 * exp(-pow((x - 0.5) * 28.0, 2.0)) - 0.2 * exp(-pow((x - 0.56) * 30.0, 2.0));
		on = line_(u.y - y, 0.02) + 0.2 * line_(fract(u.y * 5.0) - 0.5, 0.03);
	}
	vec2 e = min(u, 1.0 - u);
	return o + c * on * step(0.03, e.x) * step(0.04, e.y);
}
void fragment() {
	float beat = 0.5 + 0.5 * sin(TIME * 5.0);
	vec3 red = vec3(1.0, 0.09, 0.05);
	vec3 o;
	if (kind.x < 0.5) {
		float a = max(alarm, unrest * 0.55);
		o = col * mix(vec3(1.0), vec3(0.95, 0.42, 0.38) * (0.62 + 0.5 * beat), a * 0.85) * mix(1.0, 0.16, dark);
	} else if (kind.x < 1.5) o = col * 1.35;
	else if (kind.x < 2.5) o = mix(col * 1.4, red * (0.25 + 1.3 * beat), max(alarm, unrest * 0.8)) * mix(1.0, 0.05, dark);
	else if (kind.x < 3.5) o = col * (0.15 + 1.4 * step(0.5, fract(TIME * (0.4 + kind.y) + kind.y * 7.0)));
	else if (kind.x < 4.5) {
		float w = sin(spot.y * 5.0 - TIME * 2.4 + sin(spot.x * 3.0 + spot.z * 2.0) * 1.3);
		vec3 c = mix(col, red, alarm * 0.8);
		o = c * (0.75 + 0.45 * w * w + 0.25 * beat * alarm);
	} else o = mix(screen_(int(kind.y + 0.5), UV2, col), red * (0.1 + 0.9 * beat) * step(0.12, fract(UV2.y * 6.0)), alarm * 0.7) * mix(1.0, 0.7, dark);
	ALBEDO = o;
}
