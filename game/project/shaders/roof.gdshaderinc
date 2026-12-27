// What is under a roof stays dry. The highest cover of each column around the eye, 64 x 64 blocks, made by scripts/client/indoors.gd.
global uniform sampler2D g_roof : filter_nearest, repeat_disable;
global uniform vec4 g_roof_at; // corner of that picture in the view, 1 / size, on or off
// Height of the top of the highest cover at this place in the view, 0 where nothing is known
float roof_top(vec2 p) {
	if (g_roof_at.w <= 0.0) return 0.0;
	vec2 q = (p - g_roof_at.xy) * g_roof_at.z;
	if (min(q.x, q.y) < 0.0 || max(q.x, q.y) > 1.0) return 0.0;
	return textureLod(g_roof, q, 0.0).r * 255.0;
}

// The room of a ship around the eye, set by cockpit.gd: nothing small flies through it.
global uniform vec4 g_room_at; // its middle in the view and half its length
global uniform vec4 g_room_way; // the way it lies and how wide it is, 0: none
bool in_room(vec3 p) {
	vec3 d = p - g_room_at.xyz;
	float along = dot(d, g_room_way.xyz);
	return g_room_way.w > 0.0 && abs(along) < g_room_at.w && length(d - g_room_way.xyz * along) < g_room_way.w;
}
