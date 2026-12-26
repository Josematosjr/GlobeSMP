shader_type canvas_item;
render_mode unshaded;
// Cold: a slight blue edge around the picture, a little deeper in the corners, nothing in the middle. See part_mood.gd.
uniform float cold = 0.0;
void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	float edge = smoothstep(0.62, 1.32, length(q * vec2(0.92, 0.98)));
	COLOR = vec4(mix(vec3(0.62, 0.84, 1.0), vec3(0.36, 0.62, 0.98), edge), edge * 0.42 * cold);
}
