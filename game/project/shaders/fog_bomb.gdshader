shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "light.gdshaderinc"
// Solid cartoon puffs: three flat tones, white on top, lavender below. Seen from inside they are a grey wall.
varying vec3 up;
void vertex() { up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	float h = FRONT_FACING ? up.y + up.x * 0.25 : -0.2;
	vec3 tone = h > 0.3 ? vec3(1.0) : (h > -0.2 ? vec3(0.83, 0.86, 0.95) : vec3(0.64, 0.67, 0.82));
	vec3 day = g_ambient * 2.6 + g_deep;
	day /= max(1.0, max(day.r, max(day.g, day.b)));
	ALBEDO = COLOR.rgb * tone * mix(day, vec3(max(day.r, day.b)), 0.85);
}
