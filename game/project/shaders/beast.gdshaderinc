#include "light.gdshaderinc"
// Animals and tools: clean flat colours from one small picture, lighter edges, no bumps and no gloss. Corners bring the shine
// in their colour (R metal, G smooth, B glow, A really rounded edge). CUSTOM0 says where on its face a point is and how big
// half the face is, so that every edge looks soft without extra triangles.
uniform sampler2D coat : source_color, filter_nearest_mipmap;
uniform float lift = 0.0; // creatures of the dark keep a little of their colour at night, so that people see what is coming
varying vec4 face;
#ifdef GIANT // seen from kilometres away, through the same air as the land (fog_disabled)
#include "air.gdshaderinc"
varying vec4 hz;
#endif
void vertex() {
	face = CUSTOM0;
#ifdef GIANT
	hz = air_between((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD, CAMERA_POSITION_WORLD.y);
#endif
}
void fragment() {
	vec3 c = texture(coat, UV).rgb;
	vec2 wide = min(vec2(1.0), face.zw * 0.3);
	vec2 rim = clamp((abs(face.xy) - face.zw + wide) / wide, 0.0, 1.0) * clamp(1.6 - fwidth(face.xy) / wide, 0.0, 1.0);
	NORMAL = normalize(NORMAL + TANGENT * sign(face.x) * rim.x * 0.6 + BINORMAL * sign(face.y) * rim.y * 0.6);
	float edge = max(COLOR.a, max(rim.x, rim.y));
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	c += (c * 0.16 + 0.03) * edge * (0.55 + 0.75 * dot(NORMAL, up));
	c *= mix(1.0, face_step((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), 0.8);
	METALLIC = 0.0;
	SPECULAR = 0.25 + COLOR.g * 0.25;
	ROUGHNESS = mix(1.0, 0.55, COLOR.g);
	EMISSION = c * (COLOR.b + lift);
	ALBEDO = c;
#ifdef GIANT
	ALBEDO = c * (1.0 - hz.a);
	EMISSION = EMISSION * (1.0 - hz.a) + shown(hz.rgb) * hz.a;
#endif
}
// The same few steps of sun as on the land and on people
void light() { DIFFUSE_LIGHT += (LIGHT_IS_DIRECTIONAL ? sun_share() : 1.0) * sun_step(dot(NORMAL, LIGHT)) * ATTENUATION * LIGHT_COLOR / PI; }
