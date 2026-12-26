// Light in a few clear steps, the same for land, people, animals, furniture and tools. See STYLE.md.
// A colour as it is painted is the colour on the screen in full sun at noon: soft_light(up) + sunlight = 1.
#include "screen.gdshaderinc"
global uniform vec3 g_ambient; // the shade of this hour, soft blue violet by day
global uniform vec3 g_deep; // light that never leaves, not even in a cave
// Tops are brightest, one pair of sides is a little darker than the other, undersides are darkest: shapes read without outlines.
float face_step(vec3 n) {
	vec3 q = n * n;
	return q.x * 0.8 + q.z * 0.62 + q.y * (n.y > 0.0 ? 1.0 : 0.48);
}
vec3 soft_light(vec3 n) { return g_ambient * face_step(n); }
// How much sun a face gets, by how squarely it looks at the sun. d: dot of its normal and the way to the sun
float sun_step(float d) { d = max(d, 0.0); return d * (1.4 - 0.4 * d); }
float sun_face(vec3 n, float d) { return sun_step(d); }

// The sun for animals, tools and people, who leave the shade to the engine. In OpenGL it comes in a second pass that adds screen
// colours instead of light and would bleach them, so it brings a little less.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
float sun_share() { return g_screen.a > 0.5 ? 0.6 : 1.0; }
#else
float sun_share() { return 1.0; }
#endif
