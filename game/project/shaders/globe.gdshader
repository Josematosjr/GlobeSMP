shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled, shadows_disabled, fog_disabled;
uniform sampler2D map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 glow : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform float haze = 1.0;
uniform vec3 veil = vec3(0.0); // daylight sky in front of the planet
uniform float veil_k = 0.0;
void fragment() {
	// the detailed land drawn over the planet always wins: far away the depth picture can't tell them apart
	DEPTH = FRAGCOORD.z * 0.955;
	vec3 c = texture(map, UV).rgb;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(c, glow.rgb, rim * 0.7 * haze) * (1.0 - veil_k * 0.6);
	EMISSION = c * 0.012 * (1.0 - veil_k) + veil * veil_k;
}
void light() { DIFFUSE_LIGHT += smoothstep(-0.08, 0.5, dot(NORMAL, LIGHT)) * LIGHT_COLOR / PI; }
