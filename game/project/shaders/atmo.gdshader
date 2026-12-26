shader_type spatial;
render_mode cull_front, blend_add, unshaded, shadows_disabled, fog_disabled, depth_draw_never;
uniform vec4 glow : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform vec3 sun = vec3(1.0, 0.0, 0.0);
uniform float dim = 1.0;
varying vec3 wn;
void vertex() { wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	float k = clamp(dot(-NORMAL, VIEW), 0.0, 1.0);
	float day = smoothstep(-0.25, 0.4, dot(wn, sun));
	ALBEDO = glow.rgb * pow(k * 3.2, 2.0) * day * 0.9 * dim;
}
