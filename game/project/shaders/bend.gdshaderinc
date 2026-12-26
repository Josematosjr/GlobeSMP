// The planet is a flat, wrapping grid near the ground and an exact sphere from high up.
// g_bend = (radius, sin latitude, cos latitude, amount). Written without large cancelling terms.
global uniform vec3 g_anchor;
global uniform vec4 g_bend;
global uniform mat4 g_to_render;
const float SEA = 96.0;
void bend(inout vec3 v, inout vec3 n) {
	float R = g_bend.x, s0 = g_bend.y, c0 = g_bend.z, t = g_bend.w;
	vec3 d = vec3(v.x - g_anchor.x, v.y, v.z - g_anchor.z);
	if (t > 0.0) {
		float dl = d.x / R, dp = -d.z / R, r = R + v.y - SEA;
		float cd = cos(dp), sd = sin(dp);
		float cp = c0 * cd - s0 * sd;
		float hl = sin(dl * 0.5), hp = sin(dp * 0.5), k = 2.0 * hl * hl, sl = sin(dl), cl = cos(dl);
		vec3 q = vec3(cp * sl * r, v.y - r * (2.0 * hp * hp + cp * c0 * k), -r * (sd + cp * s0 * k));
		vec3 up = normalize(vec3(q.x, q.y - SEA + R, q.z));
		vec3 e = vec3(cl, -c0 * sl, -s0 * sl);
		vec3 bn = e * n.x + up * n.y + cross(e, up) * n.z;
		d = mix(d, q, t);
		n = normalize(mix(n, bn, t));
	}
	v = (g_to_render * vec4(d, 1.0)).xyz;
	n = mat3(g_to_render) * n;
}
