shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Lines of wind around somebody who falls or flies, see client/air_fx.gd. They repeat in a small box around the camera, stand
// in the air and are as long as the way they pass in a moment. One draw call.
uniform vec3 travel; // how far we came, wrapped to the box
uniform vec3 dir = vec3(0.0, 1.0, 0.0);
uniform float len = 1.0;
uniform float strength = 0.0;
uniform vec3 tint = vec3(1.0);
uniform vec3 box = vec3(22.0);
varying float a;
varying float side;
void vertex() {
	vec3 mid = mod(VERTEX * box - travel, box) - box * 0.5;
	vec3 at = mid + dir * UV.y * len;
	side = UV.x;
	float d = length(mid);
	at += normalize(cross(dir, mid + dir * 0.01)) * UV.x * (0.008 + d * 0.0024);
	float off = length(mid - dir * dot(mid, dir)); // nothing straight before the eyes
	a = strength * COLOR.r * smoothstep(1.4, 3.6, off) * (1.0 - smoothstep(7.5, 10.8, d)) * (0.5 - 0.5 * UV.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + at, 1.0);
}
void fragment() {
	ALBEDO = tint;
	ALPHA = a * (1.0 - side * side);
}
