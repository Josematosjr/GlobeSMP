shader_type spatial;
// Every craft: painted plates, dark glass and lamps in one draw call. The vertex alpha says which: 1 plate, 0.5 glass, 0 lamp.
uniform sampler2D plates : source_color, filter_nearest_mipmap, repeat_enable;
global uniform vec3 g_ambient;
varying flat float kind;
varying vec3 col;
void vertex() {
	kind = COLOR.a;
	col = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}
void fragment() {
	if (kind > 0.75) {
		ALBEDO = col * texture(plates, UV).rgb;
		METALLIC = 0.1;
		SPECULAR = 0.4;
		ROUGHNESS = 0.72;
		float under = 0.5 - 0.5 * (inverse(VIEW_MATRIX) * vec4(NORMAL, 0.0)).y; // light from the ground, for ships overhead
		EMISSION = ALBEDO * g_ambient * under * 0.75 + ALBEDO * vec3(0.8, 0.9, 1.15) * max(0.0, 0.13 - g_ambient.g); // starlight, so ships are never black shapes
	} else if (kind > 0.25) {
		ALBEDO = col;
		METALLIC = 0.35;
		ROUGHNESS = 0.14;
		vec3 up = (inverse(VIEW_MATRIX) * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		EMISSION = vec3(0.01, 0.04, 0.07) + g_ambient * vec3(0.5, 0.75, 1.0) * smoothstep(-0.1, 0.9, up.y) * 0.5; // the sky in the window
	} else {
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		EMISSION = col * 1.3;
	}
}
