shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The way to a place on the station: arrows of light on the floor, a pulse that runs ahead, and at the end a ring with a soft beam.
#include "screen.gdshaderinc"
global uniform float g_time;
uniform int kind = 0; // 0 arrows, 1 ring, 2 beam
uniform vec3 tint : source_color = vec3(0.36, 0.88, 1.0);
varying flat vec2 mark; // blocks from the start of the way, how bright
void vertex() { mark = kind == 0 ? INSTANCE_CUSTOM.xy : vec2(0.0, 1.0); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float k;
	if (kind == 0) {
		float v = p.y - abs(p.x) * 0.62 + 0.3; // points to -z
		k = smoothstep(0.34, 0.26, abs(v)) * smoothstep(0.92, 0.84, abs(p.x));
		float run = fract(mark.x * 0.055 - g_time * 0.75);
		k *= 0.6 + 0.4 * smoothstep(0.7, 1.0, run);
	} else if (kind == 1) {
		float r = length(p);
		float wide = fract(g_time * 0.5);
		k = smoothstep(0.07, 0.03, abs(r - 0.82)) * 0.9 + smoothstep(0.1, 0.0, abs(r - wide * 0.82)) * (1.0 - wide) * 0.6 + smoothstep(0.85, 0.0, r) * 0.1;
	} else k = pow(UV.y, 2.2) * 0.34 * (0.85 + 0.15 * sin(g_time * 2.0));
	ALBEDO = shown(ink(tint) * 1.15);
	ALPHA = clamp(k * mark.y, 0.0, 1.0);
}
