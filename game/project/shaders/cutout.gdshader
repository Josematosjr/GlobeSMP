shader_type spatial;
#ifdef SIMPLE
render_mode cull_disabled, unshaded;
#else
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#endif
#include "block.gdshaderinc"
global uniform vec4 g_ground_at; // where the view's origin lies, modulo 1024 blocks
varying flat float plant;
global uniform mat4 g_feet; // who walks here, nearest first: xyz in the view's frame, w how hard they push. w 0 ends the list.
varying flat vec3 side; // crowns are light and warm on top, deep and cool underneath
varying float crown; // trees differ a little: some crowns are warmer and lighter, their neighbours cooler and deeper
void vertex() {
	vec3 n; int f;
	float la; vec2 u; vec3 sh;
	unpack_block(VERTEX, CUSTOM0, n, f, la, u, sh);
	layer = la; uvc = u; shade = sh;
	NORMAL = n;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = (w.xz + g_ground_at.xy) * (TAU / 1024.0); // whole waves in 1024 blocks, so nothing jumps when the origin moves
	crown = f >= 6 ? 0.0 : sin(p.x * 71.0 + 2.0 * sin(p.y * 33.0)) * sin(p.y * 83.0 + 1.5 * sin(p.x * 29.0));
	side = f >= 6 ? vec3(1.0) : (f == 2 ? vec3(1.18, 1.12, 0.92) : (f == 3 ? vec3(0.72, 0.80, 0.84) : vec3(1.0)));
	// wind: gusts roll over the land, tops move, roots stay
	float gust = sin(g_time * 0.7 + w.x * 0.035 + w.z * 0.05) * 0.5 + 0.5;
	float blow = g_cloud2.w * (0.35 + 0.65 * gust) * mix(0.12, 1.0, smoothstep(0.25, 0.8, sh.y)); // still air where no daylight gets in
	if (f >= 6) {
		float top = (VERTEX_ID & 3) >= 2 ? 1.0 : 0.0;
		VERTEX.x += top * (sin(g_time * 2.1 + w.x * 0.7 + w.z * 0.4) * 0.09 + 0.1) * blow;
		VERTEX.z += top * cos(g_time * 1.7 + w.z * 0.8 + w.x * 0.3) * 0.07 * blow;
		for (int i = 0; i < 4 && top > 0.5; i++) { // plants bow away from feet
			vec4 q = g_feet[i];
			if (q.w <= 0.0) break;
			vec2 d = w.xz - q.xz;
			float far = length(d), push = q.w * (1.0 - smoothstep(0.25, 1.15, far)) * step(abs(w.y - q.y - 0.5), 1.3);
			VERTEX.xz += d / max(far, 0.05) * push * 0.55;
			VERTEX.y -= push * 0.38;
		}
	} else { // leaves: neighbours share corners, so whole crowns breathe together
		VERTEX += vec3(sin(g_time * 1.6 + w.x * 0.9 + w.y * 0.7 + w.z * 0.5), sin(g_time * 1.3 + w.x * 0.6 + w.z * 0.8) * 0.6, cos(g_time * 1.5 + w.z * 0.9 + w.y * 0.6)) * 0.055 * blow;
	}
	SURROUND(w, n)
	HELD(w, f >= 6 ? vec3(0.0) : n)
#ifdef SIMPLE
	lit = all_light_at(n, 0.35, w);
#endif
	play = is_loose(la) ? vec2(1.0) : vec2(0.0);
	plant = f >= 6 ? 1.0 : 0.0;
}
void fragment() {
	vec4 c = plant > 0.5 ? texture(tex, vec3(uvc, layer)) : natural(layer, -VERTEX.z);
	if (c.a < 0.4) discard;
	c.rgb *= side * (1.0 + crown * vec3(0.24, 0.12, 0.03));
	float glow = shine(c.a);
	c.rgb = ink(c.rgb);
#ifdef SIMPLE
	ALBEDO = shown(c.rgb * (lit + held_light(shade.z, shade.x)) + c.rgb * glow);
	FOG = hz;
}
#else
	FOG = hz;
	vec3 own_sun = c.rgb * cloud_shade(wp);
	vec3 own_light = c.rgb * (indirect() + held_light(shade.z, shade.x)) + c.rgb * glow * 1.35;
	to_screen(own_sun, own_light);
	ALBEDO = own_sun;
	EMISSION = own_light;
	NORMAL = plant > 0.5 ? normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) : NORMAL;
}
void light() {
	float open = smoothstep(0.75, 1.0, shade.y);
	float d = plant > 0.5 ? 0.95 : mix(sun_step(dot(NORMAL, LIGHT)), 0.75, 0.35);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR * open * mix(0.65, 1.0, shade.x) / PI;
	// sun through thin leaves
	float through = pow(max(dot(-VIEW, LIGHT), 0.0), 5.0);
	DIFFUSE_LIGHT += vec3(1.0, 1.05, 0.55) * LIGHT_COLOR * through * smoothstep(0.35, 1.0, shade.y) * mix(0.35, 1.0, ATTENUATION) * 0.7 / PI;
}
#endif
