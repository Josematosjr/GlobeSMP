shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// A closed sea of clouds below floating islands, made of blocks like the clouds of clouds.gdshader: low swells everywhere, and
// here and there a billow that towers over them. One flat sheet is drawn and every ray walks from block to block. It is solid and
// knows how far away it is, so islands stand in it, and nothing under it has to be drawn.
#include "air.gdshaderinc"
#include "bend.gdshaderinc"
uniform int steps = 24; // cells a ray may cross
uniform float cell = 1.0; // 1, or 2 for coarser clouds
uniform int inside = 0;
uniform float fade = 1.0;
uniform vec3 lit : source_color = vec3(1.0); // colour of the high places
uniform vec3 dark : source_color = vec3(0.6, 0.65, 0.8); // and of the hollows and the underside
uniform vec3 warm : source_color = vec3(1.0, 0.8, 0.9); // what the sun adds to the sides that face it
const float CELL = 8.0;
const float WIDE = 1792.0; // blocks until the pattern repeats, a whole number of cells of every size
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
// How high the clouds stand at a place, 0 to 1 of g_cloud.w, in steps of about two blocks.
float swell(vec2 q, float mip) {
	float a = textureLod(g_puffs, q / WIDE, mip).r, b = textureLod(g_puffs, q / WIDE * 4.0 + 0.37, mip).r;
	float c = textureLod(g_puffs, q / WIDE * 13.0 + 0.71, mip + 1.0).r;
	float billow = sqrt(smoothstep(0.5, 1.0, b * 0.86 + c * 0.2)) * smoothstep(0.25, 0.8, a);
	return floor(clamp(0.03 + 0.1 * a + 0.09 * c + 0.8 * billow, 0.0, 1.0) * 20.0 + 0.5) / 20.0;
}
void fragment() {
	vec3 o = g_anchor;
	vec3 d = normalize(at - o);
	float base = g_cloud.z - 6.0, top = g_cloud.z + g_cloud.w;
	float t0 = 0.0, t1 = 900.0;
	if (abs(d.y) > 1e-5) {
		float a = (base - o.y) / d.y, b = (top - o.y) / d.y;
		t0 = max(min(a, b), 0.0);
		t1 = max(a, b);
	}
	if (t1 <= 0.0) discard;
	float flat_ = length(d.xz) + 1e-5;
	float C = CELL * cell;
	C *= exp2(floor(clamp(log2(t0 * flat_ / 700.0) + 1.0, 0.0, 4.0))); // far away larger cells
	vec2 p = (o.xz + d.xz * t0 + g_cloud.xy) / C, r = d.xz / C;
	vec2 id = floor(p), s = sign(r), inv = 1.0 / max(abs(r), vec2(1e-6));
	vec2 next = (mix(p - id, id + 1.0 - p, step(0.0, s))) * inv;
	float len = min(t1 - t0, 6000.0), t = 0.0, mip = log2(C / CELL);
	vec2 toward = g_sun.xz / max(length(g_sun.xz), 1e-4);
	float k = -1.0, h = 0.0, face = 0.0;
	bool side = false;
	for (int i = 0; i < steps; i++) {
		float e = min(min(next.x, next.y), len);
		h = swell((id + 0.5) * C, mip);
		float lo = g_cloud.z - 6.0 * step(0.16, h), hi = g_cloud.z + g_cloud.w * h, y0 = o.y + d.y * (t0 + t);
		float a = (lo - y0) / d.y, b = (hi - y0) / d.y;
		float i0 = max(min(a, b), 0.0), i1 = min(max(a, b), e - t);
		if (i1 > i0) {
			if (i0 > 0.0 || i == 0) { // underneath, or on top, where a higher neighbour towards the sun throws its shade
				k = d.y > 0.0 ? 0.1 + 0.2 * step(h, 0.16) : 0.3 + 1.1 * h;
				if (d.y < 0.0 && g_sun.y > 0.0) k -= 0.3 * clamp((swell((id + 0.5 + toward * 1.4) * C, mip) - h) * 4.0, 0.0, 1.0);
			}
			else { // a side: deeper towards its foot
				float y = y0 + d.y * i0;
				face = side ? -s.y * toward.y : -s.x * toward.x;
				k = 0.05 + 0.8 * clamp((y - g_cloud.z) / g_cloud.w, 0.0, 1.0) + 0.16 * face;
			}
			t += i0;
			break;
		}
		if (e >= len) { t = len; break; }
		t = e;
		if (next.x < next.y) { id.x += s.x; next.x += inv.x; side = false; }
		else { id.y += s.y; next.y += inv.y; side = true; }
	}
	if (k < 0.0) { if (d.y > 0.0 && o.y > g_cloud.z) discard; k = d.y > 0.0 ? 0.2 : 0.5; }
	float far = t0 + t;
	vec3 c = mix(ink(dark), ink(lit), clamp(k, 0.0, 1.0));
	c = mix(c, ink(warm), clamp(max(face, 0.0) * 0.55 + (k - 0.75) * 0.5, 0.0, 0.6) * step(d.y, 0.0));
	c *= 1.12;
	c += g_glow.rgb * g_glow.a * pow(max(dot(d, g_sun), 0.0), 12.0) * 0.3;
	vec4 hz = air_between(d * far, o.y);
	hz.a = max(hz.a, smoothstep(0.25, 1.0, far * flat_ / 9500.0) * float(inside == 0));
	ALBEDO = shown(mix(c, air_color(normalize(vec3(d.x, abs(d.y) * 0.5 + 0.01, d.z))), hz.a));
	// high up it goes away pixel by pixel, and the planet seen from space takes over
	if (fade < 1.0 && fract(dot(floor(FRAGCOORD.xy), vec2(0.7548777, 0.5698403))) >= fade) discard;
	vec3 v = o + d * max(far, 0.12), n = vec3(0.0, 1.0, 0.0);
	bend(v, n);
	vec4 clip = PROJECTION_MATRIX * vec4((VIEW_MATRIX * vec4(v, 1.0)).xyz, 1.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	DEPTH = clip.z / clip.w * 0.5 + 0.5;
#else
	DEPTH = clip.z / clip.w;
#endif
}
