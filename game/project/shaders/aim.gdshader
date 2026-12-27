shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, blend_add;
// The ground glows where lightning is about to strike: a ring of blocks that closes. k: 0 to 1.
#include "air.gdshaderinc"
uniform float k = 0.0;
void fragment() {
	vec2 p = floor((UV - 0.5) * 28.0) / 28.0 + 0.5 / 28.0;
	float d = length(p) * 2.0, r = mix(0.95, 0.12, k);
	float ring = step(abs(d - r), 0.09) + 0.35 * step(d, r) * step(0.5, fract(k * 9.0));
	ALBEDO = shown(vec3(0.55, 0.85, 1.4));
	ALPHA = clamp(ring, 0.0, 1.0) * (0.35 + 0.55 * k);
}
