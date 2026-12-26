shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
// The globe of light in the concourse.
uniform sampler2D map : source_color, filter_nearest, repeat_enable;
global uniform float g_time;
varying vec3 n;
void vertex() { n = NORMAL; }
void fragment() {
	vec2 px = floor(UV * vec2(256.0, 128.0));
	vec3 m = texture(map, (px + 0.5) / vec2(256.0, 128.0)).rgb;
	float land = smoothstep(-0.02, 0.03, max(m.r, m.g) - m.b * 0.85);
	vec2 g = abs(fract(UV * vec2(24.0, 12.0)) - 0.5);
	float grid = smoothstep(0.47, 0.5, max(g.x, g.y));
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float scan = 0.85 + 0.15 * sin(UV.y * 180.0 - g_time * 3.0);
	vec3 c = mix(vec3(0.01, 0.06, 0.22), vec3(0.12, 0.62, 0.95), land) + vec3(0.03, 0.14, 0.3) * grid + vec3(0.12, 0.45, 1.0) * rim;
	float city = step(0.985, fract(sin(dot(px, vec2(12.9898, 78.233))) * 43758.5)) * land;
	ALBEDO = (c + vec3(1.0, 0.6, 0.2) * city) * scan * 1.15;
	ALPHA = mix(0.55, 0.92, max(land, rim));
}
