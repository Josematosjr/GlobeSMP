shader_type spatial;
// Every craft: painted plates, dark glass and lamps in one draw call. The vertex alpha says which: 1 plate, 0.88 smooth paint, 0.5 glass, 0 lamp.
uniform sampler2D plates : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D sheet : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D emblems : hint_default_black, filter_linear_mipmap_anisotropic, repeat_disable; // data/decals.map
instance uniform vec4 side = vec4(0.0); // an emblem on both sides: its square + 1, z, y, half its height
instance uniform vec4 top = vec4(0.0); // and seen from above on both wings: 1, x, z, half its height
instance uniform vec4 ink = vec4(1.0); // its colour, and how far it is stretched along the hull
global uniform vec3 g_ambient;
varying flat float kind;
varying vec3 tone;
varying vec3 own;
varying vec3 own_n;
float cell(vec2 q) { // -1 to 1 in both directions
	vec2 uv = (vec2(mod(side.x - 1.0, 4.0), floor((side.x - 1.0) / 4.0)) + clamp(q * 0.5 + 0.5, 0.0, 1.0)) / vec2(4.0, 2.0);
	return step(max(abs(q.x), abs(q.y)), 1.0) * textureGrad(emblems, uv, dFdx(q) * vec2(0.125, 0.25), dFdy(q) * vec2(0.125, 0.25)).r;
}
float emblem() { // the nose is to the right of the picture
	float a = abs(own_n.x) > 0.35 ? cell(vec2((side.y - own.z) / (side.w * ink.w), (side.z - own.y) / side.w)) : 0.0;
	if (top.x > 0.5 && own_n.y > 0.6) a = max(a, cell(vec2((abs(own.x) - top.y) * sign(own.x), own.z - top.z) / top.w));
	return a;
}
void vertex() {
	own = VERTEX;
	own_n = NORMAL;
	kind = COLOR.a;
	tone = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}
void fragment() {
	vec3 col = tone;
	if (side.x > 0.5 && kind > 0.75) col = mix(col, ink.rgb, emblem());
	if (kind > 0.75 && kind < 0.95) {
		float t = texture(sheet, UV).r;
		ALBEDO = col * t * t;
		METALLIC = 0.12;
		SPECULAR = 0.5;
		ROUGHNESS = mix(0.75, 0.38, t);
		vec3 n = (inverse(VIEW_MATRIX) * vec4(NORMAL, 0.0)).xyz;
		vec3 r = (inverse(VIEW_MATRIX) * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		EMISSION = ALBEDO * g_ambient * (0.375 - 0.375 * n.y) + ALBEDO * vec3(0.8, 0.9, 1.15) * max(0.0, 0.13 - g_ambient.g)
			+ (g_ambient * vec3(0.7, 0.85, 1.0) + 0.025) * smoothstep(-0.2, 0.9, r.y) * (0.05 + 0.35 * edge) * t; // polished paint shows the sky
	} else if (kind > 0.75) {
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
