shader_type canvas_item;
render_mode unshaded;
// Cold: a slight blue edge around the picture, a little deeper in the corners, nothing in the middle. At home the edge is warm,
// like the dark corners of a room with a lamp in it. See part_mood.gd.
uniform float cold = 0.0;
uniform float home = 0.0;
void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	float edge = smoothstep(0.62, 1.32, length(q * vec2(0.92, 0.98)));
	float warm = smoothstep(0.5, 1.4, length(q));
	COLOR = home > cold ? vec4(mix(vec3(0.62, 0.3, 0.1), vec3(0.24, 0.09, 0.03), warm), warm * 0.46 * home) : vec4(mix(vec3(0.62, 0.84, 1.0), vec3(0.36, 0.62, 0.98), edge), edge * 0.42 * cold);
}
