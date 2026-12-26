shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, skip_vertex_transform;
// Birds in the sky and small fish (client/critters.gd). UV: light or dark, how far out on a wing. UV2.x: how far back on a tail.
// COLOR: of the animal, in the light it stands in. Custom data: x where the beat is, y how far wings go, z how far a tail swings.
#include "air.gdshaderinc"
#include "light.gdshaderinc"
varying vec3 col;
varying vec4 hz;
void vertex() {
	vec3 p = VERTEX;
	float beat = INSTANCE_CUSTOM.x * TAU;
	p.y += sin(beat - UV.y * 0.9) * UV.y * INSTANCE_CUSTOM.y * 1.2;
	p.x += sin(beat - UV2.x * 4.0) * UV2.x * INSTANCE_CUSTOM.z;
	vec3 at = (MODEL_MATRIX * vec4(p, 1.0)).xyz, n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	col = COLOR.rgb * mix(0.1, 1.0, UV.x) * face_step(n);
	hz = air_between(at - CAMERA_POSITION_WORLD, CAMERA_POSITION_WORLD.y);
}
void fragment() { ALBEDO = shown(mix(col, hz.rgb, hz.a)); }
