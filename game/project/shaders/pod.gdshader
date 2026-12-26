shader_type spatial;
render_mode diffuse_lambert;
// The escape pod after the crash, made of the same pieces as in the opening film. UV.x is glow, UV.y is gloss.
varying vec3 lp;
varying vec3 ln;
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1137, 0.1379)); p += dot(p, p.yzx + 19.19); return fract((p.x + p.y) * p.z); }
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	vec3 q = floor((lp - ln * 0.01) * 16.0 + 0.002);
	float soot = smoothstep(2.4, 0.2, lp.y + 0.9 * (hash(floor(q / 2.0)) - 0.5)); // burnt from below
	c *= 1.0 + 0.24 * (hash(q) - 0.5);
	float glow = min(UV.x, 1.0) * (hash(vec3(floor(lp.xz), 3.0)) > 0.35 ? 1.0 : 0.15); // some lamps are broken
	ALBEDO = mix(c, vec3(0.035, 0.03, 0.035), soot * 0.75) * (1.0 - glow);
	EMISSION = c * UV.x * glow * 0.6;
	ROUGHNESS = clamp(1.0 - UV.y, 0.15, 1.0);
	SPECULAR = 0.35;
}
