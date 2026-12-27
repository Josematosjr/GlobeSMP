#include "world.h"
#include "land_v1.h"
#include "wire.hpp"
#include <gdextension_interface.h>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>
using namespace godot;
static void init(ModuleInitializationLevel l) {
	if (l != MODULE_INITIALIZATION_LEVEL_SCENE) return;
	GDREGISTER_CLASS(globe::GlobeWorld);
	GDREGISTER_CLASS(globe::GlobeDB);
	GDREGISTER_CLASS(globe::LandV1);
	GDREGISTER_CLASS(globe::GlobeWire);
}
static void fini(ModuleInitializationLevel l) { if (l == MODULE_INITIALIZATION_LEVEL_SCENE) globe::Pool::get().shutdown(); }
extern "C" GDExtensionBool GDE_EXPORT globe_core_init(GDExtensionInterfaceGetProcAddress a, GDExtensionClassLibraryPtr b, GDExtensionInitialization *c) {
	GDExtensionBinding::InitObject o(a, b, c);
	o.register_initializer(init);
	o.register_terminator(fini);
	o.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return o.init();
}
