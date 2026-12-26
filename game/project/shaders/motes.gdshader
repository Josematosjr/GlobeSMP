shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
// Everything small in the air: rain, snow, ash, dust, pollen, leaves, fireflies, spores, bubbles. One draw call, moved only here.
// Each one is a flat picture of 5 x 5 pixels. They grow and shrink at the edges of their box and never fade.
// Each quad lives in a box around the eye and comes back on the other side, so there are never more than its number.
#include "air.gdshaderinc"
global uniform float g_time;
uniform vec3 box = vec3(28.0, 18.0, 28.0);
uniform vec3 drift = vec3(0.0, -1.0, 0.0); // blocks per second
uniform vec3 home; // the eye in a frame that never jumps
uniform vec2 size = vec2(0.05);
uniform float stretch = 0.0; // 1: turned along the way it falls, like rain
uniform float sway = 0.3;
uniform float spin = 1.0;
uniform float glow = 0.0; // 0 lit by the day, 1 own light that blinks
uniform float splash = 0.0; // this share jumps up where rain meets the ground
uniform ivec4 shapes = ivec4(33554431); // pictures, one bit per pixel
uniform vec4 colour : source_color = vec4(1.0);
uniform vec4 colour2 : source_color = vec4(1.0);
uniform vec3 light = vec3(1.0);
uniform sampler2D roof : filter_nearest, repeat_disable, hint_default_black; // height of the highest block, 64 x 64 around the eye
uniform vec4 roof_at; // corner of that picture in the view, 1 / size, on or off
uniform float sea = -999.0; // stay below this height
varying vec4 tint;
varying vec2 uv;
varying flat int shape;
void vertex() {
	vec3 seed = INSTANCE_CUSTOM.xyz;
	float w = INSTANCE_CUSTOM.w, speed = 0.8 + 0.4 * w;
	bool drop = fract(w * 31.7) < splash && roof_at.w > 0.0;
	vec3 p = seed * box;
	float turn = g_time * 2.2 + w * 50.0;
	if (drop) p.xz += floor(turn) * vec2(7.31, 3.77); // a new place each time
	else {
		p += drift * speed * g_time;
		float slow = g_time * (0.6 + 0.5 * w);
		// falling things swing from side to side and dip in between, like paper
		p.xz += vec2(sin(slow + w * 40.0), cos(slow * 0.8 + w * 23.0)) * sway;
		p.y += abs(sin(slow + w * 40.0)) * sway * 0.5;
	}
	p = mod(p - home, box) - box * 0.5;
	vec3 at = CAMERA_POSITION_WORLD + p;
	float on = 1.0;
	shape = shapes[int(fract(w * 5.3) * 4.0)];
	if (roof_at.w > 0.0) {
		float top = textureLod(roof, (at.xz - roof_at.xy) * roof_at.z, 0.0).r * 255.0;
		if (drop) {
			float t = fract(turn);
			at.y = top + 1.0 + 0.32 * t * (1.0 - t) * 4.0 * (0.5 + seed.x);
			at.xz += (seed.xz - 0.5) * t;
			on = sin(PI * min(t * 1.25, 1.0)) * step(top, CAMERA_POSITION_WORLD.y + 6.0);
			shape = 33554431;
		} else on = step(top, at.y + 0.2);
	}
	if (sea > -900.0) on *= step(at.y, sea);
	p = at - CAMERA_POSITION_WORLD;
	float far = length(p) / (box.x * 0.5);
	on *= (1.0 - smoothstep(0.8, 1.0, far)) * smoothstep(0.05, 0.3, far);
	float blink = mix(1.0, smoothstep(-0.3, 0.5, sin(g_time * (0.8 + w * 1.4) + seed.y * 60.0)), glow);
	vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	vec2 q = VERTEX.xy * (drop ? vec2(0.05) : size) * (0.7 + 0.6 * fract(w * 7.3)) * on * blink;
	if (stretch > 0.0 && !drop) {
		vec3 along = normalize(mat3(VIEW_MATRIX) * drift);
		vec3 across = normalize(cross(along, normalize(v)));
		v += along * q.y + across * q.x;
	} else {
		float a = drop ? 0.0 : (sin(g_time * (0.9 + w) + w * 30.0) * 1.1 + g_time * (w - 0.5)) * spin;
		v.xy += mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q;
	}
	VERTEX = v;
	uv = UV;
	vec4 c = mix(colour, colour2, step(0.5, fract(w * 13.7)));
	tint = vec4(ink(c.rgb) * mix(light, vec3(1.25), glow), c.a);
}
void fragment() {
	ivec2 q = ivec2(clamp(floor(uv * 5.0), 0.0, 4.0));
	if (((shape >> (q.y * 5 + q.x)) & 1) == 0) discard;
	ALBEDO = shown(tint.rgb);
	ALPHA = tint.a;
}
