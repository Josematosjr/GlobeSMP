#ifndef SCREEN_INC
#define SCREEN_INC
// The older driver (OpenGL) wants colours as the screen shows them, Vulkan wants them as amounts of light. Our own shaders always
// count in light: ink() turns a painted colour (anything with source_color) into light, shown() turns the result into what the
// driver wants. FOG is light on both. On Vulkan none of this does anything.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
global uniform vec4 g_screen; // light of the full sun, and 1 while the sun is drawn in a second pass on top of the first
vec3 ink(vec3 c) { return mix(c / 12.92, pow((max(c, vec3(0.0)) + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 shown(vec3 c) { c = max(c, vec3(0.0)); return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)); }
// a: colour in the sun, e: everything else. The second pass adds screen colours instead of light, so it gets just the difference.
void to_screen(inout vec3 a, inout vec3 e) {
	vec3 first = shown(e);
	if (g_screen.a > 0.5) a = ink(shown(e + a * g_screen.rgb) - first) / max(g_screen.rgb * 0.62, vec3(0.05));
	a = shown(a);
	e = first;
}
#else
vec3 ink(vec3 c) { return c; }
vec3 shown(vec3 c) { return c; }
void to_screen(inout vec3 a, inout vec3 e) {}
#endif
#endif
