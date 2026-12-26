shader_type spatial;
render_mode cull_front, blend_add, unshaded, shadows_disabled, fog_disabled, depth_draw_never;
// The thin shell of air around a planet: brightest right at the edge, gone a little further out, red where evening is.
uniform vec4 glow : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform vec3 dusk : source_color = vec3(1.0, 0.4, 0.15);
uniform vec3 sun = vec3(1.0, 0.0, 0.0);
uniform float dim = 1.0;
varying vec3 wn;
void vertex() { wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	float k = clamp(dot(-NORMAL, VIEW), 0.0, 1.0); // 0 at the outside of the shell, about 0.36 where the ground begins
	float h = clamp(k / 0.36, 0.0, 1.0);
	float s = dot(wn, sun);
	float day = smoothstep(-0.3, 0.35, s);
	vec3 c = mix(glow.rgb, dusk, (1.0 - smoothstep(-0.12, 0.3, s)) * 0.8);
	ALBEDO = c * (pow(h, 4.0) * 1.5 + pow(h, 1.6) * 0.16) * day * dim;
}
