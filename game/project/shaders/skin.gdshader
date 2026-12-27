shader_type spatial;
render_mode cull_back;
#include "light.gdshaderinc"
// One picture, four squares: colour, height, shine (R metal, G smooth, B glow), and colours for the layers on top.
// Layers bring their shine in the vertex colour; its alpha marks really rounded edges.
// CUSTOM0 says where on its face a point is, so that every edge can look soft without extra triangles.
uniform sampler2D skin : source_color, filter_nearest;
uniform sampler2D skin_raw : filter_nearest;
uniform float bump = 1.1;
uniform float blink = 0.0;
uniform vec3 glare = vec3(0.0); // eyes that shine out of a dark face, for people of the black market
const vec4 EYES = vec4(17.0, 23.0, 31.0, 26.0) / 256.0; // where the painter puts the eyes
const float SOFT = 0.42; // width of the soft edges in 1/16 blocks
varying vec4 face;
void vertex() { face = CUSTOM0; }
void fragment() {
	vec2 uv = UV;
	bool worn = uv.x > 0.5;
	if (blink > 0.0 && uv.x > EYES.x && uv.x < EYES.z && uv.y > EYES.y && uv.y < mix(EYES.y, EYES.w, blink)) uv.y = EYES.w + 0.5 / 256.0;
	vec4 c = texture(skin, uv);
	if (c.a < 0.5) discard;
	vec3 m = COLOR.rgb;
	if (!worn) {
		vec2 hu = uv + vec2(0.5, 0.0);
		const float px = 0.5 / 256.0;
		float h = texture(skin_raw, hu).r;
		float hx = texture(skin_raw, hu + vec2(px, 0.0)).r - texture(skin_raw, hu - vec2(px, 0.0)).r;
		float hy = texture(skin_raw, hu + vec2(0.0, px)).r - texture(skin_raw, hu - vec2(0.0, px)).r;
		NORMAL = normalize(NORMAL - (TANGENT * hx - BINORMAL * hy) * bump);
		m = texture(skin_raw, uv + vec2(0.0, 0.5)).rgb;
		c.rgb *= mix(0.86, 1.04, h);
	}
	if (glare != vec3(0.0) && uv.x < 0.25 && uv.y > 0.0625 && uv.y < 0.125) {
		vec2 e = (uv - EYES.xy) * 256.0;
		bool eye = e.y > 0.0 && e.y < 3.0 && ((e.x > 1.0 && e.x < 5.0) || (e.x > 9.0 && e.x < 13.0)) && blink < 0.5;
		c.rgb = eye ? glare : c.rgb * 0.3;
		m.b = eye ? 1.6 : 0.0;
	}
	vec2 wide = min(vec2(SOFT), face.zw * 0.35);
	vec2 rim = clamp((abs(face.xy) - face.zw + wide) / wide, 0.0, 1.0) * clamp(1.6 - fwidth(face.xy) / wide, 0.0, 1.0);
	NORMAL = normalize(NORMAL + TANGENT * sign(face.x) * rim.x * 0.75 + BINORMAL * sign(face.y) * rim.y * 0.75);
	float edge = max(COLOR.a, max(rim.x, rim.y));
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	c.rgb *= 1.0 + edge * (0.1 + 0.18 * dot(NORMAL, up));
	c.rgb *= mix(1.0, face_step((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), 0.8);
	METALLIC = m.r * 0.25;
	ROUGHNESS = mix(1.0, 0.45, m.g);
	EMISSION = c.rgb * m.b * 1.15;
	ALBEDO = c.rgb;
}
// Sun and lamps fall in the same few steps as on the land, with one small clean gleam on polished parts
void light() {
	DIFFUSE_LIGHT += (LIGHT_IS_DIRECTIONAL ? sun_share() : 1.0) * sun_step(dot(NORMAL, LIGHT)) * ATTENUATION * LIGHT_COLOR / PI;
	float shine = 1.0 - ROUGHNESS;
	SPECULAR_LIGHT += shine * step(0.93, dot(NORMAL, normalize(LIGHT + VIEW))) * ATTENUATION * LIGHT_COLOR * 0.12;
}
