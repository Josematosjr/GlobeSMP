shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_back, skip_vertex_transform;
// Asteroids and wreckage drifting around the station, see rocks.gd. Turned and lit here, so they cost the processor nothing.
// INSTANCE_CUSTOM: luck, how fast it turns, which ore glows in it (below 0 none), size
#include "air.gdshaderinc"
global uniform float g_time;
uniform float loose = 0.0; // 1: rocks a ship can shoot (drifters_view.gd). They stay where they are, and INSTANCE_CUSTOM.z is the colour of the ore, packed
varying vec3 col;
void vertex() {
	float luck = INSTANCE_CUSTOM.x, size = INSTANCE_CUSTOM.w, spin = (INSTANCE_CUSTOM.y - 0.5) * 2.4 / (size + 8.0) * g_time + luck * 6.0;
	vec3 ax = normalize(vec3(sin(luck * 50.0), cos(luck * 31.0), sin(luck * 17.0 + 1.0)));
	float s = sin(spin), c = cos(spin);
	mat3 turn = mat3(1.0) * c + (1.0 - c) * mat3(ax * ax.x, ax * ax.y, ax * ax.z) + s * mat3(vec3(0.0, ax.z, -ax.y), vec3(-ax.z, 0.0, ax.x), vec3(ax.y, -ax.x, 0.0));
	mat3 frame = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	at += frame * vec3(sin(g_time * 0.05 + luck * 40.0), cos(g_time * 0.04 + luck * 70.0), sin(g_time * 0.03 + luck * 90.0)) * 6.0 * (1.0 - loose);
	vec3 stretch = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	float far = distance(at, CAMERA_POSITION_WORLD);
	vec3 p = frame * (turn * (VERTEX * stretch)) * max(loose, smoothstep(size * 1.5 + 25.0, size * 3.0 + 90.0, far)); // gone before anybody could touch one
	vec3 n = normalize(frame * (turn * NORMAL));
	VERTEX = (VIEW_MATRIX * vec4(at + p, 1.0)).xyz;
	// warm sun, violet shade, and a cold thin light along the side that looks away from it
	float d = max(dot(n, g_sun), 0.0), edge = pow(1.0 - abs(dot(n, normalize(at + p - CAMERA_POSITION_WORLD))), 3.0);
	col = COLOR.rgb * (vec3(2.1, 1.8, 1.45) * d * (1.4 - 0.4 * d) + vec3(0.17, 0.16, 0.3) + vec3(0.1, 0.18, 0.34) * max(-n.y, 0.0)) + vec3(0.03, 0.045, 0.1) * edge * UV.y;
	float k = INSTANCE_CUSTOM.z;
	if (UV.x > 0.5 && loose > 0.5) { // three times 6 bits
		vec3 ore = vec3(floor(k / 4096.0), mod(floor(k / 64.0), 64.0), mod(k, 64.0)) / 63.0;
		col = ore * ore * (1.5 + 0.35 * sin(g_time * 0.8 + luck * 50.0));
	} else if (UV.x > 0.5 && k >= 0.0) col = (k < 0.2 ? vec3(1.0, 0.5, 0.12) : (k < 0.5 ? vec3(0.16, 0.8, 1.0) : (k < 0.8 ? vec3(0.62, 0.3, 1.0) : vec3(1.0, 0.75, 0.25)))) * (1.1 + 0.4 * sin(g_time * 0.8 + luck * 50.0));
}
void fragment() { ALBEDO = shown(col); }
