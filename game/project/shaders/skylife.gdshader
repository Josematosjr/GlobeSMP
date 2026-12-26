shader_type spatial;
render_mode cull_back, fog_disabled;
// The gardens on sky whales (client/sky_life.gd), built of the same cubes as the land.
// COLOR: the cube's colour, alpha is how much it glows.
#include "light.gdshaderinc"
#include "air.gdshaderinc"
varying vec3 at;
varying vec3 facing;
varying vec4 hz;
void vertex() {
	at = VERTEX;
	facing = NORMAL;
	vec3 to = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
	hz = air_between(to, CAMERA_POSITION_WORLD.y);
}
void fragment() {
	vec3 q = floor(at - facing * 0.5 + 0.001), h = fract(q * vec3(0.1031, 0.1130, 0.0973));
	h += dot(h, h.yzx + 33.33);
	vec3 c = COLOR.rgb * (0.95 + 0.1 * fract((h.x + h.y) * h.z)); // no two cubes are quite alike
	c *= mix(1.0, face_step((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), 0.8);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	ALBEDO = c * (1.0 - hz.a);
	EMISSION = c * COLOR.a * 1.2 * (1.0 - hz.a) + shown(hz.rgb) * hz.a;
}
void light() { DIFFUSE_LIGHT += (LIGHT_IS_DIRECTIONAL ? sun_share() : 1.0) * sun_step(dot(NORMAL, LIGHT)) * ATTENUATION * LIGHT_COLOR / PI; }
