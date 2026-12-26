#pragma once
#include "mesher.h"
#include "places.h"
#include <atomic>
#include <condition_variable>
#include <deque>
#include <functional>
#include <mutex>
#include <thread>
#include <unordered_set>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/rendering_server.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/typed_array.hpp>

struct sqlite3;

namespace globe {

class Pool {
	std::vector<std::thread> t;
	std::deque<std::function<void()>> q;
	std::mutex m;
	std::condition_variable cv;
	bool stop = false;
public:
	static Pool &get();
	int threads() const { return int(t.size()); }
	void start();
	void push(std::function<void()> f, bool front = false);
	~Pool();
	void shutdown();
};

class GlobeWorld : public godot::RefCounted {
	GDCLASS(GlobeWorld, godot::RefCounted)

	struct SurfaceData { godot::PackedVector3Array v; godot::PackedByteArray a; godot::PackedInt32Array i; };
	struct MeshResult { uint64_t key; uint32_t ver; SurfaceData s[3]; };
	struct LodResult { uint64_t key; SurfaceData s; float lo, hi; };
	struct Shared {
		std::mutex m;
		std::vector<std::pair<uint64_t, ColPtr>> cols;
		std::vector<MeshResult> meshes;
		std::vector<LodResult> lods;
	};
	struct ChunkR { godot::RID mesh, inst; uint32_t want = 0, have = 0; bool dirty = false; int cx = 0, cz = 0, sy = 0; };
	struct ColR { int cx = 0, cz = 0; uint8_t queued = 0; int pending = 0; bool done = false; };
	struct LodR { godot::RID mesh, inst; bool ready = false, asked = false, visible = false; uint64_t used = 0; int tx = 0, tz = 0, step = 0; };

	std::shared_ptr<Generator> gen;
	std::shared_ptr<PlaceBuilder> built;
	std::shared_ptr<Shared> sh = std::make_shared<Shared>();
	std::unordered_map<uint64_t, ColPtr> cols;
	std::unordered_set<uint64_t> asked;
	std::unordered_map<uint64_t, std::unordered_map<uint32_t, uint16_t>> edits;
	std::unordered_set<uint64_t> dirty_cols;
	// Stored land that replaces the generator's result (see kept.h). It outlives unload(), like edits do.
	using KeptPtr = std::shared_ptr<const std::vector<uint8_t>>;
	std::unordered_map<uint64_t, KeptPtr> kept;
	std::unordered_set<uint64_t> kept_late; // changed while the column was still being generated
	std::deque<uint64_t> fluid;
	std::unordered_set<uint64_t> fluid_set;

	godot::RID scenario, mats[4];
	std::unordered_map<uint64_t, ChunkR> chunks;
	std::unordered_map<uint64_t, ColR> rcols;
	std::unordered_map<uint64_t, LodR> lods;
	std::vector<std::array<int, 3>> ring;
	int ring_r = -1;
	int64_t ox = 0, oz = 0;
	uint64_t frame = 0;
	int inflight = 0, lod_inflight = 0, gen_inflight = 0;
	float near_r = 0;
	bool near_on = true, force_place = false;

	uint64_t ck(int cx, int cz) const { return uint64_t(uint32_t(imod(cx, gen->W / CS))) << 32 | uint32_t(cz); }
	const Column *col(int x, int z) const;
	KeptPtr find_kept(uint64_t k) const { auto it = kept.find(k); return it == kept.end() ? nullptr : it->second; }
	static ColPtr make_base(const Generator &g, int cx, int cz, const KeptPtr &kp); // safe on worker threads
	ColPtr base_column(int cx, int cz) const { return make_base(*gen, wrap_col(cx), cz, find_kept(ck(cx, cz))); }
	ColPtr with_edits(const ColPtr &c, const std::unordered_map<uint32_t, uint16_t> &e) const;
	int wrap_col(int cx) const { return gen->wrap ? imod(cx, gen->W / CS) : cx; }
	int wrapx(int64_t x) const { return int(((x % gen->W) + gen->W) % gen->W); }
	int64_t near_x(int64_t x, int64_t ref) const;
	void mark(int x, int y, int z, int rad);
	void write(int x, int y, int z, uint16_t id);
	void wake(int x, int y, int z);
	bool place_mesh(godot::RID &mesh, godot::RID &inst, SurfaceData *s, int n, int mat0);
	void submit_mesh(ChunkR &c, uint64_t key, bool front);
	bool lod_visit(int step, int tx, int tz, int64_t pax, int64_t paz, float alt, bool parent_vis);
	void free_chunk(ChunkR &c);
	static uint64_t chunk_key(int cx, int cz, int sy) { return uint64_t(uint32_t(cx)) << 32 | uint64_t(uint32_t(cz) & 0xFFFFFF) << 8 | uint32_t(sy); }
	static uint64_t lod_key(int step, int tx, int tz) { return uint64_t(step) << 48 | uint64_t(uint32_t(tx) & 0xFFFFFF) << 24 | (uint32_t(tz) & 0xFFFFFF); }

protected:
	static void _bind_methods();

public:
	~GlobeWorld();
	static void set_blocks(const godot::Array &defs);
	static void set_save_ids(const godot::PackedInt32Array &to_save, const godot::PackedInt32Array &also);
	void configure(const godot::Dictionary &cfg);

