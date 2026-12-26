shader_type spatial;
render_mode cull_back, shadows_disabled;
// Blocks of dust or spray thrown outwards by the lifters. Every cube starts again by itself.
instance uniform float power = 0.0;
instance uniform float wide = 6.0;
instance uniform vec4 tint : source_color = vec4(0.7, 0.66, 0.55, 1.0);
varying float a;
void vertex() {
	float t = fract(TIME * (0.55 + UV2.y * 0.5) + UV2.x);
	float r = wide * (0.25 + 1.25 * sqrt(t));
	float g = UV.x * 6.2831853;
	float s = (0.35 + 0.65 * UV2.y) * sin(3.1416 * min(1.0, t * 1.15 + 0.05)) * step(UV.y, power);
	VERTEX = VERTEX * s * (0.4 + wide * 0.045) + vec3(cos(g) * r, 0.2 + t * (0.6 + 2.2 * UV2.y) * (0.5 + power * 0.5), sin(g) * r);
	a = 0.85 + 0.15 * UV2.x;
}
void fragment() { ALBEDO = tint.rgb * a; ROUGHNESS = 1.0; SPECULAR = 0.0; }
