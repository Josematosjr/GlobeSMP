shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
// Thin walls of light: 0 air curtain at the docks, 1 transit gate, 2 hangar mouth.
global uniform float g_time;
varying flat vec4 kind;
void vertex() { kind = INSTANCE_CUSTOM; }
void fragment() {
	vec2 p = UV * kind.yz;
	vec2 q = floor(p * 4.0) / 4.0;
	float edge = 1.0 - smoothstep(0.0, 0.8, min(min(p.x, kind.y - p.x), min(p.y, kind.z - p.y)));
	float wave = 0.5 + 0.5 * sin(q.y * 2.2 - g_time * 1.6 + sin(q.x * 0.8 + g_time * 0.5) * 1.4);
	vec3 c = kind.x > 0.5 && kind.x < 1.5 ? vec3(0.25, 0.75, 1.0) : vec3(0.22, 0.5, 1.0);
	float k = kind.x > 0.5 && kind.x < 1.5 ? 0.10 + 0.16 * wave : 0.045 + 0.05 * wave;
	if (kind.x < 0.5) k *= 0.25; // open to walk through: only its frame glows, so nobody takes it for glass
	ALBEDO = c * (k + edge * 0.4);
}
