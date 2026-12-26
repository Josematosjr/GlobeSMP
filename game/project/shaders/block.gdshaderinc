// Shared by solid and cutout blocks. CUSTOM0 packs layer, face, corner shade, sky and lamp light.
uniform sampler2DArray tex : source_color, filter_nearest_mipmap, repeat_enable;
global uniform vec3 g_ambient;
global uniform float g_sun_vis;
global uniform float g_time;
#ifdef SIMPLE // all light is worked out at the corners
global uniform vec3 g_sun_dir;
global uniform vec3 g_sun_light;
varying vec3 lit;
#endif
varying flat float layer;
varying vec2 uvc;
varying vec3 shade; // corner, sky, lamp
const vec3 N[8] = vec3[](vec3(1,0,0), vec3(-1,0,0), vec3(0,1,0), vec3(0,-1,0), vec3(0,0,1), vec3(0,0,-1), vec3(0,1,0), vec3(0,1,0));

void unpack_block(vec3 v, vec4 c0, out vec3 n, out int face, out float la, out vec2 u, out vec3 sh) {
	int a = int(c0.x * 255.0 + 0.5), b = int(c0.y * 255.0 + 0.5);
	la = float(a | ((b & 3) << 8));
	face = (b >> 2) & 7;
	n = N[face];
	sh = vec3(float(b >> 5) / 3.0, c0.z, c0.w);
	if (face < 2) u = vec2(face == 0 ? -v.z : v.z, -v.y);
	else if (face < 4) u = v.xz;
	else if (face < 6) u = vec2(face == 4 ? v.x : -v.x, -v.y);
	else u = vec2(face == 7 ? 1.0 : 0.0, -v.y);
}
vec3 indirect() {
	float s = shade.y * shade.y;
	vec3 lamp = vec3(1.0, 0.76, 0.48) * pow(shade.z, 2.2) * 1.15;
	return (g_ambient * s + lamp + vec3(0.012, 0.013, 0.018)) * mix(0.42, 1.0, shade.x);
}
#ifdef SIMPLE
vec3 sunshine(vec3 n, float soft) {
	return mix(max(dot(n, g_sun_dir), 0.0), 0.75, soft) * smoothstep(0.75, 1.0, shade.y) * mix(0.7, 1.0, shade.x) * g_sun_light;
}
vec3 all_light(vec3 n, float soft) { return indirect() + sunshine(n, soft); }
#endif
