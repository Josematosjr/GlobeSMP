// Shared by every intro shader: colour haze that thickens with distance and near the ground.
uniform vec3 fog_col : source_color = vec3(0.0);
uniform vec3 fog_hot : source_color = vec3(0.0); // colour of the haze toward the light
uniform vec3 fog_dir = vec3(0.0, 0.0, -1.0);
uniform float fog_density = 0.0;
uniform float fog_low = 0.0; // extra haze below this height
uniform float fog_low_k = 0.0;
uniform float t = 0.0;
float hash1(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973) + 0.17); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float noise3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash1(i), hash1(i + vec3(1, 0, 0)), f.x), mix(hash1(i + vec3(0, 1, 0)), hash1(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash1(i + vec3(0, 0, 1)), hash1(i + vec3(1, 0, 1)), f.x), mix(hash1(i + vec3(0, 1, 1)), hash1(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec4 haze(vec3 world, vec3 cam) {
	vec3 d = world - cam;
	float l = length(d);
	float low = fog_low_k * clamp((fog_low - world.y) / 12.0, 0.0, 1.0);
	float k = 1.0 - exp(-l * (fog_density + low));
	float hot = pow(max(0.0, dot(d / max(l, 0.001), normalize(fog_dir))), 3.0);
	return vec4(mix(fog_col, fog_hot, hot), k);
}
