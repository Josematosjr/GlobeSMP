shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// Petals, fireflies, steam, sparks, drops and butterflies of the station: flat little pictures of 5 x 5 pixels in one draw call.
// They pop up, overshoot and shrink away, they never fade (STYLE.md). All movement is here.
// The transform carries: size of the box they start in; kind, height, life; size, beat, reach; and the place itself.
#include "screen.gdshaderinc"
global uniform float g_time;
uniform int shapes[8];
varying vec3 col;
varying vec2 uv;
varying flat int shape;
void vertex() {
	vec3 area = MODEL_MATRIX[0].xyz, a = MODEL_MATRIX[1].xyz, b = MODEL_MATRIX[2].xyz, at = MODEL_MATRIX[3].xyz;
	vec4 luck = INSTANCE_CUSTOM;
	int kind = int(a.x + 0.5);
	float high = a.y, life = a.z * (0.8 + 0.4 * luck.w), size = b.x, spin = 0.0, wide = 1.0;
	float k = fract(g_time / life + luck.w * 7.0 + luck.x), t = k * life;
	vec3 p = (luck.xyz - 0.5) * area;
	float on = min(k * 9.0, 1.0) * (1.0 + 0.45 * sin(min(k * 9.0, 1.0) * PI)) * (1.0 - smoothstep(0.82, 1.0, k));
	shape = shapes[kind];
	if (kind == 0) { // petal: swings down like paper and lies on the floor for a moment
		float fall = min(k / 0.86, 1.0), swing = t * 1.7 + luck.x * 30.0, free = 1.0 - smoothstep(0.96, 1.0, fall);
		p.y = mix(0.0, 0.07 - high, fall) + abs(sin(swing)) * 0.22 * free * step(0.03, fall);
		p.xz += vec2(sin(swing), cos(swing * 0.7)) * 0.5 + (luck.xz - 0.5) * 3.0 * fall;
		spin = sin(swing) * 0.9 + luck.y * 6.0;
		wide = mix(0.55, 1.0, abs(cos(swing * 0.8)));
	} else if (kind == 1) { // firefly
		p += vec3(sin(g_time * 0.5 + luck.x * 40.0), sin(g_time * 0.9 + luck.y * 50.0) * 0.6, cos(g_time * 0.43 + luck.z * 60.0)) * 1.3;
		on = smoothstep(-0.2, 0.6, sin(g_time * (0.9 + luck.w * 1.3) + luck.y * 60.0));
	} else if (kind == 2) { // steam: balls that rise in steps and get bigger
		p.y = high * (1.0 - pow(1.0 - k, 1.7));
		p.xz += vec2(sin(t * 1.3 + luck.x * 20.0), cos(t + luck.z * 20.0)) * 0.25 * k;
		on *= 0.6 + 1.1 * k;
	} else if (kind == 3) { // sparks: all at once, then a pause
		float beat = fract(g_time / b.y + a.y);
		t = beat * b.y;
		float w = luck.x * TAU, out_ = 1.6 + 2.6 * luck.z;
		p = vec3(cos(w) * out_ * t, (1.5 + 3.5 * luck.y) * t - 5.5 * t * t, sin(w) * out_ * t);
		on = step(t, 0.75) * (1.0 - smoothstep(0.35, 0.75, t)) * min(t * 14.0, 1.0);
	} else if (kind == 4) p.y += high * k; // motes of light that rise
	else if (kind == 5) { // drops of a fountain, inwards and down again
		p = area * k + vec3(0.0, high * 4.0 * k * (1.0 - k), 0.0) + (luck.xyz - 0.5) * 0.35 * k;
		on = min(k * 6.0, 1.0) * (1.0 - smoothstep(0.9, 1.0, k));
	} else if (kind == 6) { // butterfly
		float w = g_time * (0.35 + 0.2 * luck.w) + luck.x * 40.0;
		p = vec3(sin(w) + 0.4 * sin(w * 2.7), 0.35 * sin(w * 3.1) + 0.12 * sin(g_time * 9.0 + luck.y * 9.0), cos(w * 0.8) + 0.4 * cos(w * 2.3)) * area * 0.5;
		wide = 0.25 + 0.75 * abs(sin(g_time * 9.0 + luck.y * 9.0));
		spin = 0.35 * sin(w * 2.0);
		on = 1.0;
	}
	at += p;
	float far = distance(at, CAMERA_POSITION_WORLD);
	on *= (1.0 - smoothstep(b.z * 0.8, b.z, far)) * smoothstep(0.25, 0.9, far);
	vec2 q = VERTEX.xy * size * on * vec2(wide, 1.0) * (0.8 + 0.4 * fract(luck.w * 13.0));
	vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	v.xy += vec2(q.x * cos(spin) - q.y * sin(spin), q.x * sin(spin) + q.y * cos(spin));
	VERTEX = v;
	uv = UV;
	col = COLOR.rgb * (0.88 + 0.24 * fract(luck.w * 5.0));
}
void fragment() {
	ivec2 q = ivec2(clamp(floor(uv * 5.0), 0.0, 4.0));
	if (((shape >> (q.y * 5 + q.x)) & 1) == 0) discard;
	ALBEDO = shown(col);
}
