shader_type canvas_item;
render_mode unshaded;
// What a hot landscape does to the picture: the air over the ground shivers, and everything is a little warmer. The only thing
// that covers the whole picture together with chill.gdshader, never both at once. See part_mood.gd.
uniform sampler2D picture : hint_screen_texture, repeat_disable, filter_linear;
uniform float heat = 0.0;
uniform float horizon = 0.5; // where the far land meets the sky, 0 top to 1 bottom
uniform float wide = 1.6;
uniform float clock = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	float k = smoothstep(horizon - 0.2, horizon - 0.02, uv.y) * (1.0 - smoothstep(horizon + 0.03, horizon + 0.26, uv.y)) * heat;
	float x = uv.x * wide;
	// tall slow waves that climb, and finer ones on top of them
	float a = sin(uv.y * 62.0 + clock * 3.6 + 1.7 * sin(x * 5.0 + clock * 0.7)), b = sin(uv.y * 131.0 + clock * 6.1 + x * 17.0);
	uv += vec2((a + 0.5 * b) * 0.0021 / wide * 1.6, (sin(x * 23.0 + clock * 2.3) + a * b) * 0.0011) * k;
	vec3 c = textureLod(picture, uv, 0.0).rgb;
	float edge = smoothstep(0.42, 0.78, length((SCREEN_UV - 0.5) * vec2(1.0, 0.9)));
	COLOR = vec4(mix(c, c * vec3(1.05, 1.005, 0.94), heat) + vec3(0.09, 0.035, 0.0) * edge * heat, 1.0);
}
