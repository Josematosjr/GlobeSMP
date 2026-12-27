shader_type spatial;
render_mode cull_back;
#include "light.gdshaderinc"
#include "coat.gdshaderinc"
// The cloth of a glider or a parachute (client/gear_view.gd): it bends under its load and flutters in the wind. The place in
// the shape alone says how far a point moves, so the parts of a wing never come apart.
instance uniform float flutter = 0.0; // 0 to 1, how hard the wind pulls at it
instance uniform float load = 0.0; // how far the tips bend, up is positive
uniform float canopy = 0.0; // 1 a parachute: only what is high above the shoulders moves
void vertex() {
	face = CUSTOM0;
	float out_ = VERTEX.x / 3.0;
	float free_ = canopy > 0.5 ? smoothstep(1.2, 2.4, VERTEX.y) : smoothstep(0.15, 1.0, abs(out_)) * smoothstep(-0.7, 0.6, VERTEX.z);
	float wave = sin(VERTEX.z * 3.4 + abs(VERTEX.x) * 1.9 - TIME * 13.0) + 0.5 * sin(VERTEX.x * 4.3 + TIME * 21.0);
	VERTEX.y += wave * 0.045 * flutter * free_;
	VERTEX.y += load * (canopy > 0.5 ? -0.35 : 0.8) * out_ * out_ * (canopy > 0.5 ? free_ : 1.0);
}
