shader_type canvas_item;
// Darker corners, a little film grain, white flash and fade to black, drawn over the picture.
uniform float black = 0.0;
uniform float flash = 0.0;
uniform float t = 0.0;
uniform float vignette = 0.55;
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void fragment() {
	vec2 p = UV - 0.5;
	float v = smoothstep(0.35, 0.95, length(p * vec2(1.05, 1.15))) * vignette;
	float g = (h2(floor(FRAGCOORD.xy / 2.0) + floor(t * 24.0) * 7.3) - 0.5) * 0.035;
	float a = 1.0 - (1.0 - v) * (1.0 - black);
	vec3 c = vec3(max(0.0, g));
	COLOR = mix(vec4(c, max(a, abs(g))), vec4(1.0, 0.93, 0.85, 1.0), flash);
	COLOR = mix(COLOR, vec4(0.0, 0.0, 0.0, 1.0), black);
}
