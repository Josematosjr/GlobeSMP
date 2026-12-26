// The air of a world, shared by the sky, the land, the water and the clouds, so distance melts into the very sky behind it.
// Colours and densities come from scripts/client/air.gd. Everything is in the frame of the view, y up.
#include "screen.gdshaderinc"
global uniform vec3 g_zen;  // sky overhead
global uniform vec3 g_hor;  // sky at the horizon
global uniform vec3 g_side; // horizon on the sun's side
global uniform vec3 g_anti; // horizon opposite the sun
global uniform vec4 g_glow; // light scattered around the sun, and how strong
global uniform vec3 g_sun;  // where the sun is
global uniform vec4 g_haze; // thickness, 1 / height it thins out over, height it starts at, most it can hide
global uniform vec4 g_mist; // the same for low mist, height of the sea of mist, blocks of clean air around somebody indoors
global uniform sampler2D g_puffs : filter_linear_mipmap, repeat_enable;
global uniform vec4 g_cloud;  // offset in blocks, height of the underside, how tall the tallest are
global uniform vec4 g_cloud2; // how much of the sky they cover, how dark their shadows are, how wet the ground is, wind
global uniform vec3 g_white; // the sunny side of a cloud
global uniform vec4 g_cave; // colour of the air underground, and how much of it there is
const float PUFF = 14.0; // blocks per cloud cell
const float PUFFS = 128.0; // cells until the pattern repeats

vec3 air_color(vec3 d) {
	float h = max(d.y, 0.0);
	vec2 fl = d.xz / max(length(d.xz), 1e-4), fs = g_sun.xz / max(length(g_sun.xz), 1e-4);
	float to = dot(fl, fs) * 0.5 + 0.5;
	vec3 low = mix(mix(g_anti, g_hor, smoothstep(0.0, 0.55, to)), g_side, to * to * to);
	vec3 c = mix(low, g_hor * 0.55 + g_zen * 0.45, smoothstep(0.02, 0.3, h));
	c = mix(c, g_zen, smoothstep(0.12, 0.75, h));
	float s = max(dot(d, g_sun), 0.0);
	float s2 = s * s, s8 = s2 * s2 * s2 * s2;
	return c + g_glow.rgb * g_glow.a * (s8 * 0.22 + pow(s8, 8.0) * 0.55);
}
// Colour and amount of air between the eye and a point. to: from the eye to it, eye: height of the eye
vec4 air_between(vec3 to, float eye) {
	float len = max(length(to), 0.01);
	vec3 d = to / len;
	len = max(len - g_mist.w, 0.01);
	float a = 0.0;
	float dy = to.y;
	if (g_haze.x + g_mist.x <= 0.0) return vec4(0.0);
	float x = clamp(dy * g_haze.y, -30.0, 30.0);
	a += g_haze.x * len * exp(-max(eye - g_haze.z, -40.0) * g_haze.y) * (abs(x) > 0.001 ? (1.0 - exp(-x)) / x : 1.0);
	x = dy * g_mist.y;
	float m = g_mist.x * len * exp(-clamp((eye - g_mist.z) * g_mist.y, -3.0, 30.0)) * (abs(x) > 0.001 ? (1.0 - exp(-clamp(x, -30.0, 30.0))) / x : 1.0);
	a = 1.0 - exp(-a - min(m, 2.5));
	return vec4(air_color(normalize(vec3(d.x, max(d.y, 0.0) * 0.5 + 0.015, d.z))), a * g_haze.w);
}
// The same in a cave: its own coloured air, lighter with distance, so walls stand one behind the other like layers.
// sky: how much daylight a place gets, the cave's air is only where there is none
vec4 cave_between(vec4 air, vec3 to, float sky) {
	if (g_cave.a <= 0.0) return air;
	float len = length(to);
	float k = (1.0 - exp(-len * 0.012)) * 0.52 * g_cave.a * (1.0 - smoothstep(0.35, 0.95, sky));
	vec3 c = g_cave.rgb * (0.8 + 0.55 * to.y / max(len, 0.01));
	float a = k + air.a * (1.0 - k);
	return vec4(mix(air.rgb, c, k / max(a, 1e-4)), a);
}
// Clouds are whole cells, there or not there, in three heights
float cloud_cell(vec2 id, float cover, float mip) {
	float h = textureLod(g_puffs, (id + 0.5) / PUFFS, 1.0 + mip).r - 1.0 + cover;
	return h < 0.0 ? 0.0 : (h < 0.085 ? 0.34 : (h < 0.2 ? 0.67 : 1.0));
}
// How much still water mirrors: a little, and more towards the horizon. c: 1 looking straight down
float water_mirror(float c) { float k = 1.0 - clamp(c, 0.0, 1.0); return 0.03 + 0.62 * k * k * k; }
// What still water shows of the sky. r: way of the mirrored look, p: the place on the water, cloud: colour of clouds
vec3 sky_mirror(vec3 p, vec3 r, vec3 cloud) {
	vec3 sky = air_color(r);
	if (g_cloud2.y <= 0.0) return sky;
	vec2 q = p.xz + r.xz / max(r.y, 0.05) * (g_cloud.z - p.y) + g_cloud.xy;
	return mix(sky, cloud, step(0.1, cloud_cell(floor(q / PUFF), g_cloud2.x, 0.0)) * smoothstep(0.08, 0.3, r.y) * 0.5);
}
// 1 in the sun, less under a cloud. p: position in the view's frame
float cloud_shade(vec3 p) {
	if (g_cloud2.y <= 0.0) return 1.0;
	vec2 q = p.xz + g_sun.xz / max(g_sun.y, 0.12) * (g_cloud.z - p.y) + g_cloud.xy;
	float h = textureLod(g_puffs, q / (PUFF * PUFFS), 2.0).r - 1.0 + g_cloud2.x;
	return 1.0 - g_cloud2.y * smoothstep(-0.02, 0.05, h);
}
