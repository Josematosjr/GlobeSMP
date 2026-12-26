shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Small pictures of light over the shops and on the stage: 8 x 8 pixels, turning slowly and bobbing.
// Per copy: which picture, luck, and 1 for the stage.
#include "screen.gdshaderinc"
global uniform float g_time;
uniform sampler2D book : filter_nearest, repeat_disable; // one picture beside the other
uniform float pages = 1.0;
varying flat float page;
varying vec3 col;
void vertex() {
	page = INSTANCE_CUSTOM.x;
	float t = g_time + INSTANCE_CUSTOM.y * 40.0, a = t * 0.8;
	VERTEX.y += sin(t * 1.3) * 0.08;
	VERTEX.xz = vec2(VERTEX.x * cos(a), VERTEX.x * sin(a));
	if (INSTANCE_CUSTOM.z > 0.5) { // the stage shows another one every few seconds, with a little jump
		float k = fract(g_time / 7.0);
		page = mod(page + floor(g_time / 7.0), pages);
		VERTEX *= min(k * 14.0, 1.0) * (1.0 + 0.3 * sin(min(k * 14.0, 1.0) * PI)) * (1.0 - smoothstep(0.965, 1.0, k));
	}
	col = COLOR.rgb;
}
void fragment() {
	vec4 t = texture(book, vec2((page + clamp(UV.x, 0.001, 0.999)) / pages, UV.y));
	if (t.a < 0.5 || fract(UV.y * 32.0 - g_time * 0.8) < 0.22) discard; // drawn in lines, like a projection
	ALBEDO = shown(pow(t.rgb, vec3(2.2)) * col * 1.2);
}
