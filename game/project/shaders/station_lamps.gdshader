shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Running lights on the piers: a light runs towards the pads, and rings of light close in on each pad.
#include "screen.gdshaderinc"
global uniform float g_time;
varying vec3 col;
void vertex() {
	float k = fract(g_time * INSTANCE_CUSTOM.y - INSTANCE_CUSTOM.x);
	float on = k < 0.08 ? k / 0.08 * 1.25 : max(1.25 - (k - 0.08) * 2.6, 0.22);
	VERTEX.xz *= 0.75 + 0.35 * on;
	col = COLOR.rgb * on;
}
void fragment() { ALBEDO = shown(col); }
