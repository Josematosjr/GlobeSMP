shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
// Clouds made of blocks, but with real thickness: every ray walks from cell to cell through the layer and gathers what it meets.
// One flat sheet is drawn. From below it sits on the underside, from above on the tops, and inside it covers the picture.
#include "air.gdshaderinc"
#include "bend.gdshaderinc"
uniform int steps = 24; // cells a ray may cross
uniform float cell = 1.0; // 1, or 2 for coarser clouds
uniform int inside = 0;
uniform float fade = 1.0;
uniform vec3 lit : source_color = vec3(1.0); // colour of the sunny side
uniform vec3 dark : source_color = vec3(0.6, 0.65, 0.8); // and of the underside
uniform float dense = 0.085;
uniform sampler2D weather : filter_linear, repeat_enable; // cloud cover all around the planet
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
	float base = g_cloud.z - 14.0, top = g_cloud.z + g_cloud.w;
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
	float cover = g_cloud2.x;
	if (here.w > 0.0) cover *= mix(smoothstep(0.1, 0.62, textureLod(weather, here.xy + (d.xz * t0) * here.zw, 0.0).r) * 1.25, 1.0, rainy);
	float len = t1 - t0, t = 0.0, T = 1.0;
	vec3 sum = vec3(0.0);
	float side = 0.0; // how much the face just entered looks at the sun
	bool wall = false;
	vec2 toward = g_sun.xz / max(length(g_sun.xz), 1e-4);
	float unit = C / (PUFF * PUFFS);
	float ahead = pow(max(dot(d, g_sun), 0.0), 6.0);
	float steep = smoothstep(0.2, 0.6, d.y); // straight up, sides of cells would show as a grid
	for (int i = 0; i < steps; i++) {
		float e = min(min(next.x, next.y), len);
		float h = puff((id + 0.5) * unit, cover);
		if (h > 0.03) {
			h = ceil(pow(h, 1.35) * 10.0) / 10.0;
			float lo = g_cloud.z - 12.0 * step(0.5, h), hi = g_cloud.z + g_cloud.w * h;
			float y0 = o.y + d.y * (t0 + t);
			float a = (lo - y0) / d.y, b = (hi - y0) / d.y;
			float i0 = max(min(a, b), 0.0), i1 = min(max(a, b), e - t);
			if (i1 > i0) {
				float y = y0 + d.y * i0;
				bool cap = i0 > 0.0;
				float face = cap ? (d.y < 0.0 ? 1.0 : mix(-0.35, -0.1, steep)) : mix(wall ? side : 0.3, -0.1, steep);
				// how much cloud lies between here and the sun
				float h2 = puff((id + 0.5) * unit + toward * 1.7 * unit * (0.4 + 0.6 * (1.0 - g_sun.y)), cover), h3 = h;
				float deep = max(h2 * g_cloud.w - (y - g_cloud.z), 0.0) * (1.0 - g_sun.y * 0.7) + max(hi - y, 0.0) * (0.25 + 0.75 * max(g_sun.y, 0.0));
				float light = exp(-deep * 0.026) * (0.7 + 0.3 * face);
				float rise = clamp((y - lo) / (g_cloud.w * 0.7), 0.0, 1.0);
				vec3 c = mix(dark * (0.66 + 0.42 * rise + 0.1 * face), lit, light) + g_side * (1.0 - rise) * smoothstep(0.3, 0.0, abs(g_sun.y)) * 0.16;
				float al = 1.0 - exp(-(i1 - i0) * dense * 14.0 / C * (0.45 + h));
				c += g_glow.rgb * g_glow.a * ahead * (1.0 - al * 0.55) * 0.5; // edges light up around the sun
				sum += c * al * T;
				T *= 1.0 - al;
				if (T < 0.04) break;
			}
		}
		if (e >= len) break;
		t = e;
		wall = true;
		if (next.x < next.y) { id.x += s.x; next.x += inv.x; side = -s.x * toward.x; }
		else { id.y += s.y; next.y += inv.y; side = -s.y * toward.y; }
	}
	float a = 1.0 - T;
	if (a < 0.004) discard;
	vec3 c = sum / a;
	float far = t0;
	vec4 hz = air_between(d * far, o.y);
	hz.a = max(hz.a, smoothstep(0.35, 1.0, far * flat_ / 9000.0) * float(inside == 0));
	ALBEDO = mix(c, air_color(normalize(vec3(d.x, abs(d.y), d.z))), hz.a * 0.92);
	ALPHA = a * fade * (1.0 - smoothstep(0.75, 1.0, far * flat_ / 11000.0));
}
