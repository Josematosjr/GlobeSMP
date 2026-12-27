shader_type spatial;
render_mode cull_back, specular_disabled, shadows_disabled;
// The people on the seats of the arena, all in one draw. They sit and sway, jump up when something happens, and a wave
// goes round. UV2.x: 0 clothes, 1 skin, 2 hair. UV.x: 1 for arms, UV.y: height in the body.
// Instance: COLOR the clothes, INSTANCE_CUSTOM chance, skin, hair, how far round the arena they sit (0 to 1).
global uniform float g_time;
uniform float joy = 0.0; // 0 quiet to 1 beside themselves
uniform float lit = 0.0; // light of their own, for a place without a sky
uniform float wave = -1.0; // where the wave is, 0 to 1 round the arena
varying vec3 paint;
void vertex() {
	float luck = INSTANCE_CUSTOM.x;
	float up = smoothstep(luck * 0.8, luck * 0.8 + 0.2, joy);
	float near = abs(fract(INSTANCE_CUSTOM.w - wave + 0.5) - 0.5);
	if (wave >= 0.0) up = max(up, 1.0 - smoothstep(0.0, 0.05, near));
	float hop = abs(sin(g_time * (7.0 + 3.0 * luck) + luck * 40.0)) * up;
	VERTEX.x += sin(g_time * (0.7 + luck) + luck * 30.0) * 0.05 * UV.y * (1.0 - up) + sin(g_time * 8.0 + luck * 50.0) * 0.12 * UV.x * up;
	VERTEX.y += up * 0.16 * step(0.01, UV.y) + hop * 0.14 + UV.x * (up * 1.0 - 0.42) * 0.62;
	vec3 skin = mix(vec3(0.86, 0.60, 0.44), vec3(0.32, 0.18, 0.12), INSTANCE_CUSTOM.y);
	if (INSTANCE_CUSTOM.y > 0.86) skin = luck > 0.5 ? vec3(0.36, 0.62, 0.72) : vec3(0.52, 0.40, 0.72); // people of other worlds
	vec3 hair = mix(vec3(0.10, 0.07, 0.06), vec3(0.62, 0.44, 0.24), INSTANCE_CUSTOM.z);
	paint = UV2.x < 0.5 ? COLOR.rgb : (UV2.x < 1.5 ? skin : hair);
}
void fragment() { ALBEDO = paint; EMISSION = paint * lit; }
