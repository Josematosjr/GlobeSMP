shader_type sky;
// Space with stars and a violet galaxy band, or a burning T'vara sky with slabs of cloud.
uniform float space = 1.0;
uniform float t = 0.0;
uniform vec3 low : source_color = vec3(0.6, 0.12, 0.12);
uniform vec3 high : source_color = vec3(0.16, 0.03, 0.09);
uniform vec3 cloud : source_color = vec3(0.35, 0.08, 0.13);
uniform vec3 hot_dir = vec3(0.0, 0.05, -1.0);
uniform vec3 hot : source_color = vec3(1.0, 0.35, 0.12);
uniform vec3 band = vec3(0.35, 0.8, 0.45);
uniform vec3 neb : source_color = vec3(0.35, 0.12, 0.65);
uniform float neb_k = 1.0;
uniform vec3 base : source_color = vec3(0.012, 0.012, 0.045);
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973) + 0.17); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 stars(vec3 d, float n, float rare) {
	vec3 a = abs(d);
	vec3 c = d / max(a.x, max(a.y, a.z)) * n;
	vec3 i = floor(c);
	float r = h3(i);
	vec3 f = abs(fract(c) - 0.5) * (1.0 - step(vec3(n - 0.001), abs(c)));
	float s = 0.1 + 0.3 * fract(r * 517.0);
	float on = step(rare, r) * step(max(f.x, max(f.y, f.z)), s);
	return mix(vec3(0.7, 0.8, 1.0), vec3(1.0, 0.85, 0.75), fract(r * 91.0)) * on * (0.25 + 1.1 * pow(fract(r * 7919.0), 3.0)) * (0.8 + 0.2 * sin(t * 2.0 + r * 900.0));
}
void sky() {
	vec3 d = EYEDIR;
	vec3 s = vec3(0.0), g = vec3(0.0);
	if (space > 0.001) {
		float b = exp(-pow(dot(d, normalize(band)) * 2.6, 2.0));
		vec3 q = floor(d * 90.0) / 90.0;
		float c = n3(q * 3.0 + 4.0) * 0.55 + n3(q * 7.0) * 0.3 + n3(q * 16.0) * 0.15;
		float k = b * smoothstep(0.38, 0.85, c);
		s = base + neb * (k * 0.75 + b * 0.05) * neb_k + vec3(0.9, 0.45, 0.8) * pow(k, 3.0) * 0.55 * neb_k;
		s += stars(d, 210.0, 0.9955) + stars(d.zxy, 120.0, 0.9985) * 1.7 + stars(d.yzx, 330.0, 0.996) * b * neb_k;
	}
	if (space < 0.999) {
		float y = d.y;
		g = mix(low, high, smoothstep(-0.02, 0.55, y));
		vec2 p = d.xz / max(0.06, y + 0.09);
		vec3 cp = vec3(floor(p * 13.0) / 13.0 + t * vec2(0.03, 0.012), 1.0);
		float c = n3(cp * 0.9) * 0.6 + n3(cp * 2.3) * 0.4;
		float k = smoothstep(0.48, 0.6, c) * smoothstep(-0.01, 0.1, y);
		g = mix(g, cloud * (0.7 + 0.8 * n3(cp * 4.0)), k * 0.75);
		float sun = max(0.0, dot(d, normalize(hot_dir)));
		g += hot * (pow(sun, 5.0) * 0.5 + pow(sun, 40.0) * 0.6) * (1.0 - 0.5 * k);
	}
	COLOR = mix(g, s, space);
}
