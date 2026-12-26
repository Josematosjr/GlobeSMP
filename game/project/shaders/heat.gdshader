shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Hot air under a jetpack: what is behind it shivers. Only from High on, see client/gear_view.gd.
uniform sampler2D picture : hint_screen_texture, repeat_disable, filter_linear;
uniform float bend = 0.0065; // how far, in parts of the screen
instance uniform float power = 0.0;
void vertex() { // turns to the camera around its own long axis
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec3 right = normalize(cross(up, CAMERA_POSITION_WORLD - mid));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mid + right * VERTEX.x + up * VERTEX.y, 1.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float k = (1.0 - smoothstep(0.35, 1.0, length(p))) * power;
	float w = sin(UV.y * 34.0 - TIME * 17.0 + sin(UV.x * 11.0 + TIME * 5.0) * 1.6);
	vec2 off = vec2(w, sin(UV.x * 27.0 + UV.y * 9.0 - TIME * 11.0) * 0.6) * bend * k;
	ALBEDO = textureLod(picture, SCREEN_UV + off, 0.0).rgb * (1.0 + 0.03 * k);
	ALPHA = smoothstep(0.0, 0.25, k);
}
