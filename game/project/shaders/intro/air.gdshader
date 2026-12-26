shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled;
// The thin shell of glowing air around a planet.
uniform vec3 col : source_color = vec3(0.3, 0.55, 1.0);
uniform float power = 1.0;
uniform float edge = 0.3; // where the ground ends, as the cosine seen from the shell
uniform vec3 light_dir = vec3(0.5, 0.5, 0.6);
varying vec3 on;
void vertex() { on = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	float k = clamp(dot(-NORMAL, VIEW) / edge, 0.0, 1.0);
	ALBEDO = col * pow(k, 2.4) * power * smoothstep(-0.6, 0.5, dot(normalize(on), normalize(light_dir)));
}
