shader_type canvas_item;
render_mode unshaded;
// The map: a planet seen from space that unrolls into a flat map while you zoom in. One picture per planet, one read
// of each texture per pixel, so it costs far less than the game behind it. The same sums are in client/map_view.gd.
uniform sampler2D pic : filter_linear_mipmap, repeat_enable;
uniform sampler2D lights : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform sampler2D found : filter_nearest, repeat_enable, hint_default_black;
uniform sampler2D mist : filter_linear, repeat_enable, hint_default_black;
uniform vec2 size = vec2(48.0);
uniform float scale = 20.0; // pixels per radian, the radius while it is a ball
uniform vec2 mid; // longitude and latitude in the middle
uniform float flat_k = 0.0; // 0 ball, 1 flat map
uniform float fog = 0.0; // hides what was not found
uniform float show = 1.0; // found land from the far picture
uniform float ball = 1.0; // 0: only the stars
uniform float space = 0.0; // 1: stars around it, 0: nothing around it
uniform float sun = 0.0; // longitude of noon
uniform vec3 glow = vec3(0.4, 0.7, 1.0);
uniform vec2 cells = vec2(308.0, 154.0); // squares in the fog

const vec2 PIC = vec2(1536.0, 768.0);
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }

vec3 stars(vec2 p) {
	vec2 c = floor(p / 2.0);
	float r = hash(c);
	vec3 col = vec3(0.012, 0.018, 0.05);
	float m = texture(mist, p / 1500.0).r;
	float n = texture(mist, p / 700.0 + 0.37).r;
	col += vec3(0.24, 0.08, 0.42) * pow(m, 3.0) * n * 1.5 + vec3(0.02, 0.05, 0.13) * n;
	return col + vec3(0.8, 0.9, 1.0) * step(0.9984, r) * (0.25 + 0.75 * fract(r * 7919.0));
}

void fragment() {
	vec2 px = UV * size;
	vec2 q = (px - size * 0.5) / scale;
	float up = -q.y;
	float d2 = dot(q, q);
	vec4 back = vec4(space > 0.5 ? stars(px) : vec3(0.0), space);
	float edge = flat_k > 0.0 ? 1.0 : 1.0 - smoothstep(1.0 - 1.2 / scale, 1.0 + 0.3 / scale, sqrt(d2));
	edge *= ball;
	float halo = space * ball * (1.0 - flat_k) * exp(-max(0.0, sqrt(d2) - 1.0) * 9.0) * 0.55;
	back.rgb += glow * halo * halo * 1.6;
	if (edge > 0.0) {
		float z = sqrt(max(0.0, 1.0 - d2));
		float sf = sin(mid.y), cf = cos(mid.y);
		vec3 n = vec3(q.x, up * cf + z * sf, z * cf - up * sf);
		vec2 at = mix(vec2(atan(n.x, n.z), asin(clamp(n.y, -1.0, 1.0))), vec2(q.x, mid.y + up), flat_k);
		vec2 uv = vec2((mid.x + at.x) / TAU, 0.5 - at.y / PI);
		float per = scale * TAU / PIC.x; // pixels for each dot of the picture
		vec2 t = uv * PIC - 0.5;
		vec2 f = fract(t);
		if (per > 1.0) f = clamp((f - 0.5) * per + 0.5, 0.0, 1.0); // square dots with clean edges
		float lod = max(0.0, -log2(per * max(0.25, mix(z, 1.0, flat_k))));
		vec2 su = (floor(t) + f + 0.5) / PIC;
		vec3 c = textureLod(pic, su, lod).rgb;
		// the night side stays readable, with its lamps
		float round_k = 1.0 - flat_k;
		float day = smoothstep(-0.14, 0.16, dot(n, vec3(sin(sun - mid.x), 0.0, cos(sun - mid.x))));
		vec2 l = textureLod(lights, su, lod).rg;
		vec3 dark = c * vec3(0.2, 0.25, 0.42) + vec3(1.0, 0.62, 0.28) * l.r * 1.6 + c * l.g * 1.2;
		c = mix(c, mix(dark, c, day), round_k);
		c *= mix(1.0, 0.62 + 0.46 * dot(vec3(q.x, up, z), vec3(-0.36, 0.40, 0.84)), round_k);
		c = mix(c, glow, pow(1.0 - z, 3.0) * 0.75 * round_k);
		vec2 cell = floor(uv * cells);
		vec3 hid = vec3(0.075, 0.115, 0.215) * (0.93 + 0.14 * hash(cell) + 0.10 * hash(floor(uv * cells / 4.0) + 7.0));
		float have = textureLod(found, uv, 0.0).r * show;
		c = mix(c, hid, fog * (1.0 - have));
		c = mix(c, vec3(0.012, 0.018, 0.05), step(PI * 0.5, abs(at.y)));
		back = mix(back, vec4(c, 1.0), edge);
	}
	COLOR = back;
}
