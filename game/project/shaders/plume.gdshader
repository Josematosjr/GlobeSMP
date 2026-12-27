shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// All engine flames of a ship in one draw call. UV.x runs along the flame, UV.y is its width, UV2.x is 1 when it points down.
instance uniform float size = 1.0;
instance uniform float power = 1.0;
instance uniform float hot = 0.0; // 0 blue in clear flight, 1 orange while the air burns
instance uniform vec4 tint = vec4(0.0); // the colour of the trail its owner chose, w: 1 when there is one
varying float l;
void vertex() {
	l = UV.x;
	VERTEX += (UV2.x > 0.5 ? vec3(0.0, -1.0, 0.0) : vec3(0.0, 0.0, 1.0)) * UV.x * UV.y * size;
}
void fragment() {
	float side = pow(clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), 2.2);
	float fade = pow(1.0 - l, 1.9) * smoothstep(0.0, 0.02, l);
	float puls = 0.9 + 0.1 * sin(l * 46.0 - TIME * 60.0);
	vec3 edge = mix(mix(vec3(0.06, 0.28, 1.0), tint.rgb, tint.w), vec3(1.0, 0.3, 0.05), hot);
	vec3 core = mix(mix(vec3(0.6, 0.88, 1.0), tint.rgb * 0.5 + 0.5, tint.w), vec3(1.0, 0.82, 0.5), hot);
	vec3 c = mix(edge, core, pow(side, 1.5) * pow(1.0 - l, 3.0));
	float k = side * fade * puls * power;
	ALBEDO = c * k * 1.5;
	ALPHA = clamp(k * 0.55, 0.0, 1.0); // stays visible in front of bright ground
}
