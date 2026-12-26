shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Rain, snow and dust seen from far away: a ring of falling streaks around the player, only where it falls.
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
	// a calm veil in the colour of the air with thin streaks running down, soft at the top and at its ends
	float lane = floor(at.x * 1300.0), luck = fract(sin(lane * 12.9898) * 43758.5453);
	float drop = step(0.7, fract(at.y * (2.0 + luck) + g_time * speed * (1.6 + luck) + luck * 7.0)) * step(0.5, luck);
	ALBEDO = shown(mix(g_hor, colour, 0.45));
	ALPHA = smoothstep(0.1, 0.8, k) * (0.3 + 0.12 * drop) * smoothstep(0.98, 0.45, at.y);
}
