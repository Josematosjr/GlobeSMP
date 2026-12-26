shader_type spatial;
render_mode cull_back;
// Animals and tools. One picture: colour, and in its alpha how high each spot is. Corners bring the shine in their
// colour (R metal, G smooth, B glow, A really rounded edge). CUSTOM0 says where on its face a point is and how big half
// the face is, so that every edge looks soft without extra triangles. The people's skin.gdshader works the same way.
uniform sampler2D coat : source_color, filter_nearest_mipmap;
uniform float bump = 0.9;
const float SOFT = 1.0;
varying vec4 face;
void vertex() { face = CUSTOM0; }
void fragment() {
	vec4 c = texture(coat, UV);
	vec2 px = 0.5 / vec2(textureSize(coat, 0));
	float hx = texture(coat, UV + vec2(px.x, 0.0)).a - texture(coat, UV - vec2(px.x, 0.0)).a;
	float hy = texture(coat, UV + vec2(0.0, px.y)).a - texture(coat, UV - vec2(0.0, px.y)).a;
	vec3 n = NORMAL - (TANGENT * hx + BINORMAL * hy) * bump;
	c.rgb *= mix(0.84, 1.06, c.a);
	vec2 wide = min(vec2(SOFT), face.zw * 0.35);
	vec2 rim = clamp((abs(face.xy) - face.zw + wide) / wide, 0.0, 1.0) * clamp(1.6 - fwidth(face.xy) / wide, 0.0, 1.0);
	NORMAL = normalize(n + TANGENT * sign(face.x) * rim.x * 0.75 + BINORMAL * sign(face.y) * rim.y * 0.75);
	float edge = max(COLOR.a, max(rim.x, rim.y));
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	c.rgb *= 1.0 + edge * (0.1 + 0.18 * dot(NORMAL, up));
	METALLIC = COLOR.r * 0.7;
	ROUGHNESS = mix(0.95, 0.2, COLOR.g);
	EMISSION = c.rgb * COLOR.b;
	ALBEDO = c.rgb;
}
