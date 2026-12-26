shader_type sky;
#include "air.gdshaderinc"
uniform vec3 sun = vec3(0.0, 1.0, 0.0);
uniform mat3 stars_basis;
uniform float air = 1.0; // 0 in space, 1 under a full atmosphere
uniform vec4 under = vec4(0.0); // the deep sea, seen where its floor is not loaded
uniform float starry = 0.0;
uniform float cirrus = 0.0;
uniform float aurora = 0.0;
uniform int slices = 9;
uniform vec3 aurora_a : source_color = vec3(0.2, 1.0, 0.6);
uniform vec3 aurora_b : source_color = vec3(0.5, 0.3, 1.0);
uniform vec3 disc_color : source_color = vec3(1.0, 0.93, 0.78);
uniform sampler2D deep : source_color, filter_linear, repeat_enable, hint_default_black; // the milky way and nebulae
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void sky() {
	vec3 d = EYEDIR;
	vec3 c = air_color(d) * air;
	float open = starry * (1.0 - 0.85 * air * smoothstep(0.16, -0.02, d.y));
	if (open > 0.001) {
		vec3 q = stars_basis * d;
		vec3 aq = abs(q);
		// square stars on the sides of a cube, few and large, some with colour
		vec3 cell = floor(q / max(aq.x, max(aq.y, aq.z)) * 190.0);
		float r = hash(cell), k = fract(r * 7919.0);
		float star = step(0.9958, r) * (0.25 + 0.9 * k * k * k);
		vec3 tone = mix(vec3(1.0, 0.84, 0.7), vec3(0.72, 0.86, 1.0), step(0.5, fract(r * 3571.0)));
		star *= 1.0 - 0.45 * air * (0.5 + 0.5 * sin(TIME * (1.0 + 2.0 * k) + r * 900.0));
		vec2 uv = vec2(atan(q.z, q.x) / TAU + 0.5, acos(clamp(q.y, -1.0, 1.0)) / PI);
		uv = (floor(uv * vec2(420.0, 210.0)) + 0.5) / vec2(420.0, 210.0); // painted in blocks
		vec3 far = ink(textureLod(deep, uv, 0.0).rgb);
		c += (tone * star * 1.2 + far * mix(1.0, 0.75, air)) * open;
	}
	if (aurora > 0.0 && d.y > 0.02) {
		// curtains hanging from a folded line, a few slices thick
		vec3 sum = vec3(0.0);
		for (int i = 0; i < slices; i++) {
			float up = 1.0 + float(i) * 0.13 * 9.0 / float(slices);
			vec2 p = d.xz / (d.y + 0.18) * up;
			float n = texture(g_puffs, p * vec2(0.055, 0.02) + vec2(TIME * 0.0012, 0.31)).r;
			float line = smoothstep(0.075, 0.0, abs(n - 0.5));
			float ray = 0.5 + 0.5 * texture(g_puffs, p * vec2(0.34, 0.03) + TIME * 0.002).r * smoothstep(0.05, 0.3, d.y);
			sum += mix(ink(aurora_a), ink(aurora_b), float(i) / float(slices - 1)) * line * ray * exp(-float(i) * 0.32 * 9.0 / float(slices));
		}
		c += sum * aurora * 0.42 * 9.0 / float(slices) * smoothstep(0.02, 0.22, d.y);
	}
	if (cirrus > 0.0 && d.y > 0.01) { // thin high clouds: flat streaks of a few large pixels
		vec2 p = d.xz / (d.y + 0.12) + vec2(TIME * 0.0012, 0.0);
		vec2 q = (floor(p * vec2(7.0, 15.0)) + 0.5) / vec2(7.0, 15.0);
		float n = textureLod(g_puffs, q * vec2(0.075, 0.12), 0.0).r;
		c = mix(c, g_white, (0.2 * step(0.58, n) + 0.22 * step(0.68, n)) * cirrus * smoothstep(0.04, 0.2, d.y));
	}
	vec3 disc = ink(disc_color);
	// the sun: a round clean disc with a brighter heart and two soft rings of light
	float off = dot(d, sun) > 0.0 ? length(cross(d, sun)) : 2.0, big = mix(0.046, 0.062, air);
	c = mix(c, disc * 1.35, smoothstep(big + 0.0015, big - 0.0015, off) * step(0.001, disc.r));
	c += disc * (0.5 * smoothstep(big * 0.86, big * 0.8, off) + 0.13 * smoothstep(big * 1.65, big * 1.6, off) + 0.07 * smoothstep(big * 2.5, big * 2.42, off) + exp(-max(off - big, 0.0) * 8.0) * 0.3);
	COLOR = shown(mix(c, under.rgb, under.a * smoothstep(-0.04, -0.16, d.y)));
}
