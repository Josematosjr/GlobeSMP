shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// Warm air that rises over open land: bright threads that wind upwards. One small mesh for each column, see client/air_fx.gd.
// VERTEX is not a place: x where a thread begins around the middle, y when it sets off, z how far out it goes, each 0 to 1.
uniform vec2 size = vec2(17.0, 62.0);
uniform float strength = 1.0;
varying float a;
void vertex() {
	float up = fract(VERTEX.y + TIME * 0.055) + UV.y * 0.14;
	float turn = VERTEX.x * 6.283 + up * 5.0;
	float r = size.x * (0.2 + 0.75 * VERTEX.z) * (0.75 + 0.35 * up);
	vec3 at = vec3(cos(turn) * r, up * size.y, sin(turn) * r);
	vec3 along = normalize(vec3(-sin(turn) * r * 5.0, size.y, cos(turn) * r * 5.0));
	vec3 eye = (MODEL_MATRIX * vec4(at, 1.0)).xyz - CAMERA_POSITION_WORLD;
	float far = length(eye);
	at += normalize(cross(along, eye)) * UV.x * (0.05 + far * 0.0016);
	a = strength * sin(UV.y * 3.1416) * smoothstep(0.0, 0.12, up) * (1.0 - smoothstep(0.72, 1.0, up)) * smoothstep(5.0, 18.0, far);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(at, 1.0);
}
void fragment() {
	ALBEDO = vec3(1.0, 0.95, 0.82);
	ALPHA = a * (1.0 - UV.x * UV.x) * 0.6;
}
