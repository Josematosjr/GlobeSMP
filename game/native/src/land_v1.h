#pragma once
#include <memory>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>

namespace globe {
// Makes columns of the 0.1.x terrain, as kept land, for upgrading saves from those versions.
class LandV1 : public godot::RefCounted {
	GDCLASS(LandV1, godot::RefCounted)
	struct Gen;
	std::shared_ptr<Gen> gen;
protected:
	static void _bind_methods();
public:
	LandV1();
	~LandV1();
	void set_blocks(const godot::Array &defs);
	void configure(const godot::Dictionary &cfg);
	godot::PackedByteArray column(int cx, int cz, const godot::PackedInt32Array &to_save) const;
};
} // namespace globe
