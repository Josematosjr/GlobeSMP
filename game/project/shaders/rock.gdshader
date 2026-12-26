shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_back;
// Rocks and wreckage drifting around the station. Turned and lit here, so they cost the processor nothing.
#include "air.gdshaderinc"
global uniform float g_time;
varying vec3 col;
void vertex() {
	float luck = INSTANCE_CUSTOM.x, spin = (INSTANCE_CUSTOM.y - 0.5) * 0.12 * g_time + luck * 6.0;
	vec3 ax = normalize(vec3(sin(luck * 50.0), cos(luck * 31.0), sin(luck * 17.0 + 1.0)));
	float s = sin(spin), c = cos(spin);
	mat3 turn = mat3(1.0) * c + (1.0 - c) * mat3(ax * ax.x, ax * ax.y, ax * ax.z) + s * mat3(vec3(0.0, ax.z, -ax.y), vec3(-ax.z, 0.0, ax.x), vec3(ax.y, -ax.x, 0.0));
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	VERTEX = turn * VERTEX * smoothstep(size * 1.5 + 25.0, size * 3.0 + 90.0, distance(at, CAMERA_POSITION_WORLD)); // gone before anybody could touch one
	vec3 n = normalize(mat3(MODEL_MATRIX) * (turn * NORMAL));
	col = COLOR.rgb * (vec3(1.25, 1.2, 1.1) * max(dot(n, g_sun), 0.0) + vec3(0.035, 0.045, 0.075) + vec3(0.05, 0.08, 0.13) * max(-n.y, 0.0));
}
void fragment() { ALBEDO = shown(col); }
