shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// The thin line of light on the ground where somebody's land ends, only close to the player (client/part_land.gd).
// COLOR: of the holder. Gone at `far` blocks. UV.y: 0 on the ground, 1 at the top of the glow.
#include "light.gdshaderinc"
global uniform float g_time;
uniform float far = 20.0;
varying float near;
varying vec3 col;
void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	near = 1.0 - smoothstep(far * 0.45, far, distance(at.xz, CAMERA_POSITION_WORLD.xz));
	near *= 0.85 + 0.15 * sin(g_time * 1.6 + (at.x + at.z) * 0.35);
	col = COLOR.rgb;
}
void fragment() {
	ALBEDO = shown(mix(col, vec3(1.0), UV.y < 0.02 ? 0.3 : 0.0));
	float up = 1.0 - UV.y;
	ALPHA = near * (UV.y < 0.02 ? 0.85 : up * up * 0.75);
}
