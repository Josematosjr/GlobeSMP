shader_type spatial;
render_mode diffuse_lambert, skip_vertex_transform;
// Thousands of boxes in one draw: worn edges, block grain, lit windows, and pieces that break off and fall.
// INSTANCE_CUSTOM: x window style (0 none, 1 amber, 2 red, 3 violet), y seed, z second it breaks (0 never), w glow
#include "fog.gdshaderinc"
uniform float floor_y = 0.0;
uniform float power = 1.0;
uniform vec2 pane = vec2(1.35, 2.1); // window spacing in metres
uniform float lit = 0.45; // share of windows with light
uniform float grain = 0.22;
uniform float cell = 0.5; // block size in metres
uniform vec3 up_col : source_color = vec3(0.0); // light from the sky on faces that point up
uniform vec3 low_col : source_color = vec3(0.0); // light from fires on faces near the ground
uniform float low_h = 14.0;
uniform vec3 push = vec3(3.0, 0.0, 0.0);
varying vec3 lq;
varying flat vec3 le;
varying flat vec3 ln;
varying flat vec3 ax;
varying flat vec3 ay;
varying flat vec3 az;
varying flat vec4 cu;
varying flat vec3 col;
varying vec3 wp;
varying flat vec3 cam_w;
void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	vec3 s = vec3(length(m[0]), length(m[1]), length(m[2]));
	mat3 r = mat3(m[0] / s.x, m[1] / s.y, m[2] / s.z);
	vec3 o = MODEL_MATRIX[3].xyz;
	le = s * 0.5;
	lq = VERTEX * s;
	ln = NORMAL;
	cu = INSTANCE_CUSTOM;
	col = pow(COLOR.rgb, vec3(2.2));
	float ft = t - cu.z;
	if (cu.z > 0.0 && ft > 0.0) {
		vec3 rnd = vec3(hash1(vec3(cu.y * 91.0)), hash1(vec3(cu.y * 37.0 + 4.0)), hash1(vec3(cu.y * 53.0 + 9.0))) - 0.5;
		o += (push * (0.4 + rnd.y) + rnd * vec3(7.0, 5.0, 7.0)) * ft;
		o.y = max(floor_y + min(le.x, min(le.y, le.z)) * 0.7, o.y - 4.9 * ft * ft);
		float stop = sqrt(max(0.0, (MODEL_MATRIX[3].y - floor_y) / 4.9));
		float a = min(ft, stop) * (0.6 + rnd.x * 2.4);
		vec3 k = normalize(rnd + vec3(0.01, 0.0, 0.02));
		float ca = cos(a), sa = sin(a);
		mat3 q = mat3(vec3(ca + k.x * k.x * (1.0 - ca), k.y * k.x * (1.0 - ca) + k.z * sa, k.z * k.x * (1.0 - ca) - k.y * sa),
			vec3(k.x * k.y * (1.0 - ca) - k.z * sa, ca + k.y * k.y * (1.0 - ca), k.z * k.y * (1.0 - ca) + k.x * sa),
			vec3(k.x * k.z * (1.0 - ca) + k.y * sa, k.y * k.z * (1.0 - ca) - k.x * sa, ca + k.z * k.z * (1.0 - ca)));
		r = q * r;
	}
	ax = r[0]; ay = r[1]; az = r[2];
	wp = o + r * lq;
	cam_w = CAMERA_POSITION_WORLD;
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(r * NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 a = abs(lq);
	float b = min(0.12, min(le.x, min(le.y, le.z)) * 0.35);
	vec3 e = smoothstep(le - b, le, a) * (1.0 - abs(ln)) * sign(lq);
	vec3 n = normalize(ln + e * 0.75);
	vec3 wn = ax * n.x + ay * n.y + az * n.z;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	vec3 q = floor((lq + 100.0 - ln * 0.03) / cell);
	float h = hash1(q + cu.y * 17.0);
	vec3 joint = abs(fract((lq + 100.0) / cell) - 0.5) * (1.0 - abs(ln));
	float seam = smoothstep(0.44, 0.5, max(joint.x, max(joint.y, joint.z)));
	float dist = length(wp - cam_w);
	vec3 c = col * (1.0 + grain * (h - 0.5) * 2.0) * (1.0 - 0.3 * seam * exp(-dist * 0.03));
	c *= 1.0 + 0.55 * max(abs(e.x), max(abs(e.y), abs(e.z)));
	vec3 glow = col * cu.w * power * 0.62;
	if (cu.x > 0.5 && abs(ln.y) < 0.5) {
		vec2 f = vec2(abs(ln.x) > 0.5 ? lq.z : lq.x, lq.y) + 200.0;
		vec2 g = pane;
		vec2 id = floor(f / g);
		vec2 u = abs(fract(f / g) - 0.5);
		float on = step(hash1(vec3(id, cu.y * 31.0)), lit) * step(0.12, hash1(vec3(id.yx, floor(t * 7.0) * step(0.86, hash1(vec3(id, 3.0))))));
		float win = step(u.x, 0.2) * step(u.y, 0.24) * step(max(a.x * (1.0 - abs(ln.x)) - le.x, max(a.y - le.y, a.z * (1.0 - abs(ln.z)) - le.z)), -0.5);
		vec3 wc = cu.x < 1.5 ? vec3(1.0, 0.34, 0.07) : (cu.x < 2.5 ? vec3(1.0, 0.09, 0.05) : vec3(0.35, 0.3, 1.0));
		c = mix(c, vec3(0.012, 0.01, 0.015), win);
		glow += wc * win * on * (0.45 + 0.95 * hash1(vec3(id, 8.0))) * power;
	}
	glow += c * (up_col * max(0.0, wn.y) * 2.0 + low_col * exp(-max(0.0, wp.y - floor_y) / low_h) * (0.55 - 0.45 * wn.y) * 2.0);
	vec4 z = haze(wp, cam_w);
	ALBEDO = c * (1.0 - z.a);
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
	EMISSION = mix(glow, z.rgb, z.a);
}
