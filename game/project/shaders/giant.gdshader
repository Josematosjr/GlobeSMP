shader_type spatial;
render_mode cull_back, fog_disabled;
// Sky whales and cloud rays: animals like all others, but one sees them from very far away.
#define GIANT
#include "light.gdshaderinc"
#include "air.gdshaderinc"
#include "coat.gdshaderinc"
void vertex() {
	face = CUSTOM0;
	hz = air_between((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD, CAMERA_POSITION_WORLD.y);
}
