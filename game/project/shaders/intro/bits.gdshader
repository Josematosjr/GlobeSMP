shader_type spatial;
render_mode unshaded, skip_vertex_transform, shadows_disabled;
// Voxel fire, smoke, embers, sparks and steam. Every cube's place is worked out from the clock, so the film can jump to any second.
// INSTANCE_CUSTOM: x phase, y size, z seed, w speed
#include "fog.gdshaderinc"
uniform float life = 1.6;
uniform vec3 vel = vec3(0.0, 4.0, 0.0);
uniform float spread = 1.2;
uniform float flat_k = 1.0; // below 1 keeps the spread close to the ground
uniform vec3 gravity = vec3(0.0);
uniform float swirl = 0.6;
uniform float size0 = 1.0;
uniform float size1 = 0.1;
uniform float grow = 0.12;
uniform float stretch = 0.0; // seconds of streak behind fast bits
uniform vec3 c0 : source_color = vec3(1.0, 0.85, 0.4);
uniform vec3 c1 : source_color = vec3(1.0, 0.35, 0.05);
uniform vec3 c2 : source_color = vec3(0.12, 0.04, 0.05);
uniform float g0 = 3.0;
uniform float g1 = 1.5;
uniform float g2 = 1.0;
uniform float start = -1000.0; // nothing is born before this second
uniform float stop = 100000.0; // nor after this one
uniform bool once = false;
uniform float amount = 1.0;
uniform float shade = 0.3; // how dark the undersides are
uniform vec3 core_col : source_color = vec3(0.0); // light from a burning core at the origin
varying flat vec3 col;
varying vec3 wp;
varying flat vec3 cam_w;
varying flat vec3 wn;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	mat3 m = mat3(MODEL_MATRIX);
	float l = life / INSTANCE_CUSTOM.w;
	float a, born;
	if (once) { born = start + INSTANCE_CUSTOM.x * 0.25; a = (t - born) / l; }
	else { float q = t / l + INSTANCE_CUSTOM.x; a = fract(q); born = t - a * l; }
	float s = INSTANCE_CUSTOM.z;
	float k = (a < 0.0 || a > 1.0 || born < start || born > stop || fract(s * 7.31) > amount) ? 0.0 : 1.0;
	a = clamp(a, 0.0, 1.0);
	float age = a * l;
	vec3 rnd = vec3(hash1(vec3(s * 91.0)), hash1(vec3(s * 37.0 + 4.0)), hash1(vec3(s * 53.0 + 9.0))) - 0.5;
	vec3 v = m * vel + rnd * vec3(1.0, flat_k, 1.0) * spread * 2.0;
	vec3 p = o + v * age + 0.5 * gravity * age * age;
	p += swirl * a * vec3(sin(s * 60.0 + t * 2.3), 0.3 * sin(s * 31.0 + t * 3.1), cos(s * 45.0 + t * 1.9));
	float size = INSTANCE_CUSTOM.y * mix(size0, size1, a) * smoothstep(0.0, grow, a) * k;
	float an = s * 40.0 + t * (rnd.x * 3.0);
	mat3 r = mat3(vec3(cos(an), 0.0, sin(an)), vec3(0.0, 1.0, 0.0), vec3(-sin(an), 0.0, cos(an)));
	vec3 lv = VERTEX * size;
	if (stretch > 0.0) {
		vec3 d = v + gravity * age;
		float sp = length(d);
		vec3 f = d / max(sp, 0.001);
		vec3 x = normalize(cross(f, vec3(0.13, 0.98, 0.11)));
		r = mat3(x, cross(x, f), f);
		lv.z *= 1.0 + sp * stretch / max(size, 0.001) * step(0.0001, size);
	}
	wp = p + r * lv;
	wn = r * NORMAL;
	cam_w = CAMERA_POSITION_WORLD;
	vec3 c = a < 0.4 ? mix(c0 * g0, c1 * g1, a / 0.4) : mix(c1 * g1, c2 * g2, (a - 0.4) / 0.6);
	col = c * (0.8 + 0.4 * fract(s * 13.7));
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
void fragment() {
	vec4 z = haze(wp, cam_w);
	vec3 c = col * 0.62 * (1.0 - shade + shade * (wn.y * 0.8 + wn.x * 0.25 + 0.3));
	c += core_col * max(0.0, dot(wn, -normalize(wp)));
	ALBEDO = mix(c, z.rgb, z.a);
}
