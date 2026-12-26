shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// A speech bubble that faces the viewer: round corners, a small tail, a soft dark rim.
instance uniform vec2 size = vec2(1.0, 0.5);
varying vec2 at;
void vertex() {
	at = VERTEX.xy * size;
	vec3 grow = vec3(length(MODEL_MATRIX[0].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX = vec3((at - vec2(0.0, 0.08)) * grow.x, 0.0);
}
float body(vec2 p) {
	vec2 h = size * 0.5 - vec2(0.02, 0.1);
	vec2 q = abs(p - vec2(0.0, 0.08)) - h + 0.12;
	float box = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.12;
	vec2 t = p - vec2(0.0, 0.08 - h.y);
	float tail = max(abs(t.x) * 0.8 + (-t.y) * 0.6 - 0.06, t.y - 0.05);
	return min(box, tail);
}
void fragment() {
	float d = body(at);
	float e = max(fwidth(d), 0.001);
	ALBEDO = mix(vec3(1.0, 0.985, 0.95), vec3(0.16, 0.14, 0.22), smoothstep(-0.022 - e, -0.022 + e, d));
	ALPHA = 1.0 - smoothstep(-e, e, d);
}
