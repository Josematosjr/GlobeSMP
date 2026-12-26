shader_type spatial;
render_mode cull_back, unshaded, shadows_disabled, fog_disabled, depth_draw_never;
// Clouds and air of a planet seen from space, a thin ball around the land. The clouds follow the same picture as those near the ground.
#include "screen.gdshaderinc"
uniform sampler2D clouds : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform sampler2D puffs : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform vec4 glow : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform vec3 dusk : source_color = vec3(1.0, 0.45, 0.2);
uniform vec3 tone : source_color = vec3(1.0);
uniform vec3 sun = vec3(1.0, 0.0, 0.0);
uniform float fade = 1.0;
uniform float amount = 1.0;
varying vec3 out_;
void vertex() { out_ = normalize(mat3(MODEL_MATRIX) * NORMAL); }
// Square cells in two heights like the clouds near the ground. Cells grow with distance so that none is smaller than a pixel.
float cover(vec2 uv, vec2 cells) {
	uv = (floor(uv * cells) + 0.5) / cells;
	float f = (textureLod(puffs, uv * vec2(22.0, 11.0), 1.0).r - 0.5) * 0.4;
	float k = textureLod(clouds, uv, 0.0).r + f;
	return step(0.78, k) * 0.72 + step(0.93, k) * 0.28;
}
void fragment() {
	float s = dot(out_, sun);
	float day = smoothstep(-0.12, 0.3, s);
	vec2 cells = vec2(1024.0, 512.0) * exp2(-ceil(max(log2(fwidth(UV.y) * 512.0 * 1.5), 0.0)));
	float k = cover(UV, cells) * amount;
	float lit = 1.0 - 0.16 * step(k + 0.1, cover(UV + vec2(1.0, -1.0) / cells, cells) * amount);
	float evening = smoothstep(0.32, 0.0, s) * smoothstep(-0.22, 0.02, s);
	vec3 white = ink(tone) * mix(vec3(1.0), ink(dusk) * 1.2, evening * 0.85) * lit * (0.012 + 1.05 * day);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float air = clamp(0.1 + pow(edge, 2.6) * 1.1, 0.0, 0.97);
	vec3 blue = mix(ink(glow.rgb), ink(dusk), evening * 0.75) * (0.004 + day);
	float a = k * 0.95;
	vec3 c = white * a;
	c = c * (1.0 - air) + blue * air;
	a = 1.0 - (1.0 - a) * (1.0 - air);
	ALBEDO = shown(c / max(a, 0.001));
	ALPHA = a * fade;
}
