// Slow changes of colour over the land, up close and far away alike, so that a plain is never one flat green.
global uniform vec4 g_ground_at; // where the view's origin lies, modulo 1024 blocks, and how far blocks reach into each other
float wide_patch(vec2 p) { return clamp((textureLod(g_puffs, p / 512.0, 0.0).r - 0.42) * 2.4, -1.0, 1.0); }
vec3 wide_tint(float k) { return 1.0 + k * vec3(0.07, 0.025, -0.06); }
