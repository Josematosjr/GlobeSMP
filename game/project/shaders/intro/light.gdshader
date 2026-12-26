shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Added light. mode 0: soft round glow that faces the camera. 1: engine jet along +Z of a tube. 2: flat streak. 3: ring wave.
uniform int mode = 0;
uniform vec3 col : source_color = vec3(1.0, 0.6, 0.3);
uniform float power = 1.0;
uniform float t = 0.0;
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void vertex() {
	if (mode == 0) {
		mat4 w = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		w = w * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
		MODELVIEW_MATRIX = VIEW_MATRIX * w;
	}
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec3 c = col;
	float a;
	if (mode == 0) { float r = length(p); a = pow(max(0.0, 1.0 - r), 2.6); }
	else if (mode == 1) {
		float y = UV.y; // 0 at the nozzle
		vec2 q = floor(vec2(UV.x * 16.0, y * 22.0 - t * 34.0));
		float face = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.4);
		a = pow(1.0 - y, 1.7) * (0.75 + 0.35 * h2(q)) * face;
		c = mix(c, vec3(1.0), 0.6 * pow(1.0 - y, 5.0) * step(col.r, col.b));
	}
	else if (mode == 2) a = pow(max(0.0, 1.0 - abs(p.y)), 3.0) * pow(max(0.0, 1.0 - abs(p.x)), 1.5);
	else { float r = length(p); a = smoothstep(0.84, 0.96, r) * smoothstep(1.0, 0.96, r); }
	ALBEDO = c * power * a;
}
