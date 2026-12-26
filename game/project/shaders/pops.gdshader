shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Small flat pieces that always face the eye: dust from feet, hit stars, puffs. INSTANCE_CUSTOM: which shape, glow, turn.
uniform sampler2D shapes : filter_nearest;
varying flat float glow;
void vertex() {
	float a = INSTANCE_CUSTOM.z;
	float size = length(MODEL_MATRIX[0].xyz);
	vec2 p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * size;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
	VERTEX = vec3(p, 0.0);
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	UV = vec2((UV.x + INSTANCE_CUSTOM.x) * 0.25, UV.y);
	glow = INSTANCE_CUSTOM.y;
}
void fragment() {
	if (texture(shapes, UV).r < 0.5) discard;
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * glow;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
