shader_type spatial;
render_mode cull_disabled, specular_disabled;
// The banners of the arena: cloth that hangs from its upper edge and moves more the lower it gets.
uniform sampler2D cloth : source_color, filter_nearest_mipmap;
global uniform float g_time;
void vertex() {
	float loose = UV.y * UV.y;
	VERTEX.z += (sin(g_time * 1.5 + UV.y * 4.0 + UV.x * 1.4 + INSTANCE_CUSTOM.x * 20.0) * 0.16 + 0.16) * loose;
	VERTEX.x += sin(g_time * 0.8 + INSTANCE_CUSTOM.x * 30.0) * 0.03 * loose;
	NORMAL = normalize(vec3(-cos(g_time * 1.5 + UV.y * 4.0 + UV.x * 1.4 + INSTANCE_CUSTOM.x * 20.0) * 0.35 * loose, 0.0, 1.0));
}
void fragment() {
	vec4 t = texture(cloth, UV);
	if (t.a < 0.5) discard;
	ALBEDO = t.rgb;
	EMISSION = t.rgb * 0.10;
}
