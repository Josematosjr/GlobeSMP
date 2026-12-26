shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled, shadows_disabled, fog_disabled;
uniform sampler2D map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 glow : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform sampler2D lights : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black; // red: lamps, green: what shines in nature
uniform vec3 sun = vec3(1.0, 0.0, 0.0);
varying float night;
varying vec3 out_;
uniform sampler2D clouds : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black; // the same cover the clouds near the ground follow
uniform sampler2D puffs : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float time = 0.0;
uniform vec3 dusk : source_color = vec3(1.0, 0.45, 0.2);
uniform float haze = 1.0;
uniform vec3 veil = vec3(0.0); // daylight sky in front of the planet
uniform float veil_k = 0.0;
void vertex() { out_ = normalize(mat3(MODEL_MATRIX) * NORMAL); night = 1.0 - smoothstep(-0.16, 0.1, dot(normalize(mat3(MODEL_MATRIX) * NORMAL), sun)); }
void fragment() {
	// the detailed land drawn over the planet always wins: far away the depth picture can't tell them apart
	DEPTH = FRAGCOORD.z * 0.955;
	vec3 c = texture(map, UV, 0.6).rgb;
	float wet = smoothstep(0.1, 0.35, c.b - c.r);
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.86) * mix(0.82, 0.62, wet); // seen through air, colours are calmer
	float k = 0.0, under = 0.0;
	if (haze > 0.5) {
		vec2 fine = (texture(puffs, UV * vec2(26.0, 13.0)).rg - 0.5) * 0.16 + (texture(puffs, UV * vec2(70.0, 35.0)).rg - 0.5) * 0.07;
		k = smoothstep(0.52, 0.8, texture(clouds, UV).r + fine.r);
		under = smoothstep(0.52, 0.85, texture(clouds, UV + vec2(0.0035, -0.002)).r + fine.r);
		c *= 1.0 - 0.4 * under;
		c = mix(c, vec3(0.93, 0.95, 1.0), k * 0.93);
	}
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float s = dot(out_, sun);
	float shine = pow(max(dot(normalize(view + sun), out_), 0.0), 60.0) * wet * (1.0 - k) * haze;
	c += vec3(1.0, 0.85, 0.6) * shine * 0.55 * step(0.0, s);
	c = mix(c, c * dusk * 1.6, (1.0 - smoothstep(0.02, 0.34, s)) * 0.75 * haze); // the evening line
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(c, glow.rgb * 1.15, clamp(rim * 0.9 + 0.07, 0.0, 1.0) * haze) * (1.0 - veil_k * 0.6);
	// towns glow warm and spread a little light around them, wild places shine in their own colour
	vec2 l = texture(lights, UV).rg;
	float around = textureLod(lights, UV, 2.4).r;
	vec3 lamps = vec3(1.0, 0.6, 0.24) * (l.r * 1.7 + around * 0.7) + vec3(1.0, 0.85, 0.6) * l.r * l.r;
	lamps *= 1.0 - 0.75 * k;
	EMISSION = c * 0.012 * (1.0 - veil_k) + (lamps + c * l.g * 1.8) * night * (1.0 - rim) * (1.0 - veil_k) + veil * veil_k;
}
void light() { DIFFUSE_LIGHT += smoothstep(-0.08, 0.5, dot(NORMAL, LIGHT)) * LIGHT_COLOR / PI; }
