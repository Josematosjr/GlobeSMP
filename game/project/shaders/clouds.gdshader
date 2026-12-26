shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
// Clouds made of large blocks, flat coloured, each side in its own step: every ray walks from cell to cell until it meets one.
// One flat sheet is drawn. From below it sits on the underside, from above on the tops, and inside it covers the picture.
#include "air.gdshaderinc"
#include "bend.gdshaderinc"
uniform int steps = 24; // cells a ray may cross
uniform float cell = 1.0; // 1, or 2 for coarser clouds
uniform int inside = 0;
uniform float fade = 1.0;
uniform vec3 lit : source_color = vec3(1.0); // colour of the sunny side
uniform vec3 dark : source_color = vec3(0.6, 0.65, 0.8); // and of the underside
uniform sampler2D weather : filter_linear, repeat_enable; // cloud cover all around the planet
uniform float sea = 0.0; // 1: a closed sea of them, in many small steps
uniform float rainy = 0.0; // clouds close up where it rains
uniform vec4 here; // the eye on that picture, and how much of it one block is
varying vec3 at;
void vertex() {
	if (inside > 0) {
		POSITION = vec4(VERTEX.x * 2.0, VERTEX.z * 2.0, 0.5, 1.0);
		at = (INV_VIEW_MATRIX * vec4((INV_PROJECTION_MATRIX * vec4(VERTEX.x * 2.0, VERTEX.z * 2.0, 0.5, 1.0)).xyz, 1.0)).xyz;
	} else {
		vec3 v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, n = vec3(0.0, 1.0, 0.0);
		at = v;
		bend(v, n);
		VERTEX = (VIEW_MATRIX * vec4(v, 1.0)).xyz;
		POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	}
}
void fragment() {
	vec3 o = g_anchor;
	vec3 d = normalize(at - o);
	float hang = mix(12.0, 4.0, sea);
	float base = g_cloud.z - hang, top = g_cloud.z + g_cloud.w;
	float t0 = 0.0, t1 = 900.0;
	if (abs(d.y) > 1e-5) {
		float a = (base - o.y) / d.y, b = (top - o.y) / d.y;
		t0 = max(min(a, b), 0.0);
		t1 = max(a, b);
	}
	float flat_ = length(d.xz) + 1e-5;
	float C = PUFF * cell;
	// far away a ray would cross countless cells: walk larger ones there
	C *= exp2(floor(clamp(log2(t0 * flat_ / 2600.0) + 1.0, 0.0, 3.0)));
	vec2 p = (o.xz + d.xz * t0 + g_cloud.xy) / C, r = d.xz / C;
	vec2 id = floor(p), s = sign(r), inv = 1.0 / max(abs(r), vec2(1e-6));
	vec2 next = (mix(p - id, id + 1.0 - p, step(0.0, s))) * inv;
	float len = t1 - t0, t = 0.0, mip = log2(C / PUFF);
	vec2 toward = g_sun.xz / max(length(g_sun.xz), 1e-4);
	bool side = false; // came in through the side of a cell, not along x but z
	bool found = false;
	vec3 c = vec3(0.0);
	for (int i = 0; i < steps; i++) {
		float e = min(min(next.x, next.y), len);
		float cover = g_cloud2.x;
		if (here.w > 0.0) cover *= mix(smoothstep(0.15, 0.7, textureLod(weather, here.xy + ((id + 0.5) * C - g_cloud.xy - o.xz) * here.zw, 0.0).r) * 1.1, 1.0, rainy);
		float h = cloud_cell(id * C / PUFF + (C / PUFF - 1.0) * 0.5, cover, mip);
		if (sea > 0.5) { // slow swells with a finer grain on them, in steps of a block or two
			vec2 q = (id + 0.5) * C;
			h = textureLod(g_puffs, q / 1792.0, 1.0).r * 0.75 + textureLod(g_puffs, q / 448.0 + 0.37, 1.0).r * 0.45 - 0.1;
			h = 0.15 + 0.85 * floor(clamp(h, 0.0, 0.999) * 7.0) / 6.0;
		}
		if (h > 0.0) {
			float lo = g_cloud.z - hang * step(0.9, h), hi = g_cloud.z + g_cloud.w * h;
			float y0 = o.y + d.y * (t0 + t);
			float a = (lo - y0) / d.y, b = (hi - y0) / d.y;
			float i0 = max(min(a, b), 0.0), i1 = min(max(a, b), e - t);
			if (i1 > i0) {
				float y = y0 + d.y * i0;
				float rise = clamp((y - g_cloud.z + hang) / (g_cloud.w + hang), 0.0, 1.0);
				float k; // 0 the shady underside, 1 the sunny top
				if (i0 > 0.0 || i == 0) k = d.y > 0.0 ? 0.1 + 0.12 * step(h, 0.5) : 1.0;
				else k = 0.42 + 0.3 * rise + 0.28 * (side ? -s.y * toward.y : -s.x * toward.x);
				if (sea > 0.5 && d.y < 0.0) k = mix(k, k * (0.35 + 0.65 * h), 0.75); // the hollows between the swells are deeper in colour
				c = mix(ink(dark), ink(lit), clamp(k, 0.0, 1.0));
				if (rainy > 0.0) { // a rainy ceiling has heavy dark cells and lighter gaps between them
					vec2 q = (id + 0.5) * C;
					float n = textureLod(g_puffs, q / 2300.0, 0.0).r * 0.6 + textureLod(g_puffs, q / 610.0 + 0.3, 0.0).r * 0.4;
					c *= mix(1.0, mix(1.35, 0.42, smoothstep(0.3, 0.68, n)), rainy);
				}
				t += i0;
				found = true;
				break;
			}
		}
		if (e >= len) break;
		t = e;
		if (next.x < next.y) { id.x += s.x; next.x += inv.x; side = false; }
		else { id.y += s.y; next.y += inv.y; side = true; }
	}
	if (!found) { if (sea < 0.5) discard; t = min(t, len); c = mix(ink(dark), ink(lit), d.y > 0.0 ? 0.15 : 0.7); }
	float far = t0 + t;
	c += g_glow.rgb * g_glow.a * pow(max(dot(d, g_sun), 0.0), 12.0) * 0.35;
	vec4 hz = air_between(d * far, o.y);
	hz.a = max(hz.a, smoothstep(0.2, 1.0, far * flat_ / 7500.0) * float(inside == 0));
	ALBEDO = shown(mix(c, air_color(normalize(vec3(d.x, abs(d.y), d.z))), hz.a * mix(0.85, 0.5, rainy)));
	ALPHA = mix(0.94, 1.0, sea) * fade * (1.0 - smoothstep(0.55, 1.0, far * flat_ / 9000.0));
}
