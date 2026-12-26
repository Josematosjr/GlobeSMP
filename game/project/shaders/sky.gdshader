shader_type sky;
#include "air.gdshaderinc"
uniform vec3 sun = vec3(0.0, 1.0, 0.0);
uniform mat3 stars_basis;
uniform float air = 1.0; // 0 in space, 1 under a full atmosphere
uniform vec4 under = vec4(0.0); // the deep sea, seen where its floor is not loaded
uniform float starry = 0.0;
uniform float cirrus = 0.0;
uniform vec3 disc : source_color = vec3(1.0, 0.93, 0.78);
uniform sampler2D deep : source_color, filter_linear, repeat_enable, hint_default_black; // the milky way and nebulae
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void sky() {
	vec3 d = EYEDIR;
	vec3 c = air_color(d) * air;
	float open = starry * (1.0 - 0.85 * air * smoothstep(0.16, -0.02, d.y));
	if (open > 0.001) {
		vec3 q = stars_basis * d;
		vec3 aq = abs(q);
		// stars on small cube cells, few bright ones, some with colour
		vec3 cell = floor(q / max(aq.x, max(aq.y, aq.z)) * 330.0);
		float r = hash(cell), k = fract(r * 7919.0);
		float star = step(0.9972, r) * (0.12 + 0.95 * k * k * k * k);
		vec3 tone = mix(vec3(1.0, 0.8, 0.62), vec3(0.68, 0.82, 1.0), fract(r * 3571.0));
		star *= 1.0 - 0.45 * air * (0.5 + 0.5 * sin(TIME * (1.5 + 3.0 * k) + r * 900.0));
		vec2 uv = vec2(atan(q.z, q.x) / TAU + 0.5, acos(clamp(q.y, -1.0, 1.0)) / PI);
		vec3 far = textureLod(deep, uv, 0.0).rgb;
		c += (tone * star * 1.5 + far * mix(1.0, 0.75, air)) * open;
	}
	if (cirrus > 0.0 && d.y > 0.01) {
		vec2 p = d.xz / (d.y + 0.07);
		float n = texture(g_puffs, p * vec2(0.09, 0.028) + vec2(TIME * 0.0004, 0.0)).r * 0.65 + texture(g_puffs, p * vec2(0.27, 0.1) + 0.37).r * 0.35;
		float k = smoothstep(0.5, 0.95, n) * cirrus * smoothstep(0.01, 0.16, d.y);
		float s = max(dot(d, g_sun), 0.0);
		c = mix(c, mix(g_hor, g_side, 0.35 + 0.65 * s * s) * 1.12 + g_glow.rgb * g_glow.a * s * s * 0.35, k * 0.6);
	}
	// a square sun
	vec3 sx = normalize(cross(abs(sun.y) > 0.95 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0), sun)), sy = cross(sun, sx);
	vec2 p = vec2(dot(d, sx), dot(d, sy));
	float front = step(0.0, dot(d, sun));
	float edge = max(abs(p.x), abs(p.y));
	c += disc * front * (smoothstep(0.0345, 0.0325, edge) * 6.0 + exp(-length(p) * 11.0) * 0.3 * mix(1.6, 1.0, air));
	COLOR = mix(c, under.rgb, under.a * smoothstep(-0.04, -0.16, d.y));
}
