shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, skip_vertex_transform;
// Small flat coloured cubes that pop out, fly, bounce once and shrink away. The processor only says where and when they start.
// The transform carries: first column speed, second (height of the floor, size, life), third (moment of birth, fall, turn).
#include "air.gdshaderinc"
#include "light.gdshaderinc"
global uniform float g_time;
varying vec3 col;
varying vec4 hz;
void vertex() {
	vec3 speed = MODEL_MATRIX[0].xyz, b = MODEL_MATRIX[1].xyz, c = MODEL_MATRIX[2].xyz, at = MODEL_MATRIX[3].xyz;
	float t = mod(g_time - c.x + 1800.0, 3600.0) - 1800.0, k = t / max(b.z, 0.01), g = c.y;
	float size = 0.0, drag = 0.0;
	vec3 n = NORMAL;
	if (k >= 0.0 && k < 1.0) {
		float high = max(at.y - b.x, 0.0);
		float hit = g > 0.1 ? (speed.y + sqrt(speed.y * speed.y + 2.0 * g * high)) / g : 1e6;
		at.xz += speed.xz * (1.0 - exp(-t * 2.2)) / 2.2;
		float squash = 0.0;
		if (t < hit) at.y += g > 0.1 ? speed.y * t - 0.5 * g * t * t : speed.y * (1.0 - exp(-t * 3.0)) / 3.0;
		else {
			float up = (g * hit - speed.y) * 0.38, s = t - hit;
			at.y = b.x + max(up * s - 0.5 * g * s * s, 0.0);
			squash = exp(-s * 14.0) * 0.5; // flat for a moment when it lands
		}
		float grow = min(t / 0.12, 1.0);
		size = b.y * grow * (1.0 + 0.7 * sin(grow * PI) * (1.0 - grow * 0.5)) * (1.0 - smoothstep(0.62, 1.0, k));
		size *= smoothstep(0.25, 1.0, distance(at, CAMERA_POSITION_WORLD)); // never a wall of colour in front of the eyes
		float a = c.z * (1.0 - exp(-t * 2.5)) * 5.0;
		mat3 r = mat3(vec3(cos(a), 0.0, -sin(a)), vec3(0.0, 1.0, 0.0), vec3(sin(a), 0.0, cos(a)));
		mat3 q = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(a * 0.7), sin(a * 0.7)), vec3(0.0, -sin(a * 0.7), cos(a * 0.7)));
		n = r * q * n;
		at += r * q * VERTEX * size * vec3(1.0 + squash, 1.0 - squash, 1.0 + squash) + vec3(0.0, size * 0.5, 0.0);
	} else at = vec3(0.0, -9e5, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	col = COLOR.rgb * mix(1.0, face_step(normalize(n)), 0.75);
	hz = air_between(at - CAMERA_POSITION_WORLD, CAMERA_POSITION_WORLD.y);
}
void fragment() { ALBEDO = shown(mix(col, hz.rgb, hz.a)); }
