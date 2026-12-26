shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
// Everything small in the air: rain, snow, ash, dust, pollen, leaves, fireflies, spores, bubbles. One draw call, moved only here.
// Each quad lives in a box around the eye and comes back on the other side, so there are never more than its number.
#include "air.gdshaderinc"
global uniform float g_time;
uniform vec3 box = vec3(28.0, 18.0, 28.0);
uniform vec3 drift = vec3(0.0, -1.0, 0.0); // blocks per second
uniform vec3 home; // the eye in a frame that never jumps
uniform vec2 size = vec2(0.05);
uniform float stretch = 0.0; // 1: turned along the way it falls, like rain
uniform float sway = 0.3;
uniform float glow = 0.0; // 0 lit by the day, 1 own light that blinks
uniform float soft = 0.0; // 0 square, 1 round and soft
uniform float amount = 1.0;
uniform vec4 colour : source_color = vec4(1.0);
uniform vec4 colour2 : source_color = vec4(1.0);
uniform vec3 light = vec3(1.0);
uniform sampler2D roof : filter_nearest, repeat_disable, hint_default_black; // height of the highest block, 64 x 64 around the eye
uniform vec4 roof_at; // corner of that picture in the view, 1 / size, on or off
uniform float sea = -999.0; // stay below this height
varying vec4 tint;
varying vec2 uv;
void vertex() {
	vec3 seed = INSTANCE_CUSTOM.xyz;
	float w = INSTANCE_CUSTOM.w, speed = 0.75 + 0.5 * w;
	vec3 p = seed * box + drift * speed * g_time;
	p.xz += vec2(sin(g_time * (0.6 + w) + w * 40.0), cos(g_time * (0.5 + seed.x) + w * 23.0)) * sway;
	p.y += sin(g_time * (0.4 + seed.z) + w * 12.0) * sway * 0.6;
	p = mod(p - home, box) - box * 0.5;
	vec3 at = CAMERA_POSITION_WORLD + p;
	float on = step(w, amount);
	if (roof_at.w > 0.0) on *= step(textureLod(roof, (at.xz - roof_at.xy) * roof_at.z, 0.0).r * 256.0, at.y + 0.2);
	if (sea > -900.0) on *= step(at.y, sea);
	float far = length(p) / (box.x * 0.5);
	vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	vec2 q = VERTEX.xy * size * (0.6 + 0.8 * fract(w * 7.3)) * on;
	if (stretch > 0.0) {
		vec3 along = normalize(mat3(VIEW_MATRIX) * drift);
		vec3 across = normalize(cross(along, normalize(v)));
		v += along * q.y + across * q.x;
	} else {
		float a = g_time * (w - 0.5) * 2.0 * (1.0 - soft);
		v.xy += mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q;
	}
	VERTEX = v;
	uv = VERTEX.xy * 0.0 + UV;
	float blink = mix(1.0, pow(0.5 + 0.5 * sin(g_time * (1.0 + w * 2.0) + seed.y * 60.0), 3.0), glow);
	vec4 c = mix(colour, colour2, fract(w * 13.7));
	tint = vec4(c.rgb * mix(light, vec3(3.0), glow), c.a * blink * (1.0 - smoothstep(0.7, 1.0, far)) * smoothstep(0.02, 0.08, far));
}
void fragment() {
	vec2 d = abs(uv - 0.5) * 2.0;
	float a = mix(1.0, smoothstep(1.0, 0.1, length(d)), soft);
	if (stretch > 0.0) a *= (1.0 - d.x * 0.6) * (1.0 - d.y);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * a;
}
