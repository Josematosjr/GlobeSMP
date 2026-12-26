shader_type spatial;
render_mode diffuse_lambert;
// Chunky painted pieces: vertex colour, soft block grain, a rim of light. UV.x is glow, UV.y is gloss.
#include "fog.gdshaderinc"
uniform vec3 rim_col : source_color = vec3(1.0, 0.6, 0.3);
uniform float rim = 0.0;
uniform vec3 rim_dir = vec3(0.0, 0.3, -1.0); // world direction the rim light comes from
uniform float grain = 0.16;
uniform float cells = 18.0;
uniform float power = 1.0; // turns every glowing part up or down
varying vec3 lp;
varying vec3 ln;
varying vec3 wp;
varying flat vec3 cam_w;
void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	cam_w = CAMERA_POSITION_WORLD;
}
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	vec3 q = floor((lp - ln * 0.01) * cells + 0.002);
	float h = hash1(q);
	c *= 1.0 + grain * (h - 0.5) + grain * 0.7 * (hash1(floor(q / 3.0)) - 0.5);
	vec4 f = haze(wp, cam_w);
	vec3 rd = normalize((VIEW_MATRIX * vec4(rim_dir, 0.0)).xyz);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float r = rim * edge * smoothstep(-0.15, 0.7, dot(NORMAL, rd));
	ALBEDO = c * (1.0 - f.a) * (1.0 - min(UV.x, 1.0));
	ROUGHNESS = clamp(1.0 - UV.y, 0.15, 1.0);
	SPECULAR = 0.35;
	EMISSION = mix(c * UV.x * power * 0.62 + rim_col * r * (0.25 + c), f.rgb, f.a);
}
