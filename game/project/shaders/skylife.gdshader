shader_type spatial;
render_mode cull_back, fog_disabled;
// Sky whales and cloud rays (client/sky_life.gd), built of the same small cubes as the land.
// COLOR: the cube's colour, alpha is how much it glows. UV: how far back (0 nose, 1 tail) and how far out on a wing, in blocks.
// INSTANCE_CUSTOM: x where the beat is, y how far wings go, z how far the tail swings.
#include "light.gdshaderinc"
#include "air.gdshaderinc"
uniform float size = 1.0; // of a cube
varying vec3 at;
varying vec3 facing;
varying vec4 hz;
void vertex() {
	at = VERTEX;
	facing = NORMAL;
	float beat = INSTANCE_CUSTOM.x * TAU, back = max(UV.x - 0.38, 0.0);
	VERTEX.y += sin(beat - UV.x * 3.2) * back * back * INSTANCE_CUSTOM.z + sin(beat * 1.0 - 0.8 - UV.y * 0.16) * UV.y * INSTANCE_CUSTOM.y;
	vec3 to = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
	hz = air_between(to, CAMERA_POSITION_WORLD.y);
}
void fragment() {
	vec3 q = floor(at / size - facing * 0.5 + 0.001), h = fract(q * vec3(0.1031, 0.1130, 0.0973));
	h += dot(h, h.yzx + 33.33);
	vec3 c = COLOR.rgb * (0.95 + 0.1 * fract((h.x + h.y) * h.z)); // no two cubes are quite alike
	c *= mix(1.0, face_step((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), 0.8);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	ALBEDO = c * (1.0 - hz.a);
	EMISSION = c * COLOR.a * 1.2 * (1.0 - hz.a) + shown(hz.rgb) * hz.a;
}
void light() { DIFFUSE_LIGHT += (LIGHT_IS_DIRECTIONAL ? sun_share() : 1.0) * sun_step(dot(NORMAL, LIGHT)) * ATTENUATION * LIGHT_COLOR / PI; }
