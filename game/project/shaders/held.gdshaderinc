// Light from torches, lanterns and other glowing things people carry. Same colour and strength as when they are placed.
// g_held: up to four lights, nearest first. xyz is the place in the view's frame, w the light level from 0 to 1. w 0 ends the list.
global uniform mat4 g_held;
varying vec3 held_at; // this corner in the view's frame
varying flat vec3 held_n; // its normal, or 0 for plants, which are lit from every side
#define HELD(w, n) held_at = w; held_n = n;
global uniform float g_home; // 1 at home: lamplight reaches a little further into the room
vec3 lamp_light(float level) { return vec3(1.0, 0.76, 0.48) * pow(level, 1.65 - 0.3 * g_home) * (1.1 + 0.12 * g_home); }
// What carried lights add to the light level of a face. "placed" is the level it already has, so two lamps never burn it out.
vec3 held_light(float placed, float corner) {
	if (g_held[0].w <= 0.0) return vec3(0.0);
	float best = 0.0;
	for (int i = 0; i < 4; i++) {
		vec4 h = g_held[i];
		if (h.w <= 0.0) break;
		vec3 d = h.xyz - held_at;
		float far = length(d);
		float level = h.w - far / 15.0;
		if (level <= best) continue;
		float side = dot(held_n, d) / max(far, 0.01);
		if (dot(held_n, held_n) > 0.5) level -= 0.3 * (1.0 - smoothstep(-0.02, 0.1, side)); // light that came around the corner
		best = max(best, level);
	}
	if (best <= placed) return vec3(0.0);
	return (lamp_light(best) - lamp_light(placed)) * mix(0.42, 1.0, corner);
}
