// Lit windows of a town at night, the same ones near (solid.gdshader) and far (lod.gdshader).
// at: place on the planet along the wall and height; side: 1 east or west, 2 north or south. Nothing where nobody is awake.
vec4 lit_window(vec2 at, float side) {
	vec2 id = mod(floor(at / vec2(3.0, 4.0)), 997.0);
	float luck = fract(sin(dot(id, vec2(12.9898, 78.233)) + side) * 43758.5453), floor_ = fract(sin(id.y * 37.7 + floor(id.x / 9.0) * 11.3) * 9157.3);
	return vec4(mix(vec3(1.0, 0.62, 0.28), vec3(0.75, 0.88, 1.0), step(0.8, fract(luck * 57.0))) * (0.5 + 0.9 * fract(luck * 91.0)), step(0.62 - 0.4 * step(0.75, floor_), luck));
}
#ifdef NEAR_WINDOWS
uniform vec4 here = vec4(0.0); // the view on the planet's picture, and how much of it one block is
uniform ivec4 glass[8]; // one bit per layer: is it a painted window?
global uniform vec3 g_anchor;
varying flat float pane; // a window at night: 1 looks east or west, 2 north or south
varying vec2 pane_at;
vec3 find_window(float la, int f, vec3 w) {
	int i = int(la);
	if (g_sun.y > 0.04 || f > 5 || f == 2 || f == 3 || here.z == 0.0 || ((glass[i >> 7][(i >> 5) & 3] >> (i & 31)) & 1) == 0) return vec3(0.0);
	vec2 at = w.xz - g_anchor.xz;
	return vec3(f < 2 ? here.y / here.w + at.y : here.x / here.z + at.x, w.y, f < 2 ? 1.0 : 2.0);
}
vec4 window_here(vec2 u) {
	vec4 home = lit_window(pane_at, pane);
	home.a *= smoothstep(0.04, -0.1, g_sun.y);
	vec2 mid = abs(fract(u) - 0.5);
	if (max(mid.x, mid.y) > 0.43) home.a *= 0.3; // the frame
	return home;
}
#endif
