shader_type spatial;
render_mode cull_back;
#include "light.gdshaderinc"
#include "coat.gdshaderinc"
void vertex() { face = CUSTOM0; }
