shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Beams of sunlight between leaves, buildings and mountains, and light falling through the sea.
// Above water it looks from every pixel towards the sun and counts how much open sky lies on the way.
#include "air.gdshaderinc"
global uniform float g_time;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec2 at; // the sun on the picture
uniform float strength = 0.0;
uniform vec3 colour = vec3(1.0, 0.8, 0.5);
uniform int under = 0;
uniform int steps = 16;
uniform vec3 home;
varying vec3 dir;
void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.5, 1.0);
	dir = mat3(INV_VIEW_MATRIX) * (INV_PROJECTION_MATRIX * vec4(VERTEX.xy * 2.0, 0.5, 1.0)).xyz;
}
void fragment() {
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (under > 0) {
		vec3 d = normalize(dir);
		float z = textureLod(depth, SCREEN_UV, 0.0).r;
		vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
		float far = z > 0.0 ? length(v.xyz / v.w) : 200.0;
		vec2 lean = g_sun.xz / max(g_sun.y, 0.35);
		float sum = 0.0;
		for (int i = 0; i < 6; i++) {
			float t = 3.0 + (float(i) + grain) * 5.5;
			if (t > far) break;
			vec3 p = home + d * t;
			vec2 q = p.xz - lean * p.y;
			float n = textureLod(g_puffs, q / 62.0 + g_time * 0.006, 0.0).r * textureLod(g_puffs, q / 41.0 - g_time * 0.009, 1.0).r;
			sum += smoothstep(0.42, 0.85, n) * exp(-t * 0.035);
		}
		ALBEDO = colour * sum * strength * (0.35 + 0.65 * smoothstep(-0.4, 0.7, d.y));
	} else {
		float s = max(dot(normalize(dir), g_sun), 0.0);
		if (s < 0.66) discard; // too far from the sun to show
		vec2 step_ = (at - SCREEN_UV) / float(steps);
		vec2 uv = SCREEN_UV + step_ * grain;
		float sum = 0.0;
		for (int i = 0; i < steps; i++) {
			sum += step(textureLod(depth, uv, 0.0).r, 0.00000001) * (1.0 - 0.8 * float(i) / float(steps));
			uv += step_;
		}
		float here = step(textureLod(depth, SCREEN_UV, 0.0).r, 0.00000001);
		ALBEDO = colour * strength * sum / (0.625 * float(steps)) * max(pow(s, 9.0) - 0.024, 0.0) * mix(1.0, 0.25, here);
	}
}
