shader_type spatial;
render_mode cull_back, unshaded, shadows_disabled, fog_disabled;
// The sun is worked out here and not by the engine: at night the engine's light is the moon's, but the worlds in the sky still stand in the sun.
#include "air.gdshaderinc"
uniform sampler2D map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 glow : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform sampler2D lights : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black; // red: lamps, green: what shines in nature
uniform vec3 sun = vec3(1.0, 0.0, 0.0);
uniform vec3 sunlight = vec3(1.3, 1.25, 1.17);
varying float night;
varying float lit;
uniform float haze = 1.0;
uniform vec3 veil = vec3(0.0); // daylight sky in front of the planet
uniform float veil_k = 0.0;
uniform float cloudy = 0.0; // 1: a sea of clouds instead of water, which glows a little at night
uniform float hidden = 0.0; // behind rain clouds or sand
void vertex() {
	float s = dot(normalize(mat3(MODEL_MATRIX) * NORMAL), sun);
	night = 1.0 - smoothstep(-0.16, 0.1, s);
	lit = smoothstep(-0.08, 0.5, s);
}
void fragment() {
	// the detailed land drawn over the planet always wins: far away the depth picture can't tell them apart
	DEPTH = FRAGCOORD.z * 0.955;
	vec3 c = ink(texture(map, UV, 0.6).rgb);
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.06) * 0.95;
	float sea = cloudy * smoothstep(0.1, 0.03, c.g - c.b); // everything that is not an island
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 own_sun = mix(c, ink(glow.rgb), rim * 0.7 * haze) * sunlight * lit;
	// towns glow warm and spread a little light around them, wild places shine in their own colour
	vec2 l = texture(lights, UV).rg;
	float around = textureLod(lights, UV, 2.4).r;
	vec3 lamps = vec3(1.0, 0.6, 0.24) * (l.r * 1.7 + around * 0.7) + vec3(1.0, 0.85, 0.6) * l.r * l.r;
	vec3 own_light = c * 0.012 * (1.0 - veil_k) + (lamps + c * l.g * 1.8 + c * vec3(0.05, 0.05, 0.09) * sea) * night * (1.0 - rim) * (1.0 - veil_k);
	// by day the sky stands in front of it: the dark side is gone in the blue, the bright side keeps its colours
	vec3 seen = mix(own_sun + own_light, own_sun * 0.62 + veil * mix(1.0, 0.62, lit), veil_k);
	if (hidden > 0.0) seen = mix(seen, air_color(normalize(mat3(INV_VIEW_MATRIX) * -VIEW)), hidden);
	ALBEDO = shown(seen);
}
