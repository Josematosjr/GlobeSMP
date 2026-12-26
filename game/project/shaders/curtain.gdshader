shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Rain, snow and dust seen from far away: a ring of grey streaks around the player, only where it falls.
#include "air.gdshaderinc"
global uniform float g_time;
uniform float falls[24]; // how much, for each direction
uniform vec3 colour = vec3(0.5);
uniform float speed = 0.35;
varying float k;
varying vec2 at;
void vertex() {
	int i = int(UV.x * 24.0 + 0.5) % 24;
	k = falls[i];
	at = UV;
	if (falls[i] + falls[(i + 1) % 24] + falls[(i + 23) % 24] < 0.01) VERTEX = vec3(0.0); // nothing here
}
void fragment() {
	float s = textureLod(g_puffs, vec2(at.x * 9.0 + at.y * 0.06, at.y * 0.12 + g_time * speed * 0.1), 0.0).r;
	ALBEDO = colour;
	ALPHA = k * (0.35 + 0.65 * smoothstep(0.35, 0.75, s)) * smoothstep(1.0, 0.8, at.y) * 0.62;
}
