shader_type sky;

uniform vec3 up = vec3(0.0, 1.0, 0.0);
uniform vec3 sun = vec3(0.0, 1.0, 0.0);
uniform mat3 stars_basis;
uniform vec3 day : source_color = vec3(0.35, 0.6, 0.95);
uniform vec3 horizon : source_color = vec3(0.8, 0.9, 1.0);
uniform vec3 sunset : source_color = vec3(1.0, 0.55, 0.3);
uniform vec3 night : source_color = vec3(0.02, 0.03, 0.08);
uniform float space = 0.0;
uniform float air = 1.0;
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void sky() {
	vec3 d = EYEDIR;
	float h = dot(d, up), sh = dot(sun, up);
	float dayk = smoothstep(-0.14, 0.22, sh);
	vec3 base = mix(night, day, dayk);
	vec3 hor = mix(night * 1.9, horizon, dayk);
	float dusk = exp(-pow(sh * 4.6, 2.0));
	float toward = pow(clamp(dot(normalize(d - up * h * 0.7), normalize(sun - up * sh * 0.9)) * 0.5 + 0.5, 0.0, 1.0), 3.0);
	hor = mix(hor, sunset, dusk * (0.25 + 0.75 * toward));
	base = mix(base, sunset * 0.55, dusk * 0.3 * toward);
	vec3 c = mix(hor, base, smoothstep(-0.02, 0.42, h));
	float a = air * (1.0 - space);
	c *= a;
	// stars, drawn on small cube cells
	vec3 q = stars_basis * d;
	vec3 aq = abs(q);
	vec3 cell = floor(q / max(aq.x, max(aq.y, aq.z)) * 330.0);
	float r = hash(cell);
	float star = step(0.9978, r) * (0.35 + 0.65 * fract(r * 7919.0));
	c += vec3(0.95, 0.97, 1.0) * star * (1.0 - a * dayk) * (1.0 - 0.8 * a * smoothstep(0.1, -0.05, h));
	// a square sun
	vec3 sx = normalize(cross(abs(sun.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0), sun)), sy = cross(sun, sx);
	vec2 p = vec2(dot(d, sx), dot(d, sy));
	float front = step(0.0, dot(d, sun));
	float disc = step(max(abs(p.x), abs(p.y)), 0.036) * front;
	c += (vec3(1.0, 0.93, 0.78) * disc * 6.0 + vec3(1.0, 0.8, 0.55) * front * exp(-length(p) * 9.0) * 0.45);
	COLOR = c;
}