	int get_block(int64_t x, int y, int64_t z) const;
	bool set_block(int64_t x, int y, int64_t z, int id);
	godot::Vector3 current(int64_t x, int y, int64_t z) const;
	void remote_block(int64_t x, int y, int64_t z, int id);
	void set_edits(int cx, int cz, const godot::PackedInt32Array &pairs);
	bool is_loaded(int64_t x, int64_t z) const;
	void ensure(int cx, int cz);
	void request(int cx, int cz);
	godot::PackedInt32Array poll();
	void unload(int cx, int cz, bool drop_edits);
	godot::PackedInt32Array loaded_columns() const;
	void apply_edits(int cx, int cz, const godot::PackedInt32Array &pairs, bool saved_ids);
	godot::PackedInt32Array get_edits(int cx, int cz, bool saved_ids) const;
	int edit_count(int cx, int cz) const;
	godot::PackedInt32Array take_dirty();
	bool set_kept(int cx, int cz, const godot::PackedByteArray &bytes, bool saved_ids);
	godot::PackedByteArray get_kept(int cx, int cz) const;
	godot::PackedByteArray land(int cx, int cz) const;
	static bool kept_ok(const godot::PackedByteArray &bytes);
	static godot::String land_code();
	godot::PackedInt32Array regrow(int64_t x, int64_t z, int rmin, int rmax, const godot::PackedInt32Array &ids);
	double height(int64_t x, int64_t z) const;
	int biome(int64_t x, int64_t z) const;
	godot::Array places() const;
	int top_y(int64_t x, int64_t z) const;
	bool sky_open(int64_t x, int y, int64_t z) const;
	godot::PackedFloat32Array move(int64_t ox, int64_t oz, godot::Vector3 pos, float half, float height, godot::Vector3 motion) const;
	bool overlaps(int64_t ox, int64_t oz, godot::Vector3 pos, float half, float height) const;
	godot::Dictionary raycast(int64_t ox, int64_t oz, godot::Vector3 from, godot::Vector3 dir, float len, bool liquids) const;
	godot::PackedInt32Array tick_fluids(int budget);
	godot::PackedByteArray map_image(int w, int h) const;
#ifdef GLOBE_DEV
	godot::PackedByteArray dev_view(double x, double y, double z, double yaw, double pitch, int w, int h, int near_); // see devview.h
#endif
	godot::PackedByteArray map_tile(int cx, int cz) const;

	void set_render(const godot::RID &p_scenario, const godot::TypedArray<godot::RID> &materials);
	void set_origin(int64_t x, int64_t z);
	double update_view(godot::Vector3 pos, int radius, float lod_radius, bool near, int budget_us);
	void clear_render();
	godot::Dictionary stats() const;
	int64_t bench(int cx, int cz, int n);
};

class GlobeDB : public godot::RefCounted {
	GDCLASS(GlobeDB, godot::RefCounted)
	sqlite3 *db = nullptr;
	godot::String err;
protected:
	static void _bind_methods();
public:
	~GlobeDB();
	bool open(const godot::String &path);
	void close();
	godot::Array query(const godot::String &sql, const godot::Array &args);
	bool exec(const godot::String &sql);
	bool in_transaction() const;
	godot::String error() const { return err; }
};

} // namespace globe
