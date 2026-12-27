shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
// The small flags where somebody's land ends (client/part_land.gd). UV: on the cloth the place in the emblem, UV2.x: 0 post, 1 cloth, 2 lamp.
// COLOR: of the holder. Custom data: x which emblem of the sheet, y its own beat, z daylight.
#include "air.gdshaderinc"
#include "light.gdshaderinc"
global uniform float g_time;
uniform sampler2D emblems : source_color, filter_nearest;
varying vec3 col;
varying float light;
varying flat float part;
varying flat vec2 cell;
varying vec4 hz;
void vertex() {
	vec3 p = VERTEX;
	float out_ = UV.x * step(0.5, UV2.x) * step(UV2.x, 1.5);
	float beat = g_time * 3.4 - out_ * 3.6 + INSTANCE_CUSTOM.y * TAU;
	p.z += sin(beat) * 0.085 * out_;
	p.y += sin(beat * 0.7 + 1.0) * 0.03 * out_ - 0.03 * out_;
	vec3 at = (MODEL_MATRIX * vec4(p, 1.0)).xyz, n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	part = UV2.x;
	col = COLOR.rgb;
	cell = vec2(mod(INSTANCE_CUSTOM.x, 16.0), floor(INSTANCE_CUSTOM.x / 16.0));
	light = (part > 1.5 ? 1.15 : part > 0.5 ? mix(0.45, 1.0, INSTANCE_CUSTOM.z) * (0.93 + 0.1 * cos(beat)) : mix(0.2, 1.0, INSTANCE_CUSTOM.z) * face_step(n));
	hz = air_between(at - CAMERA_POSITION_WORLD, CAMERA_POSITION_WORLD.y);
}
void fragment() {
	vec3 c = part > 1.5 ? mix(col, vec3(1.0), 0.35) : vec3(0.19, 0.21, 0.27);
	if (part > 0.5 && part < 1.5) {
		vec4 e = textureLod(emblems, (cell + clamp(UV, 0.01, 0.99)) / 16.0, 0.0);
		c = mix(col, e.rgb, e.a);
	}
	ALBEDO = shown(mix(c * light, hz.rgb, hz.a));
}
