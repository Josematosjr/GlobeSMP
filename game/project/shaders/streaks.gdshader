shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Specks in the air or in space that turn into lines with speed. They repeat in a box around the camera.
uniform vec3 travel; // how far we came, wrapped to the box
uniform vec3 dir = vec3(0.0, 0.0, -1.0);
uniform float len = 1.0;
uniform float wide = 0.03;
uniform float strength = 0.0;
uniform vec3 tint = vec3(1.0);
const vec3 BOX = vec3(90.0, 60.0, 150.0);
varying float a;
varying float side;
void vertex() {
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 at = mod(VERTEX - travel, BOX) - BOX * 0.5;
	vec3 mid = at;
	at += dir * UV.y * len;
	vec3 s = normalize(cross(dir, mid + dir * 0.01));
	at += s * UV.x * (wide + length(mid) * 0.0011);
	side = UV.x;
	float d = length(mid);
	a = strength * smoothstep(4.0, 14.0, d) * (1.0 - smoothstep(34.0, 72.0, d)) * COLOR.r * (0.5 - 0.5 * UV.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(cam + at, 1.0);
}
void fragment() { ALBEDO = tint * a * (1.0 - side * side); }
