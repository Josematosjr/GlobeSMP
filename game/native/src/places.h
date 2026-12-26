// Built places: towns, ruins, landmarks. Filled by the thread that builds them; see struct Builder in worldgen.h.
#pragma once
#include "worldgen.h"
#include <godot_cpp/variant/dictionary.hpp>

namespace globe {
inline void add_places(Generator &, const godot::Dictionary &) {} // push Builders into g.builders
} // namespace globe
