shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Flat little pictures that do one thing each: a leaf that sails down and comes to rest, a ring that widens on water, a bubble
// that rises and bursts at the surface, a footprint, a spark, a round puff, a drop that lets go of the ceiling, a twinkle. The processor only says where and when they start (client/flecks.gd).
// The transform carries: first column speed, second (height of ground or water, size, life), third (moment of birth, kind, turn).
#include "air.gdshaderinc"
#include "light.gdshaderinc"
global uniform float g_time;
varying vec3 col;
varying vec4 hz;
varying vec2 uv;
varying flat int kind;
varying flat float wide; // how large it is right now, in pixels of 1/16 block
varying flat float left; // 1 new, 0 gone
varying flat int form;
void vertex() {
	vec3 speed = MODEL_MATRIX[0].xyz, b = MODEL_MATRIX[1].xyz, c = MODEL_MATRIX[2].xyz, at = MODEL_MATRIX[3].xyz;
	float t = mod(g_time - c.x + 1800.0, 3600.0) - 1800.0, k = t / max(b.z, 0.01), size = 0.0, shade = 1.0;
	kind = int(c.y + 0.5);
	form = int(speed.x + 0.5);
	vec3 right = vec3(cos(c.z), 0.0, sin(c.z)), up = vec3(-right.z, 0.0, right.x); // lying flat
	if (k >= 0.0 && k < 1.0) {
		float shrink = 1.0 - smoothstep(0.86, 1.0, k);
		if (kind == 0) { // leaf. speed: sideways, up at the start, sideways
			form = int(fract(c.z * 7.0) * 2.99);
			float land = max(at.y + speed.y / 3.0 - b.x, 0.01) / 0.95, s = min(t, land), swing = s * 2.0 + c.z * 9.0;
			float rest = smoothstep(0.0, 0.3, t - land);
			at.xz += speed.xz * (1.0 - exp(-s * 1.5)) / 1.5 + right.xz * (sin(swing) - sin(c.z * 9.0)) * 0.45 + vec2(1.0, 0.35) * g_cloud2.w * 0.5 * s;
			at.y = max(at.y + speed.y * (1.0 - exp(-s * 3.0)) / 3.0 - 0.95 * s + (1.0 - rest) * 0.1 * cos(swing * 2.0), b.x + 0.03);
			float tilt = cos(swing) * 0.85 * (1.0 - rest), turn = c.z + s * 0.9;
			right = vec3(cos(turn), 0.0, sin(turn));
			up = vec3(-right.z, 0.0, right.x);
			right = right * cos(tilt) + vec3(0.0, sin(tilt), 0.0);
			up = normalize(up * (0.5 + 0.5 * rest) + vec3(0.0, 0.85, 0.0) * (1.0 - rest)); // half upright, so it is seen from the side too
			shade = 0.88 + 0.2 * abs(cos(tilt));
			size = b.y * min(t / 0.15, 1.0) * shrink;
		} else if (kind == 1) { // ring on water
			at.y = b.x + 0.03;
			size = b.y * (0.22 + 0.78 * (1.0 - exp(-3.2 * k)));
		} else if (kind == 2) { // bubble
			float rise = 0.9 + 0.8 * fract(c.z * 3.7), hit = max(b.x - at.y, 0.0) / rise;
			at.xz += speed.xz * (1.0 - exp(-t * 2.5)) / 2.5 + vec2(sin(t * 5.0 + c.z), cos(t * 4.1 + c.z * 2.0)) * 0.07;
			at.y = min(at.y + rise * t, b.x);
			size = b.y * min(t / 0.18, 1.0) * (1.0 + 0.12 * sin(t * 9.0 + c.z)) * (1.0 + smoothstep(0.0, 0.12, t - hit) * 0.9) * step(t, hit + 0.12) * shrink;
			form = t > hit ? 1 : 0;
			right = INV_VIEW_MATRIX[0].xyz;
			up = INV_VIEW_MATRIX[1].xyz;
		} else if (kind == 3) { // footprint
			at.y = b.x + 0.012;
			size = b.y * shrink * smoothstep(0.0, 0.08, t);
		} else {
			right = INV_VIEW_MATRIX[0].xyz;
			up = INV_VIEW_MATRIX[1].xyz;
			float grow = min(t / 0.14, 1.0);
			size = b.y * grow * (1.0 + 0.6 * sin(grow * PI));
			if (kind == 4) { // spark. b.x: how hard it is pulled down, below 0 it is carried up
				at += speed * (1.0 - exp(-t * 1.6)) / 1.6 + vec3(sin(t * 6.0 + c.z * 5.0) * 0.06, -0.5 * b.x * t * t, cos(t * 5.0 + c.z * 3.0) * 0.06);
				size *= 1.0 - smoothstep(0.5, 1.0, k);
			} else if (kind == 5) { // puff of smoke, foam or mist
				at += speed * (1.0 - exp(-t * 1.4)) / 1.4 + vec3(1.0, 0.0, 0.35) * g_cloud2.w * b.x * t * t;
				size *= (0.75 + 0.5 * k) * (1.0 - smoothstep(0.5, 1.0, k));
			} else if (kind == 6) { // drop: hangs for a second, then falls
				float s = max(t - 0.9, 0.0);
				at.y = max(at.y - 7.0 * s * s, b.x);
				up = vec3(0.0, s > 0.0 ? 2.2 : 1.3, 0.0);
				size = b.y * min(t / 0.7, 1.0);
			} else { // twinkle
				size = b.y * sin(PI * k) * (1.0 + 0.25 * sin(t * 16.0));
				at.y += speed.y * t;
			}
		}
	} else at = vec3(0.0, -9e5, 0.0);
	if (kind != 3) size *= smoothstep(0.2, 0.8, distance(at, CAMERA_POSITION_WORLD)); // never a wall of colour in front of the eyes
	left = 1.0 - k;
	wide = size * 16.0;
	at += (right * VERTEX.x + up * VERTEX.y) * size;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	uv = UV;
	col = COLOR.rgb * shade;
	hz = air_between(at - CAMERA_POSITION_WORLD, CAMERA_POSITION_WORLD.y);
}
// Leaves in 7 x 7 pixels, one bit each: a maple like one, an oak like one, a long one
const ivec3 LEAF_LOW = ivec3(32478472, 31956504, 30358624), LEAF_HIGH = ivec3(1104103, 291315, 145649);
void fragment() {
	vec3 c = col;
	if (kind == 0) {
		ivec2 q = ivec2(clamp(floor(uv * 7.0), 0.0, 6.0));
		int i = q.y * 7 + q.x;
		if (((i < 25 ? LEAF_LOW[form] >> i : LEAF_HIGH[form] >> (i - 25)) & 1) == 0) discard;
		c *= q.x == q.y ? 1.18 : (q.x > q.y ? 1.0 : 0.88); // a light rib, one half in shade
	} else if (kind == 1) {
		vec2 q = floor((uv - 0.5) * wide) + 0.5;
		float r = length(q) / (wide * 0.5);
		if (abs(r - 0.9) * wide * 0.5 > 0.55 + 0.5 * left) discard; // one or two pixels wide, however large it is
		if (left < 0.45 && fract(sin(dot(q, vec2(12.9, 78.2))) * 43758.5) > left * 2.2) discard; // breaks up into dots
	} else if (kind == 2) {
		vec2 q = floor(uv * 7.0) - 3.0;
		float r = dot(q, q);
		if (r > 10.5 || r < 5.0 && !(q == vec2(-1.0, -1.0)) || form == 1 && mod(q.x + q.y, 2.0) > 0.5) discard;
		if (q.x < 0.0 && q.y < 0.0) c *= 1.25;
	} else if (kind == 4 || kind == 6) {
		if (kind == 6) c *= uv.x < 0.5 ? 1.15 : 0.92;
	} else if (kind == 5) {
		vec2 q = floor(uv * 7.0) - 3.0;
		if (dot(q, q) > 11.0) discard;
		vec2 l = q - vec2(-1.0);
		c *= dot(l, l) < 4.5 ? 1.12 : (q.y > 1.5 ? 0.82 : 0.96);
	} else if (kind == 7) { // a star of 9 pixels with four long points
		vec2 q = abs(floor(uv * 9.0) - 4.0);
		if (min(q.x, q.y) > 0.5 && q.x + q.y > 2.5) discard;
		if (max(q.x, q.y) < 1.5) c = min(c * 1.5 + 0.3, vec3(1.0));
	} else {
		vec2 q = floor(uv * 10.0);
		if (form == 0) { // a boot: sole and heel
			if (q.x < 3.0 || q.x > 6.0 || q.y < 1.0 || q.y > 8.0 || q.y == 6.0 || q.y == 1.0 && (q.x == 3.0 || q.x == 6.0)) discard;
		} else if (form == 1) { // a paw with toes
			if (!(q.y >= 5.0 && q.y <= 7.0 && q.x >= 3.0 && q.x <= 6.0) && !(q.y >= 2.0 && q.y <= 3.0 && (q.x == 2.0 || q.x == 4.0 || q.x == 5.0 || q.x == 7.0))) discard;
		} else if (q.x < 2.0 || q.x > 7.0 || q.x == 4.0 && q.y < 5.0 || q.y < 2.0 || q.y > 7.0) discard; // a hoof
	}
	ALBEDO = shown(mix(c, hz.rgb, hz.a));
}
